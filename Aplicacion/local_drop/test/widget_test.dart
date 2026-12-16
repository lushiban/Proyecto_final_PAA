import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/main.dart';
import 'package:flutter/material.dart';
import 'package:local_drop/app_runtime.dart';

import 'dart:io';

void main() {
  testWidgets('L-AC-11: three MVP views are reachable', (tester) async {
    final root = await tester.runAsync(
      () => Directory.systemTemp.createTemp('localdrop-widget-'),
    );
    final runtime = (await tester.runAsync(
      () => AppRuntime.open(root: root!, isWindows: false),
    ))!;
    addTearDown(() async {
      runtime.dispose();
      await root!.delete(recursive: true);
    });
    await tester.pumpWidget(LocalDropApp(runtime: runtime));
    await tester.pumpAndSettle();
    expect(find.text('Dispositivos'), findsWidgets);
    expect(find.text('Transferencias'), findsOneWidget);
    expect(find.text('Historial'), findsOneWidget);
    await tester.tap(find.text('Transferencias'));
    await tester.pumpAndSettle();
    expect(find.text('Elegir un archivo (hasta 10 GiB)'), findsOneWidget);
    runtime.connection.setCompatibility(true);
    await tester.pumpAndSettle();
    expect(find.text('Elegir un archivo (0–50 MiB)'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
