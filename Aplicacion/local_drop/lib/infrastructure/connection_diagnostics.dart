import 'dart:collection';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:flutter/foundation.dart';

/// Immutable, secret-free diagnostic entry for chronological correlation across
/// Windows and Android without persisting sensitive credentials or file paths.
class DiagnosticEvent {
  const DiagnosticEvent({
    required this.timestamp,
    required this.platform,
    required this.component,
    required this.operation,
    this.code,
    this.durationMs,
    this.fromState,
    this.toState,
    this.diagnosticId,
    this.detail,
  });

  final DateTime timestamp;
  final String platform;
  final String component;
  final String operation;
  final String? code;
  final int? durationMs;
  final String? fromState;
  final String? toState;
  final String? diagnosticId;
  final String? detail;

  Map<String, Object?> toJson() => {
    'ts': timestamp.toUtc().toIso8601String(),
    'platform': platform,
    'component': component,
    'op': operation,
    if (code != null) 'code': code,
    if (durationMs != null) 'ms': durationMs,
    if (fromState != null) 'from': fromState,
    if (toState != null) 'to': toState,
    if (diagnosticId != null) 'id': diagnosticId,
    if (detail != null) 'detail': detail,
  };
}

class ConnectionDiagnostics {
  ConnectionDiagnostics({
    String? platform,
    DateTime Function()? clock,
    this.maxEntries = 100,
    this.emitToLog = true,
  }) : platform = platform ?? _currentPlatform(),
       _clock = clock ?? DateTime.now;

  static final ConnectionDiagnostics shared = ConnectionDiagnostics();

  static final RegExp _longHex = RegExp(r'[0-9a-fA-F]{32,}');
  static final RegExp _pemHeader = RegExp(r'-----BEGIN [A-Z0-9 ]+-----');
  static final RegExp _windowsPath = RegExp(r'[A-Za-z]:\\[^\s]+');
  static final RegExp _unixPath = RegExp(
    r'/(?:Users|home|data|storage|var|tmp|private)/[^\s]+',
  );
  static final RegExp _qrTokenField = RegExp(r'"t"\s*:\s*"[^"]*"');

  final String platform;
  final DateTime Function() _clock;
  final int maxEntries;
  final bool emitToLog;
  final ListQueue<DiagnosticEvent> _entries = ListQueue<DiagnosticEvent>();

  List<DiagnosticEvent> get recent => List.unmodifiable(_entries);

  static String _currentPlatform() {
    if (Platform.isWindows) return 'windows';
    if (Platform.isAndroid) return 'android';
    return Platform.operatingSystem;
  }

  static String? sanitize(String? value, {int maxLength = 80}) {
    if (value == null || value.isEmpty) return null;
    if (_pemHeader.hasMatch(value) ||
        _qrTokenField.hasMatch(value) ||
        _longHex.hasMatch(value) ||
        _windowsPath.hasMatch(value) ||
        _unixPath.hasMatch(value)) {
      return '[redacted]';
    }
    final cleaned = value.replaceAll(RegExp(r'[\r\n\t]+'), ' ').trim();
    if (cleaned.isEmpty) return null;
    return cleaned.length <= maxLength
        ? cleaned
        : cleaned.substring(0, maxLength);
  }

  /// Keeps only a short non-sensitive prefix (8 chars) for correlation when an
  /// identifier is long, never emitting a full 128/256-bit token.
  static String? sanitizeId(String? value) {
    if (value == null || value.isEmpty) return null;
    if (_longHex.hasMatch(value)) {
      return '[redacted]';
    }
    return sanitize(value, maxLength: 24);
  }

  void record({
    required String component,
    required String operation,
    String? code,
    int? durationMs,
    String? fromState,
    String? toState,
    String? diagnosticId,
    String? detail,
  }) {
    final event = DiagnosticEvent(
      timestamp: _clock().toUtc(),
      platform: platform,
      component: sanitize(component, maxLength: 32) ?? 'unknown',
      operation: sanitize(operation, maxLength: 32) ?? 'unknown',
      code: sanitize(code, maxLength: 40),
      durationMs: durationMs,
      fromState: sanitize(fromState, maxLength: 40),
      toState: sanitize(toState, maxLength: 40),
      diagnosticId: sanitizeId(diagnosticId),
      detail: sanitize(detail, maxLength: 96),
    );
    while (_entries.length >= maxEntries && _entries.isNotEmpty) {
      _entries.removeFirst();
    }
    if (maxEntries > 0) _entries.addLast(event);
    if (emitToLog) {
      final line = jsonEncode(event.toJson());
      developer.log(line, name: 'localdrop.conn');
      if (kDebugMode && Platform.isAndroid) {
        debugPrint('[LocalDropDiag] $line');
      }
    }
  }
}
