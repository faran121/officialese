import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:officialese/core/errors/failure.dart';
import 'package:officialese/features/letters/domain/entities/extracted_field.dart';
import 'package:officialese/features/letters/domain/entities/letter_analysis.dart';
import 'package:officialese/features/letters/domain/entities/letter_category.dart';
import 'package:officialese/features/letters/domain/entities/letter_upload.dart';
import 'package:officialese/features/letters/domain/entities/urgency_tier.dart';
import 'package:officialese/features/letters/domain/repositories/letter_repository.dart';
import 'package:officialese/features/letters/domain/usecases/analyze_letter.dart';

class _MockLetterRepository extends Mock implements LetterRepository {}

const _upload = LetterUpload(id: 'some_letter', source: LetterSource.camera);

LetterAnalysis _analysis({
  LetterCategory category = LetterCategory.tax,
  List<ExtractedField> fields = const [],
  bool consultationRecommended = false,
}) {
  return LetterAnalysis(
    originalLanguage: 'de',
    explanationLanguage: 'en',
    issuingBody: 'Finanzamt Musterstadt',
    referenceNumber: null,
    category: category,
    urgencyTier: UrgencyTier.actionNeeded,
    verdictSummary: 'One document is needed.',
    fullExplanation: 'The office needs a receipt.',
    extractedFields: fields,
    consequenceIfIgnored: null,
    actionChecklist: const ['Send the receipt.'],
    professionalConsultationRecommended: consultationRecommended,
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(_upload);
  });

  group('AnalyzeLetter', () {
    test('passes through a valid analysis', () async {
      final repository = _MockLetterRepository();
      when(
        () => repository.analyzeLetter(
          upload: any(named: 'upload'),
          explanationLanguage: any(named: 'explanationLanguage'),
        ),
      ).thenAnswer((_) async => Right(_analysis()));

      final result = await AnalyzeLetter(repository)(
        upload: _upload,
        explanationLanguage: 'en',
      );

      expect(result.isRight(), isTrue);
    });

    test('propagates repository failures untouched', () async {
      final repository = _MockLetterRepository();
      when(
        () => repository.analyzeLetter(
          upload: any(named: 'upload'),
          explanationLanguage: any(named: 'explanationLanguage'),
        ),
      ).thenAnswer((_) async => const Left(NetworkFailure('offline')));

      final result = await AnalyzeLetter(repository)(
        upload: _upload,
        explanationLanguage: 'en',
      );

      result.fold(
        (failure) => expect(failure, isA<NetworkFailure>()),
        (_) => fail('expected Left'),
      );
    });

    test('degrades an analysis with a blank source snippet to '
        'AnalysisFailure', () async {
      final repository = _MockLetterRepository();
      when(
        () => repository.analyzeLetter(
          upload: any(named: 'upload'),
          explanationLanguage: any(named: 'explanationLanguage'),
        ),
      ).thenAnswer(
        (_) async => Right(
          _analysis(
            fields: const [
              ExtractedField(
                fieldType: ExtractedFieldType.deadline,
                value: '2026-08-15',
                sourceSnippet: '   ',
                confidence: 0.9,
              ),
            ],
          ),
        ),
      );

      final result = await AnalyzeLetter(repository)(
        upload: _upload,
        explanationLanguage: 'en',
      );

      result.fold(
        (failure) => expect(failure, isA<AnalysisFailure>()),
        (_) => fail('an unverifiable deadline must never reach the UI'),
      );
    });

    test('degrades a high-stakes analysis missing the consultation '
        'recommendation to AnalysisFailure', () async {
      for (final category in [
        LetterCategory.legalCourt,
        LetterCategory.visaImmigration,
        LetterCategory.debtCollection,
      ]) {
        final repository = _MockLetterRepository();
        when(
          () => repository.analyzeLetter(
            upload: any(named: 'upload'),
            explanationLanguage: any(named: 'explanationLanguage'),
          ),
        ).thenAnswer((_) async => Right(_analysis(category: category)));

        final result = await AnalyzeLetter(repository)(
          upload: _upload,
          explanationLanguage: 'en',
        );

        result.fold(
          (failure) => expect(failure, isA<AnalysisFailure>()),
          (_) => fail(
            '${category.wireName} without consultation must be rejected',
          ),
        );
      }
    });

    test(
      'accepts a high-stakes analysis when consultation is recommended',
      () async {
        final repository = _MockLetterRepository();
        when(
          () => repository.analyzeLetter(
            upload: any(named: 'upload'),
            explanationLanguage: any(named: 'explanationLanguage'),
          ),
        ).thenAnswer(
          (_) async => Right(
            _analysis(
              category: LetterCategory.legalCourt,
              consultationRecommended: true,
            ),
          ),
        );

        final result = await AnalyzeLetter(repository)(
          upload: _upload,
          explanationLanguage: 'en',
        );

        expect(result.isRight(), isTrue);
      },
    );
  });
}
