import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/failure.dart';
import '../../domain/entities/letter_analysis.dart';
import '../../domain/entities/letter_upload.dart';
import '../../domain/repositories/letter_repository.dart';
import '../datasources/letter_analysis_data_source.dart';
import '../models/letter_analysis_dto.dart';

/// Parses and validates whatever the data source returns; a malformed
/// response degrades to the cautious [AnalysisFailure] path, never to a
/// partially-accepted or repaired result. Works identically over the mock
/// engine and the future real Edge Function transport.
class LetterRepositoryImpl implements LetterRepository {
  const LetterRepositoryImpl(this._dataSource);

  final LetterAnalysisDataSource _dataSource;

  @override
  Future<Either<Failure, LetterAnalysis>> analyzeLetter({
    required LetterUpload upload,
    required String explanationLanguage,
  }) async {
    final String raw;
    try {
      raw = await _dataSource.analyzeLetter(
        letterId: upload.id,
        explanationLanguage: explanationLanguage,
      );
    } on AppException catch (e) {
      return Left(AnalysisFailure(e.message));
    }

    try {
      final dto = LetterAnalysisDto.fromModelOutput(raw);
      return Right(dto.toEntity(explanationLanguage: explanationLanguage));
    } on MalformedAnalysisException {
      return const Left(
        AnalysisFailure(
          "We couldn't fully process this letter. Please try a clearer "
          'photo, or have the letter reviewed by someone you trust.',
        ),
      );
    }
  }
}
