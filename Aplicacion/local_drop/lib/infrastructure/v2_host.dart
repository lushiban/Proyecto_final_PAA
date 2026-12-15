import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../domain/app_failure.dart';
import '../domain/transfer.dart';
import '../protocol/v2/protocol_error.dart';
import '../protocol/v2/v2_transfer.dart';
import 'event_hub.dart';
import 'file_store.dart';
import 'history_store.dart';
import 'operation_store.dart';
import 'secure_recovery_store.dart';
import 'session_service.dart';
import 'storage_budget.dart';

typedef JsonResponse = (int, Map<String, Object?>);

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
  }) {
    events = EventHub(now, () => sessions.current != null);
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
  final String? hostFingerprint;
  late final EventHub events;
  Timer? _timer;
  Future<void>? _sweeping;
  bool persistenceFailed = false;
  final Map<String, V2Transfer> operations = {};
  final Map<String, (String, Future<JsonResponse>)> _keys = {};
  V2Transfer? current;
  bool get busy => operations.values.any((op) => op.busy);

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
  }

  Future<void> sweep() =>
      _sweeping ??= _sweep().whenComplete(() => _sweeping = null);
  Future<void> _sweep() async {
    for (final op in operations.values.toList()) {
      if (op.finalizing != null) continue;
      final elapsed = now().difference(op.changed ?? op.created);
      if (op.busy && sessions.current == null) {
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
      }
    }
    if (sessions.current == null) await events.disconnect();
  }

  Future<void> stop() async {
    _timer?.cancel();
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
      }
    }
  }

  Future<V2Transfer> _new(
    TransferMetadata metadata,
    TransferDirection direction,
    Session session, {
    PreparedFile? source,
  }) async {
    if (busy || !canAdmit()) throw const ProtocolError(409, 'busy');
    if (operations.length >= 100) throw const ProtocolError(429, 'capacity');
    final op = V2Transfer(
      id: randomHex(16),
      sessionId: session.id,
      direction: direction,
      metadata: metadata,
      created: now().toUtc(),
      source: source,
    );
    if (operationStore != null) {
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
      if (hostFingerprint != null) {
        await operationStore!.update(op.id, {
          'peer_fingerprint': hostFingerprint,
        });
      }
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

  Future<void> decideUpload(bool accept) async {
    final op = current;
    if (op == null ||
        op.direction != TransferDirection.androidToWindows ||
        op.state != TransferState.pending) {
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
      return;
    }
    if (!op.busy) throw const ProtocolError(409, 'invalid_state');
    op.state = TransferState.cancelled;
    _changed(op, 'state');
    await _syncOpState(op, 'cancelled');
    await _record(op);
    await op.source?.dispose();
    op.source = null;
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
      if (request.method == 'POST' && path == '/sessions') {
        final body = await _body(request);
        if (body['version'] != 2) {
          throw const ProtocolError(426, 'version_unsupported');
        }
        if (body.length != 2 || body['deviceName'] is! String) {
          throw const ProtocolError(400, 'invalid_request');
        }
        if (sessions.consumed) throw const ProtocolError(401, 'unauthorized');
        if (!canPair()) throw const ProtocolError(503, 'network_changed');
        if (busy || !canAdmit()) throw const ProtocolError(409, 'busy');
        final session = sessions.exchange(
          _token(request),
          body['deviceName'] as String,
        );
        onPair();
        await _reply(request, (
          201,
          {
            'version': 2,
            'sessionId': session.id,
            'token': session.token,
            'capabilities': ['content50', 'events', 'receipts'],
            'idleSeconds': 1800,
            'absoluteSeconds': 28800,
          },
        ));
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
          if (body.length != 3 ||
              body['name'] is! String ||
              body['size'] is! int ||
              body['sha256'] is! String) {
            throw const ProtocolError(400, 'invalid_request');
          }
          if ((body['size'] as int) > maximumFileBytes) {
            throw const ProtocolError(413, 'too_large');
          }
          final metadata = TransferMetadata(
            name: body['name'] as String,
            size: body['size'] as int,
            sha256: body['sha256'] as String,
          );
          sessions.authorize(token, activity: true);
          final created = await _new(
            metadata,
            TransferDirection.androidToWindows,
            session,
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
      final op = operations[segments[2]];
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
      if (segments.length != 4) throw const ProtocolError(404, 'not_found');
      final action = segments[3];
      if (action == 'content') {
        await _content(request, op, token);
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
              }
            }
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

  Future<void> _content(
    HttpRequest request,
    V2Transfer op,
    String token,
  ) async {
    if (op.state != TransferState.accepted) {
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
