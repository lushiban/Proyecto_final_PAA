import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';

import '../domain/app_failure.dart';

/// Only encrypted blobs are written. The OS key never leaves Keystore/DPAPI.
class SecureRecoveryStore {
  SecureRecoveryStore(this.root, {MethodChannel? channel})
    : channel = channel ?? const MethodChannel('localdrop/storage');
  final Directory root;
  final MethodChannel channel;

  static Uint8List generateCredential() {
    final rng = Random.secure();
    return Uint8List.fromList(List<int>.generate(32, (_) => rng.nextInt(256)));
  }

  static String credentialHash(Uint8List credential) {
    if (credential.length != 32) throw ArgumentError('Invalid credential');
    return sha256.convert(credential).toString();
  }

  File _file(String id) {
    if (!RegExp(r'^[0-9a-f]{32}$').hasMatch(id)) {
      throw ArgumentError('Invalid operation id');
    }
    return File(
      '${root.path}${Platform.pathSeparator}credentials${Platform.pathSeparator}$id.bin',
    );
  }

  Future<void> save(String id, Uint8List credential) async {
    if (credential.length != 32) throw ArgumentError('Invalid credential');
    final file = _file(id);
    final sealed = await channel.invokeMethod<Uint8List>('seal', {
      'id': id,
      'data': credential,
    });
    if (sealed == null || sealed.length < 32 || sealed.length > 4096) {
      throw StateError('Secure storage unavailable');
    }
    await file.parent.create(recursive: true);
    final pending = File('${file.path}.tmp');
    try {
      await pending.writeAsBytes(sealed, flush: true);
      await pending.rename(file.path);
    } catch (_) {
      if (await pending.exists()) await pending.delete();
      rethrow;
    }
  }

  Future<Uint8List?> read(String id) async {
    final file = _file(id);
    if (!await file.exists()) return null;
    if (await file.length() > 4096) {
      throw const AppFailure(
        'credential_unavailable',
        'La credencial de recuperación no es válida o ya no está disponible.',
      );
    }
    try {
      final data = await channel.invokeMethod<Uint8List>('open', {
        'id': id,
        'data': await file.readAsBytes(),
      });
      if (data == null || data.length != 32) {
        throw const AppFailure(
          'credential_unavailable',
          'La credencial de recuperación no es válida o ya no está disponible.',
        );
      }
      // Return a guaranteed mutable copy because Flutter's platform codec may
      // hand back an unmodifiable Uint8List view whose fillRange() throws.
      final mutable = Uint8List.fromList(data);
      try {
        data.fillRange(0, data.length, 0);
      } on UnsupportedError {
        // Codec returned an unmodifiable buffer.
      }
      return mutable;
    } on PlatformException {
      throw const AppFailure(
        'credential_unavailable',
        'La credencial de recuperación no es válida o ya no está disponible.',
      );
    }
  }

  Future<void> delete(String id) async {
    final file = _file(id);
    for (final entry in [file, File('${file.path}.tmp')]) {
      if (await entry.exists()) await entry.delete();
    }
  }
}
