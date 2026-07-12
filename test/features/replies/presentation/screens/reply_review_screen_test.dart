import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/app/providers.dart';
import 'package:officialese/app/theme.dart';
import 'package:fpdart/fpdart.dart';
import 'package:officialese/core/errors/failure.dart';
import 'package:officialese/features/letters/domain/entities/analyzed_letter.dart';
import 'package:officialese/features/replies/domain/entities/drafted_reply.dart';
import 'package:officialese/features/replies/domain/repositories/reply_repository.dart';
import 'package:officialese/features/replies/presentation/screens/reply_review_screen.dart';

import '../../../letters/presentation/fixtures.dart';

class _FailingReplyRepository implements ReplyRepository {
  @override
  Future<Either<Failure, DraftedReply>> draftReply({
    required AnalyzedLetter letter,
    required ReplyIntent intent,
  }) async => const Left(
    AnalysisFailure(
      "We couldn't draft this reply. Please write your reply manually or "
      'ask someone you trust for help.',
    ),
  );
}

Future<ProviderContainer> _pump(WidgetTester tester) async {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light(highContrast: false),
        // Letter's original language is German (analysisFixture default).
        home: ReplyReviewScreen(
          letter: analyzedLetterFixture(analysisFixture()),
        ),
      ),
    ),
  );
  return container;
}

void main() {
  group('ReplyReviewScreen', () {
    testWidgets('drafts in the original language and shows the '
        '"you send this yourself" pattern', (tester) async {
      await _pump(tester);
      await tester.pumpAndSettle();

      // Pick an intent -> draft appears in the letter's original language.
      await tester.tap(find.text('Confirm receipt'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining("Deutsch — the letter's own language"),
        findsOneWidget,
      );
      expect(
        find.textContaining('Officialese never sends anything'),
        findsOneWidget,
      );
      // The German draft body is in the editable field.
      expect(
        find.textContaining('Sehr geehrte Damen und Herren'),
        findsOneWidget,
      );
      // No auto-send control exists.
      expect(find.text('Send'), findsNothing);
    });

    testWidgets('copy places the reply on the clipboard and never sends', (
      tester,
    ) async {
      // Capture clipboard writes; assert nothing tries to send.
      final clipboardWrites = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            clipboardWrites.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await _pump(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Provide the requested document'));
      await tester.pumpAndSettle();

      final copyButton = find.widgetWithText(OutlinedButton, 'Copy');
      await tester.ensureVisible(copyButton);
      await tester.pumpAndSettle();
      await tester.tap(copyButton);
      await tester.pumpAndSettle();

      expect(clipboardWrites, hasLength(1));
      expect(clipboardWrites.single, contains('Sehr geehrte'));
      expect(find.text('Reply copied'), findsOneWidget);
    });

    testWidgets('shows the cautious error when drafting fails', (tester) async {
      final container = ProviderContainer(
        overrides: [
          replyRepositoryProvider.overrideWithValue(_FailingReplyRepository()),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light(highContrast: false),
            home: ReplyReviewScreen(
              letter: analyzedLetterFixture(analysisFixture()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Confirm receipt'));
      await tester.pumpAndSettle();

      expect(find.textContaining("couldn't draft"), findsOneWidget);
    });
  });
}
