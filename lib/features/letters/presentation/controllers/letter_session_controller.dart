import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../cases/presentation/controllers/case_controller.dart';
import '../../../reminders/presentation/controllers/reminders_controller.dart';
import '../../../replies/presentation/controllers/reply_controller.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../../domain/entities/analyzed_letter.dart';
import '../../domain/entities/letter_upload.dart';
import 'letter_session_state.dart';

final letterSessionControllerProvider =
    NotifierProvider<LetterSessionController, LetterSessionState>(
      LetterSessionController.new,
    );

/// Drives the scan -> verdict flow. UI emits intents; all async work is
/// represented as [AsyncValue] on the state — no BuildContext in here.
class LetterSessionController extends Notifier<LetterSessionState> {
  var _nextId = 0;

  @override
  LetterSessionState build() => const LetterSessionState();

  /// Analyzes a letter in the user's current explanation language and makes
  /// it the current verdict. Successful analyses join the recent list.
  Future<void> analyze(LetterUpload upload) => _run(upload);

  /// Re-explains the current letter in [language] without re-uploading.
  /// Also switches the app-wide explanation language so the choice sticks.
  Future<void> reExplain(String language) async {
    final current = state.current?.value;
    if (current == null) return;
    await ref
        .read(settingsControllerProvider.notifier)
        .setExplanationLanguage(language);
    await _run(current.upload, replacesId: current.id);
  }

  /// Retries the last failed or completed analysis.
  Future<void> retry(LetterUpload upload) => _run(upload);

  /// Opens an already-analyzed letter from the recent list on the verdict
  /// screen without re-running the engine.
  void open(AnalyzedLetter letter) {
    state = state.copyWith(current: AsyncValue.data(letter));
  }

  Future<void> _run(LetterUpload upload, {String? replacesId}) async {
    state = state.copyWith(current: const AsyncValue.loading());

    final language = ref.read(
      settingsControllerProvider.select((s) => s.explanationLanguage),
    );
    final result = await ref.read(analyzeLetterProvider)(
      upload: upload,
      explanationLanguage: language,
    );

    result.fold(
      (failure) {
        state = state.copyWith(
          current: AsyncValue.error(failure, StackTrace.current),
        );
      },
      (analysis) {
        final letter = AnalyzedLetter(
          id: replacesId ?? 'letter_${_nextId++}',
          upload: upload,
          analysis: analysis,
          analyzedAt: DateTime.now(),
        );
        // The letters seen before this one, for case-link matching.
        final priorLetters = state.recent
            .where((existing) => existing.id != letter.id)
            .toList();
        final recent = [letter, ...priorLetters];
        state = LetterSessionState(
          current: AsyncValue.data(letter),
          recent: recent,
        );
        unawaited(
          ref
              .read(analyticsServiceProvider)
              .logEvent(
                'letter_scanned',
                parameters: {
                  'category': analysis.category.wireName,
                  'urgency_tier': analysis.urgencyTier.wireName,
                },
              ),
        );
        // A confident future deadline gets a reminder automatically; the
        // controller applies its own eligibility rules. Fire-and-forget:
        // a scheduling hiccup must never block showing the verdict.
        unawaited(
          ref
              .read(remindersControllerProvider.notifier)
              .scheduleForLetter(letter),
        );
        // Propose case links against the letters seen so far — only
        // proposals; the user confirms them on the verdict screen.
        ref
            .read(caseControllerProvider.notifier)
            .suggestForLetter(newLetter: letter, existingLetters: priorLetters);
      },
    );
  }

  /// Permanently deletes [letterId] from this session and cascades to every
  /// derived record: its reminder, any case links referencing it, and its
  /// reply draft (if that's what's currently held). Letters themselves only
  /// ever live in this session's memory, so removing it from [recent] (and
  /// clearing [current] if it matches) is the whole story for the letter
  /// itself — the cascades handle everything persisted elsewhere.
  Future<void> deleteLetter(String letterId) async {
    final currentLetter = state.current?.value;
    state = LetterSessionState(
      current: currentLetter?.id == letterId ? null : state.current,
      recent: state.recent.where((l) => l.id != letterId).toList(),
    );

    await ref
        .read(remindersControllerProvider.notifier)
        .deleteForLetter(letterId);
    await ref
        .read(caseControllerProvider.notifier)
        .deleteLinksInvolving(letterId);

    final draft = ref.read(replyControllerProvider)?.value;
    if (draft?.letterId == letterId) {
      ref.read(replyControllerProvider.notifier).clear();
    }
  }

  /// Wipes every letter from this session and every derived record —
  /// reminders, case links, and any in-progress reply draft. Used by
  /// "delete all my data".
  Future<void> deleteAllLetters() async {
    state = const LetterSessionState();
    await ref.read(remindersControllerProvider.notifier).deleteAll();
    await ref.read(caseControllerProvider.notifier).deleteAllLinks();
    ref.read(replyControllerProvider.notifier).clear();
  }
}
