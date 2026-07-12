import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:officialese/app/app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('app launches to onboarding against mock providers', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: OfficialeseApp()));
    await tester.pumpAndSettle();

    expect(find.text('Officialese'), findsOneWidget);
  });
}
