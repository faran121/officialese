import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/app/app.dart';
import 'package:officialese/app/providers.dart';
import 'package:officialese/app/router.dart';
import 'package:officialese/features/reminders/presentation/controllers/reminders_controller.dart';
import 'package:officialese/features/settings/domain/entities/app_settings.dart';
import 'package:officialese/features/settings/presentation/controllers/settings_controller.dart';
import 'package:officialese/services/billing/billing_service.dart';
import 'package:officialese/services/notifications/notification_service.dart';

import '../../../letters/presentation/fixtures.dart';

Future<ProviderContainer> _pumpOnSettings(
  WidgetTester tester, {
  List<Override> overrides = const [],
}) async {
  final container = ProviderContainer(
    overrides: [
      initialSettingsProvider.overrideWithValue(
        const AppSettings(onboardingCompleted: true),
      ),
      ...overrides,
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
  container.read(routerProvider).push(AppRoutes.settings);
  await tester.pumpAndSettle();
  return container;
}

void main() {
  group('SettingsScreen', () {
    testWidgets('shows the free plan row and opens the paywall on tap', (
      tester,
    ) async {
      await _pumpOnSettings(tester);

      expect(find.text('Free plan'), findsOneWidget);
      await tester.tap(find.text('Free plan'));
      await tester.pumpAndSettle();

      expect(find.text('Upgrade to Pro'), findsOneWidget);
    });

    testWidgets('shows the Pro plan row without a tap target when subscribed', (
      tester,
    ) async {
      final billing = MockBillingService()..debugSetSubscribed(true);
      await _pumpOnSettings(
        tester,
        overrides: [billingServiceProvider.overrideWithValue(billing)],
      );

      expect(find.text('Officialese Pro'), findsOneWidget);
      expect(find.text('Free plan'), findsNothing);
    });

    testWidgets(
      'selecting a Pro-only language as a free user opens the paywall '
      'instead of switching',
      (tester) async {
        final container = await _pumpOnSettings(tester);

        await tester.tap(find.byType(DropdownButton<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Português').last);
        await tester.pumpAndSettle();

        expect(find.text('Upgrade to Pro'), findsOneWidget);
        expect(
          container.read(settingsControllerProvider).explanationLanguage,
          'en',
        );
      },
    );

    testWidgets('a Pro user can select a Pro-only language directly', (
      tester,
    ) async {
      final billing = MockBillingService()..debugSetSubscribed(true);
      final container = await _pumpOnSettings(
        tester,
        overrides: [billingServiceProvider.overrideWithValue(billing)],
      );

      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Português').last);
      await tester.pumpAndSettle();

      expect(
        container.read(settingsControllerProvider).explanationLanguage,
        'pt',
      );
    });

    testWidgets('toggling deadline reminders persists the preference', (
      tester,
    ) async {
      final container = await _pumpOnSettings(tester);

      expect(
        container.read(settingsControllerProvider).remindersEnabled,
        isTrue,
      );
      await tester.tap(find.text('Deadline reminders'));
      await tester.pumpAndSettle();

      expect(
        container.read(settingsControllerProvider).remindersEnabled,
        isFalse,
      );
    });

    testWidgets('shows the family sharing placeholder as disabled', (
      tester,
    ) async {
      await _pumpOnSettings(tester);

      final tile = tester.widget<ListTile>(
        find.widgetWithText(ListTile, 'Family sharing'),
      );
      expect(tile.enabled, isFalse);
    });

    testWidgets(
      'delete all my data asks for confirmation, then wipes reminders',
      (tester) async {
        final notifications = MockNotificationService();
        final container = await _pumpOnSettings(
          tester,
          overrides: [
            notificationServiceProvider.overrideWithValue(notifications),
          ],
        );
        await container.read(remindersControllerProvider.future);
        await container
            .read(remindersControllerProvider.notifier)
            .scheduleForLetter(
              analyzedLetterFixture(
                analysisFixture(fields: [deadlineFixture()]),
              ),
            );

        await tester.scrollUntilVisible(find.text('Delete all my data'), 200);
        await tester.tap(find.text('Delete all my data'));
        await tester.pumpAndSettle();
        expect(find.text('Delete all your data?'), findsOneWidget);

        // Dismissing keeps the reminder.
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(container.read(remindersControllerProvider).value, hasLength(1));

        await tester.tap(find.text('Delete all my data'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete everything'));
        await tester.pumpAndSettle();

        expect(container.read(remindersControllerProvider).value, isEmpty);
      },
    );
  });
}
