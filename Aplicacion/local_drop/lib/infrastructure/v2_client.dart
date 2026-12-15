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
import 'event_client.dart';
import 'file_store.dart';
import 'history_store.dart';
import 'lite_client.dart';
import 'operation_store.dart';
import 'secure_recovery_store.dart';
import 'session_service.dart';
import 'storage_budget.dart';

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
  final String peerFingerprint;
  String? _sessionToken;
  String? sessionId;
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
  Future<void> checkSession() async {
    final result = await _json('POST', '/sessions', {
      'deviceName': deviceName,
      'version': 2,
    });
    if (result['version'] != 2 ||
        result['token'] is! String ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(result['token'] as String) ||
        result['sessionId'] is! String ||
        result['capabilities'] is! List ||
        !(result['capabilities'] as List).contains('content50')) {
      throw const FormatException('Invalid v2 session');
    }
    _sessionToken = result['token'] as String;
    sessionId = result['sessionId'] as String;
    events = EventClient(
      now: now,
      refresh: refreshState,
      onConnectionChanged: _notify,
      connect: _connectEvents,
    );
    await events!.start();
  }

  /// Use the pinned HTTP transport and explicitly disable redirects during the
  /// upgrade. SDK WebSocket.connect uses the default request redirect policy.
  Future<WebSocket> _connectEvents() async {
    final req = await openRequest('GET', '/localdrop/v2/events');
    final random = Random.secure();
    final key = base64.encode(List.generate(16, (_) => random.nextInt(256)));
    req.headers.set(HttpHeaders.connectionHeader, 'Upgrade');
    req.headers.set(HttpHeaders.upgradeHeader, 'websocket');
    req.headers.set('Sec-WebSocket-Version', '13');
    req.headers.set('Sec-WebSocket-Key', key);
    final response = await req.close().timeout(const Duration(seconds: 10));
    if (response.statusCode != 101) {
      await response.drain<void>().timeout(const Duration(seconds: 10));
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

  RemoteOffer _offer(Map<String, dynamic> json) => RemoteOffer(
    json['id'] as String,
    TransferDirection.values.byName(json['direction'] as String),
    TransferMetadata(
      name: json['name'] as String,
      size: json['size'] as int,
      sha256: json['sha256'] as String,
    ),
    json['state'] == 'confirmationPending'
        ? TransferState.unconfirmed
        : TransferState.values.byName(json['state'] as String),
  );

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
    activeId = offer.id;
    final started = now().toUtc();
    var received = 0;
    File? saved;
    try {
      await _ensureOperation(offer, 'receiver', started);
      await budget?.reserve(offer.id, offer.metadata.size, receiver: true);
      final decisionJson = await _sendDecision(offer.id, true);
      await _saveCredentialIfPresent(offer.id, decisionJson);
      await operations?.update(offer.id, {
        'state': 'transferring',
        'consent': 1,
        'updated_at': now().toUtc().millisecondsSinceEpoch,
      });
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
      } else if (error is AppFailure && error.code == 'insufficient_storage') {
        await secrets?.delete(offer.id);
        await operations?.setState(offer.id, 'failed', now: now().toUtc());
      } else if (saved == null) {
        await operations?.setState(offer.id, 'interrupted', now: now().toUtc());
      }
      await _record(
        offer,
        started,
        _cancelled ? 'cancelled' : 'unconfirmed',
        received,
        path: saved?.path,
      );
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
    events?.close();
    _sessionToken = null;
    super.close();
    unawaited(_changes.close());
  }
}
