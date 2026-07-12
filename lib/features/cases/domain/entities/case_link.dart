/// How two letters relate within one bureaucratic matter.
enum CaseRelationship {
  sameCase('same_case', 'Same case'),
  followUp('follow_up', 'Follow-up');

  const CaseRelationship(this.wireName, this.label);

  final String wireName;
  final String label;

  static CaseRelationship? fromWireName(String value) {
    for (final r in values) {
      if (r.wireName == value) return r;
    }
    return null;
  }
}

/// A user-confirmed link between two letters. Never created silently — it
/// exists only because the user approved a [CaseLinkSuggestion].
class CaseLink {
  const CaseLink({
    required this.documentIdA,
    required this.documentIdB,
    required this.relationship,
  });

  final String documentIdA;
  final String documentIdB;
  final CaseRelationship relationship;

  /// Order-independent membership check.
  bool involves(String documentId) =>
      documentIdA == documentId || documentIdB == documentId;

  /// The other endpoint given one of them, or null if [documentId] isn't part
  /// of this link.
  String? other(String documentId) {
    if (documentIdA == documentId) return documentIdB;
    if (documentIdB == documentId) return documentIdA;
    return null;
  }

  /// Links are undirected: A-B equals B-A.
  bool sameEndpointsAs(CaseLink other) {
    return (documentIdA == other.documentIdA &&
            documentIdB == other.documentIdB) ||
        (documentIdA == other.documentIdB && documentIdB == other.documentIdA);
  }

  @override
  bool operator ==(Object other) =>
      other is CaseLink &&
      other.documentIdA == documentIdA &&
      other.documentIdB == documentIdB &&
      other.relationship == relationship;

  @override
  int get hashCode => Object.hash(documentIdA, documentIdB, relationship);
}

/// A proposed link the app shows for the user to confirm or dismiss. Carries
/// a plain reason so the user understands why the two letters may be related.
class CaseLinkSuggestion {
  const CaseLinkSuggestion({
    required this.newLetterId,
    required this.existingLetterId,
    required this.existingIssuingBody,
    required this.relationship,
    required this.reason,
  });

  final String newLetterId;
  final String existingLetterId;
  final String existingIssuingBody;
  final CaseRelationship relationship;
  final String reason;

  CaseLink toLink() => CaseLink(
    documentIdA: newLetterId,
    documentIdB: existingLetterId,
    relationship: relationship,
  );
}
