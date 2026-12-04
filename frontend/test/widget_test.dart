import 'package:flutter_test/flutter_test.dart';
import 'package:movie_booking_app/main.dart';

void main() {
  testWidgets('App starts', (WidgetTester tester) async {
    await tester.pumpWidget(const MovieApp());
    expect(find.text('Now Showing'), findsOneWidget);
  });
}