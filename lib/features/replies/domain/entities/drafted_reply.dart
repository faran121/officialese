/// What the user wants the reply to accomplish. Strictly factual and
/// procedural — there is deliberately no "argue my case" intent.
enum ReplyIntent {
  acknowledgeAndRequestExtension(
    'acknowledge_request_extension',
    'Acknowledge and ask for more time',
  ),
  provideRequestedDocument(
    'provide_document',
    'Provide the requested document',
  ),
  dispute('dispute', 'Dispute / object formally'),
  confirmReceipt('confirm_receipt', 'Confirm receipt');

  const ReplyIntent(this.wireName, this.label);

  final String wireName;
  final String label;
}

enum DraftedReplyStatus {
  draft('draft'),
  sentByUser('sent_by_user');

  const DraftedReplyStatus(this.wireName);

  final String wireName;
}

/// A reply drafted for the user to review, personalize, and send
/// themselves. [replyLanguage] is ALWAYS the original letter's language —
/// the issuing body reads German even when the user reads Urdu. The app
/// never sends anything.
class DraftedReply {
  const DraftedReply({
    required this.letterId,
    required this.replyLanguage,
    required this.intent,
    required this.content,
    this.status = DraftedReplyStatus.draft,
  });

  final String letterId;
  final String replyLanguage;
  final ReplyIntent intent;
  final String content;
  final DraftedReplyStatus status;
}
