import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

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
    Random? random,
  }) : _random = random ?? Random.secure();
  final Future<WebSocket> Function() connect;
  final Future<void> Function() refresh;
  final DateTime Function() now;
  final void Function() onConnectionChanged;
  final Duration heartbeatInterval;
  final Duration heartbeatTimeout;
  final Duration initialRetryDelay;
  final Duration maxRetryDelay;
  final Random _random;
  WebSocket? _socket;
  Timer? _retry;
  Timer? _heartbeat;
  DateTime? _lastMessage;
  bool _closed = false;
  int _attempt = 0;
  int _sequence = 0;
  Future<void>? _refreshing;
  bool _dirty = false;
  bool get connected => _socket != null;

  Future<void> start() async {
    if (_closed) return;
    WebSocket? opened;
    try {
      // HTTPS is authoritative, including while WSS is unavailable.
      await _refresh();
      final socket = await connect();
      if (_closed) {
        unawaited(socket.close());
        return;
      }
      opened = socket;
      _socket = socket;
      _attempt = 0;
      _lastMessage = now();
      onConnectionChanged();
      socket.listen(
        (message) {
          if (_socket != socket) return;
          _lastMessage = now();
          if (message is! String || utf8.encode(message).length > 65536) {
            _lost(socket);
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
              _refresh().catchError((Object _) {
                _lost(socket);
              }),
            );
          } catch (_) {
            _lost(socket);
          }
        },
        onError: (Object _) => _lost(socket),
        onDone: () => _lost(socket),
      );
      _heartbeat?.cancel();
      _heartbeat = Timer.periodic(heartbeatInterval, (_) {
        if (_socket != socket) return;
        if (now().difference(_lastMessage!) >= heartbeatTimeout) {
          _lost(socket);
        }
      });
      await _refresh();
    } catch (_) {
      if (opened != null && _socket == opened) {
        _lost(opened);
      } else {
        _schedule();
      }
    }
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

  void _lost(WebSocket socket) {
    if (_socket != socket) return;
    _socket = null;
    _heartbeat?.cancel();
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
      unawaited(start());
    });
  }

  void close() {
    _closed = true;
    _retry?.cancel();
    _heartbeat?.cancel();
    final socket = _socket;
    _socket = null;
    if (socket != null) unawaited(socket.close().catchError((Object _) {}));
  }
}
