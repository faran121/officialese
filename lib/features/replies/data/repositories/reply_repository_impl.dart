import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failure.dart';
import '../../../letters/domain/entities/analyzed_letter.dart';
import '../../domain/entities/drafted_reply.dart';
import '../../domain/repositories/reply_repository.dart';
import '../datasources/reply_engine_data_source.dart';
import '../models/drafted_reply_dto.dart';

/// Parses and validates whatever the engine returns; malformed output
/// degrades to the cautious failure. The DraftReply use case then enforces
/// the original-language rule on top. Works identically over the mock engine
/// and the future Edge Function transport.
class ReplyRepositoryImpl implements ReplyRepository {
  const ReplyRepositoryImpl(this._dataSource);

  final ReplyEngineDataSource _dataSource;

  @override
  Future<Either<Failure, DraftedReply>> draftReply({
    required AnalyzedLetter letter,
    required ReplyIntent intent,
  }) async {
    try {
      final raw = await _dataSource.draftReply(letter: letter, intent: intent);
      final dto = DraftedReplyDto.fromModelOutput(raw);
      return Right(dto.toEntity(letterId: letter.id, intent: intent));
    } on MalformedReplyException {
      return const Left(
        AnalysisFailure(
          "We couldn't draft this reply. Please write your reply manually "
          'or ask someone you trust for help.',
        ),
      );
    }
  }
}
