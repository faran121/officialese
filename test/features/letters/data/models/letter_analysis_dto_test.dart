import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/features/letters/data/models/letter_analysis_dto.dart';
import 'package:officialese/features/letters/domain/entities/extracted_field.dart';
import 'package:officialese/features/letters/domain/entities/letter_category.dart';
import 'package:officialese/features/letters/domain/entities/urgency_tier.dart';

Map<String, dynamic> validResponse() => {
  'original_language': 'de',
  'issuing_body': 'Finanzamt Musterstadt',
  'reference_number': '123/456/78901',
  'category': 'tax',
  'urgency_tier': 'action_needed',
  'verdict_summary': 'One document is needed before mid-August.',
  'full_explanation':
      'The tax office needs one receipt to finish '
      'processing your return.',
  'extracted_fields': [
    <String, dynamic>{
      'field_type': 'deadline',
      'value': '2026-08-15',
      'source_snippet': 'bis zum 15.08.2026 nachzureichen',
      'confidence': 0.95,
    },
    <String, dynamic>{
      'field_type': 'amount',
      'value': '840,00 EUR',
      'source_snippet': 'in Höhe von 840,00 EUR',
      'confidence': 0.9,
    },
  ],
  'consequence_if_ignored': 'The deduction may be refused.',
  'action_checklist': ['Find the receipt.', 'Send it before 15.08.2026.'],
  'professional_consultation_recommended': false,
};

void main() {
  group('LetterAnalysisDto.fromJson', () {
    test('parses a valid response and maps to entity', () {
      final dto = LetterAnalysisDto.fromJson(validResponse());
      final entity = dto.toEntity(explanationLanguage: 'ur');

      expect(entity.category, LetterCategory.tax);
      expect(entity.urgencyTier, UrgencyTier.actionNeeded);
      expect(entity.originalLanguage, 'de');
      expect(entity.explanationLanguage, 'ur');
      expect(entity.deadline!.value, '2026-08-15');
      expect(entity.deadline!.sourceSnippet, contains('15.08.2026'));
      expect(entity.deadline!.isLowConfidence, isFalse);
      expect(entity.amount!.value, '840,00 EUR');
      expect(entity.referenceNumber, '123/456/78901');
      expect(entity.professionalConsultationRecommended, isFalse);
    });

    test('REJECTS a deadline missing its source snippet', () {
      final json = validResponse();
      (json['extracted_fields'] as List)[0] = {
        'field_type': 'deadline',
        'value': '2026-08-15',
        'confidence': 0.95,
      };

      expect(
        () => LetterAnalysisDto.fromJson(json),
        throwsA(
          isA<MalformedAnalysisException>().having(
            (e) => e.reason,
            'reason',
            contains('deadline field is missing its source_snippet'),
          ),
        ),
      );
    });

    test('REJECTS an amount with a blank source snippet', () {
      final json = validResponse();
      (json['extracted_fields'] as List)[1] = {
        'field_type': 'amount',
        'value': '840,00 EUR',
        'source_snippet': '   ',
        'confidence': 0.9,
      };

      expect(
        () => LetterAnalysisDto.fromJson(json),
        throwsA(isA<MalformedAnalysisException>()),
      );
    });

    test('REJECTS confidence outside [0, 1]', () {
      for (final bad in [-0.1, 1.5, 'high', null]) {
        final json = validResponse();
        ((json['extracted_fields'] as List)[0]
                as Map<String, dynamic>)['confidence'] =
            bad;
        expect(
          () => LetterAnalysisDto.fromJson(json),
          throwsA(isA<MalformedAnalysisException>()),
          reason: 'confidence $bad must be rejected',
        );
      }
    });

    test('REJECTS unknown category, tier, and field_type', () {
      final badCategory = validResponse()..['category'] = 'parking';
      expect(
        () => LetterAnalysisDto.fromJson(badCategory),
        throwsA(isA<MalformedAnalysisException>()),
      );

      final badTier = validResponse()..['urgency_tier'] = 'panic';
      expect(
        () => LetterAnalysisDto.fromJson(badTier),
        throwsA(isA<MalformedAnalysisException>()),
      );

      final badField = validResponse();
      ((badField['extracted_fields'] as List)[0]
              as Map<String, dynamic>)['field_type'] =
          'phone_number';
      expect(
        () => LetterAnalysisDto.fromJson(badField),
        throwsA(isA<MalformedAnalysisException>()),
      );
    });

    test('REJECTS missing or empty required strings', () {
      for (final key in [
        'original_language',
        'issuing_body',
        'verdict_summary',
        'full_explanation',
      ]) {
        final missing = validResponse()..remove(key);
        expect(
          () => LetterAnalysisDto.fromJson(missing),
          throwsA(isA<MalformedAnalysisException>()),
          reason: 'missing $key must be rejected',
        );

        final empty = validResponse()..[key] = '';
        expect(
          () => LetterAnalysisDto.fromJson(empty),
          throwsA(isA<MalformedAnalysisException>()),
          reason: 'empty $key must be rejected',
        );
      }
    });

    test('REJECTS non-boolean consultation flag and bad checklist', () {
      final badFlag = validResponse()
        ..['professional_consultation_recommended'] = 'yes';
      expect(
        () => LetterAnalysisDto.fromJson(badFlag),
        throwsA(isA<MalformedAnalysisException>()),
      );

      final badChecklist = validResponse()..['action_checklist'] = ['ok', 42];
      expect(
        () => LetterAnalysisDto.fromJson(badChecklist),
        throwsA(isA<MalformedAnalysisException>()),
      );
    });

    test('accepts null reference_number and null consequence', () {
      final json = validResponse()
        ..['reference_number'] = null
        ..['consequence_if_ignored'] = null;

      final entity = LetterAnalysisDto.fromJson(
        json,
      ).toEntity(explanationLanguage: 'en');
      expect(entity.referenceNumber, isNull);
      expect(entity.consequenceIfIgnored, isNull);
    });

    test('accepts an empty extracted_fields list (no-deadline letters)', () {
      final json = validResponse()..['extracted_fields'] = <Object>[];
      final entity = LetterAnalysisDto.fromJson(
        json,
      ).toEntity(explanationLanguage: 'en');
      expect(entity.deadline, isNull);
      expect(entity.amount, isNull);
    });

    test('flags low confidence below the threshold', () {
      final json = validResponse();
      ((json['extracted_fields'] as List)[0]
              as Map<String, dynamic>)['confidence'] =
          0.35;

      final entity = LetterAnalysisDto.fromJson(
        json,
      ).toEntity(explanationLanguage: 'en');
      expect(entity.deadline!.isLowConfidence, isTrue);
      expect(entity.hasLowConfidenceFields, isTrue);
      expect(lowConfidenceThreshold, 0.7);
    });
  });

  group('LetterAnalysisDto.fromModelOutput', () {
    test('strips ```json fences before parsing', () {
      final wrapped =
          '```json\n'
          '${_encode(validResponse())}\n'
          '```';
      final dto = LetterAnalysisDto.fromModelOutput(wrapped);
      expect(dto.category, LetterCategory.tax);
    });

    test('parses bare JSON without fences', () {
      final dto = LetterAnalysisDto.fromModelOutput(_encode(validResponse()));
      expect(dto.urgencyTier, UrgencyTier.actionNeeded);
    });

    test('REJECTS non-JSON output and non-object JSON', () {
      expect(
        () => LetterAnalysisDto.fromModelOutput('I could not read this.'),
        throwsA(isA<MalformedAnalysisException>()),
      );
      expect(
        () => LetterAnalysisDto.fromModelOutput('[1, 2, 3]'),
        throwsA(isA<MalformedAnalysisException>()),
      );
    });
  });
}

String _encode(Map<String, dynamic> json) => jsonEncode(json);
