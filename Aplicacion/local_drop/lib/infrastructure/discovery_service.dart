import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/app_failure.dart';
import 'connection_diagnostics.dart';
import 'session_service.dart';

enum DiscoveryPlatform { windows, android, unsupported }

enum DiscoveryStatus {
  stopped,
  searching,
  available,
  unavailable,
  permissionDenied,
}

class DiscoveredHost {
  const DiscoveredHost(
    this.id,
    this.name,
    this.ip,
    this.port,
    this.capabilities,
  );
  final String id;
  final String name;
  final String ip;
  final int port;
  final List<String> capabilities;
  bool get trusted => false;
  static DiscoveredHost parse(Map<Object?, Object?> data) {
    final id = data['id'],
        name = data['name'],
        ip = data['ip'],
        port = data['port'],
        caps = data['caps'];
    final address = ip is String ? InternetAddress.tryParse(ip) : null;
    if (id is! String ||
        !RegExp(r'^[0-9a-f]{32}$').hasMatch(id) ||
        name is! String ||
        name.isEmpty ||
        name.length > 128 ||
        name.codeUnits.any((c) => c < 32 || c == 127) ||
        ip is! String ||
        address == null ||
        address.type != InternetAddressType.IPv4 ||
        address.address != ip ||
        address.isLoopback ||
        address.isLinkLocal ||
        address.rawAddress.first == 0 ||
        address.rawAddress.first >= 224 ||
        port is! int ||
        port < 1 ||
        port > 65535 ||
        data['version'] != 2 ||
        caps is! String ||
        caps.length > 256) {
      throw const FormatException('Invalid discovery announcement');
    }
    return DiscoveredHost(
      id,
      name,
      ip,
      port,
      List.unmodifiable(
        caps
            .split(',')
            .where(
              (c) => const {
                'content50',
                'events',
                'receipts',
                'chunks2',
                'recovery',
                'queue100',
              }.contains(c),
            ),
      ),
    );
  }
}

class DiscoveryService extends ChangeNotifier {
  DiscoveryService({
    required this.platform,
    MethodChannel? channel,
    this.eventStream,
  }) : _channel = channel ?? const MethodChannel('localdrop/discovery');
  final DiscoveryPlatform platform;
  final MethodChannel _channel;
  final Stream<dynamic>? eventStream;
  final Map<String, DiscoveredHost> _hosts = {};
  List<DiscoveredHost> get hosts => List.unmodifiable(_hosts.values);
  DiscoveryStatus status = DiscoveryStatus.stopped;
  bool published = false;
  bool _disposed = false;
  bool _starting = false;
  Timer? _emptyTimer;
  StreamSubscription<dynamic>? _events;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> ensurePermission() async {
    if (platform != DiscoveryPlatform.android) return;
    final result = await _channel.invokeMapMethod<String, dynamic>(
      'permission',
    );
    if (result?['granted'] != true) {
      status = DiscoveryStatus.permissionDenied;
      _notify();
      throw const AppFailure(
        'lan_permission',
        'Permite el acceso a la red local en los ajustes para conectar. Un QR también necesita este permiso.',
      );
    }
  }

  Future<void> start() async {
    if (platform != DiscoveryPlatform.android || _disposed || _starting) return;
    _starting = true;
    try {
      await ensurePermission();
      if (_disposed) return;
      await _events?.cancel();
      _events =
          (eventStream ??
                  const EventChannel('localdrop/discovery_events')
                      .receiveBroadcastStream())
              .listen(
                _event,
                onError: (Object _) {
                  status = DiscoveryStatus.unavailable;
                  _notify();
                },
              );
      _hosts.clear();
      status = DiscoveryStatus.searching;
      _notify();
      await _channel.invokeMethod<void>('start');
      _emptyTimer?.cancel();
      _emptyTimer = Timer(const Duration(seconds: 12), () {
        if (_hosts.isEmpty && status == DiscoveryStatus.searching) {
          status = DiscoveryStatus.unavailable;
          _notify();
        }
      });
    } catch (error) {
      if (status != DiscoveryStatus.permissionDenied) {
        status = DiscoveryStatus.unavailable;
      }
      _notify();
    } finally {
      _starting = false;
    }
  }

  void _event(dynamic value) {
    if (_disposed || value is! Map) return;
    switch (value['type']) {
      case 'found':
        try {
          final host = DiscoveredHost.parse(value);
          if (_hosts.length < 100 || _hosts.containsKey(host.id)) {
            _hosts[host.id] = host;
          }
          _emptyTimer?.cancel();
          _emptyTimer = null;
          final prev = status.name;
          status = DiscoveryStatus.available;
          ConnectionDiagnostics.shared.record(
            component: 'DiscoveryService',
            operation: 'found',
            code: 'ok',
            fromState: prev,
            toState: status.name,
            detail: 'hosts=${_hosts.length}',
          );
        } on FormatException {
          ConnectionDiagnostics.shared.record(
            component: 'DiscoveryService',
            operation: 'found',
            code: 'invalid_announcement',
          );
          return;
        }
      case 'lost':
        _hosts.remove(value['id']);
        if (_hosts.isEmpty) status = DiscoveryStatus.searching;
        ConnectionDiagnostics.shared.record(
          component: 'DiscoveryService',
          operation: 'lost',
          code: 'ok',
          toState: status.name,
          detail: 'hosts=${_hosts.length}',
        );
      case 'reset':
        _hosts.clear();
        status = DiscoveryStatus.searching;
        ConnectionDiagnostics.shared.record(
          component: 'DiscoveryService',
          operation: 'reset',
          code: 'ok',
          toState: status.name,
        );
      case 'error':
        _emptyTimer?.cancel();
        _emptyTimer = null;
        _hosts.clear();
        final code = value['code'];
        status = code == 'permission'
            ? DiscoveryStatus.permissionDenied
            : DiscoveryStatus.unavailable;
        ConnectionDiagnostics.shared.record(
          component: 'DiscoveryService',
          operation: 'error',
          code: code is String ? code : 'unavailable',
          toState: status.name,
        );
      default:
        return;
    }
    _notify();
  }

  Future<void> publish({
    required String ip,
    required int port,
    required String name,
  }) async {
    if (platform != DiscoveryPlatform.windows) return;
    try {
      final result = await _channel
          .invokeMapMethod<String, dynamic>('publish', {
            'ip': ip,
            'port': port,
            'name': name,
            'id': randomHex(16),
            'caps': 'content50,events,receipts,chunks2,recovery,queue100',
          })
          .timeout(const Duration(seconds: 20));
      published = result?['published'] == true;
      status = published
          ? DiscoveryStatus.available
          : DiscoveryStatus.unavailable;
    } catch (_) {
      published = false;
      status = DiscoveryStatus.unavailable;
    }
    _notify();
  }

  Future<void> withdraw() async {
    if (platform != DiscoveryPlatform.windows) return;
    try {
      await _channel
          .invokeMethod<void>('withdraw')
          .timeout(const Duration(seconds: 20));
    } catch (_) {
      status = DiscoveryStatus.unavailable;
      _notify();
      return;
    }
    published = false;
    status = DiscoveryStatus.stopped;
    _notify();
  }

  Future<void> stop() async {
    _emptyTimer?.cancel();
    await _events?.cancel();
    _events = null;
    _hosts.clear();
    if (platform == DiscoveryPlatform.android) {
      try {
        await _channel.invokeMethod<void>('stop');
      } catch (_) {}
    }
    status = DiscoveryStatus.stopped;
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    _emptyTimer?.cancel();
    unawaited(_events?.cancel());
    if (platform == DiscoveryPlatform.android) {
      unawaited(_channel.invokeMethod<void>('stop').catchError((Object _) {}));
    }
    super.dispose();
  }
}
