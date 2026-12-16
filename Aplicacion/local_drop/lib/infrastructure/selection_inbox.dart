import 'dart:io';

import '../domain/incoming_selection.dart';
import '../domain/transfer.dart';
import 'session_service.dart';

const maximumQueueItems = 100;

class SelectionInbox {
  final Set<String> _seenImports = {};

  bool hasSeenImport(String importId) => _seenImports.contains(importId);

  IncomingSelection validateSelection(
    IncomingSelection raw, {
    required int maxFileBytes,
    bool inspectLocalFiles = true,
  }) {
    if (_seenImports.contains(raw.importId)) {
      return IncomingSelection(
        importId: raw.importId,
        origin: raw.origin,
        items: const [],
      );
    }
    _seenImports.add(raw.importId);
    if (_seenImports.length > 512) {
      _seenImports.remove(_seenImports.first);
    }

    final validated = <IncomingItem>[];
    final capped = raw.items.take(maximumQueueItems).toList();
    final overflow =
        raw.overflowCount +
        (raw.items.length > maximumQueueItems
            ? raw.items.length - maximumQueueItems
            : 0);

    for (var i = 0; i < capped.length; i++) {
      final item = capped[i];
      if (!item.valid) {
        validated.add(item);
        continue;
      }
      if (!TransferMetadata.isValidName(item.displayName)) {
        validated.add(
          IncomingItem(
            id: item.id,
            reference: item.reference,
            displayName: item.displayName,
            size: item.size,
            stagedPath: item.stagedPath,
            valid: false,
            error: 'El nombre del archivo no es seguro o excede el límite.',
          ),
        );
        continue;
      }
      if (item.size != null && (item.size! < 0 || item.size! > maxFileBytes)) {
        validated.add(
          IncomingItem(
            id: item.id,
            reference: item.reference,
            displayName: item.displayName,
            size: item.size,
            stagedPath: item.stagedPath,
            valid: false,
            error: maxFileBytes == maximumFileBytes
                ? 'El archivo supera el límite de 50 MiB del modo compatible.'
                : 'El archivo supera el límite de 10 GiB.',
          ),
        );
        continue;
      }
      final pathToCheck = item.stagedPath ?? item.reference;
      if (inspectLocalFiles && !pathToCheck.startsWith('content://')) {
        final type = FileSystemEntity.typeSync(pathToCheck, followLinks: false);
        if (type == FileSystemEntityType.notFound) {
          validated.add(
            IncomingItem(
              id: item.id,
              reference: item.reference,
              displayName: item.displayName,
              size: item.size,
              valid: false,
              error: 'El archivo ya no está disponible.',
            ),
          );
          continue;
        }
        if (type == FileSystemEntityType.directory) {
          validated.add(
            IncomingItem(
              id: item.id,
              reference: item.reference,
              displayName: item.displayName,
              valid: false,
              error: 'No se admiten carpetas en esta versión.',
            ),
          );
          continue;
        }
        if (type == FileSystemEntityType.link) {
          validated.add(
            IncomingItem(
              id: item.id,
              reference: item.reference,
              displayName: item.displayName,
              valid: false,
              error: 'No se admiten enlaces simbólicos ni accesos directos.',
            ),
          );
          continue;
        }
        try {
          final file = File(pathToCheck);
          final len = file.lengthSync();
          if (len > maxFileBytes) {
            validated.add(
              IncomingItem(
                id: item.id,
                reference: item.reference,
                displayName: item.displayName,
                size: len,
                stagedPath: item.stagedPath,
                valid: false,
                error: maxFileBytes == maximumFileBytes
                    ? 'El archivo supera el límite de 50 MiB del modo compatible.'
                    : 'El archivo supera el límite de 10 GiB.',
              ),
            );
            continue;
          }
          validated.add(
            IncomingItem(
              id: item.id,
              reference: item.reference,
              displayName: item.displayName,
              size: len,
              stagedPath: item.stagedPath,
              valid: true,
            ),
          );
        } catch (_) {
          validated.add(
            IncomingItem(
              id: item.id,
              reference: item.reference,
              displayName: item.displayName,
              valid: false,
              error: 'No se pudo leer el archivo seleccionado.',
            ),
          );
        }
      } else {
        validated.add(item);
      }
    }

    return IncomingSelection(
      importId: raw.importId,
      origin: raw.origin,
      items: validated,
      overflowCount: overflow,
    );
  }

  IncomingSelection fromNativePayload(Map<Object?, Object?> payload) {
    final importId = payload['importId'] as String? ?? randomHex(16);
    final originRaw = payload['origin'] as String? ?? 'picker';
    final origin = SelectionOrigin.values.firstWhere(
      (e) => e.name == originRaw,
      orElse: () => SelectionOrigin.picker,
    );
    final overflow = payload['overflowCount'] as int? ?? 0;
    final rawItems = payload['items'] as List<Object?>? ?? const [];
    final items = <IncomingItem>[];
    for (var i = 0; i < rawItems.length && i < maximumQueueItems; i++) {
      final map = rawItems[i];
      if (map is! Map<Object?, Object?>) continue;
      final valid = map['valid'] == true;
      final errorCode = map['errorCode'] as String?;
      items.add(
        IncomingItem(
          id: map['id'] as String? ?? randomHex(16),
          reference: map['reference'] as String? ?? '',
          displayName: map['name'] as String? ?? 'archivo',
          size: map['size'] as int?,
          stagedPath: map['stagedPath'] as String?,
          valid: valid,
          error: valid ? null : _mapNativeError(errorCode),
        ),
      );
    }
    return IncomingSelection(
      importId: importId,
      origin: origin,
      items: items,
      overflowCount:
          overflow +
          (rawItems.length > maximumQueueItems
              ? rawItems.length - maximumQueueItems
              : 0),
    );
  }

  static String _mapNativeError(String? code) => switch (code) {
    'directory_not_supported' => 'No se admiten carpetas en esta versión.',
    'link_not_supported' =>
      'No se admiten enlaces simbólicos ni accesos directos.',
    'virtual_file_not_supported' =>
      'Este archivo virtual o remoto no está disponible localmente.',
    'provider_unavailable' =>
      'El proveedor no permitió leer el archivo; vuelve a compartirlo.',
    're_share_required' =>
      'La importación se interrumpió; vuelve a compartir el elemento.',
    'insufficient_storage' =>
      'No hay espacio suficiente para importar el elemento.',
    'too_large' => 'El archivo supera el límite permitido de 10 GiB.',
    'limit_exceeded' => 'Se superó el límite de 100 elementos por selección.',
    _ => 'No se pudo importar este elemento.',
  };
}
