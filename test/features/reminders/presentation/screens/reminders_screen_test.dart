import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/app/providers.dart';
import 'package:officialese/app/theme.dart';
import 'package:officialese/features/reminders/presentation/controllers/reminders_controller.dart';
import 'package:officialese/features/reminders/presentation/screens/reminders_screen.dart';

import '../../../letters/presentation/fixtures.dart';

Future<ProviderContainer> _pump(WidgetTester tester) async {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light(highContrast: false),
        home: const RemindersScreen(),
      ),
    ),
  );
  return container;
}

void main() {
  group('RemindersScreen', () {
    testWidgets('shows the empty state when nothing is scheduled', (
      tester,
    ) async {
      await _pump(tester);
      await tester.pumpAndSettle();

      expect(find.text('No upcoming deadlines'), findsOneWidget);
    });

    testWidgets('lists upcoming reminders and cancels on tap', (tester) async {
      final container = await _pump(tester);
      await container.read(remindersControllerProvider.future);
      await container
          .read(remindersControllerProvider.notifier)
          .scheduleForLetter(
            analyzedLetterFixture(
              analysisFixture(
                fields: [
                  deadlineFixture(
                    date: DateTime.now().add(const Duration(days: 14)),
                  ),
                ],
              ),
            ),
          );
      await tester.pumpAndSettle();

      expect(find.text('Finanzamt Musterstadt'), findsOneWidget);
      expect(find.textContaining('days left'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.notifications_off_outlined));
      await tester.pumpAndSettle();

      expect(find.text('No upcoming deadlines'), findsOneWidget);
      // Cancelled, not deleted: the record survives for the timeline/audit.
      expect(
        await container.read(reminderRepositoryProvider).loadAll(),
        hasLength(1),
      );
    });
  });
}
