import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

Uint8List publicCertificateDer(List<int> pem) {
  if (pem.length > 8192) {
    throw const FormatException('Certificado público demasiado grande');
  }
  final match = RegExp(
    r'^-----BEGIN CERTIFICATE-----\s+([A-Za-z0-9+/=\s]+)-----END CERTIFICATE-----$',
  ).firstMatch(ascii.decode(pem).trim());
  if (match == null) {
    throw const FormatException('Se requiere un solo certificado público PEM');
  }
  return base64.decode(match[1]!.replaceAll(RegExp(r'\s'), ''));
}

Uint8List pemBytes(String label, List<int> der) {
  final base64Body = base64.encode(der);
  final lines = RegExp('.{1,64}').allMatches(base64Body).map((m) => m[0]);
  return Uint8List.fromList(
    ascii.encode(
      '-----BEGIN $label-----\n${lines.join('\n')}\n-----END $label-----\n',
    ),
  );
}

Uint8List pemCertificate(List<int> der) => pemBytes('CERTIFICATE', der);

String certificateFingerprint(List<int> der) => sha256.convert(der).toString();

class PairingCode {
  PairingCode._(
    this.ip,
    this.port,
    this.token,
    this.expires,
    this.certificateDer,
    this.version,
  );

  // Fits one QR in byte mode at error correction M, including the envelope.
  static const maxLength = 2000;
  static final _tokenPattern = RegExp(r'^[0-9a-f]{64}$');
  static final _certificatePattern = RegExp(r'^[A-Za-z0-9_-]+$');

  final String ip;
  final int port;
  final String token;
  final DateTime expires;
  final Uint8List certificateDer;
  final int version;

  static String encodeSession({
    required String ip,
    required int port,
    required String token,
    required DateTime expires,
    required Uint8List certificateDer,
    required DateTime now,
    int version = 1,
  }) {
    final value = PairingCode._(
      ip,
      port,
      token,
      expires,
      certificateDer,
      version,
    ).encode();
    if (value.length > maxLength) {
      throw StateError(
        'El certificado no cabe en un QR. Usa la conexión manual.',
      );
    }
    parse(value, now: now);
    return value;
  }

  String encode() => jsonEncode({
    'v': version,
    'ip': ip,
    'p': port,
    't': token,
    'exp': expires.millisecondsSinceEpoch,
    'c': base64Url.encode(certificateDer).replaceAll('=', ''),
  });

  static PairingCode parse(String data, {required DateTime now}) {
    const invalid = FormatException('El código QR de LocalDrop no es válido');
    if (data.length > maxLength) throw invalid;
    final Object? decoded;
    try {
      decoded = jsonDecode(data);
    } on FormatException {
      throw invalid;
    }
    if (decoded is! Map<String, dynamic> ||
        decoded.length != 6 ||
        decoded['v'] is! int ||
        (decoded['v'] != 1 && decoded['v'] != 2)) {
      throw invalid;
    }
    final ip = decoded['ip'];
    final port = decoded['p'];
    final token = decoded['t'];
    final expiry = decoded['exp'];
    final certificate = decoded['c'];
    if (ip is! String ||
        !_validAddress(ip) ||
        port is! int ||
        port < 1 ||
        port > 65535 ||
        token is! String ||
        !_tokenPattern.hasMatch(token) ||
        expiry is! int ||
        certificate is! String ||
        !_certificatePattern.hasMatch(certificate)) {
      throw invalid;
    }
    if (expiry <= now.millisecondsSinceEpoch) {
      throw const FormatException(
        'El QR ha caducado. Escanea un código vigente.',
      );
    }
    // The host enforces the actual ten-minute token lifetime. Allow minor clock
    // skew on the scanner when checking the upper bound on advertised expiry.
    if (expiry > now.add(const Duration(minutes: 12)).millisecondsSinceEpoch) {
      throw invalid;
    }
    final Uint8List der;
    try {
      der = base64Url.decode(base64Url.normalize(certificate));
      SecurityContext(withTrustedRoots: false)
          .setTrustedCertificatesBytes(pemCertificate(der));
    } on FormatException {
      throw invalid;
    } on TlsException {
      throw invalid;
    }
    return PairingCode._(
      ip,
      port,
      token,
      DateTime.fromMillisecondsSinceEpoch(expiry, isUtc: true),
      der,
      decoded['v'] as int,
    );
  }

  static bool _validAddress(String value) {
    final address = InternetAddress.tryParse(value);
    return address != null &&
        address.type == InternetAddressType.IPv4 &&
        address.address == value &&
        !address.isLoopback &&
        !address.isLinkLocal &&
        address.rawAddress.first > 0 &&
        address.rawAddress.first < 224;
  }
}
