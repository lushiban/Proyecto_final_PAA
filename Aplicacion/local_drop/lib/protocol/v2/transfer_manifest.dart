import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;

import '../../domain/transfer.dart';

const emptySha256 =
    'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855';
const allowedV2BlockSizes = {262144, 1048576, defaultV2BlockSize};
const manifestPageLimit = 256;

class _SingleDigestSink implements Sink<crypto.Digest> {
  crypto.Digest? value;
  @override
  void add(crypto.Digest data) => value = data;
  @override
  void close() {}
}

class TransferManifest {
  TransferManifest({
    required this.name,
    required this.size,
    required this.blockSize,
    required this.sha256,
    required List<String> hashes,
    this.version = 2,
  }) : hashes = List.unmodifiable(hashes) {
    if (version != 2) {
      throw ArgumentError.value(version, 'version', 'Expected v2 manifest');
    }
    if (!allowedV2BlockSizes.contains(blockSize)) {
      throw ArgumentError.value(blockSize, 'blockSize', 'Unsupported block');
    }
    TransferMetadata(
      name: name,
      size: size,
      sha256: sha256,
      maxBytes: maximumV2FileBytes,
    );
    if (size == 0 && sha256 != emptySha256) {
      throw ArgumentError.value(sha256, 'sha256', 'Invalid empty file digest');
    }
    final expectedCount = expectedBlockCount(size, blockSize);
    if (this.hashes.length != expectedCount) {
      throw ArgumentError.value(
        this.hashes.length,
        'hashes',
        'Expected $expectedCount hashes',
      );
    }
    for (final hash in this.hashes) {
      if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(hash)) {
        throw ArgumentError.value(hash, 'hashes', 'Invalid block hash');
      }
    }
    digest = computeDigest();
  }

  final int version;
  final String name;
  final int size;
  final int blockSize;
  final String sha256;
  final List<String> hashes;
  late final String digest;

  int get blockCount => hashes.length;

  static int expectedBlockCount(int size, int blockSize) =>
      size == 0 ? 0 : (size + blockSize - 1) ~/ blockSize;

  int expectedBlockLength(int index) {
    if (index < 0 || index >= hashes.length) {
      throw RangeError.index(index, hashes, 'index');
    }
    if (index < hashes.length - 1) return blockSize;
    return size - index * blockSize;
  }

  /// Canonical JSON bytes encoded incrementally so 10 GiB (5,120-hash)
  /// manifests never duplicate a single giant string buffer during hashing.
  String computeDigest() {
    final output = _SingleDigestSink();
    final hasher = crypto.sha256.startChunkedConversion(output);
    hasher.add(utf8.encode('{"blockSize":$blockSize,"hashes":['));
    for (var i = 0; i < hashes.length; i++) {
      if (i > 0) hasher.add(const [0x2c]);
      hasher.add(ascii.encode('"${hashes[i]}"'));
    }
    hasher.add(
      utf8.encode(
        '],"name":${jsonEncode(name)},"sha256":"$sha256","size":$size,"version":2}',
      ),
    );
    hasher.close();
    return output.value.toString();
  }

  Map<String, Object?> toJson() => {
    'version': version,
    'name': name,
    'size': size,
    'blockSize': blockSize,
    'sha256': sha256,
    'hashes': hashes,
  };

  factory TransferManifest.fromJson(Map<String, dynamic> json) {
    if (json['version'] != 2 ||
        json['name'] is! String ||
        json['size'] is! int ||
        json['blockSize'] is! int ||
        json['sha256'] is! String ||
        json['hashes'] is! List) {
      throw const FormatException('Invalid manifest');
    }
    final rawHashes = json['hashes'] as List;
    if (rawHashes.any((h) => h is! String)) {
      throw const FormatException('Invalid manifest hash');
    }
    return TransferManifest(
      version: 2,
      name: json['name'] as String,
      size: json['size'] as int,
      blockSize: json['blockSize'] as int,
      sha256: json['sha256'] as String,
      hashes: rawHashes.cast<String>(),
    );
  }
}
