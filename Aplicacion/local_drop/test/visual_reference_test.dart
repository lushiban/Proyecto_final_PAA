import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/app.dart';
import 'package:local_drop/app_runtime.dart';

void main() {
  for (final width in [360.0, 1280.0]) {
    testWidgets('F1 visual reference and keyboard at $width', (tester) async {
      final root = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('localdrop-visual-'),
      ))!;
      final runtime = (await tester.runAsync(
        () => AppRuntime.open(root: root, isWindows: false),
      ))!;
      addTearDown(() async {
        runtime.dispose();
        await root.delete(recursive: true);
      });
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(LocalDropApp(runtime: runtime));
      await tester.pumpAndSettle();
      // Rasterized references were reviewed on Windows with the pinned SDK.
      // Keep semantic/layout checks portable; compare pixels on that renderer.
      // The Windows CI job runs this file explicitly, so this is never an
      // unexecuted visual gate on the supported reference platform.
      if (Platform.isWindows) {
        await expectLater(
          find.byType(Scaffold),
          matchesGoldenFile('goldens/devices_${width.toInt()}.png'),
        );
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(FocusManager.instance.primaryFocus, isNotNull);
      expect(FocusManager.instance.primaryFocus!.context, isNotNull);
      final semantics = tester.ensureSemantics();
      expect(find.bySemanticsLabel(RegExp('Dispositivos')), findsWidgets);
      semantics.dispose();
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
