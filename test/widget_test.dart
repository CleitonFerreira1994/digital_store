import 'package:flutter_test/flutter_test.dart';
import 'package:digital_store/main.dart';

void main() {
  testWidgets('DigitalStore renders Produtos tab', (WidgetTester tester) async {
    await tester.pumpWidget(const DigitalStoreApp());
    expect(find.text('DigitalStore — Produtos'), findsOneWidget);
  });
}
