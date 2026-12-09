import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import '../domain/pairing_code.dart';

typedef HostIdentity = ({
  SecurityContext context,
  Uint8List certificateDer,
  DateTime? expires,
});

class WindowsPairing {
  static const _channel = MethodChannel('localdrop/windows_pairing');

  static Future<HostIdentity> autoIdentity(InternetAddress address) async {
    final identity = await _channel.invokeMapMethod<String, Object>(
      'hostIdentity',
      address.rawAddress,
    );
    final certificate = identity?['certificate'];
    final key = identity?['privateKey'];
    final expiry = identity?['expires'];
    if (certificate is! Uint8List || key is! Uint8List || expiry is! int) {
      throw StateError('Windows no devolvió una identidad válida');
    }
    final privatePem = pemBytes('PRIVATE KEY', key);
    try {
      return (
        context: SecurityContext()
          ..useCertificateChainBytes(pemCertificate(certificate))
          ..usePrivateKeyBytes(privatePem),
        certificateDer: certificate,
        expires: DateTime.fromMillisecondsSinceEpoch(expiry, isUtc: true),
      );
    } finally {
      key.fillRange(0, key.length, 0);
      privatePem.fillRange(0, privatePem.length, 0);
    }
  }

  static Future<DateTime?> certificateExpiry(
    InternetAddress address,
    Uint8List certificate,
  ) async {
    try {
      final expiry = await _channel.invokeMethod<int>('certificateExpiry', [
        address.rawAddress,
        certificate,
      ]);
      return expiry == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(expiry, isUtc: true);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  static Future<String?> connectedProfiles() async {
    try {
      final ids = await _channel.invokeMethod<Uint8List>('connectedProfiles');
      return ids == null ? null : base64.encode(ids);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
