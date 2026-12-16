import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../domain/transfer.dart';
import 'file_store.dart';
import 'history_store.dart';

class RemoteOffer {
  RemoteOffer(
    this.id,
    this.direction,
    this.metadata,
    this.state, {
    this.manifestDigest,
    this.blockSize,
    this.blockCount,
    this.manifestPending = false,
  });
  final String id;
  final TransferDirection direction;
  final TransferMetadata metadata;
  final TransferState state;
  final String? manifestDigest;
  final int? blockSize;
  final int? blockCount;
  final bool manifestPending;
}

class LiteClient {
  LiteClient({
    required this.host,
    required this.port,
    required List<int> trustedCertificate,
    required this.token,
    required this.files,
    required this.history,
    List<int>? pinnedCertificateDer,
  }) {
    if (InternetAddress.tryParse(host)?.type != InternetAddressType.IPv4 ||
        port < 1 ||
        port > 65535 ||
        token.isEmpty) {
      throw ArgumentError('IPv4, port or token invalid');
    }
    final context = SecurityContext(withTrustedRoots: false)
      ..setTrustedCertificatesBytes(trustedCertificate);
    _http = HttpClient(context: context);
    _http.findProxy = (_) => 'DIRECT';
    _http.connectionTimeout = const Duration(seconds: 5);
    // Allow liveness probing alongside an active v1 file transfer without pool starvation.
    _http.maxConnectionsPerHost = 2;
    _http.autoUncompress = false;
    if (pinnedCertificateDer != null) {
      final pin = List<int>.unmodifiable(pinnedCertificateDer);
      _http.connectionFactory = (uri, proxyHost, proxyPort) async {
        if (uri.scheme != 'https' ||
            uri.host != host ||
            uri.port != port ||
            proxyHost != null ||
            proxyPort != null) {
          throw const HandshakeException('Destino distinto al QR');
        }
        var cancelled = false;
        final task = await SecureSocket.startConnect(
          host,
          port,
          context: context,
        );
        return ConnectionTask.fromSocket(
          task.socket
              .timeout(
                const Duration(seconds: 8),
                onTimeout: () {
                  cancelled = true;
                  task.cancel();
                  throw TimeoutException('TLS handshake timeout');
                },
              )
              .then((socket) {
                if (cancelled) {
                  socket.destroy();
                  throw const SocketException('Connection attempt cancelled');
                }
                final peer = socket.peerCertificate;
                final now = DateTime.now();
                if (peer == null ||
                    !listEquals(peer.der, pin) ||
                    now.isBefore(peer.startValidity) ||
                    !now.isBefore(peer.endValidity)) {
                  socket.destroy();
                  throw const HandshakeException(
                    'El certificado no coincide con el QR o ha caducado',
                  );
                }
                // Hand the verified socket to HttpClient before it can send headers.
                return socket;
              }),
          () {
            cancelled = true;
            task.cancel();
          },
        );
      };
    }
  }

  final String host;
  final int port;
  final String token;
  final LocalFileStore files;
  final HistoryStore history;
  late final HttpClient _http;
  HttpClient get transport => _http;
  String get authorizationToken => token;
  int get jsonLimit => 8192;
  bool _cancelled = false;
  String? activeId;

  Uri _uri(String path) {
    final relative = Uri.parse(path);
    if (relative.hasScheme ||
        relative.hasAuthority ||
        !relative.path.startsWith('/')) {
      throw const FormatException('Relative protocol path required');
    }
    return Uri(
      scheme: 'https',
      host: host,
      port: port,
      path: relative.path,
      query: relative.hasQuery ? relative.query : null,
    );
  }

  Future<HttpClientRequest> openRequest(String method, String path) async {
    final request = await _http.openUrl(method, _uri(path));
    request.followRedirects = false;
    request.headers.set(
      HttpHeaders.authorizationHeader,
      'Bearer $authorizationToken',
    );
    request.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
    return request;
  }

  Future<Map<String, dynamic>> readJson(HttpClientResponse response) async {
    var length = 0;
    final bytes = <int>[];
    await for (final chunk in response) {
      length += chunk.length;
      if (length > jsonLimit) throw const FormatException('Response too large');
      bytes.addAll(chunk);
    }
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Response object');
    }
    return decoded;
  }

  Future<HttpClientResponse> postJson(
    String path,
    Map<String, Object?> body,
  ) async {
    final request = await openRequest('POST', path);
    request.headers.contentType = ContentType.json;
    final bytes = utf8.encode(jsonEncode(body));
    request.contentLength = bytes.length;
    request.add(bytes);
    return request.close();
  }

  Future<void> checkSession() async {
    final request = await openRequest('GET', '/lite/v1/session');
    final response = await request.close();
    if (response.statusCode != HttpStatus.ok) {
      await response.drain<void>();
      throw StateError('Session rejected (${response.statusCode})');
    }
    final body = await readJson(response);
    if (body['version'] != 1) throw StateError('Protocol version mismatch');
  }

  Future<RemoteOffer?> current() async {
    final request = await openRequest('GET', '/lite/v1/transfers/current');
    final response = await request.close();
    if (response.statusCode == HttpStatus.noContent) {
      await response.drain<void>();
      return null;
    }
    if (response.statusCode != HttpStatus.ok) {
      await response.drain<void>();
      throw StateError('Cannot read offer (${response.statusCode})');
    }
    final json = await readJson(response);
    if (json['id'] is! String ||
        json['direction'] is! String ||
        json['state'] is! String ||
        json['name'] is! String ||
        json['size'] is! int ||
        json['sha256'] is! String) {
      throw const FormatException('Malformed offer');
    }
    return RemoteOffer(
      json['id'] as String,
      TransferDirection.values.byName(json['direction'] as String),
      TransferMetadata(
        name: json['name'] as String,
        size: json['size'] as int,
        sha256: json['sha256'] as String,
      ),
      TransferState.values.byName(json['state'] as String),
    );
  }

  Future<void> send(
    PreparedFile prepared,
    void Function(int, int) onProgress,
  ) async {
    _cancelled = false;
    final metadata = prepared.metadata;
    final started = DateTime.now().toUtc();
    String? id;
    var sent = 0;
    try {
      final offer = await postJson('/lite/v1/transfers', {
        'name': metadata.name,
        'size': metadata.size,
        'sha256': metadata.sha256,
      });
      if (offer.statusCode != HttpStatus.accepted) {
        await offer.drain<void>();
        throw StateError('Offer rejected (${offer.statusCode})');
      }
      final offered = await readJson(offer);
      id = offered['id'] as String;
      activeId = id;
      final deadline = DateTime.now().add(const Duration(seconds: 60));
      while (true) {
        if (_cancelled) throw StateError('Cancelled locally');
        if (DateTime.now().isAfter(deadline)) {
          throw TimeoutException('Consent expired');
        }
        final state = await current();
        if (state == null || state.id != id) {
          throw StateError('Offer no longer current');
        }
        if (state.state == TransferState.accepted) break;
        if (state.state != TransferState.pending) {
          throw StateError('Receiver ${state.state.name}');
        }
        await Future<void>.delayed(const Duration(milliseconds: 400));
      }
      final request = await openRequest(
        'PUT',
        '/lite/v1/transfers/$id/content',
      );
      request.headers.contentType = ContentType.binary;
      request.contentLength = metadata.size;
      await request.addStream(
        prepared.file.openRead().map((chunk) {
          if (_cancelled) throw StateError('Cancelled locally');
          sent += chunk.length;
          onProgress(sent, metadata.size);
          return chunk;
        }),
      );
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw StateError('Upload unconfirmed (${response.statusCode})');
      }
      final receipt = await readJson(response);
      if (receipt['id'] != id || receipt['sha256'] != metadata.sha256) {
        throw StateError('Invalid confirmation');
      }
      await history.add(
        TransferRecord(
          operationId: id,
          direction: TransferDirection.androidToWindows.name,
          name: metadata.name,
          size: metadata.size,
          sha256: metadata.sha256,
          status: 'completed',
          bytes: sent,
          startedAt: started,
          finishedAt: DateTime.now().toUtc(),
          localPath: null,
          error: null,
        ),
      );
    } catch (error) {
      if (id != null) {
        await history.add(
          TransferRecord(
            operationId: id,
            direction: TransferDirection.androidToWindows.name,
            name: metadata.name,
            size: metadata.size,
            sha256: metadata.sha256,
            status: 'unconfirmed',
            bytes: sent,
            startedAt: started,
            finishedAt: DateTime.now().toUtc(),
            localPath: null,
            error: error.runtimeType.toString(),
          ),
        );
      }
      rethrow;
    } finally {
      activeId = null;
    }
  }

  Future<void> decideDownload(String id, bool accept) async {
    final response = await postJson('/lite/v1/transfers/$id/decision', {
      'accept': accept,
    });
    await response.drain<void>();
    if (response.statusCode != HttpStatus.noContent) {
      throw StateError('Decision rejected (${response.statusCode})');
    }
  }

  Future<File> download(
    RemoteOffer offer,
    void Function(int, int) onProgress,
  ) async {
    if (offer.direction != TransferDirection.windowsToAndroid ||
        offer.state != TransferState.pending) {
      throw StateError('Not a pending download');
    }
    _cancelled = false;
    activeId = offer.id;
    final started = DateTime.now().toUtc();
    var received = 0;
    File? saved;
    try {
      await decideDownload(offer.id, true);
      if (_cancelled) throw StateError('Cancelled locally');
      final request = await openRequest(
        'GET',
        '/lite/v1/transfers/${offer.id}/content',
      );
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok ||
          response.contentLength != offer.metadata.size) {
        await response.drain<void>();
        throw StateError('Download rejected or length mismatch');
      }
      saved = await files.receive(
        response.map((chunk) {
          if (_cancelled) throw StateError('Cancelled locally');
          received += chunk.length;
          onProgress(received, offer.metadata.size);
          return chunk;
        }),
        offer.metadata,
        canPublish: () => !_cancelled,
      );
      if (_cancelled) throw StateError('Cancelled locally');
      final receipt = await postJson('/lite/v1/transfers/${offer.id}/receipt', {
        'status': 'saved',
        'sha256': offer.metadata.sha256,
      });
      await receipt.drain<void>();
      if (receipt.statusCode != HttpStatus.noContent) {
        throw StateError('Saved locally; remote receipt unconfirmed');
      }
      await history.add(
        TransferRecord(
          operationId: offer.id,
          direction: TransferDirection.windowsToAndroid.name,
          name: offer.metadata.name,
          size: offer.metadata.size,
          sha256: offer.metadata.sha256,
          status: 'completed',
          bytes: received,
          startedAt: started,
          finishedAt: DateTime.now().toUtc(),
          localPath: saved.path,
          error: null,
        ),
      );
      return saved;
    } catch (error) {
      await history.add(
        TransferRecord(
          operationId: offer.id,
          direction: TransferDirection.windowsToAndroid.name,
          name: offer.metadata.name,
          size: offer.metadata.size,
          sha256: offer.metadata.sha256,
          status: _cancelled ? 'cancelled' : 'unconfirmed',
          bytes: received,
          startedAt: started,
          finishedAt: DateTime.now().toUtc(),
          localPath: saved?.path,
          error: error.runtimeType.toString(),
        ),
      );
      rethrow;
    } finally {
      activeId = null;
    }
  }

  Future<void> cancel(String id) async {
    _cancelled = true;
    try {
      final response = await postJson('/lite/v1/transfers/$id/cancel', {});
      await response.drain<void>();
    } catch (_) {
      // Local cancellation still stands; remote cleanup is unconfirmed.
    }
  }

  void close() {
    _cancelled = true;
    _http.close(force: true);
  }
}
