import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/app/app.dart';
import 'package:officialese/app/providers.dart';
import 'package:officialese/core/network/network_info.dart';
import 'package:officialese/features/settings/domain/entities/app_settings.dart';

class _FakeNetworkInfo implements NetworkInfo {
  _FakeNetworkInfo({required this.connected});

  final bool connected;

  @override
  Future<bool> get isConnected async => connected;

  @override
  Stream<bool> get onConnectivityChanged => Stream.value(connected);
}

Future<ProviderContainer> _pumpHome(
  WidgetTester tester, {
  required bool connected,
}) async {
  final container = ProviderContainer(
    overrides: [
      initialSettingsProvider.overrideWithValue(
        const AppSettings(onboardingCompleted: true),
      ),
      networkInfoProvider.overrideWithValue(
        _FakeNetworkInfo(connected: connected),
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
  return container;
}

void main() {
  group('Home offline behavior', () {
    testWidgets('shows no offline banner while online', (tester) async {
      await _pumpHome(tester, connected: true);

      expect(find.textContaining("You're offline"), findsNothing);
    });

    testWidgets(
      'shows the offline banner and disables live capture when offline',
      (tester) async {
        await _pumpHome(tester, connected: false);

        expect(find.textContaining("You're offline"), findsOneWidget);

        await tester.tap(find.text('Scan a letter'));
        await tester.pumpAndSettle();

        expect(
          find.text("Not available while you're offline"),
          findsNWidgets(2),
        );
        // The bundled sample letters remain usable offline.
        expect(find.textContaining('works offline'), findsOneWidget);
      },
    );
  });
}
