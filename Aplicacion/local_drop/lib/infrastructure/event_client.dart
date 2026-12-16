import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../domain/app_failure.dart';
import 'connection_diagnostics.dart';

class EventClient {
  EventClient({
    required this.connect,
    required this.refresh,
    required this.now,
    required this.onConnectionChanged,
    this.heartbeatInterval = const Duration(seconds: 5),
    this.heartbeatTimeout = const Duration(seconds: 15),
    this.initialRetryDelay = const Duration(seconds: 1),
    this.maxRetryDelay = const Duration(seconds: 8),
    ConnectionDiagnostics? diagnostics,
    Random? random,
  }) : _diagnostics = diagnostics ?? ConnectionDiagnostics.shared,
       _random = random ?? Random.secure();
  final Future<WebSocket> Function() connect;
  final Future<void> Function() refresh;
  final DateTime Function() now;
  final void Function() onConnectionChanged;
  final Duration heartbeatInterval;
  final Duration heartbeatTimeout;
  final Duration initialRetryDelay;
  final Duration maxRetryDelay;
  final ConnectionDiagnostics _diagnostics;
  final Random _random;
  WebSocket? _socket;
  Timer? _retry;
  Timer? _heartbeat;
  DateTime? _lastMessage;
  bool _closed = false;
  bool _starting = false;
  bool _everConnected = false;
  AppFailure? _lastError;
  String? _lastErrorPhase;
  int _attempt = 0;
  int _sequence = 0;
  Future<void>? _refreshing;
  bool _dirty = false;
  bool get connected => _socket != null;
  bool get everConnected => _everConnected;
  AppFailure? get lastError => _lastError;
  String? get lastErrorPhase => _lastErrorPhase;

  Future<void> start() async {
    if (_closed || _starting || _socket != null) return;
    _starting = true;
    _retry?.cancel();
    _retry = null;
    final startedAt = now();
    WebSocket? opened;
    var phase = 'state_sync';
    try {
      // HTTPS is authoritative, including while WSS is unavailable.
      await _refresh();
      if (_closed) return;
      phase = 'websocket_upgrade';
      final socket = await connect();
      if (_closed) {
        unawaited(socket.close());
        return;
      }
      opened = socket;
      _socket = socket;
      _everConnected = true;
      _lastError = null;
      _lastErrorPhase = null;
      _attempt = 0;
      _lastMessage = now();
      _diagnostics.record(
        component: 'EventClient',
        operation: 'connect',
        code: 'ok',
        durationMs: now().difference(startedAt).inMilliseconds,
        fromState: 'disconnected',
        toState: 'connected',
      );
      onConnectionChanged();
      socket.listen(
        (message) {
          if (_socket != socket) return;
          _lastMessage = now();
          if (message is! String || utf8.encode(message).length > 65536) {
            _lost(
              socket,
              phase: 'message_limit',
              failure: const AppFailure(
                'websocket_failed',
                'El canal de eventos recibió un mensaje no válido.',
              ),
            );
            return;
          }
          try {
            final json = jsonDecode(message);
            if (json is! Map<String, dynamic>) throw const FormatException();
            if (json['type'] == 'ping') {
              socket.add('{"type":"pong"}');
              return;
            }
            final sequence = json['sequence'];
            if (sequence is! int || sequence < 0) throw const FormatException();
            socket.add(jsonEncode({'type': 'ack', 'sequence': sequence}));
            if (sequence <= _sequence) return;
            _sequence = sequence;
            unawaited(
              _refresh().catchError((Object error) {
                _lost(
                  socket,
                  phase: 'state_sync',
                  failure: AppFailure.from(error),
                );
              }),
            );
          } catch (error) {
            _lost(
              socket,
              phase: 'message_parse',
              failure: AppFailure.from(error),
            );
          }
        },
        onError: (Object error) => _lost(
          socket,
          phase: 'socket_error',
          failure: AppFailure.from(error),
        ),
        onDone: () => _lost(
          socket,
          phase: 'socket_closed',
          failure: const AppFailure(
            'websocket_failed',
            'Se cerró el canal de eventos con el anfitrión.',
          ),
        ),
      );
      _heartbeat?.cancel();
      _heartbeat = Timer.periodic(heartbeatInterval, (_) {
        if (_socket != socket) return;
        if (now().difference(_lastMessage!) >= heartbeatTimeout) {
          _lost(
            socket,
            phase: 'heartbeat_timeout',
            failure: const AppFailure(
              'timeout',
              'El anfitrión dejó de responder al latido de conexión.',
            ),
          );
        }
      });
      phase = 'post_connect_sync';
      await _refresh();
    } catch (error) {
      final failure = AppFailure.from(error);
      _lastError = failure;
      _lastErrorPhase = phase;
      _diagnostics.record(
        component: 'EventClient',
        operation: phase,
        code: failure.code,
        durationMs: now().difference(startedAt).inMilliseconds,
        fromState: _socket != null ? 'connected' : 'disconnected',
        toState: 'disconnected',
      );
      if (opened != null && _socket == opened) {
        _lost(opened, phase: phase, failure: failure);
      } else {
        onConnectionChanged();
        _schedule();
      }
    } finally {
      _starting = false;
    }
  }

  /// Triggers an immediate connectivity check or reconnect (e.g. when returning
  /// from background) without creating duplicate sockets or retry timers.
  void poke() {
    if (_closed) return;
    final socket = _socket;
    if (socket == null) {
      if (_starting) return;
      _diagnostics.record(
        component: 'EventClient',
        operation: 'poke_reconnect',
        code: 'scheduled',
        fromState: 'disconnected',
        toState: 'reconnecting',
      );
      _retry?.cancel();
      _retry = null;
      _attempt = 0;
      unawaited(start());
      return;
    }
    _diagnostics.record(
      component: 'EventClient',
      operation: 'poke_verify',
      code: 'ok',
      fromState: 'connected',
      toState: 'connected',
    );
    unawaited(
      _refresh().catchError((Object error) {
        _lost(socket, phase: 'resume_sync', failure: AppFailure.from(error));
      }),
    );
  }

  Future<void> _refresh() {
    _dirty = true;
    return _refreshing ??= _drainRefresh().whenComplete(
      () => _refreshing = null,
    );
  }

  Future<void> _drainRefresh() async {
    while (_dirty && !_closed) {
      _dirty = false;
      await refresh();
    }
  }

  void _lost(
    WebSocket socket, {
    String phase = 'socket_lost',
    AppFailure? failure,
  }) {
    if (_socket != socket) return;
    _socket = null;
    _heartbeat?.cancel();
    _heartbeat = null;
    if (failure != null) {
      _lastError = failure;
      _lastErrorPhase = phase;
    }
    _diagnostics.record(
      component: 'EventClient',
      operation: phase,
      code: failure?.code ?? 'lost',
      fromState: 'connected',
      toState: 'disconnected',
    );
    unawaited(socket.close().catchError((Object _) {}));
    onConnectionChanged();
    _schedule();
  }

  void _schedule() {
    if (_closed || _retry?.isActive == true) return;
    final baseMs = max(50, initialRetryDelay.inMilliseconds);
    final capMs = max(baseMs, maxRetryDelay.inMilliseconds);
    final targetMs = min(capMs, baseMs * (1 << min(_attempt++, 4)));
    final delay = Duration(
      milliseconds: min(
        capMs,
        max(50, (targetMs * (0.8 + _random.nextDouble() * 0.4)).round()),
      ),
    );
    _retry = Timer(delay, () {
      _retry = null;
      unawaited(start());
    });
  }

  void close() {
    _closed = true;
    _retry?.cancel();
    _retry = null;
    _heartbeat?.cancel();
    _heartbeat = null;
    final socket = _socket;
    _socket = null;
    if (socket != null) unawaited(socket.close().catchError((Object _) {}));
  }
}
