import 'package:alpr_demo/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('home screen shows the live, gallery and quickstart cards', (tester) async {
    await tester.pumpWidget(const AlprDemoApp());
    expect(find.text('Live camera'), findsOneWidget);
    expect(find.text('Gallery'), findsOneWidget);
    expect(find.text('Quickstart'), findsOneWidget);
  });
}
