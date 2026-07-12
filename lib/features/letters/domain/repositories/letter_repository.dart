import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failure.dart';
import '../entities/letter_analysis.dart';
import '../entities/letter_upload.dart';

/// Boundary to the understanding engine. Implementations must never return
/// an analysis containing an unverifiable deadline or amount — a malformed
/// engine response surfaces as [AnalysisFailure], not as a guess.
abstract interface class LetterRepository {
  Future<Either<Failure, LetterAnalysis>> analyzeLetter({
    required LetterUpload upload,
    required String explanationLanguage,
  });
}
