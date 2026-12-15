import 'dart:typed_data';

import '../../domain/transfer.dart';
import '../../infrastructure/chunk_store.dart';
import '../../infrastructure/file_store.dart';
import 'transfer_manifest.dart';

class V2Transfer {
  V2Transfer({
    required this.id,
    required this.sessionId,
    required this.direction,
    required this.metadata,
    required this.created,
    this.source,
    this.chunkedSource,
    this.manifest,
    this.manifestDigest,
    this.blockSize,
    this.blockCount,
    this.manifestPending = false,
  }) : pendingManifestHashes = blockCount != null && manifestPending
           ? List<String?>.filled(blockCount, null)
           : <String?>[];
  final String id;
  final String sessionId;
  final TransferDirection direction;
  final TransferMetadata metadata;
  final DateTime created;
  PreparedFile? source;
  PreparedChunkedSource? chunkedSource;
  TransferManifest? manifest;
  String? manifestDigest;
  int? blockSize;
  int? blockCount;
  bool manifestPending;
  final List<String?> pendingManifestHashes;
  TransferState state = TransferState.pending;
  DateTime? changed;
  DateTime? started;
  String? localPath;
  int revision = 1;
  int bytes = 0;
  bool localSaved = false;
  bool remoteConfirmed = false;
  Future<void>? finalizing;
  Uint8List? pendingCredential;
  bool get isChunked => manifestDigest != null;
  bool get busy => switch (state) {
    TransferState.pending ||
    TransferState.accepted ||
    TransferState.transferring ||
    TransferState.verifying => true,
    _ => false,
  };
  Map<String, Object?> toJson() => {
    'id': id,
    'direction': direction.name,
    'name': metadata.name,
    'size': metadata.size,
    'sha256': metadata.sha256,
    'state': state == TransferState.unconfirmed
        ? 'confirmationPending'
        : state.name,
    'revision': revision,
    'bytes': bytes,
    'localSaved': localSaved,
    'remoteConfirmed': remoteConfirmed,
    if (manifestDigest != null) 'manifestDigest': manifestDigest,
    if (blockSize != null) 'blockSize': blockSize,
    if (blockCount != null) 'blockCount': blockCount,
    if (manifestDigest != null) 'manifestPending': manifestPending,
  };
}
