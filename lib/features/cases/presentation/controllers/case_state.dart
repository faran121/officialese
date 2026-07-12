import '../../domain/entities/case_link.dart';

/// Immutable state for case linking: the confirmed links and the pending
/// suggestions awaiting the user's decision.
class CaseState {
  const CaseState({this.links = const [], this.suggestions = const []});

  final List<CaseLink> links;
  final List<CaseLinkSuggestion> suggestions;

  CaseState copyWith({
    List<CaseLink>? links,
    List<CaseLinkSuggestion>? suggestions,
  }) {
    return CaseState(
      links: links ?? this.links,
      suggestions: suggestions ?? this.suggestions,
    );
  }

  /// All letter ids in the same case as [letterId], following confirmed links
  /// transitively (a case can be a chain A-B-C). Includes [letterId] itself
  /// only when it has at least one link. Empty when the letter stands alone.
  Set<String> caseMembersOf(String letterId) {
    final members = <String>{};
    final queue = <String>[letterId];
    while (queue.isNotEmpty) {
      final current = queue.removeLast();
      for (final link in links) {
        final other = link.other(current);
        if (other != null && members.add(other)) {
          queue.add(other);
        }
      }
    }
    if (members.isNotEmpty) members.add(letterId);
    return members;
  }
}
