import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failure.dart';
import '../../../letters/domain/entities/analyzed_letter.dart';
import '../entities/drafted_reply.dart';

/// Boundary to the reply-drafting engine.
abstract interface class ReplyRepository {
  Future<Either<Failure, DraftedReply>> draftReply({
    required AnalyzedLetter letter,
    required ReplyIntent intent,
  });
}
