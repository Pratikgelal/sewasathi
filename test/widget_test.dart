import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sewasathi/app.dart';

void main() {
  testWidgets('SewaSathi app renders successfully', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: SewaSathiApp(),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}