import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../letters/domain/entities/analyzed_letter.dart';
import '../../domain/entities/drafted_reply.dart';

/// Holds the reply currently being drafted for review. Null until the user
/// picks an intent. The controller only ever *drafts* — sending is the
/// user's action, performed from the UI (copy / open mail), never here.
final replyControllerProvider =
    NotifierProvider<ReplyController, AsyncValue<DraftedReply>?>(
      ReplyController.new,
    );

class ReplyController extends Notifier<AsyncValue<DraftedReply>?> {
  @override
  AsyncValue<DraftedReply>? build() => null;

  Future<void> draft({
    required AnalyzedLetter letter,
    required ReplyIntent intent,
  }) async {
    state = const AsyncValue.loading();
    final result = await ref.read(draftReplyProvider)(
      letter: letter,
      intent: intent,
    );
    state = result.fold(
      (failure) => AsyncValue.error(failure, StackTrace.current),
      AsyncValue.data,
    );
    if (result.isRight()) {
      await ref
          .read(analyticsServiceProvider)
          .logEvent('reply_drafted', parameters: {'intent': intent.wireName});
    }
  }

  /// Records that the user sent the reply themselves (drives the "you send
  /// this" status). The app has still sent nothing.
  void markSentByUser() {
    final current = state?.value;
    if (current == null) return;
    state = AsyncValue.data(
      DraftedReply(
        letterId: current.letterId,
        replyLanguage: current.replyLanguage,
        intent: current.intent,
        content: current.content,
        status: DraftedReplyStatus.sentByUser,
      ),
    );
  }

  void clear() => state = null;
}
