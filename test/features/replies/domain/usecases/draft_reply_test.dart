import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:officialese/core/errors/failure.dart';
import 'package:officialese/features/letters/domain/entities/analyzed_letter.dart';
import 'package:officialese/features/replies/domain/entities/drafted_reply.dart';
import 'package:officialese/features/replies/domain/repositories/reply_repository.dart';
import 'package:officialese/features/replies/domain/usecases/draft_reply.dart';

import '../../../letters/presentation/fixtures.dart';

class _StubReplyRepository implements ReplyRepository {
  _StubReplyRepository(this._reply);

  final DraftedReply _reply;

  @override
  Future<Either<Failure, DraftedReply>> draftReply({
    required AnalyzedLetter letter,
    required ReplyIntent intent,
  }) async => Right(_reply);
}

DraftedReply _reply({required String language, String content = 'body text'}) {
  return DraftedReply(
    letterId: 'letter_1',
    replyLanguage: language,
    intent: ReplyIntent.confirmReceipt,
    content: content,
  );
}

// analysisFixture is originalLanguage 'de'.
final _letter = analyzedLetterFixture(analysisFixture());

void main() {
  group('DraftReply', () {
    test('passes a reply written in the original language', () async {
      final useCase = DraftReply(_StubReplyRepository(_reply(language: 'de')));
      final result = await useCase(
        letter: _letter,
        intent: ReplyIntent.confirmReceipt,
      );
      expect(result.isRight(), isTrue);
    });

    test(
      'REJECTS a reply in the wrong language (explanation != original)',
      () async {
        // The reader's explanation language is English, but the letter is
        // German — a reply drafted in English would be unusable.
        final useCase = DraftReply(
          _StubReplyRepository(_reply(language: 'en')),
        );
        final result = await useCase(
          letter: _letter,
          intent: ReplyIntent.confirmReceipt,
        );
        result.fold(
          (failure) => expect(failure, isA<AnalysisFailure>()),
          (_) => fail('a reply the sender cannot read must never be ready'),
        );
      },
    );

    test('REJECTS an empty reply body', () async {
      final useCase = DraftReply(
        _StubReplyRepository(_reply(language: 'de', content: '   ')),
      );
      final result = await useCase(
        letter: _letter,
        intent: ReplyIntent.confirmReceipt,
      );
      expect(result.isLeft(), isTrue);
    });
  });
}
