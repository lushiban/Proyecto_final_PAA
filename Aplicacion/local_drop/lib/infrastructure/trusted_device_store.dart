import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../domain/pairing_code.dart';
import 'database_worker.dart';
import 'secure_recovery_store.dart';
import 'session_service.dart';

/// Computes a 6-digit Short Authentication String (SAS) cryptographically bound
/// to the host's exact X.509 DER certificate and both pairing nonces.
/// Any MITM presenting a different certificate produces a different code.
String computeSasCode({
  required List<int> hostCertificateDer,
  required String clientNonce,
  required String hostNonce,
}) {
  final digest = sha256.convert([
    ...utf8.encode('localdrop-sas-v2:'),
    ...hostCertificateDer,
    ...utf8.encode(':$clientNonce:$hostNonce'),
  ]).bytes;
  final value =
      ((digest[0] & 0x7f) << 24) |
      (digest[1] << 16) |
      (digest[2] << 8) |
      digest[3];
  final digits = (value % 1000000).toString().padLeft(6, '0');
  return '${digits.substring(0, 3)} ${digits.substring(3)}';
}

class TrustedDevice {
  const TrustedDevice({
    required this.deviceId,
    required this.deviceName,
    required this.tokenHash,
    required this.createdAt,
    required this.lastSeenAt,
  });

  final String deviceId;
  final String deviceName;
  final String tokenHash;
  final DateTime createdAt;
  final DateTime lastSeenAt;

  static TrustedDevice fromRow(Map<String, Object?> row) => TrustedDevice(
    deviceId: row['device_id'] as String,
    deviceName: row['device_name'] as String,
    tokenHash: row['token_hash'] as String,
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      row['created_at'] as int,
      isUtc: true,
    ),
    lastSeenAt: DateTime.fromMillisecondsSinceEpoch(
      row['last_seen_at'] as int,
      isUtc: true,
    ),
  );
}

class TrustedHost {
  const TrustedHost({
    required this.hostFingerprint,
    required this.deviceId,
    required this.hostName,
    required this.certificateDer,
    required this.lastIp,
    required this.lastPort,
    required this.updatedAt,
  });

  final String hostFingerprint;
  final String deviceId;
  final String hostName;
  final Uint8List certificateDer;
  final String lastIp;
  final int lastPort;
  final DateTime updatedAt;

  static TrustedHost fromRow(Map<String, Object?> row) => TrustedHost(
    hostFingerprint: row['host_fingerprint'] as String,
    deviceId: row['device_id'] as String,
    hostName: row['host_name'] as String,
    certificateDer: Uint8List.fromList(row['certificate_der'] as List<int>),
    lastIp: row['last_ip'] as String,
    lastPort: row['last_port'] as int,
    updatedAt: DateTime.fromMillisecondsSinceEpoch(
      row['updated_at'] as int,
      isUtc: true,
    ),
  );
}

/// Persists remembered verified peers in SQLite while keeping secret device
/// tokens hashed on Windows and sealed via Android Keystore / DPAPI on clients.
class TrustedDeviceStore {
  TrustedDeviceStore(this._dbPath, {this.secrets});

  final String _dbPath;
  final SecureRecoveryStore? secrets;
  DatabaseWorker get _db => DatabaseWorker.forPath(_dbPath);

  static String hashDeviceToken(Uint8List tokenBytes) =>
      sha256.convert(tokenBytes).toString();

  // ---- Host (Windows) side: remembers verified Android clients ----

  Future<({String deviceId, Uint8List tokenBytes})> createTrustedDevice({
    required String deviceName,
    required DateTime now,
  }) async {
    final deviceId = randomHex(16);
    final tokenBytes = SecureRecoveryStore.generateCredential();
    final hash = hashDeviceToken(tokenBytes);
    final ts = now.toUtc().millisecondsSinceEpoch;
    await _db.execute(
      '''INSERT OR REPLACE INTO trusted_devices
         (device_id, device_name, token_hash, created_at, last_seen_at)
         VALUES (?, ?, ?, ?, ?)''',
      [deviceId, deviceName, hash, ts, ts],
    );
    return (deviceId: deviceId, tokenBytes: tokenBytes);
  }

  Future<List<TrustedDevice>> listTrustedDevices() async {
    final rows = await _db.query(
      'SELECT * FROM trusted_devices ORDER BY last_seen_at DESC',
    );
    return rows.map(TrustedDevice.fromRow).toList();
  }

  Future<TrustedDevice?> verifyTrustedDevice({
    required String deviceId,
    required Uint8List tokenBytes,
    required String deviceName,
    required DateTime now,
  }) async {
    if (!RegExp(r'^[0-9a-f]{32}$').hasMatch(deviceId) ||
        tokenBytes.length != 32) {
      return null;
    }
    final rows = await _db.query(
      'SELECT * FROM trusted_devices WHERE device_id = ?',
      [deviceId],
    );
    if (rows.isEmpty) return null;
    final stored = TrustedDevice.fromRow(rows.single);
    final candidateHash = hashDeviceToken(tokenBytes);
    if (!constantTimeEqual(stored.tokenHash, candidateHash)) {
      return null;
    }
    final ts = now.toUtc().millisecondsSinceEpoch;
    await _db.execute(
      'UPDATE trusted_devices SET device_name = ?, last_seen_at = ? WHERE device_id = ?',
      [deviceName, ts, deviceId],
    );
    return TrustedDevice(
      deviceId: stored.deviceId,
      deviceName: deviceName,
      tokenHash: stored.tokenHash,
      createdAt: stored.createdAt,
      lastSeenAt: DateTime.fromMillisecondsSinceEpoch(ts, isUtc: true),
    );
  }

  Future<void> removeTrustedDevice(String deviceId) async {
    await _db.execute('DELETE FROM trusted_devices WHERE device_id = ?', [
      deviceId,
    ]);
  }

  Future<void> clearTrustedDevices() async {
    await _db.execute('DELETE FROM trusted_devices');
  }

  // ---- Client (Android) side: remembers verified Windows hosts ----

  Future<TrustedHost> saveTrustedHost({
    required Uint8List certificateDer,
    required String deviceId,
    required Uint8List deviceToken,
    required String hostName,
    required String ip,
    required int port,
    required DateTime now,
  }) async {
    final fp = certificateFingerprint(certificateDer);
    if (secrets != null) {
      await secrets!.save(deviceId, deviceToken);
    }
    final ts = now.toUtc().millisecondsSinceEpoch;
    await _db.execute(
      '''INSERT OR REPLACE INTO trusted_hosts
         (host_fingerprint, device_id, host_name, certificate_der, last_ip, last_port, updated_at)
         VALUES (?, ?, ?, ?, ?, ?, ?)''',
      [fp, deviceId, hostName, certificateDer, ip, port, ts],
    );
    return TrustedHost(
      hostFingerprint: fp,
      deviceId: deviceId,
      hostName: hostName,
      certificateDer: Uint8List.fromList(certificateDer),
      lastIp: ip,
      lastPort: port,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(ts, isUtc: true),
    );
  }

  Future<List<TrustedHost>> listTrustedHosts() async {
    final rows = await _db.query(
      'SELECT * FROM trusted_hosts ORDER BY updated_at DESC',
    );
    return rows.map(TrustedHost.fromRow).toList();
  }

  Future<Uint8List?> readDeviceToken(String deviceId) async {
    if (secrets == null) return null;
    return secrets!.read(deviceId);
  }

  Future<void> updateHostEndpoint({
    required String hostFingerprint,
    required String ip,
    required int port,
    String? hostName,
    required DateTime now,
  }) async {
    final ts = now.toUtc().millisecondsSinceEpoch;
    if (hostName != null && hostName.isNotEmpty) {
      await _db.execute(
        '''UPDATE trusted_hosts
           SET last_ip = ?, last_port = ?, host_name = ?, updated_at = ?
           WHERE host_fingerprint = ?''',
        [ip, port, hostName, ts, hostFingerprint],
      );
    } else {
      await _db.execute(
        '''UPDATE trusted_hosts
           SET last_ip = ?, last_port = ?, updated_at = ?
           WHERE host_fingerprint = ?''',
        [ip, port, ts, hostFingerprint],
      );
    }
  }

  Future<void> removeTrustedHost(String hostFingerprint) async {
    final rows = await _db.query(
      'SELECT device_id FROM trusted_hosts WHERE host_fingerprint = ?',
      [hostFingerprint],
    );
    for (final row in rows) {
      final deviceId = row['device_id'] as String?;
      if (deviceId != null) {
        await secrets?.delete(deviceId);
      }
    }
    await _db.execute('DELETE FROM trusted_hosts WHERE host_fingerprint = ?', [
      hostFingerprint,
    ]);
  }
}
