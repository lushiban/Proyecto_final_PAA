import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import '../domain/app_failure.dart';
import '../domain/transfer.dart';
import 'chunk_store.dart';
import 'connection_diagnostics.dart';
import 'file_store.dart';
import 'history_store.dart';
import 'operation_store.dart';
import 'recovery_service.dart';
import 'session_service.dart';
import 'storage_budget.dart';
import 'trusted_device_store.dart';
import 'v2_host.dart';

class LiteHost {
  LiteHost(
    this.files,
    this.history, {
    DateTime Function()? now,
    this.operationStore,
    this.budget,
    this.hostFingerprint,
    this.trustedDevices,
    this.hostDisplayName,
    this.chunkStore,
    this.recovery,
  }) : _now = now ?? DateTime.now;

  final LocalFileStore files;
  final HistoryStore history;
  final DateTime Function() _now;
  final OperationStore? operationStore;
  final StorageBudget? budget;
  final String? hostFingerprint;
  final TrustedDeviceStore? trustedDevices;
  final String Function()? hostDisplayName;
  final ChunkStore? chunkStore;
  final RecoveryService? recovery;
  final coordinator = SingleTransferCoordinator();
  V2Host? v2;
  bool _v2Paired = false;
  bool get busy => coordinator.busy || v2?.busy == true;
  final _changes = StreamController<void>.broadcast();
  HttpServer? _server;
  PreparedFile? _offeredSource;
  String? _token;
  DateTime? _expires;
  DateTime? _offeredAt;
  DateTime? _acceptedAt;
  DateTime? _startedAt;
  DateTime? _awaitingReceiptAt;
  Timer? _deadlineTimer;
  Future<void>? _maintenance;
  bool historyWriteFailed = false;
  int _failedAuth = 0;
  int _receivedBytes = 0;
  bool _pairingSuspended = false;

  Stream<void> get changes => _changes.stream;
  String? get token => _token;
  int? get port => _server?.port;
  InternetAddress? get address => _server?.address;
  bool get running => _server != null;
  DateTime? get expires => _expires;
  int get receivedBytes => _receivedBytes;
  bool get canPair =>
      running && !_pairingSuspended && !_v2Paired && _tokenIsValid;

  bool get _tokenIsValid {
    final expiry = _expires;
    return _token != null &&
        expiry != null &&
        _now().toUtc().isBefore(expiry) &&
        _failedAuth < 20;
  }

  void suspendPairing() {
    if (_pairingSuspended) return;
    _pairingSuspended = true;
    _changes.add(null);
  }

  static String _randomHex(int count) {
    final rng = Random.secure();
    return List<int>.generate(
      count,
      (_) => rng.nextInt(256),
    ).map((value) => value.toRadixString(16).padLeft(2, '0')).join();
  }

  Future<void> start({
    required InternetAddress address,
    required int port,
    required String certificatePath,
    required String keyPath,
  }) {
    final context = SecurityContext()
      ..useCertificateChain(certificatePath)
      ..usePrivateKey(keyPath);
    return startWithContext(address: address, port: port, context: context);
  }

  Future<void> startWithContext({
    required InternetAddress address,
    required int port,
    required SecurityContext context,
    String? hostFingerprint,
    Uint8List? hostCertificateDer,
    String Function()? hostDisplayName,
  }) async {
    if (_server != null) throw StateError('Host already running');
    final server = await HttpServer.bindSecure(address, port, context);
    server.autoCompress = false;
    _token = _randomHex(32);
    _expires = _now().toUtc().add(const Duration(minutes: 10));
    _failedAuth = 0;
    _pairingSuspended = false;
    _v2Paired = false;
    _server = server;
    v2 = V2Host(
      files: files,
      history: history,
      now: _now,
      sessions: SessionService(
        pairToken: _token!,
        pairExpires: _expires!,
        now: _now,
      ),
      canAdmit: () => !coordinator.busy,
      canPair: () => canPair,
      isNetworkValid: () => running && !_pairingSuspended,
      onPair: () {
        _v2Paired = true;
        _changes.add(null);
      },
      onChange: () => _changes.add(null),
      operationStore: operationStore,
      budget: budget,
      hostFingerprint: hostFingerprint ?? this.hostFingerprint,
      hostCertificateDer: hostCertificateDer,
      hostDisplayName: hostDisplayName ?? this.hostDisplayName,
      trustedDevices: trustedDevices,
      chunkStore: chunkStore,
      recovery: recovery,
    );
    server.listen(_handle);
    _deadlineTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      unawaited(
        _expireOffer().catchError((Object _) {
          historyWriteFailed = true;
          _changes.add(null);
        }),
      );
    });
    _changes.add(null);
  }

  /// Safely revokes the active session/client and rotates a fresh single-use
  /// pairing token without stopping the HTTPS listener or losing persisted data.
  Future<void> resetPairing({bool interrupt = false}) async {
    if (!running) {
      throw const AppFailure(
        'host_stopped',
        'Inicia el anfitrión antes de generar un nuevo emparejamiento.',
      );
    }
    if (busy && !interrupt) {
      throw const AppFailure(
        'host_busy',
        'Hay una transferencia en curso. Confirma si deseas interrumpirla antes de desvincular.',
      );
    }
    final nextToken = _randomHex(32);
    final nextExpires = _now().toUtc().add(const Duration(minutes: 10));
    await v2?.resetForNewPairing(
      pairToken: nextToken,
      pairExpires: nextExpires,
    );
    if (coordinator.busy) coordinator.interrupt(coordinator.id!);
    await _offeredSource?.dispose();
    _offeredSource = null;
    _token = nextToken;
    _expires = nextExpires;
    _failedAuth = 0;
    _pairingSuspended = false;
    _v2Paired = false;
    ConnectionDiagnostics.shared.record(
      component: 'LiteHost',
      operation: 'reset_pairing',
      code: 'ok',
      fromState: 'paired',
      toState: 'awaiting_pair',
    );
    _changes.add(null);
  }

  Future<void> stop() async {
    _deadlineTimer?.cancel();
    try {
      await _maintenance;
    } catch (_) {
      historyWriteFailed = true;
    }
    _token = null;
    _expires = null;
    final server = _server;
    _server = null;
    await server?.close(force: true);
    try {
      await v2?.stop();
    } catch (_) {
      historyWriteFailed = true;
    } finally {
      v2 = null;
    }
    await _offeredSource?.dispose();
    _offeredSource = null;
    if (coordinator.busy) coordinator.interrupt(coordinator.id!);
    _changes.add(null);
  }

  void acceptCurrent() {
    final id = coordinator.id;
    if (id == null ||
        coordinator.direction != TransferDirection.androidToWindows) {
      throw StateError('No upload awaiting decision');
    }
    coordinator.accept(id);
    _acceptedAt = _now().toUtc();
    _changes.add(null);
  }

  void rejectCurrent() {
    final id = coordinator.id;
    if (id == null ||
        coordinator.direction != TransferDirection.androidToWindows) {
      throw StateError('No upload awaiting decision');
    }
    coordinator.reject(id);
    _changes.add(null);
  }

  Future<void> offerDownload(PreparedFile file) async {
    if (!canPair || v2?.busy == true) {
      throw StateError('Reinicia el anfitrión para iniciar otra transferencia');
    }
    final id = _randomHex(16);
    if (!coordinator.offer(
      id,
      TransferDirection.windowsToAndroid,
      file.metadata,
    )) {
      throw StateError('Host occupied');
    }
    _offeredSource = file;
    _offeredAt = _now().toUtc();
    _changes.add(null);
  }

  bool _authorized(HttpRequest request) {
    if (_v2Paired) return false;
    final token = _token;
    if (token == null || !_tokenIsValid) {
      return false;
    }
    final header = request.headers.value(HttpHeaders.authorizationHeader);
    if (header == null || !header.startsWith('Bearer ')) {
      _failedAuth++;
      return false;
    }
    final supplied = header.substring(7);
    var difference = supplied.length ^ token.length;
    for (var i = 0; i < token.length; i++) {
      difference |=
          token.codeUnitAt(i) ^
          (i < supplied.length ? supplied.codeUnitAt(i) : 0);
    }
    if (difference != 0) _failedAuth++;
    return difference == 0;
  }

  Future<Map<String, dynamic>> _body(HttpRequest request) async {
    final contentLength = request.contentLength;
    if (contentLength < 0 || contentLength > 8192) {
      throw const FormatException('JSON size');
    }
    var length = 0;
    final bytes = <int>[];
    await for (final chunk in request) {
      length += chunk.length;
      if (length > 8192) throw const FormatException('JSON size');
      bytes.addAll(chunk);
    }
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('JSON object');
    }
    return decoded;
  }

  Future<void> _reply(
    HttpRequest request,
    int status, [
    Map<String, Object?>? body,
  ]) async {
    request.response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
    request.response.statusCode = status;
    if (body != null) {
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode(body));
    }
    await request.response.close();
  }

  Map<String, Object?> _current() => {
    'id': coordinator.id,
    'direction': coordinator.direction!.name,
    'name': coordinator.metadata!.name,
    'size': coordinator.metadata!.size,
    'sha256': coordinator.metadata!.sha256,
    'state': coordinator.state!.name,
  };

  Future<void> _expireOffer() =>
      _maintenance ??= _checkDeadlines().whenComplete(() {
        _maintenance = null;
      });

  Future<void> _checkDeadlines() async {
    final state = coordinator.state;
    final now = _now().toUtc();
    if ((state == TransferState.pending &&
            _offeredAt != null &&
            now.difference(_offeredAt!) > const Duration(seconds: 60)) ||
        (state == TransferState.accepted &&
            _acceptedAt != null &&
            now.difference(_acceptedAt!) > const Duration(seconds: 30))) {
      coordinator.expire(coordinator.id!);
      final source = _offeredSource;
      _offeredSource = null;
      _changes.add(null);
      await source?.dispose();
    } else if (state == TransferState.verifying &&
        coordinator.direction == TransferDirection.windowsToAndroid &&
        _awaitingReceiptAt != null &&
        now.difference(_awaitingReceiptAt!) >= const Duration(seconds: 60)) {
      final id = coordinator.id!;
      final metadata = coordinator.metadata!;
      final started = _startedAt!;
      final source = _offeredSource;
      _offeredSource = null;
      coordinator.unconfirmed(id);
      _changes.add(null);
      try {
        await history.add(
          TransferRecord(
            operationId: id,
            direction: TransferDirection.windowsToAndroid.name,
            name: metadata.name,
            size: metadata.size,
            sha256: metadata.sha256,
            status: 'unconfirmed',
            bytes: metadata.size,
            startedAt: started,
            finishedAt: now,
            localPath: null,
            error: 'receipt_timeout',
          ),
        );
      } finally {
        await source?.dispose();
      }
    }
  }

  Future<void> _handle(HttpRequest request) async {
    try {
      if (request.uri.path.startsWith('/localdrop/v2/')) {
        await v2!.handle(request);
        return;
      }
      if (!_authorized(request)) {
        await _reply(request, HttpStatus.unauthorized);
        return;
      }
      await _expireOffer();
      final path = request.uri.path;
      final method = request.method;
      if (method == 'GET' && path == '/lite/v1/session') {
        if (_pairingSuspended) {
          await _reply(request, HttpStatus.serviceUnavailable);
        } else {
          await _reply(request, HttpStatus.ok, {'version': 1});
        }
      } else if (method == 'POST' && path == '/lite/v1/transfers') {
        if (v2?.busy == true) {
          await _reply(request, HttpStatus.conflict);
          return;
        }
        if (_pairingSuspended) {
          await _reply(request, HttpStatus.serviceUnavailable);
          return;
        }
        final json = await _body(request);
        if (_pairingSuspended) {
          await _reply(request, HttpStatus.serviceUnavailable);
          return;
        }
        if (json.length != 3 ||
            json['name'] is! String ||
            json['size'] is! int ||
            json['sha256'] is! String) {
          throw const FormatException('Invalid metadata');
        }
        final metadata = TransferMetadata(
          name: json['name'] as String,
          size: json['size'] as int,
          sha256: json['sha256'] as String,
        );
        final id = _randomHex(16);
        if (!coordinator.offer(
          id,
          TransferDirection.androidToWindows,
          metadata,
        )) {
          await _reply(request, HttpStatus.conflict);
          return;
        }
        _offeredAt = _now().toUtc();
        _changes.add(null);
        await _reply(request, HttpStatus.accepted, {
          'id': id,
          'state': 'pending',
        });
      } else if (method == 'GET' && path == '/lite/v1/transfers/current') {
        if (coordinator.id == null || !coordinator.busy) {
          await _reply(request, HttpStatus.noContent);
        } else {
          await _reply(request, HttpStatus.ok, _current());
        }
      } else if (path.startsWith('/lite/v1/transfers/')) {
        await _transferRequest(request);
      } else {
        await _reply(request, HttpStatus.notFound);
      }
    } on FormatException {
      await _reply(request, HttpStatus.badRequest);
    } on ArgumentError {
      await _reply(request, HttpStatus.badRequest);
    } on StateError {
      try {
        await _reply(request, HttpStatus.conflict);
      } catch (_) {}
    } catch (_) {
      try {
        await _reply(request, HttpStatus.internalServerError);
      } catch (_) {}
    }
  }

  Future<void> _transferRequest(HttpRequest request) async {
    final segments = request.uri.pathSegments;
    if (segments.length != 5 ||
        segments[0] != 'lite' ||
        segments[1] != 'v1' ||
        segments[2] != 'transfers' ||
        segments[3] != coordinator.id) {
      await _reply(request, HttpStatus.notFound);
      return;
    }
    final id = segments[3];
    final action = segments[4];
    if (request.method == 'POST' && action == 'decision') {
      if (coordinator.direction != TransferDirection.windowsToAndroid ||
          coordinator.state != TransferState.pending) {
        await _reply(request, HttpStatus.conflict);
        return;
      }
      final json = await _body(request);
      if (json.length != 1 || json['accept'] is! bool) {
        throw const FormatException('Decision');
      }
      if (json['accept'] == true) {
        coordinator.accept(id);
        _acceptedAt = _now().toUtc();
      } else {
        coordinator.reject(id);
        await _offeredSource?.dispose();
        _offeredSource = null;
      }
      _changes.add(null);
      await _reply(request, HttpStatus.noContent);
    } else if (request.method == 'PUT' && action == 'content') {
      if (coordinator.direction != TransferDirection.androidToWindows ||
          coordinator.state != TransferState.accepted) {
        await _reply(request, HttpStatus.conflict);
        return;
      }
      final metadata = coordinator.metadata!;
      if (request.contentLength != metadata.size) {
        await _reply(request, HttpStatus.badRequest);
        return;
      }
      coordinator.begin(id);
      _startedAt = _now().toUtc();
      _receivedBytes = 0;
      _changes.add(null);
      try {
        final received = await files.receive(
          request
              .map((chunk) {
                _receivedBytes += chunk.length;
                _changes.add(null);
                return chunk;
              })
              .timeout(const Duration(seconds: 30)),
          metadata,
          canPublish: () =>
              coordinator.state == TransferState.transferring &&
              _token != null &&
              _expires != null &&
              _now().toUtc().isBefore(_expires!),
        );
        if (coordinator.state != TransferState.transferring) {
          throw StateError('Transfer cancelled before confirmation');
        }
        coordinator.verifying(id);
        await history.add(
          TransferRecord(
            operationId: id,
            direction: TransferDirection.androidToWindows.name,
            name: metadata.name,
            size: metadata.size,
            sha256: metadata.sha256,
            status: 'completed',
            bytes: metadata.size,
            startedAt: _startedAt!,
            finishedAt: _now().toUtc(),
            localPath: received.path,
            error: null,
          ),
        );
        coordinator.complete(id);
        _changes.add(null);
        await _reply(request, HttpStatus.ok, {
          'id': id,
          'sha256': metadata.sha256,
        });
      } catch (_) {
        if (coordinator.busy) coordinator.fail(id);
        _changes.add(null);
        try {
          await _reply(request, HttpStatus.unprocessableEntity);
        } catch (_) {}
      }
    } else if (request.method == 'GET' && action == 'content') {
      if (coordinator.direction != TransferDirection.windowsToAndroid ||
          coordinator.state != TransferState.accepted ||
          _offeredSource == null) {
        await _reply(request, HttpStatus.conflict);
        return;
      }
      final source = _offeredSource!;
      coordinator.begin(id);
      _startedAt = _now().toUtc();
      _changes.add(null);
      request.response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
      request.response.headers.contentType = ContentType.binary;
      request.response.contentLength = source.metadata.size;
      try {
        await request.response.addStream(source.file.openRead());
        if (coordinator.state == TransferState.transferring) {
          coordinator.verifying(id);
          _awaitingReceiptAt = _now().toUtc();
        }
        await request.response.close();
        _changes.add(null);
      } catch (_) {
        if (coordinator.busy) coordinator.fail(id);
        _changes.add(null);
      }
    } else if (request.method == 'POST' && action == 'receipt') {
      if (coordinator.direction != TransferDirection.windowsToAndroid ||
          coordinator.state != TransferState.verifying) {
        await _reply(request, HttpStatus.conflict);
        return;
      }
      final json = await _body(request);
      if (json.length != 2 ||
          json['status'] != 'saved' ||
          json['sha256'] != coordinator.metadata!.sha256) {
        throw const FormatException('Invalid receipt');
      }
      final metadata = coordinator.metadata!;
      await history.add(
        TransferRecord(
          operationId: id,
          direction: TransferDirection.windowsToAndroid.name,
          name: metadata.name,
          size: metadata.size,
          sha256: metadata.sha256,
          status: 'completed',
          bytes: metadata.size,
          startedAt: _startedAt!,
          finishedAt: _now().toUtc(),
          localPath: null,
          error: null,
        ),
      );
      coordinator.complete(id);
      await _offeredSource?.dispose();
      _offeredSource = null;
      _changes.add(null);
      await _reply(request, HttpStatus.noContent);
    } else if (request.method == 'POST' && action == 'cancel') {
      if (!coordinator.busy) {
        await _reply(request, HttpStatus.conflict);
        return;
      }
      coordinator.cancel(id);
      await _offeredSource?.dispose();
      _offeredSource = null;
      _changes.add(null);
      await _reply(request, HttpStatus.noContent);
    } else {
      await _reply(request, HttpStatus.notFound);
    }
  }
}
