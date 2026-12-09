// Ephemeral, in-process TLS fixtures for the HTTPS security tests.
//
// This helper mints a throwaway self-signed RSA-2048 certificate (SAN
// `IP:127.0.0.1`) and its PKCS#1 private key entirely in Dart, using only
// `dart:io`, `dart:math` and `package:crypto` (already a direct dependency).
// It therefore needs no OpenSSL binary, no network and no certificate files
// left over from a previous run: the same code produces valid fixtures on
// Windows and on Ubuntu CI.
//
// The material is synthetic: it is not the app's identity, it is never
// committed, and it is written only into an isolated temporary directory that
// the test deletes when it is done.
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// PEM-encoded certificate and private key for one throwaway identity.
class TestTlsFixture {
  TestTlsFixture({required this.certificatePem, required this.privateKeyPem});

  final Uint8List certificatePem;
  final Uint8List privateKeyPem;

  Uint8List get privateKeyPkcs8Der {
    final lines = const LineSplitter().convert(ascii.decode(privateKeyPem));
    final pkcs1 = base64.decode(lines.sublist(1, lines.length - 1).join());
    return Uint8List.fromList(
      _derSequence([
        _derInteger(BigInt.zero),
        _derSequence([_derOid(_oidRsaEncryption), _derNull()]),
        _derOctetString(pkcs1),
      ]),
    );
  }

  /// Writes both PEM blobs into [directory] and returns the file paths.
  ({String certificatePath, String keyPath}) writeTo(Directory directory) {
    final cert = File('${directory.path}${Platform.pathSeparator}cert.pem');
    final key = File('${directory.path}${Platform.pathSeparator}key.pem');
    cert.writeAsBytesSync(certificatePem, flush: true);
    key.writeAsBytesSync(privateKeyPem, flush: true);
    return (certificatePath: cert.path, keyPath: key.path);
  }
}

/// Generates a fresh self-signed certificate + key for `127.0.0.1`.
///
/// A distinct key pair is produced on every call, so two calls give two
/// identities that are deliberately unrelated to each other.
TestTlsFixture generateSelfSignedLoopbackFixture({
  String commonName = 'LocalDrop Test',
}) {
  final key = _RsaKey.generate(bits: 2048);
  final tbs = _buildTbsCertificate(key, commonName);
  final signature = _rsaSignPkcs1Sha256(tbs, key);
  final certificate = _derSequence([
    tbs,
    _algorithmIdentifierSha256Rsa(),
    _derBitString(signature),
  ]);
  return TestTlsFixture(
    certificatePem: _pemEncode('CERTIFICATE', certificate),
    privateKeyPem: _pemEncode('RSA PRIVATE KEY', _encodePkcs1PrivateKey(key)),
  );
}

// ---------------------------------------------------------------------------
// RSA
// ---------------------------------------------------------------------------

class _RsaKey {
  _RsaKey(this.n, this.e, this.d, this.p, this.q);

  final BigInt n;
  final BigInt e;
  final BigInt d;
  final BigInt p;
  final BigInt q;

  static final BigInt _publicExponent = BigInt.from(65537);
  static final Random _rng = Random.secure();

  static _RsaKey generate({required int bits}) {
    final half = bits ~/ 2;
    while (true) {
      final p = _randomPrime(half);
      final q = _randomPrime(half);
      if (p == q) continue;
      final n = p * q;
      // Reject keys whose modulus is not exactly `bits` bits long.
      if (n.bitLength != bits) continue;
      final phi = (p - BigInt.one) * (q - BigInt.one);
      // e must be invertible modulo phi.
      if (phi % _publicExponent == BigInt.zero) continue;
      final d = _modInverse(_publicExponent, phi);
      if (d == null) continue;
      return _RsaKey(n, _publicExponent, d, p, q);
    }
  }

  static BigInt _randomPrime(int bits) {
    while (true) {
      final candidate = _randomOdd(bits);
      if (_isProbablePrime(candidate)) return candidate;
    }
  }

  static BigInt _randomOdd(int bits) {
    final bytes = Uint8List(bits ~/ 8);
    for (var i = 0; i < bytes.length; i++) {
      bytes[i] = _rng.nextInt(256);
    }
    // Force the top two bits so the product reliably reaches `bits` bits, and
    // force the low bit so the candidate is odd.
    bytes[0] |= 0x80;
    bytes[0] |= 0x40;
    bytes[bytes.length - 1] |= 0x01;
    return _bytesToBigInt(bytes);
  }

  static final List<int> _smallPrimes = _sievePrimes(2000);

  static List<int> _sievePrimes(int limit) {
    final isComposite = List<bool>.filled(limit + 1, false);
    final primes = <int>[];
    for (var i = 2; i <= limit; i++) {
      if (isComposite[i]) continue;
      primes.add(i);
      for (var j = i * i; j <= limit; j += i) {
        isComposite[j] = true;
      }
    }
    return primes;
  }

  static bool _isProbablePrime(BigInt value) {
    for (final prime in _smallPrimes) {
      final p = BigInt.from(prime);
      if (value == p) return true;
      if (value % p == BigInt.zero) return false;
    }
    // Miller-Rabin with deterministic small bases is plenty for test material.
    final valueMinusOne = value - BigInt.one;
    var r = 0;
    var d = valueMinusOne;
    while (d.isEven || (d & BigInt.one) == BigInt.zero) {
      d = d >> 1;
      r++;
    }
    for (final base in [2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37]) {
      final b = BigInt.from(base);
      if (b >= valueMinusOne) continue;
      var x = b.modPow(d, value);
      if (x == BigInt.one || x == valueMinusOne) continue;
      var witness = true;
      for (var i = 0; i < r - 1; i++) {
        x = x.modPow(BigInt.two, value);
        if (x == valueMinusOne) {
          witness = false;
          break;
        }
      }
      if (witness) return false;
    }
    return true;
  }
}

BigInt? _modInverse(BigInt a, BigInt modulus) {
  var t = BigInt.zero;
  var newT = BigInt.one;
  var r = modulus;
  var newR = a % modulus;
  while (newR != BigInt.zero) {
    final quotient = r ~/ newR;
    final tmpT = t - quotient * newT;
    t = newT;
    newT = tmpT;
    final tmpR = r - quotient * newR;
    r = newR;
    newR = tmpR;
  }
  if (r > BigInt.one) return null;
  if (t < BigInt.zero) t += modulus;
  return t;
}

// ---------------------------------------------------------------------------
// X.509 / PKCS#1 DER
// ---------------------------------------------------------------------------

const List<int> _oidSha256WithRsa = [
  0x2a,
  0x86,
  0x48,
  0x86,
  0xf7,
  0x0d,
  1,
  1,
  11,
];
const List<int> _oidSha256 = [
  0x60,
  0x86,
  0x48,
  0x01,
  0x65,
  0x03,
  0x04,
  0x02,
  0x01,
];
const List<int> _oidRsaEncryption = [
  0x2a,
  0x86,
  0x48,
  0x86,
  0xf7,
  0x0d,
  1,
  1,
  1,
];
const List<int> _oidCommonName = [0x55, 0x04, 0x03];
const List<int> _oidSubjectAltName = [0x55, 0x1d, 0x11];
const List<int> _oidBasicConstraints = [0x55, 0x1d, 0x13];
const List<int> _oidKeyUsage = [0x55, 0x1d, 0x0f];
const List<int> _oidExtendedKeyUsage = [0x55, 0x1d, 0x25];
const List<int> _oidServerAuth = [
  0x2b,
  0x06,
  0x01,
  0x05,
  0x05,
  0x07,
  0x03,
  0x01,
];

List<int> _buildTbsCertificate(_RsaKey key, String commonName) {
  final signatureAlgorithm = _algorithmIdentifierSha256Rsa();
  final name = _derSequence([
    _derSet([
      _derSequence([_derOid(_oidCommonName), _derUtf8String(commonName)]),
    ]),
  ]);
  final issuer = name;
  final subject = name;
  final now = DateTime.now().toUtc();
  final validity = _derSequence([
    _derUtcTime(now.subtract(const Duration(days: 1))),
    _derUtcTime(now.add(const Duration(days: 3650))),
  ]);
  final subjectPublicKeyInfo = _derSequence([
    _derSequence([_derOid(_oidRsaEncryption), _derNull()]),
    _derBitString(_encodeRsaPublicKey(key)),
  ]);

  final extensions = <List<int>>[
    // basicConstraints = SEQUENCE { cA TRUE }, critical, as OpenSSL emits it.
    _derSequence([
      _derOid(_oidBasicConstraints),
      _derBoolean(true), // critical
      _derOctetString(_derSequence([_derBoolean(true)])),
    ]),
    // subjectAltName = SEQUENCE { iPAddress 127.0.0.1 }, critical.
    _derSequence([
      _derOid(_oidSubjectAltName),
      _derBoolean(true), // critical
      _derOctetString(
        _derSequence([
          _derIpAddress([127, 0, 0, 1]),
        ]),
      ),
    ]),
    // keyUsage = digitalSignature | keyEncipherment, critical.
    // The BIT STRING is a tagged wrapper: `03 <len> 01 <unusedBits> <a0>`.
    _derSequence([
      _derOid(_oidKeyUsage),
      _derBoolean(true), // critical
      _derOctetString(_derBitString([0xa0], unusedBits: 5)),
    ]),
    // extendedKeyUsage = serverAuth.
    _derSequence([
      _derOid(_oidExtendedKeyUsage),
      _derOctetString(_derSequence([_derOid(_oidServerAuth)])),
    ]),
  ];

  return _derSequence([
    _derExplicit(0, _derInteger(BigInt.from(2))), // version v3
    _derInteger(_randomSerial()),
    signatureAlgorithm,
    issuer,
    validity,
    subject,
    subjectPublicKeyInfo,
    _derExplicit(3, _derSequence(extensions)),
  ]);
}

BigInt _randomSerial() {
  final bytes = Uint8List(16);
  final rng = Random.secure();
  for (var i = 0; i < bytes.length; i++) {
    bytes[i] = rng.nextInt(256);
  }
  bytes[0] &= 0x7f; // keep it positive
  var serial = _bytesToBigInt(bytes);
  if (serial == BigInt.zero) serial = BigInt.one;
  return serial;
}

List<int> _encodeRsaPublicKey(_RsaKey key) =>
    _derSequence([_derInteger(key.n), _derInteger(key.e)]);

List<int> _encodePkcs1PrivateKey(_RsaKey key) {
  final p = key.p;
  final q = key.q;
  final d = key.d;
  return _derSequence([
    _derInteger(BigInt.zero),
    _derInteger(key.n),
    _derInteger(key.e),
    _derInteger(d),
    _derInteger(p),
    _derInteger(q),
    _derInteger(d % (p - BigInt.one)),
    _derInteger(d % (q - BigInt.one)),
    _derInteger(_modInverse(q, p)!),
  ]);
}

/// RSASSA-PKCS1-v1_5 signature with SHA-256 over [message].
List<int> _rsaSignPkcs1Sha256(List<int> message, _RsaKey key) {
  final digest = sha256.convert(message).bytes;
  final digestInfo = _derSequence([
    _derSequence([_derOid(_oidSha256), _derNull()]),
    _derOctetString(digest),
  ]);
  final modulusBytes = (key.n.bitLength + 7) ~/ 8;
  // EM = 0x00 || 0x01 || PS (0xFF...) || 0x00 || DigestInfo
  final paddingLength = modulusBytes - digestInfo.length - 3;
  if (paddingLength < 8) {
    throw StateError('RSA modulus too small for PKCS#1 v1.5 padding');
  }
  final em = <int>[
    0x00,
    0x01,
    ...List<int>.filled(paddingLength, 0xff),
    0x00,
    ...digestInfo,
  ];
  final m = _bytesToBigInt(Uint8List.fromList(em));
  final s = m.modPow(key.d, key.n);
  return _bigIntToFixedBytes(s, modulusBytes);
}

List<int> _algorithmIdentifierSha256Rsa() =>
    _derSequence([_derOid(_oidSha256WithRsa), _derNull()]);

// Low-level DER primitives -------------------------------------------------

List<int> _derLength(int length) {
  if (length < 0x80) return [length];
  final bytes = <int>[];
  var value = length;
  while (value > 0) {
    bytes.insert(0, value & 0xff);
    value >>= 8;
  }
  return [0x80 | bytes.length, ...bytes];
}

List<int> _der(int tag, List<int> content) => [
  tag,
  ..._derLength(content.length),
  ...content,
];

List<int> _derSequence(List<List<int>> items) =>
    _der(0x30, items.expand((item) => item).toList());

List<int> _derSet(List<List<int>> items) =>
    _der(0x31, items.expand((item) => item).toList());

List<int> _derExplicit(int tagNumber, List<int> content) =>
    _der(0xa0 | tagNumber, content);

List<int> _derBoolean(bool value) => _der(0x01, [value ? 0xff : 0x00]);

List<int> _derNull() => [0x05, 0x00];

List<int> _derOid(List<int> body) => _der(0x06, body);

List<int> _derUtf8String(String value) => _der(0x0c, utf8.encode(value));

List<int> _derOctetString(List<int> bytes) => _der(0x04, bytes);

List<int> _derIpAddress(List<int> address) => _der(0x87, address);

List<int> _derBitString(List<int> bytes, {int unusedBits = 0}) =>
    _der(0x03, [unusedBits, ...bytes]);

List<int> _derInteger(BigInt value) {
  if (value == BigInt.zero) return _der(0x02, [0x00]);
  final bytes = <int>[];
  var v = value;
  final mask = BigInt.from(0xff);
  while (v > BigInt.zero) {
    bytes.insert(0, (v & mask).toInt());
    v = v >> 8;
  }
  if (bytes.first & 0x80 != 0) bytes.insert(0, 0x00);
  return _der(0x02, bytes);
}

List<int> _derUtcTime(DateTime time) {
  String two(int value) => value.toString().padLeft(2, '0');
  final utc = time.toUtc();
  final text =
      '${two(utc.year % 100)}${two(utc.month)}${two(utc.day)}'
      '${two(utc.hour)}${two(utc.minute)}${two(utc.second)}Z';
  return _der(0x17, ascii.encode(text));
}

// Byte helpers -------------------------------------------------------------

BigInt _bytesToBigInt(List<int> bytes) {
  var result = BigInt.zero;
  for (final byte in bytes) {
    result = (result << 8) | BigInt.from(byte);
  }
  return result;
}

Uint8List _bigIntToFixedBytes(BigInt value, int length) {
  final result = Uint8List(length);
  var v = value;
  final mask = BigInt.from(0xff);
  for (var i = length - 1; i >= 0; i--) {
    result[i] = (v & mask).toInt();
    v = v >> 8;
  }
  return result;
}

Uint8List _pemEncode(String label, List<int> der) {
  final base64Text = base64.encode(der);
  final buffer = StringBuffer('-----BEGIN $label-----\n');
  for (var i = 0; i < base64Text.length; i += 64) {
    final end = (i + 64 < base64Text.length) ? i + 64 : base64Text.length;
    buffer.writeln(base64Text.substring(i, end));
  }
  buffer.write('-----END $label-----');
  return Uint8List.fromList(ascii.encode(buffer.toString()));
}
