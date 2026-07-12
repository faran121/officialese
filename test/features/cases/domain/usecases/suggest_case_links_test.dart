import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/features/cases/domain/entities/case_link.dart';
import 'package:officialese/features/cases/domain/usecases/suggest_case_links.dart';
import 'package:officialese/features/letters/domain/entities/analyzed_letter.dart';
import 'package:officialese/features/letters/domain/entities/letter_category.dart';
import 'package:officialese/features/letters/domain/entities/letter_upload.dart';

import '../../../letters/presentation/fixtures.dart';

AnalyzedLetter _letter(
  String id, {
  String? reference,
  String issuingBody = 'Finanzamt Musterstadt',
  LetterCategory category = LetterCategory.tax,
  DateTime? at,
}) {
  return AnalyzedLetter(
    id: id,
    upload: const LetterUpload(id: 'seed', source: LetterSource.fileUpload),
    analysis: analysisFixture(
      referenceNumber: reference,
      issuingBody: issuingBody,
      category: category,
    ),
    analyzedAt: at ?? DateTime(2026, 7, 12),
  );
}

void main() {
  const useCase = SuggestCaseLinks();

  group('SuggestCaseLinks', () {
    test('proposes same_case for a matching reference number', () {
      final suggestions = useCase(
        newLetter: _letter('b', reference: '123/456'),
        existingLetters: [_letter('a', reference: '123/456')],
      );

      expect(suggestions, hasLength(1));
      expect(suggestions.single.relationship, CaseRelationship.sameCase);
      expect(suggestions.single.newLetterId, 'b');
      expect(suggestions.single.existingLetterId, 'a');
    });

    test('reference match ignores the time window (cases span years)', () {
      final suggestions = useCase(
        newLetter: _letter(
          'b',
          reference: '123/456',
          at: DateTime(2026, 7, 12),
        ),
        existingLetters: [
          _letter('a', reference: '123/456', at: DateTime(2023, 1, 1)),
        ],
      );
      expect(suggestions.single.relationship, CaseRelationship.sameCase);
    });

    test('proposes follow_up for same body + category within the window', () {
      final suggestions = useCase(
        newLetter: _letter('b', reference: null, at: DateTime(2026, 7, 12)),
        existingLetters: [
          _letter('a', reference: null, at: DateTime(2026, 6, 1)),
        ],
      );
      expect(suggestions.single.relationship, CaseRelationship.followUp);
    });

    test('does NOT propose follow_up outside the time window', () {
      final suggestions = useCase(
        newLetter: _letter('b', reference: null, at: DateTime(2026, 7, 12)),
        existingLetters: [
          _letter('a', reference: null, at: DateTime(2025, 1, 1)),
        ],
      );
      expect(suggestions, isEmpty);
    });

    test('does not link different bodies or categories', () {
      final suggestions = useCase(
        newLetter: _letter('b', reference: null, issuingBody: 'City Council'),
        existingLetters: [
          _letter('a', reference: null, issuingBody: 'Tax Office'),
          _letter(
            'c',
            reference: null,
            issuingBody: 'City Council',
            category: LetterCategory.fine,
          ),
        ],
      );
      expect(suggestions, isEmpty);
    });

    test('never proposes linking a letter to itself', () {
      final letter = _letter('a', reference: '123/456');
      final suggestions = useCase(newLetter: letter, existingLetters: [letter]);
      expect(suggestions, isEmpty);
    });
  });
}
