import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/app/app.dart';

void main() {
  testWidgets(
    'app builds against mock-first provider defaults and shows home',
    (tester) async {
      await tester.pumpWidget(const ProviderScope(child: OfficialeseApp()));
      await tester.pumpAndSettle();

      expect(find.text('Scan a letter'), findsOneWidget);
    },
  );
}
