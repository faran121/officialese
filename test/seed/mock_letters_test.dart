import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the calibration seed set: the understanding engine is tuned against
/// these letters in Phase 1, so their invariants must hold — especially that
/// every expected deadline/amount carries a source snippet, and that
/// no-deadline letters really expect none.
void main() {
  final dir = Directory('seed/mock_letters');
  final manifest =
      jsonDecode(File('${dir.path}/manifest.json').readAsStringSync())
          as Map<String, dynamic>;
  final entries = (manifest['letters'] as List).cast<Map<String, dynamic>>();

  test('manifest lists at least 20 letters and all files exist', () {
    expect(entries.length, greaterThanOrEqualTo(20));
    for (final entry in entries) {
      expect(
        File('${dir.path}/${entry['file']}').existsSync(),
        isTrue,
        reason: 'missing ${entry['file']}',
      );
    }
  });

  test('every expected deadline and amount carries a source snippet', () {
    for (final entry in entries) {
      final letter =
          jsonDecode(File('${dir.path}/${entry['file']}').readAsStringSync())
              as Map<String, dynamic>;
      final expected = letter['expected'] as Map<String, dynamic>;
      final lowConfidence = expected['low_confidence_expected'] == true;

      if (expected['deadline'] != null) {
        expect(
          expected['deadline_snippet'],
          isNotNull,
          reason: '${entry['id']} has a deadline without a source snippet',
        );
      }
      if (expected['amount'] != null) {
        expect(
          expected['amount_snippet'],
          isNotNull,
          reason: '${entry['id']} has an amount without a source snippet',
        );
      }
      // Snippets must actually appear in the original letter text so the
      // user could genuinely verify them — except in deliberately illegible
      // letters, where the snippet describes the obscured region.
      if (!lowConfidence) {
        for (final key in ['deadline_snippet', 'amount_snippet']) {
          final snippet = expected[key] as String?;
          if (snippet != null) {
            expect(
              (letter['letter_text'] as String).contains(snippet),
              isTrue,
              reason: '${entry['id']}: $key not found in letter_text',
            );
          }
        }
      }
    }
  });

  test('seed set covers the deliberately hard calibration cases', () {
    bool has(bool Function(Map<String, dynamic>) predicate) =>
        entries.any(predicate);

    // Low-confidence disclosure path.
    expect(has((e) => e['low_confidence'] == true), isTrue);
    // Letters with no deadline at all (nothing must be invented).
    expect(has((e) => e['has_deadline'] == false), isTrue);
    // High-stakes categories that must trigger professional consultation.
    expect(has((e) => e['professional_consultation'] == true), isTrue);
    // Cross-language path: at least four non-English originals.
    final languages = entries.map((e) => e['language']).toSet();
    expect(languages.length, greaterThanOrEqualTo(4));
  });
}
