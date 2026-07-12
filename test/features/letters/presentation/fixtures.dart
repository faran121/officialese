import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:officialese/core/errors/failure.dart';
import 'package:officialese/features/letters/domain/entities/analyzed_letter.dart';
import 'package:officialese/features/letters/domain/entities/extracted_field.dart';
import 'package:officialese/features/letters/domain/entities/letter_analysis.dart';
import 'package:officialese/features/letters/domain/entities/letter_category.dart';
import 'package:officialese/features/letters/domain/entities/letter_upload.dart';
import 'package:officialese/features/letters/domain/entities/urgency_tier.dart';
import 'package:officialese/features/letters/domain/repositories/letter_repository.dart';

const uploadFixture = LetterUpload(id: 'seed', source: LetterSource.fileUpload);

LetterAnalysis analysisFixture({
  UrgencyTier tier = UrgencyTier.actionNeeded,
  LetterCategory category = LetterCategory.tax,
  List<ExtractedField> fields = const [],
  String? consequence,
  bool consultationRecommended = false,
  String verdict = 'One document is needed before the deadline.',
  String explanationLanguage = 'en',
  String originalLanguage = 'de',
  String issuingBody = 'Finanzamt Musterstadt',
  String? referenceNumber = '123/456',
}) {
  return LetterAnalysis(
    originalLanguage: originalLanguage,
    explanationLanguage: explanationLanguage,
    issuingBody: issuingBody,
    referenceNumber: referenceNumber,
    category: category,
    urgencyTier: tier,
    verdictSummary: verdict,
    fullExplanation: 'The office needs one receipt to finish processing.',
    extractedFields: fields,
    consequenceIfIgnored: consequence,
    actionChecklist: const ['Find the receipt.', 'Send it in time.'],
    professionalConsultationRecommended: consultationRecommended,
  );
}

ExtractedField deadlineFixture({
  DateTime? date,
  double confidence = 0.95,
  String? value,
}) {
  final resolved = date ?? DateTime.now().add(const Duration(days: 14));
  return ExtractedField(
    fieldType: ExtractedFieldType.deadline,
    value: value ?? resolved.toIso8601String().substring(0, 10),
    sourceSnippet: 'bis zum 15.08.2026 nachzureichen',
    confidence: confidence,
  );
}

AnalyzedLetter analyzedLetterFixture(
  LetterAnalysis analysis, {
  String id = 'fixture_letter',
}) {
  return AnalyzedLetter(
    id: id,
    upload: const LetterUpload(id: 'seed_id', source: LetterSource.fileUpload),
    analysis: analysis,
    analyzedAt: DateTime.now(),
  );
}

/// Repository fake with scriptable behavior, capturing the language of each
/// call so re-explain tests can assert on it.
class FakeLetterRepository implements LetterRepository {
  FakeLetterRepository(this._handler);

  /// Always fails with the cautious analysis failure.
  factory FakeLetterRepository.failing() => FakeLetterRepository(
    (_, _) async => const Left(
      AnalysisFailure(
        "We couldn't fully process this letter. Please try a clearer "
        'photo, or have the letter reviewed by someone you trust.',
      ),
    ),
  );

  /// Always succeeds with [analysis] (re-stamped with the requested
  /// explanation language, as the real engine would).
  factory FakeLetterRepository.returning(LetterAnalysis analysis) =>
      FakeLetterRepository(
        (_, language) async => Right(
          LetterAnalysis(
            originalLanguage: analysis.originalLanguage,
            explanationLanguage: language,
            issuingBody: analysis.issuingBody,
            referenceNumber: analysis.referenceNumber,
            category: analysis.category,
            urgencyTier: analysis.urgencyTier,
            verdictSummary: analysis.verdictSummary,
            fullExplanation: analysis.fullExplanation,
            extractedFields: analysis.extractedFields,
            consequenceIfIgnored: analysis.consequenceIfIgnored,
            actionChecklist: analysis.actionChecklist,
            professionalConsultationRecommended:
                analysis.professionalConsultationRecommended,
          ),
        ),
      );

  /// Never completes — for exercising the loading state.
  factory FakeLetterRepository.pending() => FakeLetterRepository(
    (_, _) => Completer<Either<Failure, LetterAnalysis>>().future,
  );

  final Future<Either<Failure, LetterAnalysis>> Function(
    LetterUpload upload,
    String explanationLanguage,
  )
  _handler;

  final languagesRequested = <String>[];

  @override
  Future<Either<Failure, LetterAnalysis>> analyzeLetter({
    required LetterUpload upload,
    required String explanationLanguage,
  }) {
    languagesRequested.add(explanationLanguage);
    return _handler(upload, explanationLanguage);
  }
}
