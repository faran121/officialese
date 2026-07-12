/// Category of an official letter. Matches the `documents.category` enum in
/// the database and the analyze-letter response contract.
enum LetterCategory {
  tax('tax'),
  fine('fine'),
  visaImmigration('visa_immigration'),
  bank('bank'),
  school('school'),
  debtCollection('debt_collection'),
  insurance('insurance'),
  legalCourt('legal_court'),
  other('other');

  const LetterCategory(this.wireName);

  /// Value used in the API contract and database.
  final String wireName;

  static LetterCategory? fromWireName(String value) {
    for (final category in values) {
      if (category.wireName == value) return category;
    }
    return null;
  }

  /// Categories that are inherently high-stakes: the verdict must recommend
  /// consulting a qualified professional and drafting stays strictly
  /// factual/procedural.
  bool get isHighStakes => switch (this) {
    visaImmigration || debtCollection || legalCourt => true,
    _ => false,
  };
}
