import 'package:flutter/services.dart';

import '../domain/app_failure.dart';
import 'database_worker.dart';
import 'operation_store.dart';

class StorageBudget {
  StorageBudget(this.operations, this.root, {this.freeBytes});
  final OperationStore operations;
  final String root;
  final Future<int> Function()? freeBytes;
  static const margin = 512 * 1024 * 1024;
  Future<int> available() async {
    final value =
        await (freeBytes?.call() ??
            const MethodChannel('localdrop/storage')
                .invokeMethod<int>('freeBytes', {'path': root}));
    if (value == null || value < 0) {
      throw const AppFailure(
        'storage_unavailable',
        'No se pudo comprobar el espacio disponible.',
      );
    }
    return value;
  }

  Future<void> reserve(
    String id,
    int pendingBytes, {
    bool receiver = true,
  }) async {
    if (pendingBytes < 0 || pendingBytes > 10 * 1024 * 1024 * 1024) {
      throw ArgumentError('Invalid reservation');
    }
    final needed = pendingBytes * (receiver ? 2 : 1);
    final free = await available();
    final result = await operations.database.transaction([
      DbStatement(
        '''UPDATE operations SET reserved_bytes=? WHERE id=? AND state NOT IN ('completed','cancelled','expired','failed','rejected')
        AND ? >= ? + ? + (SELECT COALESCE(SUM(reserved_bytes),0) FROM operations WHERE id<>?)''',
        [needed, id, free, needed, margin, id],
      ),
      const DbStatement('SELECT changes() AS changed', [], true),
    ]);
    if (result.last.single['changed'] != 1) {
      throw const AppFailure(
        'insufficient_storage',
        'No hay espacio suficiente. Libera almacenamiento o descarta una operación pendiente.',
      );
    }
  }
}
