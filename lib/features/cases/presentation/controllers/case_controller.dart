import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../letters/domain/entities/analyzed_letter.dart';
import '../../domain/entities/case_link.dart';
import 'case_state.dart';

final caseControllerProvider = NotifierProvider<CaseController, CaseState>(
  CaseController.new,
);

/// Owns confirmed case links and pending suggestions. Suggestions are only
/// ever *proposed* here — a link is created solely when the user confirms
/// one. Dismissed suggestions are dropped, never re-proposed this session.
class CaseController extends Notifier<CaseState> {
  final _dismissed = <String>{};

  @override
  CaseState build() {
    _loadLinks();
    return const CaseState();
  }

  Future<void> _loadLinks() async {
    final links = await ref.read(caseLinkRepositoryProvider).loadAll();
    state = state.copyWith(links: links);
  }

  /// Computes suggestions for a newly analyzed letter against the letters
  /// already seen this session, skipping pairs already linked or dismissed.
  void suggestForLetter({
    required AnalyzedLetter newLetter,
    required List<AnalyzedLetter> existingLetters,
  }) {
    final raw = ref
        .read(suggestCaseLinksProvider)
        .call(newLetter: newLetter, existingLetters: existingLetters);

    final fresh = raw.where((s) {
      if (_dismissed.contains(_key(s.newLetterId, s.existingLetterId))) {
        return false;
      }
      return !state.links.any((link) => link.sameEndpointsAs(s.toLink()));
    }).toList();

    // Replace any prior suggestions for this same new letter.
    final others = state.suggestions
        .where((s) => s.newLetterId != newLetter.id)
        .toList();
    state = state.copyWith(suggestions: [...others, ...fresh]);
  }

  Future<void> confirm(CaseLinkSuggestion suggestion) async {
    final link = suggestion.toLink();
    await ref.read(caseLinkRepositoryProvider).save(link);
    state = state.copyWith(
      links: [...state.links.where((l) => !l.sameEndpointsAs(link)), link],
      suggestions: _without(suggestion),
    );
    await ref
        .read(analyticsServiceProvider)
        .logEvent(
          'case_link_confirmed',
          parameters: {'relationship': link.relationship.wireName},
        );
  }

  void dismiss(CaseLinkSuggestion suggestion) {
    _dismissed.add(_key(suggestion.newLetterId, suggestion.existingLetterId));
    state = state.copyWith(suggestions: _without(suggestion));
  }

  /// Removes every link and suggestion touching [letterId] — used when that
  /// letter is deleted, so nothing dangling points at it any more.
  Future<void> deleteLinksInvolving(String letterId) async {
    await ref.read(caseLinkRepositoryProvider).deleteInvolving(letterId);
    state = state.copyWith(
      links: state.links.where((l) => !l.involves(letterId)).toList(),
      suggestions: state.suggestions
          .where(
            (s) => s.newLetterId != letterId && s.existingLetterId != letterId,
          )
          .toList(),
    );
  }

  /// Wipes every confirmed link and pending suggestion — the case-link half
  /// of "delete all my data".
  Future<void> deleteAllLinks() async {
    await ref.read(caseLinkRepositoryProvider).deleteAll();
    _dismissed.clear();
    state = state.copyWith(links: const [], suggestions: const []);
  }

  List<CaseLinkSuggestion> suggestionsFor(String letterId) => state.suggestions
      .where((s) => s.newLetterId == letterId || s.existingLetterId == letterId)
      .toList();

  List<CaseLinkSuggestion> _without(CaseLinkSuggestion suggestion) {
    return state.suggestions
        .where(
          (s) =>
              !(s.newLetterId == suggestion.newLetterId &&
                  s.existingLetterId == suggestion.existingLetterId),
        )
        .toList();
  }

  String _key(String a, String b) {
    final sorted = [a, b]..sort();
    return sorted.join('|');
  }
}
