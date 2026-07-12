import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failure.dart';
import '../../../letters/domain/entities/analyzed_letter.dart';
import '../entities/drafted_reply.dart';
import '../repositories/reply_repository.dart';

/// Drafts a reply and enforces the Phase 4 invariant on whatever the engine
/// returned: the reply is written in the ORIGINAL letter's language, never
/// the explanation language. A violation degrades to the cautious failure —
/// a reply the issuing body can't read must never reach the user as "ready".
class DraftReply {
  const DraftReply(this._repository);

  final ReplyRepository _repository;

  Future<Either<Failure, DraftedReply>> call({
    required AnalyzedLetter letter,
    required ReplyIntent intent,
  }) async {
    final result = await _repository.draftReply(letter: letter, intent: intent);

    return result.flatMap((reply) {
      if (reply.replyLanguage != letter.analysis.originalLanguage) {
        return const Left(
          AnalysisFailure(
            "We couldn't draft this reply in the letter's own language. "
            'Please write your reply manually or ask someone you trust '
            'for help.',
          ),
        );
      }
      if (reply.content.trim().isEmpty) {
        return const Left(
          AnalysisFailure(
            "We couldn't draft this reply. Please write your reply "
            'manually or ask someone you trust for help.',
          ),
        );
      }
      return Right(reply);
    });
  }
}
