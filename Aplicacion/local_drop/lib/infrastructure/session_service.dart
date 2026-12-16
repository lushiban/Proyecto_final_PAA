import 'dart:math';

import '../protocol/v2/protocol_error.dart';

String randomHex(int bytes) {
  final random = Random.secure();
  return List.generate(
    bytes,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

bool constantTimeEqual(String a, String b) {
  var difference = a.length ^ b.length;
  for (var i = 0; i < a.length; i++) {
    difference |= a.codeUnitAt(i) ^ (i < b.length ? b.codeUnitAt(i) : 0);
  }
  return difference == 0;
}

class Session {
  Session(this.id, this.token, this.deviceName, this.created)
    : lastActivity = created;
  final String id;
  final String token;
  final String deviceName;
  final DateTime created;
  DateTime lastActivity;
}

class SessionService {
  SessionService({
    required String pairToken,
    required DateTime pairExpires,
    required this.now,
  }) : _pairToken = pairToken,
       _pairExpires = pairExpires;
  String _pairToken;
  DateTime _pairExpires;
  String get pairToken => _pairToken;
  DateTime get pairExpires => _pairExpires;
  final DateTime Function() now;
  Session? _session;
  bool _consumed = false;
  int _failures = 0;
  bool get consumed => _consumed;
  Session? get current {
    final session = _session;
    if (session == null ||
        now().difference(session.lastActivity) >= const Duration(minutes: 30) ||
        now().difference(session.created) >= const Duration(hours: 8)) {
      return null;
    }
    return session;
  }

  Session exchange(String supplied, String name) {
    if (_consumed ||
        _failures >= 20 ||
        !now().isBefore(_pairExpires) ||
        !constantTimeEqual(_pairToken, supplied)) {
      _failures++;
      throw const ProtocolError(401, 'unauthorized');
    }
    if (name.isEmpty ||
        name.length > 64 ||
        name.trim() != name ||
        name.codeUnits.any((n) => n < 32 || n == 127)) {
      throw const ProtocolError(400, 'invalid_request');
    }
    // No await between validation and consumption: atomic within the host isolate.
    _consumed = true;
    return _session = Session(
      randomHex(16),
      randomHex(32),
      name,
      now().toUtc(),
    );
  }

  Session authorize(String token, {bool activity = false}) {
    final session = current;
    if (session == null || !constantTimeEqual(session.token, token)) {
      throw const ProtocolError(401, 'unauthorized');
    }
    if (activity) session.lastActivity = now().toUtc();
    return session;
  }

  void invalidate() {
    _session = null;
    _consumed = true;
  }

  /// Atomically revokes any active session and arms a fresh single-use pairing
  /// token on the same SessionService instance (preserving EventHub/V2Host refs).
  void rotatePairing({
    required String pairToken,
    required DateTime pairExpires,
  }) {
    _session = null;
    _pairToken = pairToken;
    _pairExpires = pairExpires;
    _consumed = false;
    _failures = 0;
  }
}
