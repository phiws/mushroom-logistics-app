import 'package:flutter_test/flutter_test.dart';
import 'package:logistik_beruang_merah/main.dart';

void main() {
  testWidgets('Smoke test aplikasi logistik', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.byType(MyApp), findsOneWidget);
  });
}
