import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/app/providers.dart';
import 'package:officialese/features/letters/presentation/controllers/letter_session_controller.dart';
import 'package:officialese/features/reminders/domain/entities/reminder.dart';
import 'package:officialese/features/reminders/presentation/controllers/reminders_controller.dart';
import 'package:officialese/features/settings/domain/entities/app_settings.dart';
import 'package:officialese/services/analytics/analytics_service.dart';
import 'package:officialese/services/notifications/notification_service.dart';

import '../../../letters/presentation/fixtures.dart';

void main() {
  (ProviderContainer, MockNotificationService) makeContainer() {
    final notifications = MockNotificationService();
    final container = ProviderContainer(
      overrides: [notificationServiceProvider.overrideWithValue(notifications)],
    );
    addTearDown(container.dispose);
    return (container, notifications);
  }

  group('RemindersController', () {
    test('schedules a reminder for a confident future deadline', () async {
      final (container, notifications) = makeContainer();
      await container.read(remindersControllerProvider.future);

      final letter = analyzedLetterFixture(
        analysisFixture(
          fields: [
            deadlineFixture(date: DateTime.now().add(const Duration(days: 14))),
          ],
        ),
      );
      await container
          .read(remindersControllerProvider.notifier)
          .scheduleForLetter(letter);

      final reminders = container.read(remindersControllerProvider).value!;
      expect(reminders, hasLength(1));
      expect(reminders.single.status, ReminderStatus.scheduled);
      expect(notifications.scheduled, hasLength(1));
      expect(notifications.scheduled.single.title, 'Deadline coming up');
      // Persisted, not just in state.
      expect(
        await container.read(reminderRepositoryProvider).loadAll(),
        hasLength(1),
      );
    });

    test('never schedules when the user has disabled reminders', () async {
      final notifications = MockNotificationService();
      final container = ProviderContainer(
        overrides: [
          notificationServiceProvider.overrideWithValue(notifications),
          initialSettingsProvider.overrideWithValue(
            const AppSettings(remindersEnabled: false),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(remindersControllerProvider.future);

      await container
          .read(remindersControllerProvider.notifier)
          .scheduleForLetter(
            analyzedLetterFixture(analysisFixture(fields: [deadlineFixture()])),
          );

      expect(container.read(remindersControllerProvider).value, isEmpty);
      expect(notifications.scheduled, isEmpty);
    });

    test('logs a reminder_scheduled analytics event', () async {
      final analytics = MockAnalyticsService();
      final container = ProviderContainer(
        overrides: [analyticsServiceProvider.overrideWithValue(analytics)],
      );
      addTearDown(container.dispose);
      await container.read(remindersControllerProvider.future);

      await container
          .read(remindersControllerProvider.notifier)
          .scheduleForLetter(
            analyzedLetterFixture(analysisFixture(fields: [deadlineFixture()])),
          );

      expect(analytics.logged.map((e) => e.$1), contains('reminder_scheduled'));
    });

    test('never schedules for a low-confidence deadline', () async {
      final (container, notifications) = makeContainer();
      await container.read(remindersControllerProvider.future);

      final letter = analyzedLetterFixture(
        analysisFixture(fields: [deadlineFixture(confidence: 0.35)]),
      );
      await container
          .read(remindersControllerProvider.notifier)
          .scheduleForLetter(letter);

      expect(container.read(remindersControllerProvider).value, isEmpty);
      expect(notifications.scheduled, isEmpty);
    });

    test('never schedules for a passed deadline or no deadline', () async {
      final (container, notifications) = makeContainer();
      await container.read(remindersControllerProvider.future);
      final controller = container.read(remindersControllerProvider.notifier);

      await controller.scheduleForLetter(
        analyzedLetterFixture(analysisFixture()),
      );
      await controller.scheduleForLetter(
        analyzedLetterFixture(
          analysisFixture(
            fields: [
              deadlineFixture(
                date: DateTime.now().subtract(const Duration(days: 3)),
              ),
            ],
          ),
        ),
      );

      expect(container.read(remindersControllerProvider).value, isEmpty);
      expect(notifications.scheduled, isEmpty);
    });

    test('re-analyzing the same letter replaces its reminder', () async {
      final (container, _) = makeContainer();
      await container.read(remindersControllerProvider.future);
      final controller = container.read(remindersControllerProvider.notifier);
      final letter = analyzedLetterFixture(
        analysisFixture(fields: [deadlineFixture()]),
      );

      await controller.scheduleForLetter(letter);
      await controller.scheduleForLetter(letter);

      expect(container.read(remindersControllerProvider).value, hasLength(1));
    });

    test(
      'cancel marks the reminder cancelled and cancels the notification',
      () async {
        final (container, notifications) = makeContainer();
        await container.read(remindersControllerProvider.future);
        final controller = container.read(remindersControllerProvider.notifier);
        final letter = analyzedLetterFixture(
          analysisFixture(fields: [deadlineFixture()]),
        );
        await controller.scheduleForLetter(letter);
        final reminder = container
            .read(remindersControllerProvider)
            .value!
            .single;

        await controller.cancel(reminder.id);

        final updated = container.read(remindersControllerProvider).value!;
        expect(updated.single.status, ReminderStatus.cancelled);
        expect(updated.single.isUpcoming, isFalse);
        expect(notifications.cancelledIds, [reminder.id.hashCode]);
      },
    );

    test(
      'deleteForLetter removes only that letter\'s reminder and cancels it',
      () async {
        final (container, notifications) = makeContainer();
        await container.read(remindersControllerProvider.future);
        final controller = container.read(remindersControllerProvider.notifier);
        final kept = analyzedLetterFixture(
          analysisFixture(fields: [deadlineFixture()]),
          id: 'letter_kept',
        );
        final removed = analyzedLetterFixture(
          analysisFixture(fields: [deadlineFixture()]),
          id: 'letter_removed',
        );
        await controller.scheduleForLetter(kept);
        await controller.scheduleForLetter(removed);

        await controller.deleteForLetter('letter_removed');

        final remaining = container.read(remindersControllerProvider).value!;
        expect(remaining, hasLength(1));
        expect(remaining.single.letterId, 'letter_kept');
        expect(
          notifications.cancelledIds,
          contains('reminder_letter_removed'.hashCode),
        );
        expect(
          await container.read(reminderRepositoryProvider).loadAll(),
          hasLength(1),
        );
      },
    );

    test(
      'deleteForLetter is a no-op when there is no matching reminder',
      () async {
        final (container, notifications) = makeContainer();
        await container.read(remindersControllerProvider.future);

        await container
            .read(remindersControllerProvider.notifier)
            .deleteForLetter('does_not_exist');

        expect(container.read(remindersControllerProvider).value, isEmpty);
        expect(notifications.cancelledIds, isEmpty);
      },
    );

    test(
      'deleteAll clears every reminder and cancels every notification',
      () async {
        final (container, notifications) = makeContainer();
        await container.read(remindersControllerProvider.future);
        final controller = container.read(remindersControllerProvider.notifier);
        await controller.scheduleForLetter(
          analyzedLetterFixture(
            analysisFixture(fields: [deadlineFixture()]),
            id: 'letter_a',
          ),
        );
        await controller.scheduleForLetter(
          analyzedLetterFixture(
            analysisFixture(fields: [deadlineFixture()]),
            id: 'letter_b',
          ),
        );

        await controller.deleteAll();

        expect(container.read(remindersControllerProvider).value, isEmpty);
        expect(notifications.cancelledIds, hasLength(2));
        expect(
          await container.read(reminderRepositoryProvider).loadAll(),
          isEmpty,
        );
      },
    );
  });

  test('a successful analysis auto-schedules its deadline reminder', () async {
    final notifications = MockNotificationService();
    final container = ProviderContainer(
      overrides: [
        notificationServiceProvider.overrideWithValue(notifications),
        letterRepositoryProvider.overrideWithValue(
          FakeLetterRepository.returning(
            analysisFixture(fields: [deadlineFixture()]),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(remindersControllerProvider.future);

    await container
        .read(letterSessionControllerProvider.notifier)
        .analyze(uploadFixture);
    // scheduleForLetter is fire-and-forget from the session controller.
    await container.read(remindersControllerProvider.future);
    await Future<void>.delayed(Duration.zero);

    expect(notifications.scheduled, hasLength(1));
  });
}
