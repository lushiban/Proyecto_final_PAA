import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../domain/app_failure.dart';
import '../domain/pairing_code.dart';
import '../domain/transfer.dart';
import '../protocol/v2/protocol_error.dart';
import '../protocol/v2/transfer_manifest.dart';
import 'chunk_store.dart';
import 'chunk_transfer_engine.dart';
import 'connection_diagnostics.dart';
import 'event_client.dart';
import 'file_store.dart';
import 'history_store.dart';
import 'lite_client.dart';
import 'operation_store.dart';
import 'secure_recovery_store.dart';
import 'session_service.dart';
import 'storage_budget.dart';
import 'trusted_device_store.dart';

class InteractivePairingResult {
  const InteractivePairingResult({
    required this.host,
    required this.port,
    required this.hostName,
    required this.certificateDer,
    required this.sessionId,
    required this.sessionToken,
    required this.capabilities,
    this.deviceId,
    this.deviceToken,
  });

  final String host;
  final int port;
  final String hostName;
  final Uint8List certificateDer;
  final String sessionId;
  final String sessionToken;
  final Set<String> capabilities;
  final String? deviceId;
  final Uint8List? deviceToken;

  void clearSecrets() {
    final buf = deviceToken;
    if (buf != null) {
      buf.fillRange(0, buf.length, 0);
    }
  }
}

/// Active interactive 6-digit SAS pairing session on the client side.
/// Pins the exact X.509 DER certificate captured during the unauthenticated
/// TLS probe and binds the 6-digit visual code to that exact DER + nonces.
class InteractivePairingHandle {
  InteractivePairingHandle._({
    required this.host,
    required this.port,
    required this.hostName,
    required this.verificationCode,
    required this.certificateDer,
    required this.requestId,
    required this._pollSecret,
    required this._http,
    required DateTime Function() clock,
  }) : _now = clock;

  final String host;
  final int port;
  final String hostName;
  final String verificationCode;
  final Uint8List certificateDer;
  final String requestId;
  final String _pollSecret;
  final HttpClient _http;
  final DateTime Function() _now;
  bool _cancelled = false;
  bool _closed = false;

  String get hostFingerprint => certificateFingerprint(certificateDer);

  Future<Map<String, dynamic>> _request(String method, String path) async {
    final req = await _http.openUrl(
      method,
      Uri(scheme: 'https', host: host, port: port, path: path),
    );
    req.followRedirects = false;
    req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_pollSecret');
    req.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
    if (method == 'POST') {
      req.headers.contentType = ContentType.json;
      req.contentLength = 2;
      req.add(const [0x7b, 0x7d]); // '{}'
    }
    final res = await req.close().timeout(const Duration(seconds: 10));
    final bytes = <int>[];
    await for (final chunk in res.timeout(const Duration(seconds: 10))) {
      if (bytes.length + chunk.length > 65536) {
        throw const FormatException('Response too large');
      }
      bytes.addAll(chunk);
    }
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid JSON response');
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ProtocolError(
        res.statusCode,
        decoded['code'] is String ? decoded['code'] as String : 'unavailable',
      );
    }
    return decoded;
  }

  Future<InteractivePairingResult> waitForApproval() async {
    final deadline = _now().add(const Duration(seconds: 65));
    try {
      while (true) {
        if (_cancelled) {
          throw const AppFailure('pair_cancelled', 'Verificación cancelada.');
        }
        if (!_now().isBefore(deadline)) {
          throw const AppFailure(
            'pair_expired',
            'El código de verificación caducó. Toca el dispositivo para intentarlo de nuevo.',
          );
        }
        final Map<String, dynamic> json;
        try {
          json = await _request(
            'GET',
            '/localdrop/v2/pair-requests/$requestId',
          );
        } catch (_) {
          if (_cancelled) {
            throw const AppFailure('pair_cancelled', 'Verificación cancelada.');
          }
          rethrow;
        }
        final state = json['status'];
        if (state == 'pending') {
          await Future<void>.delayed(const Duration(milliseconds: 400));
          continue;
        }
        if (state == 'approved') {
          if (json['version'] != 2 ||
              json['token'] is! String ||
              !RegExp(r'^[0-9a-f]{64}$').hasMatch(json['token'] as String) ||
              json['sessionId'] is! String ||
              json['capabilities'] is! List ||
              !(json['capabilities'] as List).contains('content50')) {
            throw const FormatException('Invalid approved pairing payload');
          }
          Uint8List? deviceToken;
          String? deviceId;
          final rawId = json['deviceId'];
          final rawTok = json['deviceToken'];
          if (rawId is String &&
              RegExp(r'^[0-9a-f]{32}$').hasMatch(rawId) &&
              rawTok is String &&
              rawTok.isNotEmpty) {
            final padded = base64Url.normalize(rawTok);
            final decoded = Uint8List.fromList(base64Url.decode(padded));
            if (decoded.length == 32) {
              deviceId = rawId;
              deviceToken = decoded;
            } else {
              decoded.fillRange(0, decoded.length, 0);
            }
          }
          final resolvedHostName =
              json['hostName'] is String &&
                  (json['hostName'] as String).isNotEmpty
              ? json['hostName'] as String
              : hostName;
          return InteractivePairingResult(
            host: host,
            port: port,
            hostName: resolvedHostName,
            certificateDer: Uint8List.fromList(certificateDer),
            sessionId: json['sessionId'] as String,
            sessionToken: json['token'] as String,
            capabilities: Set<String>.unmodifiable(
              (json['capabilities'] as List).whereType<String>(),
            ),
            deviceId: deviceId,
            deviceToken: deviceToken,
          );
        }
        if (state == 'rejected') {
          throw const AppFailure(
            'pair_rejected',
            'La solicitud de conexión fue rechazada en Windows.',
          );
        }
        if (state == 'expired') {
          throw const AppFailure(
            'pair_expired',
            'El código de verificación caducó. Toca el dispositivo para intentarlo de nuevo.',
          );
        }
        throw const AppFailure('pair_cancelled', 'Verificación cancelada.');
      }
    } finally {
      close();
    }
  }

  Future<void> cancel() async {
    _cancelled = true;
    if (!_closed) {
      try {
        await _request(
          'POST',
          '/localdrop/v2/pair-requests/$requestId/cancel',
        ).timeout(const Duration(seconds: 3));
      } catch (_) {}
    }
    close();
  }

  void close() {
    if (_closed) return;
    _closed = true;
    _http.close(force: true);
  }
}

class V2Client extends LiteClient {
  V2Client({
    required super.host,
    required super.port,
    required super.trustedCertificate,
    required super.token,
    required super.files,
    required super.history,
    required this.deviceName,
    DateTime Function()? clock,
    this.operations,
    this.budget,
    this.secrets,
    this.chunkStore,
    this.heartbeatInterval = const Duration(seconds: 5),
    this.heartbeatTimeout = const Duration(seconds: 15),
    this.maxRetryDelay = const Duration(seconds: 8),
    this.initialRetryDelay = const Duration(seconds: 1),
    String? peerFingerprint,
  }) : now = clock ?? DateTime.now,
       peerFingerprint =
           peerFingerprint ??
           sha256.convert(publicCertificateDer(trustedCertificate)).toString(),
       super(pinnedCertificateDer: publicCertificateDer(trustedCertificate)) {
    transport.maxConnectionsPerHost = 2;
  }
  final String deviceName;
  final DateTime Function() now;
  final OperationStore? operations;
  final StorageBudget? budget;
  final SecureRecoveryStore? secrets;
  final ChunkStore? chunkStore;
  final Duration heartbeatInterval;
  final Duration heartbeatTimeout;
  final Duration maxRetryDelay;
  final Duration initialRetryDelay;
  final String peerFingerprint;
  String? _sessionToken;
  String? sessionId;
  Set<String> capabilities = const {};
  bool get supportsChunks => capabilities.contains('chunks2');
  bool get supportsRecovery => capabilities.contains('recovery');
  AppFailure? get lastConnectionFailure => events?.lastError;
  String? get lastConnectionFailurePhase => events?.lastErrorPhase;
  bool get initialChannelFailed =>
      events != null && !events!.everConnected && events!.lastError != null;
  final _changes = StreamController<void>.broadcast();
  Stream<void> get changes => _changes.stream;
  EventClient? events;
  RemoteOffer? offeredDownload;
  final Map<String, Map<String, dynamic>> _state = {};
  final Map<String, (RemoteOffer, File, DateTime)> _pendingReceipts = {};
  bool _closed = false;
  bool sessionExpired = false;
  int historyRevision = 0;
  bool _cancelled = false;
  bool _paused = false;
  ({String deviceId, Uint8List deviceToken, String hostName})? _pairedTrust;

  ({String deviceId, Uint8List deviceToken, String hostName})?
  consumePairedTrust() {
    final value = _pairedTrust;
    _pairedTrust = null;
    return value;
  }

  static Future<InteractivePairingHandle> startInteractivePairing({
    required String host,
    required int port,
    required String deviceName,
    DateTime Function()? clock,
    void Function(VoidCallback cancel)? registerCancel,
  }) async {
    if (InternetAddress.tryParse(host)?.type != InternetAddressType.IPv4 ||
        port < 1 ||
        port > 65535) {
      throw ArgumentError('IPv4 or port invalid');
    }
    final nowFn = clock ?? DateTime.now;
    X509Certificate? captured;
    final probeContext = SecurityContext(withTrustedRoots: false);
    // Probe ONLY to read the peer's X.509 DER certificate; never send HTTP or
    // secrets on this unverified socket. The user verifies this exact DER via
    // the 6-digit SAS code before any session or file is authorized.
    // Use startConnect + explicit Future.timeout because SecureSocket.connect's
    // timeout only bounds TCP connect, not a stalled TLS handshake.
    var probeCancelled = false;
    final probeTask = await SecureSocket.startConnect(
      host,
      port,
      context: probeContext,
      onBadCertificate: (cert) {
        captured = cert;
        return true;
      },
    );
    registerCancel?.call(() {
      probeCancelled = true;
      probeTask.cancel();
    });
    final SecureSocket probe;
    try {
      probe = await probeTask.socket.timeout(
        const Duration(seconds: 6),
        onTimeout: () {
          probeCancelled = true;
          probeTask.cancel();
          throw TimeoutException('TLS probe handshake timeout');
        },
      );
    } catch (_) {
      if (probeCancelled) {
        throw const AppFailure('pair_cancelled', 'Conexión cancelada.');
      }
      rethrow;
    }
    captured ??= probe.peerCertificate;
    probe.destroy();
    if (probeCancelled) {
      throw const AppFailure('pair_cancelled', 'Conexión cancelada.');
    }

    final cert = captured;
    final currentTime = nowFn();
    if (cert == null ||
        cert.der.isEmpty ||
        cert.der.length > 8192 ||
        currentTime.isBefore(cert.startValidity) ||
        !currentTime.isBefore(cert.endValidity)) {
      throw const HandshakeException(
        'El certificado del anfitrión no es válido o ha caducado',
      );
    }
    final der = Uint8List.fromList(cert.der);
    final pem = pemCertificate(der);
    final pinnedContext = SecurityContext(withTrustedRoots: false)
      ..setTrustedCertificatesBytes(pem);
    final http = HttpClient(context: pinnedContext);
    registerCancel?.call(() {
      probeCancelled = true;
      http.close(force: true);
    });
    http.findProxy = (_) => 'DIRECT';
    http.connectionTimeout = const Duration(seconds: 5);
    http.maxConnectionsPerHost = 1;
    http.autoUncompress = false;
    final pin = List<int>.unmodifiable(der);
    http.connectionFactory = (uri, proxyHost, proxyPort) async {
      if (uri.scheme != 'https' ||
          uri.host != host ||
          uri.port != port ||
          proxyHost != null ||
          proxyPort != null) {
        throw const HandshakeException('Destino distinto al anfitrión');
      }
      var cancelled = false;
      final task = await SecureSocket.startConnect(
        host,
        port,
        context: pinnedContext,
      );
      return ConnectionTask.fromSocket(
        task.socket.then((socket) {
          if (cancelled) {
            socket.destroy();
            throw const SocketException('Connection attempt cancelled');
          }
          final peer = socket.peerCertificate;
          final t = nowFn();
          if (peer == null ||
              !listEquals(peer.der, pin) ||
              t.isBefore(peer.startValidity) ||
              !t.isBefore(peer.endValidity)) {
            socket.destroy();
            throw const HandshakeException(
              'El certificado cambió durante la verificación',
            );
          }
          return socket;
        }),
        () {
          cancelled = true;
          task.cancel();
        },
      );
    };

    try {
      final clientNonce = randomHex(16);
      final req = await http.openUrl(
        'POST',
        Uri(
          scheme: 'https',
          host: host,
          port: port,
          path: '/localdrop/v2/pair-requests',
        ),
      );
      req.followRedirects = false;
      req.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
      req.headers.contentType = ContentType.json;
      final payload = utf8.encode(
        jsonEncode({
          'version': 2,
          'deviceName': deviceName,
          'clientNonce': clientNonce,
        }),
      );
      req.contentLength = payload.length;
      req.add(payload);
      final res = await req.close().timeout(const Duration(seconds: 10));
      final bytes = <int>[];
      await for (final chunk in res.timeout(const Duration(seconds: 10))) {
        if (bytes.length + chunk.length > 65536) {
          throw const FormatException('Response too large');
        }
        bytes.addAll(chunk);
      }
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid pair-request response');
      }
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw ProtocolError(
          res.statusCode,
          decoded['code'] is String ? decoded['code'] as String : 'unavailable',
        );
      }
      final requestId = decoded['requestId'];
      final hostNonce = decoded['hostNonce'];
      final pollSecret = decoded['pollSecret'];
      if (decoded['version'] != 2 ||
          requestId is! String ||
          requestId.isEmpty ||
          hostNonce is! String ||
          !RegExp(r'^[0-9a-f]{32}$').hasMatch(hostNonce) ||
          pollSecret is! String ||
          !RegExp(r'^[0-9a-f]{64}$').hasMatch(pollSecret)) {
        throw const FormatException('Invalid pair-request response');
      }
      final code = computeSasCode(
        hostCertificateDer: der,
        clientNonce: clientNonce,
        hostNonce: hostNonce,
      );
      final hostName =
          decoded['hostName'] is String &&
              (decoded['hostName'] as String).isNotEmpty
          ? decoded['hostName'] as String
          : host;
      return InteractivePairingHandle._(
        host: host,
        port: port,
        hostName: hostName,
        verificationCode: code,
        certificateDer: der,
        requestId: requestId,
        pollSecret: pollSecret,
        http: http,
        clock: nowFn,
      );
    } catch (_) {
      http.close(force: true);
      rethrow;
    }
  }

  @override
  String get authorizationToken => _sessionToken ?? token;
  @override
  int get jsonLimit => 65536;

  void _notify() {
    if (!_closed) _changes.add(null);
  }

  Future<Map<String, dynamic>> _json(
    String method,
    String path, [
    Map<String, Object?>? body,
    String? key,
  ]) async {
    final req = await openRequest(method, '/localdrop/v2$path');
    if (body != null) {
      req.headers.set('Idempotency-Key', key ?? randomHex(16));
      req.headers.contentType = ContentType.json;
      final bytes = utf8.encode(jsonEncode(body));
      req.contentLength = bytes.length;
      req.add(bytes);
    }
    final response = await req.close().timeout(const Duration(seconds: 30));
    final json = await readJson(response).timeout(const Duration(seconds: 30));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode == 401 && _sessionToken != null) {
        sessionExpired = true;
        events?.close();
        _notify();
      }
      throw ProtocolError(
        response.statusCode,
        json['code'] is String ? json['code'] as String : 'unavailable',
      );
    }
    return json;
  }

  @override
  Future<void> checkSession({bool remember = false}) async {
    final startedAt = now();
    final result = await _json('POST', '/sessions', {
      'deviceName': deviceName,
      'version': 2,
      if (remember) 'remember': true,
    });
    if (result['version'] != 2 ||
        result['token'] is! String ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(result['token'] as String) ||
        result['sessionId'] is! String ||
        result['capabilities'] is! List ||
        !(result['capabilities'] as List).contains('content50')) {
      throw const FormatException('Invalid v2 session');
    }
    _extractPairedTrust(result);
    await attachPreauthenticatedSession(
      sessionId: result['sessionId'] as String,
      sessionToken: result['token'] as String,
      capabilities: Set<String>.unmodifiable(
        (result['capabilities'] as List).whereType<String>(),
      ),
      startedAt: startedAt,
    );
  }

  void _extractPairedTrust(Map<String, dynamic> result) {
    final rawId = result['deviceId'];
    final rawTok = result['deviceToken'];
    if (rawId is String &&
        RegExp(r'^[0-9a-f]{32}$').hasMatch(rawId) &&
        rawTok is String &&
        rawTok.isNotEmpty) {
      final padded = base64Url.normalize(rawTok);
      final decoded = Uint8List.fromList(base64Url.decode(padded));
      if (decoded.length == 32) {
        _pairedTrust?.deviceToken.fillRange(
          0,
          _pairedTrust!.deviceToken.length,
          0,
        );
        _pairedTrust = (
          deviceId: rawId,
          deviceToken: decoded,
          hostName:
              result['hostName'] is String &&
                  (result['hostName'] as String).isNotEmpty
              ? result['hostName'] as String
              : host,
        );
      } else {
        decoded.fillRange(0, decoded.length, 0);
      }
    }
  }

  Future<String?> authenticateTrusted({
    required String deviceId,
    required Uint8List deviceToken,
  }) async {
    if (deviceToken.length != 32) {
      throw const FormatException('Invalid trusted device token');
    }
    final startedAt = now();
    final tokenHex = deviceToken
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    final req = await openRequest(
      'POST',
      '/localdrop/v2/sessions/trusted',
    ).timeout(const Duration(seconds: 8));
    // Override Bearer header strictly for this exact-DER-pinned handshake call.
    req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $tokenHex');
    req.headers.contentType = ContentType.json;
    final bodyBytes = utf8.encode(
      jsonEncode({
        'version': 2,
        'deviceId': deviceId,
        'deviceName': deviceName,
      }),
    );
    req.contentLength = bodyBytes.length;
    req.add(bodyBytes);
    final response = await req.close().timeout(const Duration(seconds: 10));
    final result = await readJson(response)
        .timeout(const Duration(seconds: 10));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ProtocolError(
        response.statusCode,
        result['code'] is String ? result['code'] as String : 'unavailable',
      );
    }
    if (result['version'] != 2 ||
        result['token'] is! String ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(result['token'] as String) ||
        result['sessionId'] is! String ||
        result['capabilities'] is! List ||
        !(result['capabilities'] as List).contains('content50')) {
      throw const FormatException('Invalid trusted v2 session');
    }
    await attachPreauthenticatedSession(
      sessionId: result['sessionId'] as String,
      sessionToken: result['token'] as String,
      capabilities: Set<String>.unmodifiable(
        (result['capabilities'] as List).whereType<String>(),
      ),
      startedAt: startedAt,
    );
    final name = result['hostName'];
    return name is String && name.isNotEmpty ? name : null;
  }

  Future<void> attachPreauthenticatedSession({
    required String sessionId,
    required String sessionToken,
    required Set<String> capabilities,
    DateTime? startedAt,
  }) async {
    _sessionToken = sessionToken;
    this.sessionId = sessionId;
    this.capabilities = Set<String>.unmodifiable(capabilities);
    ConnectionDiagnostics.shared.record(
      component: 'V2Client',
      operation: 'create_session',
      code: 'ok',
      durationMs: startedAt == null
          ? 0
          : now().difference(startedAt).inMilliseconds,
      fromState: 'pairing',
      toState: 'session_created',
    );
    events = EventClient(
      now: now,
      refresh: refreshState,
      onConnectionChanged: _notify,
      connect: _connectEvents,
      heartbeatInterval: heartbeatInterval,
      heartbeatTimeout: heartbeatTimeout,
      initialRetryDelay: initialRetryDelay,
      maxRetryDelay: maxRetryDelay,
    );
    // Bound the initial channel sync wait so UI never stays frozen while
    // EventClient continues retrying in the background if the channel stalls.
    await events!.start().timeout(const Duration(seconds: 6), onTimeout: () {});
    if (sessionExpired) {
      throw const ProtocolError(401, 'session_expired');
    }
  }

  /// Use the pinned HTTP transport and explicitly disable redirects during the
  /// upgrade. SDK WebSocket.connect uses the default request redirect policy.
  Future<WebSocket> _connectEvents() async {
    final req = await openRequest(
      'GET',
      '/localdrop/v2/events',
    ).timeout(const Duration(seconds: 10));
    final random = Random.secure();
    final key = base64.encode(List.generate(16, (_) => random.nextInt(256)));
    // Prevent HttpClient from returning the socket to the idle pool if the
    // server rejects the upgrade (e.g. 401/503) and closes the connection.
    req.persistentConnection = false;
    req.headers.set(HttpHeaders.connectionHeader, 'Upgrade');
    req.headers.set(HttpHeaders.upgradeHeader, 'websocket');
    req.headers.set('Sec-WebSocket-Version', '13');
    req.headers.set('Sec-WebSocket-Key', key);
    final response = await req.close().timeout(const Duration(seconds: 5));
    if (response.statusCode != 101) {
      await response.drain<void>().timeout(const Duration(seconds: 5));
      if (response.statusCode == 401 && _sessionToken != null) {
        sessionExpired = true;
        events?.close();
        _notify();
      }
      throw ProtocolError(response.statusCode, 'events_unavailable');
    }
    final expected = base64.encode(
      sha1
          .convert(
            ascii.encode(
              '$key'
              '258EAFA5-E914-47DA-95CA-C5AB0DC85B11',
            ),
          )
          .bytes,
    );
    final valid =
        response.headers.value('Sec-WebSocket-Accept') == expected &&
        response.headers.value(HttpHeaders.upgradeHeader)?.toLowerCase() ==
            'websocket' &&
        (response.headers
                .value(HttpHeaders.connectionHeader)
                ?.toLowerCase()
                .split(',')
                .map((s) => s.trim())
                .contains('upgrade') ??
            false) &&
        response.headers.value('Sec-WebSocket-Extensions') == null &&
        response.headers.value('Sec-WebSocket-Protocol') == null;
    final socket = await response.detachSocket();
    if (!valid) {
      socket.destroy();
      throw const FormatException('Invalid WSS upgrade');
    }
    return WebSocket.fromUpgradedSocket(
      socket,
      serverSide: false,
      compression: CompressionOptions.compressionOff,
      maxPayloadLength: 65536,
    );
  }

  RemoteOffer _offer(Map<String, dynamic> json) {
    final manifestDigest = json['manifestDigest'] as String?;
    return RemoteOffer(
      json['id'] as String,
      TransferDirection.values.byName(json['direction'] as String),
      TransferMetadata(
        name: json['name'] as String,
        size: json['size'] as int,
        sha256: json['sha256'] as String,
        maxBytes: manifestDigest != null
            ? maximumV2FileBytes
            : maximumFileBytes,
      ),
      json['state'] == 'confirmationPending'
          ? TransferState.unconfirmed
          : TransferState.values.byName(json['state'] as String),
      manifestDigest: manifestDigest,
      blockSize: json['blockSize'] as int?,
      blockCount: json['blockCount'] as int?,
      manifestPending: json['manifestPending'] == true,
    );
  }

  Future<void> refreshState() async {
    if (_closed) return;
    final next = <String, Map<String, dynamic>>{};
    var offset = 0;
    do {
      final json = await _json('GET', '/state?offset=$offset');
      final transfers = json['transfers'];
      if (transfers is! List || transfers.length > 50) {
        throw const FormatException('Invalid state');
      }
      for (final item in transfers) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Invalid transfer');
        }
        final offer = _offer(item);
        next[offer.id] = item;
      }
      final nextOffset = json['nextOffset'];
      if (nextOffset == null) break;
      if (nextOffset is! int || nextOffset <= offset || nextOffset > 100) {
        throw const FormatException('Invalid cursor');
      }
      offset = nextOffset;
    } while (true);
    if (_closed) return;
    _state
      ..clear()
      ..addAll(next);
    offeredDownload = _state.values
        .map(_offer)
        .where(
          (op) =>
              op.direction == TransferDirection.windowsToAndroid &&
              op.state == TransferState.pending,
        )
        .firstOrNull;
    _notify();
    // A locally persisted saved file can be acknowledged again after a channel
    // reconnection. Repeating the receipt never repeats the transfer.
    for (final id in _pendingReceipts.keys.toList()) {
      try {
        await retryReceipt(id);
      } catch (_) {
        /* Retain pending result. */
      }
    }
  }

  @override
  Future<RemoteOffer?> current() async {
    await refreshState();
    return offeredDownload;
  }

  Future<Map<String, dynamic>> result(String id) =>
      _json('GET', '/transfers/$id');

  Future<void> _record(
    RemoteOffer offer,
    DateTime started,
    String status,
    int bytes, {
    String? path,
  }) => history
      .upsert(
        TransferRecord(
          operationId: offer.id,
          direction: offer.direction.name,
          name: offer.metadata.name,
          size: offer.metadata.size,
          sha256: offer.metadata.sha256,
          status: status,
          bytes: bytes,
          startedAt: started,
          finishedAt: now().toUtc(),
          localPath: path,
          error: null,
        ),
      )
      .then((_) {
        historyRevision++;
        _notify();
      });

  Future<void> _saveCredentialIfPresent(
    String id,
    Map<String, dynamic> json,
  ) async {
    final raw = json['recoveryCredential'];
    if (secrets == null || raw is! String || raw.isEmpty) return;
    final bytes = Uint8List.fromList(base64Url.decode(raw));
    try {
      if (bytes.length == 32) {
        await secrets!.save(id, bytes);
      }
    } finally {
      bytes.fillRange(0, bytes.length, 0);
    }
  }

  Future<void> _ensureOperation(
    RemoteOffer offer,
    String role,
    DateTime started,
  ) async {
    if (operations == null) return;
    if (await operations!.get(offer.id) == null) {
      await operations!.create(
        id: offer.id,
        direction: offer.direction.name,
        role: role,
        name: offer.metadata.name,
        size: offer.metadata.size,
        sha256: offer.metadata.sha256,
        now: started,
        state: 'pending',
      );
    }
    await operations!.update(offer.id, {'peer_fingerprint': peerFingerprint});
  }

  @override
  Future<void> send(
    PreparedFile prepared,
    void Function(int, int) onProgress,
  ) async {
    _cancelled = false;
    final started = now().toUtc();
    RemoteOffer? offer;
    var sent = 0;
    try {
      final json = await _json('POST', '/transfers', {
        'name': prepared.metadata.name,
        'size': prepared.metadata.size,
        'sha256': prepared.metadata.sha256,
      });
      offer = _offer(json);
      activeId = offer.id;
      await _ensureOperation(offer, 'sender', started);
      await budget?.reserve(offer.id, prepared.metadata.size, receiver: false);
      final deadline = now().add(const Duration(seconds: 65));
      while (true) {
        if (_cancelled) throw const ProtocolError(409, 'cancelled');
        if (!now().isBefore(deadline)) throw TimeoutException('Consent');
        final remoteJson = await result(offer.id);
        final state = _offer(remoteJson).state;
        if (state == TransferState.accepted) {
          await _saveCredentialIfPresent(offer.id, remoteJson);
          await operations?.update(offer.id, {
            'state': 'accepted',
            'consent': 1,
            'updated_at': now().toUtc().millisecondsSinceEpoch,
          });
          break;
        }
        if (state != TransferState.pending) {
          throw const ProtocolError(409, 'invalid_state');
        }
        await Future<void>.delayed(const Duration(milliseconds: 400));
      }
      final req = await openRequest(
        'PUT',
        '/localdrop/v2/transfers/${offer.id}/content',
      );
      req.headers.contentType = ContentType.binary;
      req.contentLength = prepared.metadata.size;
      var lastWrite = now();
      final watchdog = Timer.periodic(const Duration(seconds: 1), (_) {
        if (_cancelled ||
            now().difference(lastWrite) >= const Duration(seconds: 30)) {
          req.abort(TimeoutException('Write inactivity'));
        }
      });
      try {
        await req.addStream(
          prepared.file.openRead().map((chunk) {
            if (_cancelled) throw const ProtocolError(409, 'cancelled');
            lastWrite = now();
            sent += chunk.length;
            onProgress(sent, prepared.metadata.size);
            return chunk;
          }),
        );
      } finally {
        watchdog.cancel();
      }
      final response = await req.close().timeout(const Duration(seconds: 30));
      final receipt = await readJson(response)
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200 ||
          receipt['id'] != offer.id ||
          receipt['sha256'] != offer.metadata.sha256 ||
          receipt['localSaved'] != true) {
        throw const ProtocolError(503, 'unconfirmed');
      }
      await _record(offer, started, 'completed', sent);
      await secrets?.delete(offer.id);
      await operations?.setState(offer.id, 'completed', now: now().toUtc());
    } catch (error) {
      if (offer != null) {
        var status = _cancelled ? 'cancelled' : 'unconfirmed';
        try {
          final remote = await result(offer.id);
          if (remote['state'] == 'completed' &&
              remote['sha256'] == offer.metadata.sha256) {
            status = 'completed';
          }
        } catch (_) {}
        await _record(offer, started, status, sent);
        if (status == 'completed' || status == 'cancelled') {
          await secrets?.delete(offer.id);
          await operations?.setState(offer.id, status, now: now().toUtc());
        } else {
          await operations?.setState(
            offer.id,
            'interrupted',
            now: now().toUtc(),
          );
        }
        if (status == 'completed') return;
      }
      rethrow;
    } finally {
      activeId = null;
    }
  }

  Future<Map<String, dynamic>> _sendDecision(String id, bool accept) => _json(
    'POST',
    '/transfers/$id/decision',
    {'accept': accept},
    'decision_${id}_${accept ? "yes" : "no"}',
  );

  @override
  Future<void> decideDownload(String id, bool accept) async {
    await _sendDecision(id, accept);
    if (!accept) {
      await secrets?.delete(id);
      if (operations != null && await operations!.get(id) != null) {
        await operations!.setState(id, 'rejected', now: now().toUtc());
      }
    }
  }

  ChunkTransferEngine _engine() => ChunkTransferEngine(
    openRequest: (method, path) => openRequest(method, path),
    fetchConfirmedChunks: _fetchConfirmedChunks,
    pauseRemote: (id) =>
        _json('POST', '/transfers/$id/pause', {}, 'pause_$id').then((_) {}),
    now: now,
  );

  Future<Set<int>> _fetchConfirmedChunks(String id) async {
    final confirmed = <int>{};
    var offset = 0;
    while (true) {
      final json = await _json(
        'GET',
        '/transfers/$id/chunks?offset=$offset&limit=$manifestPageLimit',
      );
      final list = json['confirmed'];
      if (list is! List || list.length > manifestPageLimit) {
        throw const FormatException('Invalid chunks page');
      }
      for (final item in list) {
        if (item is! int || item < 0) {
          throw const FormatException('Invalid chunk index');
        }
        confirmed.add(item);
      }
      final nextOffset = json['nextOffset'];
      if (nextOffset == null) break;
      if (nextOffset is! int || nextOffset <= offset) {
        throw const FormatException('Invalid chunks cursor');
      }
      offset = nextOffset;
    }
    return confirmed;
  }

  Future<TransferManifest> _fetchManifest(RemoteOffer offer) async {
    final hashes = <String>[];
    var offset = 0;
    int? blockSize;
    while (true) {
      final json = await _json(
        'GET',
        '/transfers/${offer.id}/manifest?offset=$offset&limit=$manifestPageLimit',
      );
      if (json['version'] != 2 ||
          json['name'] != offer.metadata.name ||
          json['size'] != offer.metadata.size ||
          json['sha256'] != offer.metadata.sha256 ||
          json['manifestDigest'] != offer.manifestDigest ||
          json['blockSize'] is! int ||
          json['hashes'] is! List) {
        throw const ProtocolError(422, 'integrity_mismatch');
      }
      blockSize ??= json['blockSize'] as int;
      final page = (json['hashes'] as List).cast<String>();
      if (page.length > manifestPageLimit) {
        throw const ProtocolError(422, 'integrity_mismatch');
      }
      hashes.addAll(page);
      final nextOffset = json['nextOffset'];
      if (nextOffset == null) break;
      if (nextOffset is! int || nextOffset <= offset) {
        throw const ProtocolError(422, 'integrity_mismatch');
      }
      offset = nextOffset;
    }
    final manifest = TransferManifest(
      name: offer.metadata.name,
      size: offer.metadata.size,
      blockSize: blockSize,
      sha256: offer.metadata.sha256,
      hashes: hashes,
    );
    if (manifest.digest != offer.manifestDigest) {
      throw const ProtocolError(422, 'integrity_mismatch');
    }
    return manifest;
  }

  Future<void> _uploadManifestPages(
    String id,
    TransferManifest manifest,
  ) async {
    for (
      var offset = 0;
      offset < manifest.hashes.length;
      offset += manifestPageLimit
    ) {
      final end = (offset + manifestPageLimit) > manifest.hashes.length
          ? manifest.hashes.length
          : (offset + manifestPageLimit);
      await _json('PUT', '/transfers/$id/manifest?offset=$offset', {
        'hashes': manifest.hashes.sublist(offset, end),
      }, 'manifest_${id}_$offset');
    }
  }

  Future<void> sendChunked(
    PreparedChunkedSource prepared,
    void Function(int, int) onProgress,
  ) async {
    if (chunkStore == null || !supportsChunks) {
      throw const AppFailure(
        'chunks_unavailable',
        'El equipo conectado no admite transferencias por bloques.',
      );
    }
    _cancelled = false;
    _paused = false;
    final started = now().toUtc();
    PreparedChunkedSource bound = prepared;
    RemoteOffer? offer;
    var sentBytes = 0;
    void trackProgress(int bytes, int total) {
      sentBytes = bytes;
      onProgress(bytes, total);
    }

    try {
      final json = await _json('POST', '/transfers', {
        'name': prepared.manifest.name,
        'size': prepared.manifest.size,
        'sha256': prepared.manifest.sha256,
        'manifestDigest': prepared.manifest.digest,
        'blockSize': prepared.manifest.blockSize,
        'blockCount': prepared.manifest.blockCount,
      });
      offer = _offer(json);
      activeId = offer.id;
      bound = await chunkStore!.rebindOperationId(
        prepared,
        offer.id,
        now: started,
      );
      await operations?.update(offer.id, {'peer_fingerprint': peerFingerprint});
      await budget?.reserve(offer.id, bound.manifest.size, receiver: false);
      if (bound.manifest.hashes.isNotEmpty) {
        await _uploadManifestPages(offer.id, bound.manifest);
      }
      final deadline = now().add(const Duration(seconds: 65));
      while (true) {
        if (_cancelled) throw const ProtocolError(409, 'cancelled');
        if (_paused) {
          throw const AppFailure('transfer_paused', 'Transferencia pausada.');
        }
        if (!now().isBefore(deadline)) throw TimeoutException('Consent');
        final remoteJson = await result(offer.id);
        final state = _offer(remoteJson).state;
        if (state == TransferState.accepted) {
          await _saveCredentialIfPresent(offer.id, remoteJson);
          await operations?.update(offer.id, {
            'state': 'transferring',
            'consent': 1,
            'updated_at': now().toUtc().millisecondsSinceEpoch,
          });
          break;
        }
        if (state != TransferState.pending) {
          throw const ProtocolError(409, 'invalid_state');
        }
        await Future<void>.delayed(const Duration(milliseconds: 400));
      }

      await _engine().uploadChunks(
        source: bound,
        onProgress: trackProgress,
        isCancelled: () => _cancelled,
        isPaused: () => _paused,
      );
      final finalized = await _json('POST', '/transfers/${offer.id}/finalize', {
        'manifestDigest': bound.manifest.digest,
      }, 'finalize_${offer.id}');
      if (finalized['state'] != 'completed' ||
          finalized['localSaved'] != true) {
        throw const ProtocolError(503, 'unconfirmed');
      }
      await _record(offer, started, 'completed', bound.manifest.size);
      await secrets?.delete(offer.id);
      await operations?.setState(offer.id, 'completed', now: now().toUtc());
      await chunkStore!.cleanupWork(offer.id);
    } catch (error) {
      if (offer != null) {
        if (_cancelled) {
          await _record(offer, started, 'cancelled', sentBytes);
          await secrets?.delete(offer.id);
          await operations?.setState(offer.id, 'cancelled', now: now().toUtc());
          await chunkStore!.cleanupWork(offer.id);
        } else if (error is AppFailure && error.code == 'transfer_paused') {
          await operations?.setState(offer.id, 'paused', now: now().toUtc());
        } else {
          var completed = false;
          try {
            final remote = await result(offer.id);
            if (remote['state'] == 'completed' &&
                remote['sha256'] == offer.metadata.sha256) {
              completed = true;
            }
          } catch (_) {}
          if (completed) {
            await _record(offer, started, 'completed', bound.manifest.size);
            await secrets?.delete(offer.id);
            await operations?.setState(
              offer.id,
              'completed',
              now: now().toUtc(),
            );
            await chunkStore!.cleanupWork(offer.id);
            return;
          }
          await operations?.setState(
            offer.id,
            'interrupted',
            now: now().toUtc(),
          );
        }
      }
      rethrow;
    } finally {
      activeId = null;
    }
  }

  Future<void> pause(String id) async {
    _paused = true;
    try {
      await _json('POST', '/transfers/$id/pause', {}, 'pause_$id');
    } catch (_) {}
    if (operations != null && await operations!.get(id) != null) {
      await operations!.setState(id, 'paused', now: now().toUtc());
    }
  }

  Future<void> resume(
    StoredOperation op,
    void Function(int, int) onProgress,
  ) async {
    if (chunkStore == null || secrets == null) {
      throw const AppFailure(
        'recovery_unavailable',
        'El equipo conectado no admite reanudación por bloques.',
      );
    }
    if (op.peerFingerprint != null && op.peerFingerprint != peerFingerprint) {
      throw const AppFailure(
        'tls_identity',
        'El certificado del anfitrión cambió. Escanea un QR nuevo antes de reanudar.',
      );
    }
    if (!supportsRecovery) {
      throw const AppFailure(
        'recovery_unavailable',
        'El equipo conectado no admite reanudación por bloques.',
      );
    }
    final cred = await secrets!.read(op.id);
    if (cred == null) {
      throw const AppFailure(
        'credential_unavailable',
        'Falta la credencial protegida para reanudar esta operación.',
      );
    }
    final manifestJson = op.manifest;
    final digest = op.manifestDigest;
    if (manifestJson == null || digest == null) {
      cred.fillRange(0, cred.length, 0);
      throw const AppFailure(
        'recovery_unavailable',
        'Falta el manifiesto de la operación.',
      );
    }
    final manifest = TransferManifest.fromJson(manifestJson);
    _cancelled = false;
    _paused = false;
    activeId = op.id;
    final started = DateTime.fromMillisecondsSinceEpoch(
      op.values['created_at'] as int,
      isUtc: true,
    );
    final direction = TransferDirection.values.byName(op.direction);
    final offer = RemoteOffer(
      op.id,
      direction,
      TransferMetadata(
        name: manifest.name,
        size: manifest.size,
        sha256: manifest.sha256,
        maxBytes: maximumV2FileBytes,
      ),
      TransferState.transferring,
      manifestDigest: digest,
      blockSize: manifest.blockSize,
      blockCount: manifest.blockCount,
    );
    try {
      await _json('POST', '/transfers/${op.id}/resume', {
        'credential': base64UrlEncode(cred),
        'manifestDigest': digest,
        'confirm': true,
      });
    } finally {
      cred.fillRange(0, cred.length, 0);
    }
    await operations?.update(op.id, {
      'state': 'transferring',
      'consent': 1,
      'updated_at': now().toUtc().millisecondsSinceEpoch,
    });
    try {
      if (direction == TransferDirection.androidToWindows) {
        final sourcePath = await chunkStore!.storage.resolve(op.sourceRel!);
        final sourceFile = File(sourcePath);
        if (!await sourceFile.exists() ||
            await sourceFile.length() != manifest.size ||
            await ChunkStore.hashFile(sourceFile) != manifest.sha256) {
          throw const AppFailure(
            'source_missing',
            'El archivo temporal de origen ya no está íntegro.',
          );
        }
        final source = PreparedChunkedSource(
          operationId: op.id,
          snapshotFile: sourceFile,
          manifest: manifest,
          storage: chunkStore!.storage,
        );
        await _engine().uploadChunks(
          source: source,
          onProgress: onProgress,
          isCancelled: () => _cancelled,
          isPaused: () => _paused,
        );
        final finalized = await _json('POST', '/transfers/${op.id}/finalize', {
          'manifestDigest': digest,
        }, 'finalize_${op.id}');
        if (finalized['state'] != 'completed' ||
            finalized['localSaved'] != true) {
          throw const ProtocolError(503, 'unconfirmed');
        }
        await _record(offer, started, 'completed', manifest.size);
        await secrets!.delete(op.id);
        await operations!.setState(op.id, 'completed', now: now().toUtc());
        await chunkStore!.cleanupWork(op.id);
      } else {
        await budget?.reserve(op.id, manifest.size, receiver: true);
        await _engine().downloadChunks(
          operationId: op.id,
          manifest: manifest,
          chunkStore: chunkStore!,
          onProgress: onProgress,
          isCancelled: () => _cancelled,
          isPaused: () => _paused,
        );
        final saved = await chunkStore!.finalizeAndPublish(
          operationId: op.id,
          manifest: manifest,
          now: now().toUtc(),
          canPublish: () => !_cancelled && !_closed && !_paused,
        );
        await operations!.setState(
          op.id,
          'confirmationPending',
          now: now().toUtc(),
        );
        await chunkStore!.cleanupWork(op.id);
        await _record(
          offer,
          started,
          'confirmationPending',
          manifest.size,
          path: saved.path,
        );
        _pendingReceipts[op.id] = (offer, saved, started);
        try {
          await _json('POST', '/transfers/${op.id}/finalize', {
            'manifestDigest': digest,
          }, 'finalize_${op.id}');
        } catch (_) {}
        try {
          await retryReceipt(op.id);
        } catch (_) {}
      }
    } catch (error) {
      if (_cancelled) {
        await secrets!.delete(op.id);
        await operations!.setState(op.id, 'cancelled', now: now().toUtc());
        await chunkStore!.cleanupWork(op.id);
      } else if (error is AppFailure && error.code == 'transfer_paused') {
        await operations!.setState(op.id, 'paused', now: now().toUtc());
      } else {
        await operations!.setState(op.id, 'interrupted', now: now().toUtc());
      }
      rethrow;
    } finally {
      activeId = null;
    }
  }

  @override
  Future<File> download(
    RemoteOffer offer,
    void Function(int, int) onProgress,
  ) async {
    if (offer.direction != TransferDirection.windowsToAndroid ||
        offer.state != TransferState.pending) {
      throw const ProtocolError(409, 'invalid_state');
    }
    _cancelled = false;
    _paused = false;
    activeId = offer.id;
    final started = now().toUtc();
    var received = 0;
    File? saved;
    final isChunked = offer.manifestDigest != null && chunkStore != null;
    try {
      await _ensureOperation(offer, 'receiver', started);
      TransferManifest? manifest;
      if (isChunked) {
        manifest = await _fetchManifest(offer);
        await operations?.update(offer.id, {
          'manifest': ChunkStore.manifestJson(manifest),
          'manifest_digest': manifest.digest,
          'updated_at': now().toUtc().millisecondsSinceEpoch,
        });
      }
      await budget?.reserve(offer.id, offer.metadata.size, receiver: true);
      final decisionJson = await _sendDecision(offer.id, true);
      await _saveCredentialIfPresent(offer.id, decisionJson);
      await operations?.update(offer.id, {
        'state': 'transferring',
        'consent': 1,
        'updated_at': now().toUtc().millisecondsSinceEpoch,
      });
      if (isChunked && manifest != null) {
        await _engine().downloadChunks(
          operationId: offer.id,
          manifest: manifest,
          chunkStore: chunkStore!,
          onProgress: (bytes, total) {
            received = bytes;
            onProgress(bytes, total);
          },
          isCancelled: () => _cancelled,
          isPaused: () => _paused,
        );
        saved = await chunkStore!.finalizeAndPublish(
          operationId: offer.id,
          manifest: manifest,
          now: now().toUtc(),
          canPublish: () => !_cancelled && !_closed && !_paused,
        );
        await operations?.setState(
          offer.id,
          'confirmationPending',
          now: now().toUtc(),
        );
        await chunkStore!.cleanupWork(offer.id);
        await _record(
          offer,
          started,
          'confirmationPending',
          received,
          path: saved.path,
        );
        _pendingReceipts[offer.id] = (offer, saved, started);
        try {
          await _json('POST', '/transfers/${offer.id}/finalize', {
            'manifestDigest': manifest.digest,
          }, 'finalize_${offer.id}');
        } catch (_) {}
        try {
          await retryReceipt(offer.id);
        } catch (_) {
          /* Saved locally; retained for retry. */
        }
        return saved;
      }
      final req = await openRequest(
        'GET',
        '/localdrop/v2/transfers/${offer.id}/content',
      );
      final response = await req.close().timeout(const Duration(seconds: 30));
      if (response.statusCode != 200 ||
          response.contentLength != offer.metadata.size) {
        await response.drain<void>();
        throw const ProtocolError(503, 'unavailable');
      }
      saved = await files.receive(
        response.timeout(const Duration(seconds: 30)).map((chunk) {
          if (_cancelled) throw const ProtocolError(409, 'cancelled');
          received += chunk.length;
          onProgress(received, offer.metadata.size);
          return chunk;
        }),
        offer.metadata,
        canPublish: () => !_cancelled && !_closed,
      );
      await operations?.setState(
        offer.id,
        'confirmationPending',
        now: now().toUtc(),
      );
      await _record(
        offer,
        started,
        'confirmationPending',
        received,
        path: saved.path,
      );
      _pendingReceipts[offer.id] = (offer, saved, started);
      try {
        await retryReceipt(offer.id);
      } catch (_) {
        /* Saved locally; retained for retry. */
      }
      return saved;
    } catch (error) {
      if (_cancelled) {
        await secrets?.delete(offer.id);
        await operations?.setState(offer.id, 'cancelled', now: now().toUtc());
        if (isChunked) await chunkStore!.cleanupWork(offer.id);
      } else if (error is AppFailure && error.code == 'transfer_paused') {
        await operations?.setState(offer.id, 'paused', now: now().toUtc());
      } else if (error is AppFailure && error.code == 'insufficient_storage') {
        await secrets?.delete(offer.id);
        await operations?.setState(offer.id, 'failed', now: now().toUtc());
        if (isChunked) await chunkStore!.cleanupWork(offer.id);
      } else if (saved == null) {
        await operations?.setState(offer.id, 'interrupted', now: now().toUtc());
      }
      if (!isChunked || _cancelled || saved != null) {
        await _record(
          offer,
          started,
          _cancelled ? 'cancelled' : 'unconfirmed',
          received,
          path: saved?.path,
        );
      }
      rethrow;
    } finally {
      activeId = null;
    }
  }

  Future<void> retryReceipt(String id) async {
    final pending = _pendingReceipts[id];
    if (pending == null) return;
    final offer = pending.$1;
    await _json('POST', '/transfers/$id/receipt', {
      'status': 'saved',
      'sha256': offer.metadata.sha256,
    }, 'receipt_$id');
    await _record(
      offer,
      pending.$3,
      'completed',
      offer.metadata.size,
      path: pending.$2.path,
    );
    await secrets?.delete(id);
    await operations?.setState(id, 'completed', now: now().toUtc());
    _pendingReceipts.remove(id);
    _notify();
  }

  @override
  Future<void> cancel(String id) async {
    _cancelled = true;
    await secrets?.delete(id);
    if (operations != null && await operations!.get(id) != null) {
      await operations!.setState(id, 'cancelled', now: now().toUtc());
    }
    try {
      await _json('POST', '/transfers/$id/cancel', {}, 'cancel_$id');
    } catch (_) {}
  }

  @override
  void close() {
    if (_closed) return;
    _closed = true;
    _cancelled = true;
    final trust = _pairedTrust;
    if (trust != null) {
      trust.deviceToken.fillRange(0, trust.deviceToken.length, 0);
      _pairedTrust = null;
    }
    events?.close();
    _sessionToken = null;
    super.close();
    unawaited(_changes.close());
  }
}
