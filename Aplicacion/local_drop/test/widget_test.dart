import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/main.dart';

void main() {
  testWidgets('L-AC-11: three MVP views are reachable', (tester) async {
    await tester.pumpWidget(const LocalDropApp());
    await tester.pumpAndSettle();
    expect(find.text('Conexión'), findsOneWidget);
    expect(find.text('Transferencia'), findsOneWidget);
    expect(find.text('Historial'), findsOneWidget);
    await tester.tap(find.text('Transferencia'));
    await tester.pumpAndSettle();
    expect(find.text('Elegir un archivo (0–50 MiB)'), findsOneWidget);
  });
}
