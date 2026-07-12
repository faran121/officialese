import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/core/errors/failure.dart';
import 'package:officialese/features/letters/data/datasources/letter_analysis_data_source.dart';
import 'package:officialese/features/letters/data/datasources/mock_letter_engine.dart';
import 'package:officialese/features/letters/data/repositories/letter_repository_impl.dart';
import 'package:officialese/features/letters/domain/entities/letter_analysis.dart';
import 'package:officialese/features/letters/domain/entities/letter_upload.dart';

/// Engine stand-in that returns a canned string, for malformed-output paths.
class _CannedDataSource implements LetterAnalysisDataSource {
  _CannedDataSource(this.response);

  final String response;

  @override
  Future<String> analyzeLetter({
    required String letterId,
    required String explanationLanguage,
  }) async => response;
}

LetterRepositoryImpl _seedBackedRepository() {
  // File-based loader: repository tests need no Flutter asset bundle.
  return LetterRepositoryImpl(
    MockLetterEngine(loader: (path) => File(path).readAsString()),
  );
}

Future<LetterAnalysis> _analyze(String letterId) async {
  final result = await _seedBackedRepository().analyzeLetter(
    upload: LetterUpload(id: letterId, source: LetterSource.fileUpload),
    explanationLanguage: 'en',
  );
  return result.fold(
    (failure) => fail('$letterId: expected Right, got ${failure.message}'),
    (analysis) => analysis,
  );
}

void main() {
  group('LetterRepositoryImpl over the mock engine', () {
    test('analyzes a seed letter end to end', () async {
      final analysis = await _analyze('tax_missing_document_de');

      expect(analysis.originalLanguage, 'de');
      expect(analysis.explanationLanguage, 'en');
      expect(analysis.deadline!.value, '2026-08-15');
      expect(
        analysis.deadline!.sourceSnippet,
        'den entsprechenden Beleg bis zum 15.08.2026 nachzureichen',
      );
      expect(analysis.amount!.value, '840,00 EUR');
    });

    test('returns AnalysisFailure for an unknown letter id', () async {
      final result = await _seedBackedRepository().analyzeLetter(
        upload: const LetterUpload(
          id: 'does_not_exist',
          source: LetterSource.camera,
        ),
        explanationLanguage: 'en',
      );

      result.fold(
        (failure) => expect(failure, isA<AnalysisFailure>()),
        (_) => fail('expected Left'),
      );
    });

    test(
      'degrades non-JSON engine output to a cautious AnalysisFailure',
      () async {
        final repository = LetterRepositoryImpl(
          _CannedDataSource('Sorry, I could not read the letter.'),
        );

        final result = await repository.analyzeLetter(
          upload: const LetterUpload(id: 'x', source: LetterSource.camera),
          explanationLanguage: 'en',
        );

        result.fold((failure) {
          expect(failure, isA<AnalysisFailure>());
          expect(failure.message, contains("couldn't fully process"));
        }, (_) => fail('expected Left'));
      },
    );

    test(
      'REJECTS an engine response whose deadline lacks a source snippet',
      () async {
        final response = jsonEncode({
          'original_language': 'en',
          'issuing_body': 'Some Office',
          'reference_number': null,
          'category': 'tax',
          'urgency_tier': 'action_needed',
          'verdict_summary': 'A document is needed.',
          'full_explanation': 'Send the document.',
          'extracted_fields': [
            {
              'field_type': 'deadline',
              'value': '2026-08-15',
              'confidence': 0.9,
            },
          ],
          'consequence_if_ignored': null,
          'action_checklist': ['Send it.'],
          'professional_consultation_recommended': false,
        });

        final result = await LetterRepositoryImpl(_CannedDataSource(response))
            .analyzeLetter(
              upload: const LetterUpload(id: 'x', source: LetterSource.camera),
              explanationLanguage: 'en',
            );

        result.fold(
          (failure) => expect(failure, isA<AnalysisFailure>()),
          (_) => fail('a deadline without a source snippet must never surface'),
        );
      },
    );
  });

  // -------------------------------------------------------------------------
  // Calibration sweep: every seed letter, checked against its expectations.
  // This is the Phase 1 tuning harness — it is what "the app never invents
  // a date, always shows the source, discloses low confidence" means in code.
  // -------------------------------------------------------------------------
  group('calibration sweep over the full seed set', () {
    final manifest =
        jsonDecode(File('seed/mock_letters/manifest.json').readAsStringSync())
            as Map<String, dynamic>;
    final entries = (manifest['letters'] as List).cast<Map<String, dynamic>>();

    test('covers at least 20 letters', () {
      expect(entries.length, greaterThanOrEqualTo(20));
    });

    for (final entry in entries) {
      final id = entry['id'] as String;

      test(id, () async {
        final seed =
            jsonDecode(
                  File('seed/mock_letters/${entry['file']}').readAsStringSync(),
                )
                as Map<String, dynamic>;
        final expected = seed['expected'] as Map<String, dynamic>;
        final lowConfidence = expected['low_confidence_expected'] == true;

        final analysis = await _analyze(id);

        // Classification.
        expect(analysis.category.wireName, expected['category']);
        expect(analysis.urgencyTier.wireName, expected['urgency_tier']);
        expect(analysis.originalLanguage, seed['original_language']);

        // Deadline handling: never invented, always sourced.
        final deadline = analysis.deadline;
        if (expected['deadline_snippet'] == null) {
          expect(
            deadline,
            isNull,
            reason:
                'no deadline exists in this letter — inventing one is '
                'the worst failure this product can have',
          );
        } else {
          expect(deadline, isNotNull);
          expect(deadline!.sourceSnippet, expected['deadline_snippet']);
          if (expected['deadline'] != null && !lowConfidence) {
            expect(deadline.value, expected['deadline']);
            expect(deadline.isLowConfidence, isFalse);
          } else if (expected['deadline'] == null) {
            // A snippet exists but the value was illegible: it must surface
            // as low-confidence, never as a definite date.
            expect(deadline.isLowConfidence, isTrue);
          }
        }

        // Amount handling mirrors deadline handling.
        final amount = analysis.amount;
        if (expected['amount_snippet'] == null) {
          expect(amount, isNull);
        } else {
          expect(amount, isNotNull);
          expect(amount!.sourceSnippet, expected['amount_snippet']);
        }

        // Low-confidence letters must disclose uncertainty in the verdict
        // or explanation and lead the checklist with a self-check step.
        if (lowConfidence) {
          expect(
            '${analysis.verdictSummary} ${analysis.fullExplanation}',
            contains('could not read'),
            reason: '$id must disclose uncertainty, not guess',
          );
          expect(analysis.actionChecklist.first, contains('unconfirmed'));
        }

        // High-stakes letters always recommend professional consultation.
        final consult =
            expected['professional_consultation_recommended'] == true;
        expect(analysis.professionalConsultationRecommended, consult);
        if (consult) {
          expect(
            analysis.actionChecklist.join(' '),
            contains('qualified professional'),
          );
        }

        // Routine letters have no consequence text; others must have one.
        if (analysis.urgencyTier.wireName == 'routine') {
          expect(analysis.consequenceIfIgnored, isNull);
        } else {
          expect(analysis.consequenceIfIgnored, isNotNull);
        }

        // The calm verdict always exists and is a single sentence.
        expect(analysis.verdictSummary.trim(), isNotEmpty);
        expect(analysis.actionChecklist, isNotEmpty);
      });
    }
  });
}
