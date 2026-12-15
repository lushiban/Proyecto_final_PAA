import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/domain/pairing_code.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';

import 'support/tls_fixtures.dart';

void main() {
  final now = DateTime.utc(2026, 12, 8, 20);
  final certificate = publicCertificateDer(
    generateSelfSignedLoopbackFixture().certificatePem,
  );
  final token = 'ab' * 32;

  String qr([Map<String, Object> overrides = const {}]) => jsonEncode({
    'v': 1,
    'ip': '192.168.1.4',
    'p': 45455,
    't': token,
    'exp': now.add(const Duration(minutes: 9)).millisecondsSinceEpoch,
    'c': base64Url.encode(certificate).replaceAll('=', ''),
    ...overrides,
  });

  test('QR round trips a single public certificate and a temporary token', () {
    final pairing = PairingCode.parse(qr(), now: now);
    expect(pairing.ip, '192.168.1.4');
    expect(pairing.port, 45455);
    expect(pairing.token, token);
    expect(pairing.certificateDer, certificate);
    expect(PairingCode.parse(pairing.encode(), now: now).token, token);
    final code = PairingCode.encodeSession(
      ip: pairing.ip,
      port: pairing.port,
      token: token,
      expires: pairing.expires,
      certificateDer: certificate,
      now: now.add(const Duration(seconds: 1)),
    );
    expect(code, pairing.encode());
    expect(
      QrCode.fromData(
        data: code,
        errorCorrectLevel: QrErrorCorrectLevel.M,
      ).typeNumber,
      lessThanOrEqualTo(40),
    );
  });

  test('QR rejects expired, malformed, oversized and foreign data', () {
    for (final input in [
      qr({'exp': now.millisecondsSinceEpoch}),
      qr({'exp': now.add(const Duration(days: 1)).millisecondsSinceEpoch}),
      qr({'ip': 'https://192.168.1.4/'}),
      qr({'ip': '127.0.0.1'}),
      qr({'p': 65536}),
      qr({'t': 'other'}),
      qr({'c': 'abcd'}),
      qr({'v': 99}),
      qr({'key': 'not allowed'}),
      'a' * 2500,
    ]) {
      expect(() => PairingCode.parse(input, now: now), throwsFormatException);
    }
  });

  test('F2 QR v2 preserves the envelope and keeps the v1 reader', () {
    expect(PairingCode.parse(qr(), now: now).version, 1);
    final code = PairingCode.parse(qr({'v': 2}), now: now);
    expect(code.version, 2);
    expect(PairingCode.parse(code.encode(), now: now).version, 2);
  });

  test(
    'the public PEM field rejects a second certificate or private block',
    () {
      final pem = pemCertificate(certificate);
      expect(
        () => publicCertificateDer([...pem, ...pem]),
        throwsFormatException,
      );
      expect(
        () => publicCertificateDer(ascii.encode('-----BEGIN PRIVATE KEY-----')),
        throwsFormatException,
      );
    },
  );
}
