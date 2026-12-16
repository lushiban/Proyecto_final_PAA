import 'dart:convert';

const maximumFileBytes = 50 * 1024 * 1024;
const maximumV2FileBytes = 10 * 1024 * 1024 * 1024;
const defaultV2BlockSize = 2 * 1024 * 1024;
const maximumEngineBufferBytes = 16 * 1024 * 1024;

enum TransferDirection { androidToWindows, windowsToAndroid }

enum TransferState {
  pending,
  accepted,
  transferring,
  paused,
  verifying,
  completed,
  rejected,
  expired,
  cancelled,
  failed,
  interrupted,
  unconfirmed,
}

class TransferMetadata {
  TransferMetadata({
    required this.name,
    required this.size,
    required this.sha256,
    int maxBytes = maximumFileBytes,
  }) {
    if (size < 0 || size > maxBytes) {
      throw ArgumentError.value(size, 'size', 'Outside allowed limit');
    }
    if (!isValidName(name)) {
      throw ArgumentError.value(name, 'name', 'Unsafe file name');
    }
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(sha256)) {
      throw ArgumentError.value(sha256, 'sha256', 'Expected lowercase SHA-256');
    }
  }

  final String name;
  final int size;
  final String sha256;

  static bool isValidName(String value) => _validName(value);

  static bool _validName(String value) {
    if (value.isEmpty || utf8.encode(value).length > 255) return false;
    if (value == '.' || value == '..' || value.trim() != value) return false;
    if (RegExp(r'[\\/:*?"<>|\x00-\x1f\x7f]').hasMatch(value)) return false;
    final stem = value.split('.').first.toUpperCase();
    if (RegExp(r'^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])$').hasMatch(stem)) {
      return false;
    }
    return !value.endsWith('.');
  }
}

/// Synchronous transition guards make admission atomic within one Dart isolate.
class SingleTransferCoordinator {
  final Set<String> _usedIds = {};
  String? _id;
  TransferState? _state;
  TransferMetadata? _metadata;
  TransferDirection? _direction;

  String? get id => _id;
  TransferState? get state => _state;
  TransferMetadata? get metadata => _metadata;
  TransferDirection? get direction => _direction;

  bool get busy => _state != null && !_terminal(_state!);

  bool offer(
    String id,
    TransferDirection direction,
    TransferMetadata metadata,
  ) {
    if (id.isEmpty || _usedIds.contains(id) || busy) return false;
    _usedIds.add(id);
    _id = id;
    _direction = direction;
    _metadata = metadata;
    _state = TransferState.pending;
    return true;
  }

  void accept(String id) =>
      _move(id, TransferState.pending, TransferState.accepted);
  void reject(String id) =>
      _move(id, TransferState.pending, TransferState.rejected);
  void begin(String id) =>
      _move(id, TransferState.accepted, TransferState.transferring);
  void verifying(String id) =>
      _move(id, TransferState.transferring, TransferState.verifying);
  void complete(String id) =>
      _move(id, TransferState.verifying, TransferState.completed);

  void expire(String id) {
    if (_state != TransferState.pending && _state != TransferState.accepted) {
      throw StateError('Cannot expire transfer in $_state');
    }
    _require(id);
    _state = TransferState.expired;
  }

  void cancel(String id) {
    _requireActive(id);
    _state = TransferState.cancelled;
  }

  void fail(String id) {
    _requireActive(id);
    _state = TransferState.failed;
  }

  void interrupt(String id) {
    _requireActive(id);
    _state = TransferState.interrupted;
  }

  void unconfirmed(String id) {
    _move(id, TransferState.verifying, TransferState.unconfirmed);
  }

  void _move(String id, TransferState from, TransferState to) {
    _require(id);
    if (_state != from) throw StateError('Expected $from, found $_state');
    _state = to;
  }

  void _require(String id) {
    if (_id != id) throw StateError('Unknown or stale operation');
  }

  void _requireActive(String id) {
    _require(id);
    if (_state == null || _terminal(_state!)) {
      throw StateError('Operation already terminal');
    }
  }

  static bool _terminal(TransferState value) => switch (value) {
    TransferState.completed ||
    TransferState.rejected ||
    TransferState.expired ||
    TransferState.cancelled ||
    TransferState.failed ||
    TransferState.interrupted ||
    TransferState.unconfirmed => true,
    _ => false,
  };
}
