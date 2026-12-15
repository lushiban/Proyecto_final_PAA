import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/infrastructure/session_service.dart';
import 'package:local_drop/protocol/v2/protocol_error.dart';

void main() {
  test(
    'F2 activity extends idle but never the eight-hour absolute lifetime',
    () {
      var now = DateTime.utc(2026, 12, 15);
      final start = now;
      final service = SessionService(
        pairToken: 'a' * 64,
        pairExpires: now.add(const Duration(minutes: 10)),
        now: () => now,
      );
      final session = service.exchange('a' * 64, 'Android');
      expect(
        () => service.exchange('a' * 64, 'Android'),
        throwsA(isA<ProtocolError>()),
      );
      for (var i = 0; i < 16; i++) {
        now = now.add(const Duration(minutes: 29));
        expect(service.authorize(session.token, activity: true), same(session));
      }
      now = start.add(const Duration(hours: 8));
      expect(
        () => service.authorize(session.token, activity: true),
        throwsA(isA<ProtocolError>()),
      );
    },
  );
  test('F2 invalid credentials do not update activity', () {
    var now = DateTime.utc(2026, 12, 15);
    final service = SessionService(
      pairToken: 'b' * 64,
      pairExpires: now.add(const Duration(minutes: 10)),
      now: () => now,
    );
    final session = service.exchange('b' * 64, 'Android');
    final activity = session.lastActivity;
    now = now.add(const Duration(minutes: 29));
    expect(
      () => service.authorize('c' * 64, activity: true),
      throwsA(isA<ProtocolError>()),
    );
    expect(session.lastActivity, activity);
  });
}
