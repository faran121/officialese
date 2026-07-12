import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/analyzed_letter.dart';

/// Immutable state for the letter session: the analysis currently on the
/// verdict screen (null until the first scan) and the letters analyzed this
/// session, newest first.
class LetterSessionState {
  const LetterSessionState({this.current, this.recent = const []});

  /// Loading while the engine reads a letter, error on the cautious
  /// "couldn't process" path, data when a verdict is ready.
  final AsyncValue<AnalyzedLetter>? current;

  final List<AnalyzedLetter> recent;

  LetterSessionState copyWith({
    AsyncValue<AnalyzedLetter>? current,
    List<AnalyzedLetter>? recent,
  }) {
    return LetterSessionState(
      current: current ?? this.current,
      recent: recent ?? this.recent,
    );
  }
}
