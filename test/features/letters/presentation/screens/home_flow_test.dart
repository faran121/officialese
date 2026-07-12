import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/app/app.dart';
import 'package:officialese/app/providers.dart';
import 'package:officialese/features/settings/domain/entities/app_settings.dart';

/// End-to-end widget flow over the real mock engine and bundled assets:
/// Home -> scan sheet -> sample picker -> verdict -> back home with the
/// letter in the recent list. This should already feel like a complete
/// product, which is exactly what this test asserts.
void main() {
  testWidgets('scan a sample letter end to end', (tester) async {
    final container = ProviderContainer(
      overrides: [
        initialSettingsProvider.overrideWithValue(
          const AppSettings(onboardingCompleted: true),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const OfficialeseApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Home: empty recent list, big scan entry point.
    expect(find.text('Scan a letter'), findsOneWidget);
    expect(find.text('Letters you scan will appear here.'), findsOneWidget);

    await tester.tap(find.text('Scan a letter'));
    await tester.pumpAndSettle();

    // Capture sheet: live capture honestly disabled in mock mode, sample
    // letters available.
    expect(find.text('Take a photo'), findsOneWidget);
    expect(
      find.text('Available once the live backend is set up'),
      findsNWidgets(2),
    );
    await tester.tap(find.text('Try a sample letter'));
    await tester.pumpAndSettle();

    // Sample picker lists the seed set from the bundled manifest.
    expect(find.text('Sample letters'), findsOneWidget);
    final trafficFine = find.text('Traffic fine');
    await tester.scrollUntilVisible(trafficFine, 200);
    await tester.tap(trafficFine);
    await tester.pumpAndSettle();

    // Verdict, led by the calm banner, with snippet-backed deadline.
    expect(find.text('Action needed — not urgent'), findsOneWidget);
    expect(find.text('From your letter'), findsWidgets);
    // The disclaimer footer closes the scrolling result body.
    final disclaimer = find.textContaining('not legal or tax advice');
    await tester.scrollUntilVisible(disclaimer, 300);
    expect(disclaimer, findsOneWidget);

    // Back on home, the letter is in the recent list.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('City Transport Authority'), findsOneWidget);
  });
}
