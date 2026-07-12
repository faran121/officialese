import 'extracted_field.dart';
import 'letter_category.dart';
import 'urgency_tier.dart';

/// The complete result of understanding one letter: the calm verdict, the
/// structured fields (each with its verifiable source snippet), and the
/// explanation in the user's chosen language.
///
/// [explanationLanguage] (what the user reads) and [originalLanguage] (what
/// the letter is written in) are independent everywhere — a German letter can
/// be explained in Urdu, and any drafted reply is written in
/// [originalLanguage], never [explanationLanguage].
class LetterAnalysis {
  const LetterAnalysis({
    required this.originalLanguage,
    required this.explanationLanguage,
    required this.issuingBody,
    required this.referenceNumber,
    required this.category,
    required this.urgencyTier,
    required this.verdictSummary,
    required this.fullExplanation,
    required this.extractedFields,
    required this.consequenceIfIgnored,
    required this.actionChecklist,
    required this.professionalConsultationRecommended,
  });

  final String originalLanguage;
  final String explanationLanguage;
  final String issuingBody;
  final String? referenceNumber;
  final LetterCategory category;
  final UrgencyTier urgencyTier;

  /// One calm, plain sentence that leads every result.
  final String verdictSummary;
  final String fullExplanation;
  final List<ExtractedField> extractedFields;
  final String? consequenceIfIgnored;
  final List<String> actionChecklist;
  final bool professionalConsultationRecommended;

  ExtractedField? get deadline => _firstOfType(ExtractedFieldType.deadline);

  ExtractedField? get amount => _firstOfType(ExtractedFieldType.amount);

  /// Whether any extracted value needs an explicit uncertainty disclosure.
  bool get hasLowConfidenceFields =>
      extractedFields.any((f) => f.isLowConfidence);

  ExtractedField? _firstOfType(ExtractedFieldType type) {
    for (final field in extractedFields) {
      if (field.fieldType == type) return field;
    }
    return null;
  }
}
