import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/main.dart';
import 'package:local_drop/app_runtime.dart';

import 'dart:io';

void main() {
  late Directory root;
  late AppRuntime runtime;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('localdrop-layout-');
    runtime = await AppRuntime.open(root: root, isWindows: false);
  });
  tearDown(() async {
    runtime.dispose();
    await root.delete(recursive: true);
  });
  for (final width in [360.0, 839.0, 840.0, 1280.0]) {
    testWidgets('F1 adaptive navigation at $width and 200% text', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(LocalDropApp(runtime: runtime));
      await tester.pumpAndSettle();
      expect(find.text('Dispositivos'), findsWidgets);
      expect(
        find.byType(width < 840 ? NavigationBar : NavigationRail),
        findsOneWidget,
      );
      await tester.tap(find.text('Transferencias').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('(P1)'), findsNothing);
      await tester.runAsync(() async {
        await tester.tap(find.text('Historial').last);
        await runtime.history.reload();
      });
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.runAsync(runtime.history.reload);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
