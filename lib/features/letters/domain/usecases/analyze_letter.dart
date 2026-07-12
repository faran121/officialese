import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failure.dart';
import '../entities/letter_analysis.dart';
import '../entities/letter_upload.dart';
import '../repositories/letter_repository.dart';

/// Analyzes one letter and enforces the domain's safety invariants on the
/// result, regardless of which repository implementation produced it:
///
/// 1. Every extracted deadline/amount carries a non-empty source snippet
///    (the entity type already guarantees the field exists; this guards
///    against blank snippets slipping through a mapper).
/// 2. High-stakes categories always recommend professional consultation.
///
/// A violation is a defective engine response, so it degrades to
/// [AnalysisFailure] — the cautious "we couldn't fully process this" path —
/// rather than presenting an unverifiable result.
class AnalyzeLetter {
  const AnalyzeLetter(this._repository);

  final LetterRepository _repository;

  Future<Either<Failure, LetterAnalysis>> call({
    required LetterUpload upload,
    required String explanationLanguage,
  }) async {
    final result = await _repository.analyzeLetter(
      upload: upload,
      explanationLanguage: explanationLanguage,
    );

    return result.flatMap(_enforceInvariants);
  }

  Either<Failure, LetterAnalysis> _enforceInvariants(LetterAnalysis analysis) {
    final hasBlankSnippet = analysis.extractedFields.any(
      (field) => field.sourceSnippet.trim().isEmpty,
    );
    if (hasBlankSnippet) {
      return const Left(
        AnalysisFailure(
          'The letter could not be fully processed: an extracted value had '
          'no verifiable source in the letter.',
        ),
      );
    }

    if (analysis.category.isHighStakes &&
        !analysis.professionalConsultationRecommended) {
      return const Left(
        AnalysisFailure(
          'The letter could not be fully processed: a high-stakes letter '
          'was missing the professional-consultation recommendation.',
        ),
      );
    }

    return Right(analysis);
  }
}
