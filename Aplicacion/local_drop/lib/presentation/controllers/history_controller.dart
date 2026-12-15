import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../../domain/app_failure.dart';
import '../../infrastructure/history_store.dart';

class HistoryController extends ChangeNotifier {
  HistoryController(this.store);
  final HistoryStore store;
  List<TransferRecord> records = [];
  bool loading = false;
  bool _disposed = false;
  AppFailure? failure;
  Future<void>? _pending;

  Future<void> reload() =>
      _pending ??= _reload().whenComplete(() => _pending = null);

  Future<void> _reload() async {
    if (_disposed) return;
    loading = true;
    failure = null;
    notifyListeners();
    try {
      final result = await store.recent();
      if (!_disposed) records = result;
    } catch (error) {
      if (!_disposed) failure = AppFailure.from(error);
    } finally {
      loading = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<bool> export(TransferRecord record) async {
    final path = record.localPath;
    if (path == null || !await File(path).exists()) {
      throw const AppFailure(
        'file_missing',
        'El archivo guardado ya no está disponible.',
      );
    }
    if (!FilePicker.supportsSaveFileFromStream) {
      throw const AppFailure(
        'export_unavailable',
        'Este sistema no permite exportar el archivo.',
      );
    }
    final result = await FilePicker.saveFileFromStream(
      fileName: record.name,
      data: File(path).openRead().map(Uint8List.fromList),
    );
    return result != null;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
