import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/domain/app_failure.dart';
import 'package:local_drop/infrastructure/connection_diagnostics.dart';
import 'package:local_drop/protocol/v2/protocol_error.dart';

void main() {
  test('F1 user failures never expose exception text or private paths', () {
    for (final error in [
      StateError('secret-token-123'),
      const FileSystemException('private', 'C:/private/file'),
      const HandshakeException('secret-token-123'),
      const TlsException('secret-token-123'),
      const WebSocketException('secret-token-123'),
      const HttpException('secret-token-123'),
      const FormatException('secret-token-123'),
      const ProtocolError(401, 'unauthorized'),
    ]) {
      final failure = AppFailure.from(error);
      expect(failure.message, isNot(contains('secret-token-123')));
      expect(failure.message, isNot(contains('C:/private')));
      expect(failure.code, isNotEmpty);
    }
  });

  test('ProtocolError, TlsException and WebSocketException map to distinct actionable failures', () {
    final cases = <(Object, String)>[
      (const ProtocolError(401, 'unauthorized'), 'unauthorized'),
      (const ProtocolError(401, 'session_expired'), 'session_expired'),
      (const ProtocolError(409, 'busy'), 'busy'),
      (const ProtocolError(409, 'tls_identity'), 'tls_identity'),
      (const ProtocolError(426, 'version_unsupported'), 'version_unsupported'),
      (const ProtocolError(503, 'network_changed'), 'network_changed'),
      (const ProtocolError(503, 'events_unavailable'), 'events_unavailable'),
      (
        const ProtocolError(507, 'insufficient_storage'),
        'insufficient_storage',
      ),
      (const TlsException('bad cert'), 'tls_identity'),
      (const WebSocketException('upgrade failed'), 'websocket_failed'),
      (const HttpException('bad response'), 'http_failed'),
    ];
    for (final (error, expectedCode) in cases) {
      final failure = AppFailure.from(error);
      expect(failure.code, expectedCode);
      expect(failure.code, isNot('operation_failed'));
      expect(failure.message, isNotEmpty);
    }
  });

  test(
    'ConnectionDiagnostics records structured events and redacts secrets',
    () {
      final diag = ConnectionDiagnostics(platform: 'android', maxEntries: 3);
      final fakeToken = 'a1b2c3d4' * 8; // 64 hex
      diag.record(
        component: 'V2Client',
        operation: 'checkSession',
        code: 'unauthorized',
        durationMs: 42,
        fromState: 'connecting',
        toState: 'disconnected',
        diagnosticId: fakeToken,
        detail: '-----BEGIN PRIVATE KEY----- C:\\Users\\secret\\file.pem',
      );
      diag.record(component: 'NsdBridge', operation: 'resolve', code: 'ok');
      diag.record(component: 'EventClient', operation: 'connect', code: 'ok');
      diag.record(component: 'EventClient', operation: 'ping', code: 'ok');

      expect(diag.recent, hasLength(3));
      expect(diag.recent.first.operation, 'resolve');

      final diag2 = ConnectionDiagnostics(platform: 'windows');
      diag2.record(
        component: 'V2Client',
        operation: 'pair',
        code: 'unauthorized',
        diagnosticId: fakeToken,
        detail: '{"v":2,"t":"$fakeToken"}',
      );
      final json = diag2.recent.single.toJson();
      final serialized = json.toString();
      expect(serialized, isNot(contains(fakeToken)));
      expect(json['platform'], 'windows');
      expect(json['component'], 'V2Client');
      expect(json['op'], 'pair');
      expect(json['code'], 'unauthorized');
      expect(json['ts'], isA<String>());
    },
  );
}
