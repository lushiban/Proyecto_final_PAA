import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../domain/app_failure.dart';
import '../domain/transfer.dart';
import '../protocol/v2/protocol_error.dart';
import '../protocol/v2/transfer_manifest.dart';
import '../protocol/v2/v2_transfer.dart';
import 'chunk_store.dart';
import 'event_hub.dart';
import 'file_store.dart';
import 'history_store.dart';
import 'operation_store.dart';
import 'recovery_service.dart';
import 'secure_recovery_store.dart';
import 'session_service.dart';
import 'storage_budget.dart';
import 'trusted_device_store.dart';

typedef JsonResponse = (int, Map<String, Object?>);

class PendingPairRequest {
  PendingPairRequest({
    required this.requestId,
    required this.deviceName,
    required this.clientNonce,
    required this.hostNonce,
    required this.pollSecret,
    required this.verificationCode,
    required this.createdAt,
  });

  final String requestId;
  final String deviceName;
  final String clientNonce;
  final String hostNonce;
  final String pollSecret;
  final String verificationCode;
  final DateTime createdAt;
  String status = 'pending';
  Map<String, Object?>? approvedPayload;
  Uint8List? _secretBuffer;

  void attachSecret(Uint8List buffer) {
    _secretBuffer = buffer;
  }

  void clearSecrets() {
    final buf = _secretBuffer;
    if (buf != null) {
      buf.fillRange(0, buf.length, 0);
      _secretBuffer = null;
    }
    approvedPayload = null;
  }
}

class V2Host {
  V2Host({
    required this.files,
    required this.history,
    required this.now,
    required this.sessions,
    required this.canAdmit,
    required this.canPair,
    required this.onPair,
    required this.onChange,
    this.operationStore,
    this.budget,
    this.hostFingerprint,
    this.hostCertificateDer,
    this.hostDisplayName,
    this.isNetworkValid,
    this.trustedDevices,
    this.chunkStore,
    this.recovery,
  }) {
    events = EventHub(
      now,
      () => sessions.current != null,
      onConnectionChanged: onChange,
    );
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      unawaited(
        sweep().catchError((Object _) {
          persistenceFailed = true;
          onChange();
        }),
      );
    });
  }
  final LocalFileStore files;
  final HistoryStore history;
  final DateTime Function() now;
  final SessionService sessions;
  final bool Function() canAdmit;
  final bool Function() canPair;
  final void Function() onPair;
  final void Function() onChange;
  final OperationStore? operationStore;
  final StorageBudget? budget;
  String? hostFingerprint;
  Uint8List? hostCertificateDer;
  final String Function()? hostDisplayName;
  final bool Function()? isNetworkValid;
  final TrustedDeviceStore? trustedDevices;
  final ChunkStore? chunkStore;
  final RecoveryService? recovery;
  late final EventHub events;
  Timer? _timer;
  Future<void>? _sweeping;
  bool persistenceFailed = false;
  final Map<String, V2Transfer> operations = {};
  final Map<String, (String, Future<JsonResponse>)> _keys = {};
  V2Transfer? current;
  bool _hadSession = false;
  PendingPairRequest? _pendingPair;
  final List<DateTime> _pairRequestTimes = [];
  PendingPairRequest? get pendingPairRequest =>
      _pendingPair?.status == 'pending' ? _pendingPair : null;
  bool get busy => operations.values.any((op) => op.busy);
  bool get peerConnected => events.peerConnected;

  void _changed(V2Transfer op, String type) {
    op.revision++;
    op.changed = now().toUtc();
    events.publish(type, transferId: op.id, revision: op.revision);
    onChange();
  }

  Future<void> _record(V2Transfer op, {TransferState? state}) => history.upsert(
    TransferRecord(
      operationId: op.id,
      direction: op.direction.name,
      name: op.metadata.name,
      size: op.metadata.size,
      sha256: op.metadata.sha256,
      status: (state ?? op.state) == TransferState.unconfirmed
          ? 'confirmationPending'
          : (state ?? op.state).name,
      bytes: op.bytes,
      startedAt: op.started ?? op.created,
      finishedAt: now().toUtc(),
      localPath: op.localPath,
      error: null,
    ),
  );

  void _clearCredential(V2Transfer op) {
    final cred = op.pendingCredential;
    if (cred != null) {
      cred.fillRange(0, cred.length, 0);
      op.pendingCredential = null;
    }
  }

  Future<void> _syncOpState(V2Transfer op, String state) async {
    await operationStore?.setState(op.id, state, now: now().toUtc());
  }

  Future<void> _acceptOperation(V2Transfer op) async {
    await budget?.reserve(
      op.id,
      op.metadata.size,
      receiver: op.direction == TransferDirection.androidToWindows,
    );
    if (operationStore != null) {
      final cred = SecureRecoveryStore.generateCredential();
      final hash = SecureRecoveryStore.credentialHash(cred);
      await operationStore!.update(op.id, {
        'state': 'accepted',
        'consent': 1,
        'recovery_hash': hash,
        if (hostFingerprint != null) 'peer_fingerprint': hostFingerprint,
        'updated_at': now().toUtc().millisecondsSinceEpoch,
      });
      _clearCredential(op);
      op.pendingCredential = cred;
    }
  }

  Future<void> _complete(V2Transfer op, {required bool remote}) =>
      op.finalizing ??= _persistCompletion(
        op,
        remote,
      ).whenComplete(() => op.finalizing = null);

  Future<void> _persistCompletion(V2Transfer op, bool remote) async {
    _clearCredential(op);
    await _record(op, state: TransferState.completed);
    await _syncOpState(op, 'completed');
    op.remoteConfirmed = remote;
    op.state = TransferState.completed;
    _changed(op, 'completed');
    await op.source?.dispose();
    op.source = null;
    op.chunkedSource = null;
    await chunkStore?.cleanupWork(op.id);
  }

  Future<void> sweep() =>
      _sweeping ??= _sweep().whenComplete(() => _sweeping = null);
  Future<void> _sweep() async {
    for (final op in operations.values.toList()) {
      if (op.finalizing != null) continue;
      final elapsed = now().difference(op.changed ?? op.created);
      if (op.busy && sessions.current == null) {
        op.state = TransferState.interrupted;
      } else if (op.state == TransferState.transferring &&
          op.isChunked &&
          elapsed >= const Duration(seconds: 30)) {
        op.state = TransferState.interrupted;
      } else if ((op.state == TransferState.pending &&
              elapsed >= const Duration(seconds: 60)) ||
          (op.state == TransferState.accepted &&
              elapsed >= const Duration(seconds: 30))) {
        op.state = TransferState.expired;
      } else if (op.state == TransferState.verifying &&
          op.direction == TransferDirection.windowsToAndroid &&
          elapsed >= const Duration(seconds: 60)) {
        op.state = TransferState.unconfirmed;
      } else {
        continue;
      }
      _clearCredential(op);
      _changed(op, 'state');
      await _record(op);
      await _syncOpState(
        op,
        op.state == TransferState.unconfirmed
            ? 'confirmationPending'
            : op.state.name,
      );
      if (op.state != TransferState.transferring) {
        await op.source?.dispose();
        op.source = null;
        if (op.state == TransferState.expired) {
          op.chunkedSource = null;
          await chunkStore?.cleanupWork(op.id);
        }
      }
    }
    if (sessions.current == null) {
      await events.disconnect();
      if (_hadSession) {
        _hadSession = false;
        onChange();
      }
    } else {
      _hadSession = true;
    }
    final pair = _pendingPair;
    if (pair != null &&
        pair.status == 'pending' &&
        now().toUtc().difference(pair.createdAt) >=
            const Duration(seconds: 60)) {
      pair.status = 'expired';
      pair.clearSecrets();
      onChange();
    }
  }

  List<String> _capabilities() => [
    'content50',
    'events',
    'receipts',
    if (chunkStore != null) 'chunks2',
    if (chunkStore != null && recovery != null) 'recovery',
    if (operationStore != null) 'queue100',
    if (trustedDevices != null) 'trustedPair',
  ];

  Future<void> decidePairRequest(bool approve) async {
    final pair = _pendingPair;
    if (pair == null || pair.status != 'pending') return;
    if (!approve) {
      pair.status = 'rejected';
      pair.clearSecrets();
      onChange();
      return;
    }
    if (busy || !canAdmit()) {
      throw const ProtocolError(409, 'busy');
    }
    if (isNetworkValid != null && !isNetworkValid!()) {
      throw const ProtocolError(503, 'network_changed');
    }
    String? deviceId;
    String? deviceTokenB64;
    if (trustedDevices != null) {
      final created = await trustedDevices!.createTrustedDevice(
        deviceName: pair.deviceName,
        now: now().toUtc(),
      );
      deviceId = created.deviceId;
      deviceTokenB64 = base64Url.encode(created.tokenBytes).replaceAll('=', '');
      pair.attachSecret(created.tokenBytes);
    }
    if (sessions.current != null) {
      await events.disconnect(code: 1001);
    }
    final session = sessions.issueVerified(
      deviceName: pair.deviceName,
      trustedDeviceId: deviceId,
    );
    _hadSession = true;
    onPair();
    pair.approvedPayload = {
      'status': 'approved',
      'version': 2,
      'sessionId': session.id,
      'token': session.token,
      'capabilities': _capabilities(),
      'idleSeconds': 1800,
      'absoluteSeconds': 28800,
      'hostName': hostDisplayName?.call() ?? 'LocalDrop',
      'deviceId': ?deviceId,
      'deviceToken': ?deviceTokenB64,
    };
    pair.status = 'approved';
    onChange();
  }

  Future<void> revokeTrustedDevice(String deviceId) async {
    await trustedDevices?.removeTrustedDevice(deviceId);
    if (sessions.current?.trustedDeviceId == deviceId) {
      sessions.invalidate();
      await events.disconnect(code: 1001);
      _hadSession = false;
      onChange();
    }
  }

  Future<void> resetForNewPairing({
    required String pairToken,
    required DateTime pairExpires,
  }) async {
    _pendingPair?.clearSecrets();
    _pendingPair = null;
    sessions.invalidate();
    await events.disconnect(code: 1001);
    try {
      await _sweeping;
      await sweep();
    } finally {
      for (final op in operations.values) {
        _clearCredential(op);
        await op.source?.dispose();
        op.source = null;
        op.chunkedSource = null;
      }
      operations.clear();
      _keys.clear();
      current = null;
      _hadSession = false;
      sessions.rotatePairing(pairToken: pairToken, pairExpires: pairExpires);
      onChange();
    }
  }

  Future<void> stop() async {
    _timer?.cancel();
    _pendingPair?.clearSecrets();
    _pendingPair = null;
    sessions.invalidate();
    await events.disconnect();
    try {
      await _sweeping;
      await sweep();
    } finally {
      for (final op in operations.values) {
        _clearCredential(op);
        await op.source?.dispose();
        op.source = null;
        op.chunkedSource = null;
      }
    }
  }

  Future<V2Transfer> _new(
    TransferMetadata metadata,
    TransferDirection direction,
    Session session, {
    String? id,
    PreparedFile? source,
    PreparedChunkedSource? chunkedSource,
    TransferManifest? manifest,
    String? manifestDigest,
    int? blockSize,
    int? blockCount,
    bool manifestPending = false,
  }) async {
    if (busy || !canAdmit()) throw const ProtocolError(409, 'busy');
    if (operations.length >= 100) throw const ProtocolError(429, 'capacity');
    final op = V2Transfer(
      id: id ?? randomHex(16),
      sessionId: session.id,
      direction: direction,
      metadata: metadata,
      created: now().toUtc(),
      source: source,
      chunkedSource: chunkedSource,
      manifest: manifest,
      manifestDigest: manifestDigest,
      blockSize: blockSize,
      blockCount: blockCount,
      manifestPending: manifestPending,
    );
    if (operationStore != null) {
      if (await operationStore!.get(op.id) == null) {
        await operationStore!.create(
          id: op.id,
          direction: op.direction.name,
          role: op.direction == TransferDirection.androidToWindows
              ? 'receiver'
              : 'sender',
          name: metadata.name,
          size: metadata.size,
          sha256: metadata.sha256,
          now: op.created,
          state: 'pending',
        );
      }
      await operationStore!.update(op.id, {
        'state': 'pending',
        'manifest_digest': ?manifestDigest,
        if (manifest != null) 'manifest': ChunkStore.manifestJson(manifest),
        'peer_fingerprint': ?hostFingerprint,
      });
    }
    operations[op.id] = op;
    current = op;
    _changed(op, 'offer');
    return op;
  }

  Future<void> offerDownload(PreparedFile source) async {
    final session = sessions.current;
    if (session == null) throw const ProtocolError(401, 'unauthorized');
    await _new(
      source.metadata,
      TransferDirection.windowsToAndroid,
      session,
      source: source,
    );
  }

  Future<void> offerChunkedDownload(PreparedChunkedSource source) async {
    final session = sessions.current;
    if (session == null) throw const ProtocolError(401, 'unauthorized');
    await _new(
      source.metadata,
      TransferDirection.windowsToAndroid,
      session,
      id: source.operationId,
      chunkedSource: source,
      manifest: source.manifest,
      manifestDigest: source.manifest.digest,
      blockSize: source.manifest.blockSize,
      blockCount: source.manifest.blockCount,
      manifestPending: false,
    );
  }

  Future<void> decideUpload(bool accept) async {
    final op = current;
    if (op == null ||
        op.direction != TransferDirection.androidToWindows ||
        op.state != TransferState.pending ||
        op.manifestPending) {
      throw const ProtocolError(409, 'invalid_state');
    }
    final session = sessions.current;
    if (session == null) throw const ProtocolError(401, 'unauthorized');
    sessions.authorize(session.token, activity: true);
    if (accept) {
      await _acceptOperation(op);
      op.state = TransferState.accepted;
      _changed(op, 'decision');
      return;
    }
    _clearCredential(op);
    op.state = TransferState.rejected;
    _changed(op, 'decision');
    try {
      await _syncOpState(op, 'rejected');
      await _record(op);
      await chunkStore?.cleanupWork(op.id);
    } catch (_) {
      persistenceFailed = true;
      onChange();
    }
  }

  Future<void> cancel(V2Transfer op) async {
    if (op.finalizing != null) throw const ProtocolError(409, 'invalid_state');
    _clearCredential(op);
    if (op.state == TransferState.cancelled) {
      await _syncOpState(op, 'cancelled');
      await _record(op);
      await chunkStore?.cleanupWork(op.id);
      return;
    }
    if (!op.busy &&
        op.state != TransferState.paused &&
        op.state != TransferState.interrupted) {
      throw const ProtocolError(409, 'invalid_state');
    }
    op.state = TransferState.cancelled;
    _changed(op, 'state');
    await _syncOpState(op, 'cancelled');
    await _record(op);
    await op.source?.dispose();
    op.source = null;
    op.chunkedSource = null;
    await chunkStore?.cleanupWork(op.id);
  }

  String _token(HttpRequest request) {
    final value = request.headers.value(HttpHeaders.authorizationHeader);
    if (value == null || !RegExp(r'^Bearer [0-9a-f]{64}$').hasMatch(value)) {
      throw const ProtocolError(401, 'unauthorized');
    }
    return value.substring(7);
  }

  Future<Map<String, dynamic>> _body(HttpRequest request) async {
    if (request.contentLength < 0 || request.contentLength > 65536) {
      throw const ProtocolError(413, 'too_large');
    }
    final bytes = <int>[];
    await for (final chunk in request.timeout(const Duration(seconds: 30))) {
      if (bytes.length + chunk.length > 65536) {
        throw const ProtocolError(413, 'too_large');
      }
      bytes.addAll(chunk);
    }
    final json = jsonDecode(utf8.decode(bytes));
    if (json is! Map<String, dynamic>) {
      throw const ProtocolError(400, 'invalid_request');
    }
    return json;
  }

  Future<void> _reply(HttpRequest request, JsonResponse result) async {
    final bytes = utf8.encode(jsonEncode(result.$2));
    if (bytes.length > 65536) throw const ProtocolError(413, 'too_large');
    request.response.statusCode = result.$1;
    request.response.headers.contentType = ContentType.json;
    request.response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
    request.response.contentLength = bytes.length;
    request.response.add(bytes);
    await request.response.close();
  }

  Future<JsonResponse> _idempotent(
    HttpRequest request,
    Session session,
    Map<String, dynamic> body,
    FutureOr<JsonResponse> Function() action,
  ) {
    final key = request.headers.value('Idempotency-Key');
    if (key == null || !RegExp(r'^[A-Za-z0-9_-]{16,128}$').hasMatch(key)) {
      throw const ProtocolError(400, 'invalid_request');
    }
    final scoped = '${session.id}:${request.uri.path}:$key';
    final keys = body.keys.toList()..sort();
    final digest = sha256
        .convert(utf8.encode(jsonEncode({for (final k in keys) k: body[k]})))
        .toString();
    final previous = _keys[scoped];
    if (previous != null) {
      if (previous.$1 != digest) {
        throw const ProtocolError(409, 'idempotency_conflict');
      }
      return previous.$2;
    }
    if (_keys.length >= 4096) throw const ProtocolError(429, 'capacity');
    final result = Future<JsonResponse>.sync(action);
    _keys[scoped] = (digest, result);
    return result;
  }

  Future<void> handle(HttpRequest request) async {
    try {
      await sweep();
      final path = request.uri.path.substring('/localdrop/v2'.length);
      if (request.method == 'POST' && path == '/pair-requests') {
        if (hostCertificateDer == null) {
          throw const ProtocolError(503, 'unavailable');
        }
        if (isNetworkValid != null && !isNetworkValid!()) {
          throw const ProtocolError(503, 'network_changed');
        }
        if (busy || !canAdmit()) {
          throw const ProtocolError(409, 'busy');
        }
        if (_pendingPair != null && _pendingPair!.status == 'pending') {
          throw const ProtocolError(409, 'busy');
        }
        final currentNow = now().toUtc();
        _pairRequestTimes.removeWhere(
          (t) => currentNow.difference(t) >= const Duration(minutes: 1),
        );
        if (_pairRequestTimes.length >= 10) {
          throw const ProtocolError(429, 'capacity');
        }
        final body = await _body(request);
        if (body['version'] != 2) {
          throw const ProtocolError(426, 'version_unsupported');
        }
        final name = body['deviceName'];
        final clientNonce = body['clientNonce'];
        if (body.length != 3 ||
            name is! String ||
            name.isEmpty ||
            name.length > 64 ||
            name.trim() != name ||
            name.codeUnits.any((n) => n < 32 || n == 127) ||
            clientNonce is! String ||
            !RegExp(r'^[0-9a-f]{32}$').hasMatch(clientNonce)) {
          throw const ProtocolError(400, 'invalid_request');
        }
        _pairRequestTimes.add(currentNow);
        _pendingPair?.clearSecrets();
        final requestId = randomHex(16);
        final hostNonce = randomHex(16);
        final pollSecret = randomHex(32);
        final code = computeSasCode(
          hostCertificateDer: hostCertificateDer!,
          clientNonce: clientNonce,
          hostNonce: hostNonce,
        );
        _pendingPair = PendingPairRequest(
          requestId: requestId,
          deviceName: name,
          clientNonce: clientNonce,
          hostNonce: hostNonce,
          pollSecret: pollSecret,
          verificationCode: code,
          createdAt: currentNow,
        );
        onChange();
        await _reply(request, (
          202,
          {
            'version': 2,
            'requestId': requestId,
            'hostNonce': hostNonce,
            'pollSecret': pollSecret,
            'expiresInSeconds': 60,
            'hostName': hostDisplayName?.call() ?? 'LocalDrop',
          },
        ));
        return;
      }
      if (path.startsWith('/pair-requests/')) {
        final rest = path.substring('/pair-requests/'.length).split('/');
        final reqId = rest.isNotEmpty ? rest[0] : '';
        final action = rest.length == 2 ? rest[1] : null;
        final pair = _pendingPair;
        if (pair == null || pair.requestId != reqId) {
          throw const ProtocolError(404, 'not_found');
        }
        final supplied = _token(request);
        if (!constantTimeEqual(pair.pollSecret, supplied)) {
          throw const ProtocolError(401, 'unauthorized');
        }
        if (request.method == 'POST' && action == 'cancel') {
          pair.clearSecrets();
          _pendingPair = null;
          onChange();
          await _reply(request, (200, {'status': 'cancelled'}));
          return;
        }
        if (request.method == 'GET' && action == null) {
          if (pair.status == 'pending') {
            await _reply(request, (200, {'status': 'pending'}));
            return;
          }
          if (pair.status == 'approved' && pair.approvedPayload != null) {
            final payload = Map<String, Object?>.from(pair.approvedPayload!);
            pair.clearSecrets();
            _pendingPair = null;
            onChange();
            await _reply(request, (200, payload));
            return;
          }
          final terminalStatus = pair.status;
          pair.clearSecrets();
          _pendingPair = null;
          onChange();
          await _reply(request, (200, {'status': terminalStatus}));
          return;
        }
        throw const ProtocolError(404, 'not_found');
      }
      if (request.method == 'POST' && path == '/sessions/trusted') {
        if (trustedDevices == null) {
          throw const ProtocolError(404, 'not_found');
        }
        if (isNetworkValid != null && !isNetworkValid!()) {
          throw const ProtocolError(503, 'network_changed');
        }
        final body = await _body(request);
        if (body['version'] != 2) {
          throw const ProtocolError(426, 'version_unsupported');
        }
        final deviceId = body['deviceId'];
        final deviceName = body['deviceName'];
        if (body.length != 3 ||
            deviceId is! String ||
            !RegExp(r'^[0-9a-f]{32}$').hasMatch(deviceId) ||
            deviceName is! String ||
            deviceName.isEmpty ||
            deviceName.length > 64 ||
            deviceName.trim() != deviceName ||
            deviceName.codeUnits.any((n) => n < 32 || n == 127)) {
          throw const ProtocolError(400, 'invalid_request');
        }
        final rawHex = _token(request);
        final tokenBytes = Uint8List(32);
        for (var i = 0; i < 32; i++) {
          tokenBytes[i] = int.parse(
            rawHex.substring(i * 2, i * 2 + 2),
            radix: 16,
          );
        }
        final TrustedDevice? verified;
        try {
          verified = await trustedDevices!.verifyTrustedDevice(
            deviceId: deviceId,
            tokenBytes: tokenBytes,
            deviceName: deviceName,
            now: now().toUtc(),
          );
        } finally {
          tokenBytes.fillRange(0, tokenBytes.length, 0);
        }
        if (verified == null) {
          throw const ProtocolError(401, 'unauthorized');
        }
        if (!canAdmit()) {
          throw const ProtocolError(409, 'busy');
        }
        final activeSession = sessions.current;
        if (activeSession != null &&
            activeSession.trustedDeviceId != verified.deviceId) {
          throw const ProtocolError(409, 'busy');
        }
        if (busy) {
          final ownRecoverableOnly =
              activeSession != null &&
              activeSession.trustedDeviceId == verified.deviceId &&
              operations.values
                  .where((op) => op.busy)
                  .every(
                    (op) =>
                        op.sessionId == activeSession.id &&
                        op.isChunked &&
                        op.finalizing == null,
                  );
          if (!ownRecoverableOnly) {
            throw const ProtocolError(409, 'busy');
          }
          // Same verified trusted device reconnecting after a Wi-Fi drop:
          // cleanly mark its stalled chunked transfer interrupted (preserving
          // all confirmed blocks and recovery credentials) so it can resume.
          for (final op in operations.values.where((op) => op.busy).toList()) {
            op.state = TransferState.interrupted;
            _changed(op, 'state');
            await _record(op);
            await _syncOpState(op, 'interrupted');
          }
        }
        if (activeSession != null) {
          await events.disconnect(code: 1001);
        }
        final session = sessions.issueVerified(
          deviceName: deviceName,
          trustedDeviceId: verified.deviceId,
        );
        _hadSession = true;
        onPair();
        await _reply(request, (
          201,
          {
            'version': 2,
            'sessionId': session.id,
            'token': session.token,
            'capabilities': _capabilities(),
            'idleSeconds': 1800,
            'absoluteSeconds': 28800,
            'hostName': hostDisplayName?.call() ?? 'LocalDrop',
          },
        ));
        return;
      }
      if (request.method == 'POST' && path == '/sessions') {
        final body = await _body(request);
        if (body['version'] != 2) {
          throw const ProtocolError(426, 'version_unsupported');
        }
        final remember = body['remember'] == true;
        final validLength =
            body.length == 2 || (body.length == 3 && body['remember'] is bool);
        if (!validLength || body['deviceName'] is! String) {
          throw const ProtocolError(400, 'invalid_request');
        }
        if (sessions.consumed) throw const ProtocolError(401, 'unauthorized');
        if (!canPair()) throw const ProtocolError(503, 'network_changed');
        if (busy || !canAdmit()) throw const ProtocolError(409, 'busy');
        final session = sessions.exchange(
          _token(request),
          body['deviceName'] as String,
        );
        String? deviceId;
        String? deviceTokenB64;
        Uint8List? tokenBuf;
        try {
          if (remember && trustedDevices != null) {
            final created = await trustedDevices!.createTrustedDevice(
              deviceName: session.deviceName,
              now: now().toUtc(),
            );
            deviceId = created.deviceId;
            tokenBuf = created.tokenBytes;
            deviceTokenB64 = base64Url.encode(tokenBuf).replaceAll('=', '');
            session.trustedDeviceId = deviceId;
          }
          _hadSession = true;
          onPair();
          await _reply(request, (
            201,
            {
              'version': 2,
              'sessionId': session.id,
              'token': session.token,
              'capabilities': _capabilities(),
              'idleSeconds': 1800,
              'absoluteSeconds': 28800,
              'deviceId': ?deviceId,
              'deviceToken': ?deviceTokenB64,
              if (remember) 'hostName': hostDisplayName?.call() ?? 'LocalDrop',
            },
          ));
        } finally {
          tokenBuf?.fillRange(0, tokenBuf.length, 0);
        }
        return;
      }
      final token = _token(request);
      final session = sessions.authorize(token);
      if (request.method == 'GET' && path == '/events') {
        if (!WebSocketTransformer.isUpgradeRequest(request)) {
          throw const ProtocolError(400, 'invalid_request');
        }
        await events.attach(request);
        return;
      }
      if (request.method == 'GET' && path == '/state') {
        final offset = int.tryParse(
          request.uri.queryParameters['offset'] ?? '0',
        );
        if (offset == null || offset < 0 || offset > operations.length) {
          throw const ProtocolError(400, 'invalid_request');
        }
        final visible = operations.values
            .where((op) => op.sessionId == session.id)
            .toList();
        final page = visible.skip(offset).take(50).toList();
        await _reply(request, (
          200,
          {
            'version': 2,
            'sessionId': session.id,
            'sequence': events.sequence,
            'transfers': page.map((op) => op.toJson()).toList(),
            'nextOffset': offset + page.length < visible.length
                ? offset + page.length
                : null,
          },
        ));
        return;
      }
      if (request.method == 'POST' && path == '/transfers') {
        final body = await _body(request);
        final result = await _idempotent(request, session, body, () async {
          if (body['name'] is! String ||
              body['size'] is! int ||
              body['sha256'] is! String) {
            throw const ProtocolError(400, 'invalid_request');
          }
          final size = body['size'] as int;
          final isChunkedOffer =
              body.containsKey('manifestDigest') ||
              body.containsKey('blockSize') ||
              body.containsKey('blockCount');
          if (!isChunkedOffer) {
            if (body.length != 3) {
              throw const ProtocolError(400, 'invalid_request');
            }
            if (size > maximumFileBytes) {
              throw const ProtocolError(413, 'too_large');
            }
            final metadata = TransferMetadata(
              name: body['name'] as String,
              size: size,
              sha256: body['sha256'] as String,
            );
            sessions.authorize(token, activity: true);
            final created = await _new(
              metadata,
              TransferDirection.androidToWindows,
              session,
            );
            return (202, created.toJson());
          }
          if (chunkStore == null) {
            throw const ProtocolError(400, 'invalid_request');
          }
          if (body.length != 6 ||
              body['manifestDigest'] is! String ||
              body['blockSize'] is! int ||
              body['blockCount'] is! int) {
            throw const ProtocolError(400, 'invalid_request');
          }
          if (size < 0 || size > maximumV2FileBytes) {
            throw const ProtocolError(413, 'too_large');
          }
          final blockSize = body['blockSize'] as int;
          final blockCount = body['blockCount'] as int;
          final manifestDigest = body['manifestDigest'] as String;
          if (!allowedV2BlockSizes.contains(blockSize) ||
              blockCount !=
                  TransferManifest.expectedBlockCount(size, blockSize) ||
              !RegExp(r'^[0-9a-f]{64}$').hasMatch(manifestDigest)) {
            throw const ProtocolError(400, 'invalid_request');
          }
          final metadata = TransferMetadata(
            name: body['name'] as String,
            size: size,
            sha256: body['sha256'] as String,
            maxBytes: maximumV2FileBytes,
          );
          TransferManifest? immediateManifest;
          if (blockCount == 0) {
            immediateManifest = TransferManifest(
              name: metadata.name,
              size: 0,
              blockSize: blockSize,
              sha256: metadata.sha256,
              hashes: const [],
            );
            if (immediateManifest.digest != manifestDigest) {
              throw const ProtocolError(422, 'integrity_mismatch');
            }
          }
          sessions.authorize(token, activity: true);
          final created = await _new(
            metadata,
            TransferDirection.androidToWindows,
            session,
            manifest: immediateManifest,
            manifestDigest: manifestDigest,
            blockSize: blockSize,
            blockCount: blockCount,
            manifestPending: blockCount > 0,
          );
          return (202, created.toJson());
        });
        await _reply(request, result);
        return;
      }
      final segments = path.split('/');
      if (segments.length < 3 || segments[1] != 'transfers') {
        throw const ProtocolError(404, 'not_found');
      }
      final opId = segments[2];
      if (!RegExp(r'^[0-9a-f]{32}$').hasMatch(opId)) {
        throw const ProtocolError(404, 'not_found');
      }
      if (segments.length == 4 &&
          segments[3] == 'resume' &&
          request.method == 'POST') {
        if (recovery == null || chunkStore == null) {
          throw const ProtocolError(404, 'not_found');
        }
        final body = await _body(request);
        final result = await _idempotent(request, session, body, () async {
          sessions.authorize(token, activity: true);
          return _handleResume(session, opId, body);
        });
        await _reply(request, result);
        return;
      }
      final op = operations[opId];
      if (op == null || op.sessionId != session.id) {
        throw const ProtocolError(404, 'not_found');
      }
      if (segments.length == 3 && request.method == 'GET') {
        final payload = op.toJson();
        if (op.state == TransferState.accepted &&
            op.direction == TransferDirection.androidToWindows &&
            op.pendingCredential != null) {
          payload['recoveryCredential'] = base64UrlEncode(
            op.pendingCredential!,
          );
          _clearCredential(op);
        }
        await _reply(request, (200, payload));
        return;
      }
      if (segments.length == 5 && segments[3] == 'chunks') {
        final index = int.tryParse(segments[4]);
        if (index == null || index < 0) {
          throw const ProtocolError(400, 'invalid_request');
        }
        if (request.method == 'PUT') {
          await _handleChunkUpload(request, op, token, index);
          return;
        }
        if (request.method == 'GET') {
          await _handleChunkDownload(request, op, token, index);
          return;
        }
        throw const ProtocolError(404, 'not_found');
      }
      if (segments.length != 4) throw const ProtocolError(404, 'not_found');
      final action = segments[3];
      if (action == 'content') {
        await _content(request, op, token);
        return;
      }
      if (action == 'manifest') {
        if (request.method == 'GET') {
          await _handleManifestGet(request, op);
          return;
        }
        if (request.method == 'PUT') {
          await _handleManifestPut(request, session, op, token);
          return;
        }
        throw const ProtocolError(404, 'not_found');
      }
      if (action == 'chunks' && request.method == 'GET') {
        await _handleChunksList(request, op);
        return;
      }
      if (request.method != 'POST') throw const ProtocolError(404, 'not_found');
      final body = await _body(request);
      final result = await _idempotent(request, session, body, () async {
        sessions.authorize(token, activity: true);
        String? emittedCredential;
        switch (action) {
          case 'decision':
            if (body.length != 1 ||
                body['accept'] is! bool ||
                op.direction != TransferDirection.windowsToAndroid) {
              throw const ProtocolError(400, 'invalid_request');
            }
            if (op.manifestPending) {
              throw const ProtocolError(409, 'invalid_state');
            }
            final target = body['accept'] == true
                ? TransferState.accepted
                : TransferState.rejected;
            if (op.state != target) {
              if (op.state != TransferState.pending) {
                throw const ProtocolError(409, 'invalid_state');
              }
              if (target == TransferState.accepted) {
                await _acceptOperation(op);
                if (op.pendingCredential != null) {
                  emittedCredential = base64UrlEncode(op.pendingCredential!);
                  _clearCredential(op);
                }
              } else {
                _clearCredential(op);
              }
              op.state = target;
              _changed(op, 'decision');
              if (target == TransferState.rejected) {
                await _syncOpState(op, 'rejected');
                await _record(op);
                await op.source?.dispose();
                op.source = null;
                op.chunkedSource = null;
                await chunkStore?.cleanupWork(op.id);
              }
            }
          case 'pause':
            if (body.isNotEmpty) {
              throw const ProtocolError(400, 'invalid_request');
            }
            await _handlePause(op);
          case 'finalize':
            if (body.length != 1 ||
                body['manifestDigest'] is! String ||
                !op.isChunked) {
              throw const ProtocolError(400, 'invalid_request');
            }
            if (body['manifestDigest'] != op.manifestDigest) {
              throw const ProtocolError(409, 'manifest_conflict');
            }
            return _handleFinalize(op);
          case 'cancel':
            if (body.isNotEmpty) {
              throw const ProtocolError(400, 'invalid_request');
            }
            await cancel(op);
          case 'receipt':
            if (body.length != 2 ||
                body['status'] != 'saved' ||
                body['sha256'] != op.metadata.sha256 ||
                op.direction != TransferDirection.windowsToAndroid) {
              throw const ProtocolError(422, 'integrity_mismatch');
            }
            if (op.state != TransferState.completed) {
              if (op.state != TransferState.verifying &&
                  op.state != TransferState.unconfirmed) {
                throw const ProtocolError(409, 'invalid_state');
              }
              await _complete(op, remote: true);
            }
          default:
            throw const ProtocolError(404, 'not_found');
        }
        final payload = op.toJson();
        if (emittedCredential != null) {
          payload['recoveryCredential'] = emittedCredential;
        }
        return (200, payload);
      });
      await _reply(request, result);
    } catch (error) {
      final failure = switch (error) {
        ProtocolError e => e,
        AppFailure f when f.code == 'insufficient_storage' =>
          const ProtocolError(507, 'insufficient_storage'),
        AppFailure f when f.code == 'storage_unavailable' =>
          const ProtocolError(503, 'unavailable'),
        FormatException() ||
        ArgumentError() => const ProtocolError(400, 'invalid_request'),
        _ => const ProtocolError(503, 'unavailable'),
      };
      try {
        await _reply(request, (
          failure.status,
          {
            'code': failure.code,
            'message': 'No se pudo completar la solicitud.',
          },
        ));
      } catch (_) {}
    }
  }

  Future<void> _handleManifestGet(HttpRequest request, V2Transfer op) async {
    final manifest = op.manifest;
    if (manifest == null) {
      throw const ProtocolError(409, 'invalid_state');
    }
    final offset = int.tryParse(request.uri.queryParameters['offset'] ?? '0');
    final limit = int.tryParse(
      request.uri.queryParameters['limit'] ?? '$manifestPageLimit',
    );
    if (offset == null ||
        limit == null ||
        offset < 0 ||
        limit < 1 ||
        limit > manifestPageLimit ||
        offset > manifest.hashes.length) {
      throw const ProtocolError(400, 'invalid_request');
    }
    final end = (offset + limit) > manifest.hashes.length
        ? manifest.hashes.length
        : (offset + limit);
    final page = manifest.hashes.sublist(offset, end);
    await _reply(request, (
      200,
      {
        'version': manifest.version,
        'name': manifest.name,
        'size': manifest.size,
        'blockSize': manifest.blockSize,
        'sha256': manifest.sha256,
        'manifestDigest': manifest.digest,
        'offset': offset,
        'hashes': page,
        'nextOffset': end < manifest.hashes.length ? end : null,
      },
    ));
  }

  Future<void> _handleManifestPut(
    HttpRequest request,
    Session session,
    V2Transfer op,
    String token,
  ) async {
    if (op.direction != TransferDirection.androidToWindows ||
        op.manifestDigest == null ||
        op.blockCount == null ||
        op.blockSize == null) {
      throw const ProtocolError(409, 'invalid_state');
    }
    final offset = int.tryParse(request.uri.queryParameters['offset'] ?? '0');
    if (offset == null || offset < 0 || offset > op.blockCount!) {
      throw const ProtocolError(400, 'invalid_request');
    }
    final body = await _body(request);
    final result = await _idempotent(request, session, body, () async {
      sessions.authorize(token, activity: true);
      if (body.length != 1 || body['hashes'] is! List) {
        throw const ProtocolError(400, 'invalid_request');
      }
      final raw = body['hashes'] as List;
      if (raw.length > manifestPageLimit ||
          offset + raw.length > op.blockCount!) {
        throw const ProtocolError(400, 'invalid_request');
      }
      final page = <String>[];
      for (final item in raw) {
        if (item is! String || !RegExp(r'^[0-9a-f]{64}$').hasMatch(item)) {
          throw const ProtocolError(400, 'invalid_request');
        }
        page.add(item);
      }
      if (op.manifest != null) {
        final existing = op.manifest!.hashes;
        for (var i = 0; i < page.length; i++) {
          if (existing[offset + i] != page[i]) {
            throw const ProtocolError(409, 'manifest_conflict');
          }
        }
        return (200, op.toJson());
      }
      for (var i = 0; i < page.length; i++) {
        final prev = op.pendingManifestHashes[offset + i];
        if (prev != null && prev != page[i]) {
          throw const ProtocolError(409, 'manifest_conflict');
        }
      }
      for (var i = 0; i < page.length; i++) {
        op.pendingManifestHashes[offset + i] = page[i];
      }
      if (!op.pendingManifestHashes.contains(null)) {
        final allHashes = op.pendingManifestHashes.cast<String>();
        final manifest = TransferManifest(
          name: op.metadata.name,
          size: op.metadata.size,
          blockSize: op.blockSize!,
          sha256: op.metadata.sha256,
          hashes: allHashes,
        );
        if (manifest.digest != op.manifestDigest) {
          op.pendingManifestHashes.fillRange(
            0,
            op.pendingManifestHashes.length,
            null,
          );
          throw const ProtocolError(422, 'integrity_mismatch');
        }
        op.manifest = manifest;
        op.manifestPending = false;
        await operationStore?.update(op.id, {
          'manifest': ChunkStore.manifestJson(manifest),
          'manifest_digest': manifest.digest,
          'updated_at': now().toUtc().millisecondsSinceEpoch,
        });
        _changed(op, 'state');
      }
      return (200, op.toJson());
    });
    await _reply(request, result);
  }

  Future<void> _handleChunksList(HttpRequest request, V2Transfer op) async {
    if (!op.isChunked || operationStore == null) {
      throw const ProtocolError(409, 'invalid_state');
    }
    final offset = int.tryParse(request.uri.queryParameters['offset'] ?? '0');
    final limit = int.tryParse(
      request.uri.queryParameters['limit'] ?? '$manifestPageLimit',
    );
    if (offset == null ||
        limit == null ||
        offset < 0 ||
        limit < 1 ||
        limit > manifestPageLimit) {
      throw const ProtocolError(400, 'invalid_request');
    }
    final all = await operationStore!.confirmedChunkIndices(op.id);
    if (offset > all.length) {
      throw const ProtocolError(400, 'invalid_request');
    }
    final end = (offset + limit) > all.length ? all.length : (offset + limit);
    await _reply(request, (
      200,
      {
        'confirmed': all.sublist(offset, end),
        'nextOffset': end < all.length ? end : null,
      },
    ));
  }

  Future<void> _handleChunkUpload(
    HttpRequest request,
    V2Transfer op,
    String token,
    int index,
  ) async {
    final manifest = op.manifest;
    if (chunkStore == null ||
        manifest == null ||
        op.direction != TransferDirection.androidToWindows ||
        (op.state != TransferState.accepted &&
            op.state != TransferState.transferring)) {
      throw const ProtocolError(409, 'invalid_state');
    }
    if (index < 0 || index >= manifest.blockCount) {
      throw const ProtocolError(400, 'invalid_request');
    }
    final expectedLen = manifest.expectedBlockLength(index);
    if (request.contentLength != expectedLen) {
      throw const ProtocolError(422, 'integrity_mismatch');
    }
    final headerHash = request.headers.value('X-Chunk-SHA256');
    if (headerHash != null && headerHash != manifest.hashes[index]) {
      throw const ProtocolError(422, 'integrity_mismatch');
    }
    sessions.authorize(token, activity: true);
    _clearCredential(op);
    if (op.state == TransferState.accepted) {
      op.state = TransferState.transferring;
      op.started ??= now().toUtc();
      _changed(op, 'state');
      await _syncOpState(op, 'transferring');
    }
    await chunkStore!.writeChunk(
      operationId: op.id,
      manifest: manifest,
      index: index,
      declaredLength: request.contentLength,
      expectedSha256: headerHash,
      body: request.timeout(const Duration(seconds: 30)).map((slice) {
        sessions.authorize(token, activity: true);
        if (op.state != TransferState.transferring) {
          throw const ProtocolError(409, 'invalid_state');
        }
        op.changed = now().toUtc();
        return slice;
      }),
    );
    op.bytes = await operationStore!.confirmedChunkBytes(op.id);
    op.revision++;
    op.changed = now().toUtc();
    events.publish('progress', transferId: op.id, revision: op.revision);
    onChange();
    request.response.statusCode = HttpStatus.noContent;
    request.response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
    await request.response.close();
  }

  Future<void> _handleChunkDownload(
    HttpRequest request,
    V2Transfer op,
    String token,
    int index,
  ) async {
    final manifest = op.manifest;
    final source = op.chunkedSource;
    if (manifest == null ||
        source == null ||
        op.direction != TransferDirection.windowsToAndroid ||
        (op.state != TransferState.accepted &&
            op.state != TransferState.transferring)) {
      throw const ProtocolError(409, 'invalid_state');
    }
    if (index < 0 || index >= manifest.blockCount) {
      throw const ProtocolError(400, 'invalid_request');
    }
    sessions.authorize(token, activity: true);
    _clearCredential(op);
    if (op.state == TransferState.accepted) {
      op.state = TransferState.transferring;
      op.started ??= now().toUtc();
      _changed(op, 'state');
      await _syncOpState(op, 'transferring');
    }
    final expectedLen = manifest.expectedBlockLength(index);
    request.response.headers.contentType = ContentType.binary;
    request.response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
    request.response.headers.set('X-Chunk-SHA256', manifest.hashes[index]);
    request.response.contentLength = expectedLen;
    request.response.headers.set(HttpHeaders.connectionHeader, 'close');
    final socket = await request.response.detachSocket();
    var lastWrite = now();
    final watchdog = Timer.periodic(const Duration(seconds: 1), (_) {
      if (now().difference(lastWrite) >= const Duration(seconds: 30) ||
          sessions.current == null ||
          op.state == TransferState.cancelled ||
          op.state == TransferState.paused ||
          op.state == TransferState.interrupted) {
        socket.destroy();
      }
    });
    try {
      await socket.addStream(
        source.readChunk(index).map((slice) {
          sessions.authorize(token, activity: true);
          if (op.state != TransferState.transferring) {
            throw const ProtocolError(409, 'invalid_state');
          }
          lastWrite = now();
          op.changed = now().toUtc();
          op.bytes += slice.length;
          op.revision++;
          events.publish('progress', transferId: op.id, revision: op.revision);
          onChange();
          return slice;
        }),
      );
      await socket.flush();
      await socket.close();
    } finally {
      watchdog.cancel();
      socket.destroy();
    }
  }

  Future<void> _handlePause(V2Transfer op) async {
    _clearCredential(op);
    if (op.state == TransferState.paused) {
      return;
    }
    if (op.state != TransferState.accepted &&
        op.state != TransferState.transferring) {
      throw const ProtocolError(409, 'invalid_state');
    }
    op.state = TransferState.paused;
    _changed(op, 'state');
    await _syncOpState(op, 'paused');
  }

  Future<JsonResponse> _handleResume(
    Session session,
    String opId,
    Map<String, dynamic> body,
  ) async {
    if (body.length != 3 ||
        body['credential'] is! String ||
        body['manifestDigest'] is! String ||
        body['confirm'] is! bool) {
      throw const ProtocolError(400, 'invalid_request');
    }
    final rawCred = body['credential'] as String;
    final Uint8List credBytes;
    try {
      if (RegExp(r'^[0-9a-f]{64}$').hasMatch(rawCred)) {
        credBytes = Uint8List.fromList([
          for (var i = 0; i < 64; i += 2)
            int.parse(rawCred.substring(i, i + 2), radix: 16),
        ]);
      } else {
        credBytes = Uint8List.fromList(base64Url.decode(rawCred));
      }
    } catch (_) {
      throw const ProtocolError(401, 'unauthorized');
    }
    if (credBytes.length != 32) {
      credBytes.fillRange(0, credBytes.length, 0);
      throw const ProtocolError(401, 'unauthorized');
    }
    try {
      final res = await recovery!.authorizeHostResume(
        operationId: opId,
        credential: credBytes,
        manifestDigest: body['manifestDigest'] as String,
        confirm: body['confirm'] as bool,
        now: now().toUtc(),
        expectedPeerFingerprint: hostFingerprint,
      );
      final existing = operations[opId];
      if (existing != null && existing != current && busy) {
        throw const ProtocolError(409, 'busy');
      }
      if (existing == null && busy) {
        throw const ProtocolError(409, 'busy');
      }
      final direction = TransferDirection.values.byName(
        res.operation.direction,
      );
      PreparedChunkedSource? source;
      if (direction == TransferDirection.windowsToAndroid) {
        final sourcePath = await chunkStore!.storage.resolve(
          res.operation.sourceRel!,
        );
        source = PreparedChunkedSource(
          operationId: opId,
          snapshotFile: File(sourcePath),
          manifest: res.manifest,
          storage: chunkStore!.storage,
        );
      }
      final resumed = V2Transfer(
        id: opId,
        sessionId: session.id,
        direction: direction,
        metadata: TransferMetadata(
          name: res.manifest.name,
          size: res.manifest.size,
          sha256: res.manifest.sha256,
          maxBytes: maximumV2FileBytes,
        ),
        created: DateTime.fromMillisecondsSinceEpoch(
          res.operation.values['created_at'] as int,
          isUtc: true,
        ),
        chunkedSource: source,
        manifest: res.manifest,
        manifestDigest: res.manifest.digest,
        blockSize: res.manifest.blockSize,
        blockCount: res.manifest.blockCount,
        manifestPending: false,
      );
      resumed.state = TransferState.transferring;
      resumed.bytes = direction == TransferDirection.androidToWindows
          ? await operationStore!.confirmedChunkBytes(opId)
          : 0;
      resumed.started = now().toUtc();
      operations[opId] = resumed;
      current = resumed;
      _changed(resumed, 'state');
      return (200, resumed.toJson());
    } finally {
      credBytes.fillRange(0, credBytes.length, 0);
    }
  }

  Future<JsonResponse> _handleFinalize(V2Transfer op) async {
    final manifest = op.manifest;
    if (manifest == null || chunkStore == null) {
      throw const ProtocolError(409, 'invalid_state');
    }
    if (op.state == TransferState.completed) {
      return (200, op.toJson());
    }
    if (op.direction == TransferDirection.androidToWindows) {
      if (op.state != TransferState.accepted &&
          op.state != TransferState.transferring &&
          op.state != TransferState.verifying) {
        throw const ProtocolError(409, 'invalid_state');
      }
      op.state = TransferState.verifying;
      _changed(op, 'state');
      final saved = await chunkStore!.finalizeAndPublish(
        operationId: op.id,
        manifest: manifest,
        now: now().toUtc(),
        canPublish: () =>
            sessions.current?.id == op.sessionId &&
            op.state == TransferState.verifying,
      );
      op.localPath = saved.path;
      op.localSaved = true;
      op.bytes = manifest.size;
      await _complete(op, remote: false);
      return (200, op.toJson());
    }
    if (op.state != TransferState.accepted &&
        op.state != TransferState.transferring &&
        op.state != TransferState.verifying) {
      throw const ProtocolError(409, 'invalid_state');
    }
    if (op.state != TransferState.verifying) {
      op.state = TransferState.verifying;
      _changed(op, 'state');
      await _syncOpState(op, 'verifying');
    }
    return (202, op.toJson());
  }

  Future<void> _content(
    HttpRequest request,
    V2Transfer op,
    String token,
  ) async {
    if (op.isChunked || op.state != TransferState.accepted) {
      throw const ProtocolError(409, 'invalid_state');
    }
    final upload = op.direction == TransferDirection.androidToWindows;
    if (request.method != (upload ? 'PUT' : 'GET')) {
      throw const ProtocolError(409, 'invalid_state');
    }
    if (upload && request.contentLength != op.metadata.size) {
      throw const ProtocolError(400, 'invalid_request');
    }
    if (!upload && op.source == null) {
      throw const ProtocolError(409, 'invalid_state');
    }
    sessions.authorize(token, activity: true);
    _clearCredential(op);
    op.state = TransferState.transferring;
    op.started = now().toUtc();
    _changed(op, 'state');
    await _syncOpState(op, 'transferring');
    try {
      if (upload) {
        final saved = await files.receive(
          request.timeout(const Duration(seconds: 30)).map((chunk) {
            sessions.authorize(token, activity: true);
            if (op.state != TransferState.transferring) {
              throw const ProtocolError(409, 'invalid_state');
            }
            op.bytes += chunk.length;
            op.revision++;
            events.publish(
              'progress',
              transferId: op.id,
              revision: op.revision,
            );
            onChange();
            return chunk;
          }),
          op.metadata,
          canPublish: () =>
              sessions.current?.id == op.sessionId &&
              op.state == TransferState.transferring,
        );
        op.localPath = saved.path;
        op.localSaved = true;
        op.state = TransferState.verifying;
        _changed(op, 'state');
        await _complete(op, remote: false);
        await _reply(request, (200, op.toJson()));
      } else {
        request.response.headers.contentType = ContentType.binary;
        request.response.headers.set(
          HttpHeaders.cacheControlHeader,
          'no-store',
        );
        request.response.contentLength = op.metadata.size;
        request.response.headers.set(HttpHeaders.connectionHeader, 'close');
        final socket = await request.response.detachSocket();
        var lastWrite = now();
        final watchdog = Timer.periodic(const Duration(seconds: 1), (_) {
          if (now().difference(lastWrite) >= const Duration(seconds: 30) ||
              sessions.current == null ||
              op.state == TransferState.cancelled ||
              op.state == TransferState.interrupted) {
            socket.destroy();
          }
        });
        try {
          await socket.addStream(
            op.source!.file.openRead().map((chunk) {
              sessions.authorize(token, activity: true);
              if (op.state != TransferState.transferring) {
                throw const ProtocolError(409, 'invalid_state');
              }
              lastWrite = now();
              op.bytes += chunk.length;
              op.revision++;
              events.publish(
                'progress',
                transferId: op.id,
                revision: op.revision,
              );
              onChange();
              return chunk;
            }),
          );
          if (op.state == TransferState.transferring) {
            op.state = TransferState.verifying;
            _changed(op, 'state');
          }
          await socket.flush();
          await socket.close();
        } finally {
          watchdog.cancel();
          socket.destroy();
        }
      }
    } catch (error) {
      if (op.busy) {
        _clearCredential(op);
        op.state = op.localSaved
            ? TransferState.unconfirmed
            : TransferState.failed;
        _changed(op, 'state');
        await _syncOpState(
          op,
          op.localSaved ? 'confirmationPending' : 'failed',
        );
        await _record(op);
      }
      rethrow;
    }
  }
}
