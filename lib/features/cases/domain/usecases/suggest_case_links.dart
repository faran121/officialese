import '../../../letters/domain/entities/analyzed_letter.dart';
import '../entities/case_link.dart';

/// How far apart two letters can be and still be proposed as a follow-up on
/// the weaker (issuing-body + category) signal.
const caseLinkTimeWindow = Duration(days: 180);

/// Pure matching logic for the case timeline, mirrored server-side by the
/// link-case function. Given a newly analyzed letter and the letters already
/// seen, proposes links — but only ever *proposes*: the case timeline is a
/// suggestion the user approves, never a silent auto-link.
///
/// Two signals, strongest first:
/// 1. Same reference number → same_case (a strong signal; ignores the time
///    window, since a case can span years).
/// 2. Same issuing body + same category within [caseLinkTimeWindow] →
///    follow_up (a weaker signal, hence the time bound).
class SuggestCaseLinks {
  const SuggestCaseLinks();

  List<CaseLinkSuggestion> call({
    required AnalyzedLetter newLetter,
    required List<AnalyzedLetter> existingLetters,
  }) {
    final suggestions = <CaseLinkSuggestion>[];
    final newAnalysis = newLetter.analysis;
    final newReference = _normalize(newAnalysis.referenceNumber);

    for (final existing in existingLetters) {
      if (existing.id == newLetter.id) continue;
      final analysis = existing.analysis;

      final existingReference = _normalize(analysis.referenceNumber);
      if (newReference != null && newReference == existingReference) {
        suggestions.add(
          CaseLinkSuggestion(
            newLetterId: newLetter.id,
            existingLetterId: existing.id,
            existingIssuingBody: analysis.issuingBody,
            relationship: CaseRelationship.sameCase,
            reason:
                'Same reference number (${analysis.referenceNumber}) as an '
                'earlier letter from ${analysis.issuingBody}.',
          ),
        );
        continue;
      }

      final sameBody =
          _normalize(analysis.issuingBody) ==
          _normalize(newAnalysis.issuingBody);
      final sameCategory = analysis.category == newAnalysis.category;
      final within =
          newLetter.analyzedAt.difference(existing.analyzedAt).abs() <=
          caseLinkTimeWindow;
      if (sameBody && sameCategory && within) {
        suggestions.add(
          CaseLinkSuggestion(
            newLetterId: newLetter.id,
            existingLetterId: existing.id,
            existingIssuingBody: analysis.issuingBody,
            relationship: CaseRelationship.followUp,
            reason:
                'Also from ${analysis.issuingBody} about a '
                '${analysis.category.wireName.replaceAll('_', ' ')} matter.',
          ),
        );
      }
    }
    return suggestions;
  }

  String? _normalize(String? value) {
    if (value == null) return null;
    final trimmed = value.trim().toLowerCase();
    return trimmed.isEmpty ? null : trimmed;
  }
}
