/// Confidence below this is presented as "we couldn't confirm this — please
/// check the letter yourself", never as fact.
const lowConfidenceThreshold = 0.7;

enum ExtractedFieldType {
  deadline('deadline'),
  amount('amount');

  const ExtractedFieldType(this.wireName);

  final String wireName;

  static ExtractedFieldType? fromWireName(String value) {
    for (final type in values) {
      if (type.wireName == value) return type;
    }
    return null;
  }
}

/// A structured value extracted from the letter, always carrying the exact
/// original-language snippet it came from so the user can verify it against
/// their own document. The type system enforces the product's core safety
/// rule: an [ExtractedField] cannot exist without a [sourceSnippet].
class ExtractedField {
  const ExtractedField({
    required this.fieldType,
    required this.value,
    required this.sourceSnippet,
    required this.confidence,
  }) : assert(
         confidence >= 0 && confidence <= 1,
         'confidence must be within [0, 1]',
       );

  final ExtractedFieldType fieldType;
  final String value;

  /// The exact original-language text the value was extracted from.
  final String sourceSnippet;

  /// Model confidence in [0, 1].
  final double confidence;

  /// Whether the UI must disclose uncertainty instead of presenting the
  /// value as fact.
  bool get isLowConfidence => confidence < lowConfidenceThreshold;

  /// The value parsed as a calendar date (deadlines arrive as ISO 8601
  /// strings). Null when the value is not a parseable date — e.g. a
  /// low-confidence "could not be read" placeholder — in which case the UI
  /// shows the raw text without a countdown.
  DateTime? get dateValue => DateTime.tryParse(value);

  @override
  bool operator ==(Object other) =>
      other is ExtractedField &&
      other.fieldType == fieldType &&
      other.value == value &&
      other.sourceSnippet == sourceSnippet &&
      other.confidence == confidence;

  @override
  int get hashCode => Object.hash(fieldType, value, sourceSnippet, confidence);
}
