import 'package:flutter_test/flutter_test.dart';
import 'package:auramusic/main.dart';

void main() {
  testWidgets('AuraMusicApp smoke test', (WidgetTester tester) async {
    expect(const AuraMusicApp(), isNotNull);
  });
}
