import 'dart:io';

import '../domain/transfer.dart';
import 'operation_store.dart';
import 'secure_recovery_store.dart';

class ManagedStorage {
  ManagedStorage(this.root, this.operations, this.secrets);
  final Directory root;
  final OperationStore operations;
  final SecureRecoveryStore secrets;

  /// Restrict owned paths before touching the filesystem; never follow a link
  /// into another tree, including an ancestor planted inside the private root.
  Future<String> resolve(String relative) async {
    final isWork = RegExp(
      r'^work-v2/[0-9a-f]{32}/(source|blocks|assembly)(/[a-zA-Z0-9.-]+)?$',
    ).hasMatch(relative);
    final isTemp = RegExp(r'^temp/(source|receive)-[a-zA-Z0-9._-]+$')
        .hasMatch(relative);
    if ((!isWork && !isTemp) ||
        relative.split('/').any((part) => part == '.' || part == '..')) {
      throw const FileSystemException('Invalid owned path');
    }
    var path = root.absolute.path;
    if (await FileSystemEntity.type(path, followLinks: false) ==
        FileSystemEntityType.link) {
      throw const FileSystemException('Linked root');
    }
    for (final part in relative.split('/')) {
      path = '$path${Platform.pathSeparator}$part';
      if (await FileSystemEntity.type(path, followLinks: false) ==
          FileSystemEntityType.link) {
        throw const FileSystemException('Linked work path');
      }
    }
    return path;
  }

  Future<String> resolvePublished(String relative) async {
    final parts = relative.split('/');
    if (parts.length != 3 ||
        parts[0] != 'received' ||
        !RegExp(r'^item-[0-9a-f]{32}$').hasMatch(parts[1]) ||
        !TransferMetadata.isValidName(parts[2])) {
      throw const FileSystemException('Invalid published path');
    }
    var path = root.absolute.path;
    if (await FileSystemEntity.type(path, followLinks: false) ==
        FileSystemEntityType.link) {
      throw const FileSystemException('Linked root');
    }
    for (final part in parts) {
      path = '$path${Platform.pathSeparator}$part';
      if (await FileSystemEntity.type(path, followLinks: false) ==
          FileSystemEntityType.link) {
        throw const FileSystemException('Linked published path');
      }
    }
    return path;
  }

  Future<Directory> createArea(String id, String kind) async {
    final relative = 'work-v2/$id/$kind';
    final path = await resolve(relative);
    await operations.recordAsset(relative, kind, operationId: id);
    return Directory(path).create(recursive: true);
  }

  Future<int> occupiedBytes() async {
    var bytes = 0;
    for (final asset in await operations.assets()) {
      final path = await resolve(asset['path_rel'] as String);
      final directory = Directory(path);
      if (!await directory.exists()) continue;
      await for (final entry in directory.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entry is File) bytes += await entry.length();
      }
    }
    return bytes;
  }

  Future<void> discard(String id, {bool expired = false}) async {
    final operation = await operations.get(id);
    if (operation == null) return;
    // Invalidate authorization before touching files; retry cleanup after crash.
    if (operation.state != 'completed') {
      await operations.setState(id, expired ? 'expired' : 'cancelled');
    }
    await secrets.delete(id);
    for (final asset in await operations.assets()) {
      if (asset['operation_id'] != id) continue;
      final relative = asset['path_rel'] as String;
      final path = await resolve(relative);
      final directory = Directory(path);
      if (await directory.exists()) await directory.delete(recursive: true);
      await operations.forgetAsset(relative);
    }
    await operations.database.execute(
      'DELETE FROM chunks WHERE operation_id=?',
      [id],
    );
  }

  Future<void> reconcile(DateTime now) async {
    await operations.interruptActive(now: now);
    for (final operation in await operations.all()) {
      if (terminalOperationStates.contains(operation.state) ||
          !now.isBefore(operation.expiresAt)) {
        await discard(
          operation.id,
          expired: !now.isBefore(operation.expiresAt),
        );
      }
    }
    for (final asset in await operations.assets()) {
      final kind = asset['kind'] as String?;
      if (kind != 'temp_source' && kind != 'temp_receive') continue;
      final relative = asset['path_rel'] as String;
      final path = await resolve(relative);
      final directory = Directory(path);
      if (await directory.exists()) await directory.delete(recursive: true);
      await operations.forgetAsset(relative);
    }
    // Orphan work-v2 records remain inspectable; unknown paths are never deleted.
    // F5 revalidates the content of each registered block before resumption.
  }
}
