import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import '../domain/incoming_selection.dart';
import 'selection_inbox.dart';

class OsIntegrationBridge {
  OsIntegrationBridge({
    required this.isWindows,
    required this.isAndroid,
    required this.inbox,
    MethodChannel? shareChannel,
    EventChannel? shareEvents,
    MethodChannel? shellChannel,
  }) : _shareChannel = shareChannel ?? const MethodChannel('localdrop/share'),
       _shareEvents =
           shareEvents ?? const EventChannel('localdrop/share_events'),
       _shellChannel = shellChannel ?? const MethodChannel('localdrop/shell');

  final bool isWindows;
  final bool isAndroid;
  final SelectionInbox inbox;
  final MethodChannel _shareChannel;
  final EventChannel _shareEvents;
  final MethodChannel _shellChannel;
  StreamSubscription<dynamic>? _androidSub;
  void Function(IncomingSelection selection)? _onSelection;
  void Function()? _onInterruptedImport;

  Future<void> start({
    required void Function(IncomingSelection selection) onSelection,
    void Function()? onInterruptedImport,
  }) async {
    _onSelection = onSelection;
    _onInterruptedImport = onInterruptedImport;

    if (isAndroid) {
      try {
        final interrupted = await _shareChannel.invokeMethod<bool>(
          'takeInterruptedNotice',
        );
        if (interrupted == true) {
          _onInterruptedImport?.call();
        }
        final initial = await _shareChannel.invokeMapMethod<Object?, Object?>(
          'takeInitialSelection',
        );
        if (initial != null) {
          _onSelection?.call(inbox.fromNativePayload(initial));
        }
        _androidSub = _shareEvents.receiveBroadcastStream().listen((event) {
          if (event is Map<Object?, Object?>) {
            _onSelection?.call(inbox.fromNativePayload(event));
          }
        }, onError: (_) {});
      } on MissingPluginException {
        // Headless test runners omit platform channels unless mocked.
      }
    }

    if (isWindows) {
      _shellChannel.setMethodCallHandler((call) async {
        if (call.method == 'onIncomingSelection' &&
            call.arguments is Map<Object?, Object?>) {
          _onSelection?.call(
            inbox.fromNativePayload(call.arguments as Map<Object?, Object?>),
          );
        }
      });
      try {
        final initial = await _shellChannel.invokeMapMethod<Object?, Object?>(
          'takeInitialSelection',
        );
        if (initial != null) {
          _onSelection?.call(inbox.fromNativePayload(initial));
        }
      } on MissingPluginException {
        // Headless test runners omit platform channels unless mocked.
      }
    }
  }

  Future<bool> showInExplorer(String path) async {
    if (!isWindows || !await File(path).exists()) return false;
    try {
      return await _shellChannel.invokeMethod<bool>('showInExplorer', {
            'path': path,
          }) ??
          false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> isSendToRegistered() async {
    if (!isWindows) return false;
    try {
      return await _shellChannel.invokeMethod<bool>('isSendToRegistered') ??
          false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> registerSendTo() async {
    if (!isWindows) return false;
    return await _shellChannel.invokeMethod<bool>('registerSendTo') ?? false;
  }

  Future<bool> unregisterSendTo() async {
    if (!isWindows) return false;
    return await _shellChannel.invokeMethod<bool>('unregisterSendTo') ?? false;
  }

  void dispose() {
    unawaited(_androidSub?.cancel());
    if (isWindows) {
      _shellChannel.setMethodCallHandler(null);
    }
  }
}
