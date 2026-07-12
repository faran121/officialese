import '../../../letters/domain/entities/analyzed_letter.dart';
import '../../domain/entities/drafted_reply.dart';

/// Boundary to the reply engine's transport. Returns the engine's raw
/// response text (the model's JSON) for the caller to parse and validate.
abstract interface class ReplyEngineDataSource {
  Future<String> draftReply({
    required AnalyzedLetter letter,
    required ReplyIntent intent,
  });
}
