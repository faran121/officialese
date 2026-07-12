import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/features/letters/domain/entities/analyzed_letter.dart';
import 'package:officialese/features/replies/data/datasources/mock_reply_engine.dart';
import 'package:officialese/features/replies/data/datasources/reply_engine_data_source.dart';
import 'package:officialese/features/replies/data/repositories/reply_repository_impl.dart';
import 'package:officialese/features/replies/domain/entities/drafted_reply.dart';
import 'package:officialese/features/replies/domain/usecases/draft_reply.dart';

import '../../../letters/presentation/fixtures.dart';

class _CannedDataSource implements ReplyEngineDataSource {
  _CannedDataSource(this.response);
  final String response;
  @override
  Future<String> draftReply({
    required AnalyzedLetter letter,
    required ReplyIntent intent,
  }) async => response;
}

AnalyzedLetter _letterIn(String language) =>
    analyzedLetterFixture(analysisFixture(originalLanguage: language));

void main() {
  group('ReplyRepositoryImpl over MockReplyEngine', () {
    // The engine must draft in the LETTER's original language, whichever it
    // is — the whole point of Phase 4. Run the full draft path through the
    // use case (which enforces the language match) for every seed language.
    for (final language in ['de', 'en', 'es', 'fr', 'ur']) {
      test('drafts in $language for a $language letter', () async {
        final useCase = DraftReply(
          const ReplyRepositoryImpl(MockReplyEngine()),
        );
        final result = await useCase(
          letter: _letterIn(language),
          intent: ReplyIntent.provideRequestedDocument,
        );

        result.fold(
          (failure) => fail('$language draft failed: ${failure.message}'),
          (reply) {
            expect(reply.replyLanguage, language);
            expect(reply.content.trim(), isNotEmpty);
          },
        );
      });
    }

    test('degrades malformed engine output to a cautious failure', () async {
      final repo = ReplyRepositoryImpl(
        _CannedDataSource('Sorry, I could not draft this.'),
      );
      final result = await repo.draftReply(
        letter: _letterIn('de'),
        intent: ReplyIntent.confirmReceipt,
      );
      result.fold(
        (failure) => expect(failure.message, contains("couldn't draft")),
        (_) => fail('expected Left'),
      );
    });
  });
}
