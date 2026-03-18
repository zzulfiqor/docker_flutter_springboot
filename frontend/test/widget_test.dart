import 'package:flutter_test/flutter_test.dart';
import 'package:product_app/main.dart';

void main() {
  testWidgets('App renders ProductListPage title', (tester) async {
    await tester.pumpWidget(const ProductApp());
    expect(find.text('Products'), findsOneWidget);
  });
}
