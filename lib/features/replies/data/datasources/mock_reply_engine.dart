import 'dart:convert';

import '../../../letters/domain/entities/analyzed_letter.dart';
import '../../domain/entities/drafted_reply.dart';
import 'reply_engine_data_source.dart';

/// Deterministic stand-in for the draft-reply Edge Function. Crucially it
/// drafts in the LETTER's original language (never the explanation
/// language), reproducing the core Phase 4 rule, and emits the same
/// wire-format JSON the real engine returns so the repository parses one way.
///
/// Templates cover the seed set's languages (de/en/es/fr/ur); any other
/// original language falls back to an English body, still tagged with the
/// letter's real original language so the DraftReply use case's
/// language-match check catches the mismatch and degrades gracefully rather
/// than presenting an unreadable "ready" reply.
class MockReplyEngine implements ReplyEngineDataSource {
  const MockReplyEngine();

  @override
  Future<String> draftReply({
    required AnalyzedLetter letter,
    required ReplyIntent intent,
  }) async {
    final language = letter.analysis.originalLanguage;
    final reference = letter.analysis.referenceNumber;
    final body = _template(language, intent, reference);

    return '```json\n'
        '${jsonEncode({'reply_language': language, 'content': body})}\n'
        '```';
  }

  String _template(String language, ReplyIntent intent, String? reference) {
    final ref = reference ?? '[reference number]';
    return switch (language) {
      'de' => _german(intent, ref),
      'es' => _spanish(intent, ref),
      'fr' => _french(intent, ref),
      'ur' => _urdu(intent, ref),
      _ => _english(intent, ref),
    };
  }

  // Each template keeps to facts and procedure — no legal argument, and a
  // [placeholder] wherever the user must add a personal detail themselves.
  String _english(ReplyIntent intent, String ref) {
    final opening = 'Dear Sir or Madam,\n\nRe: $ref\n\n';
    const closing = '\n\nYours faithfully,\n[Your name]';
    return opening +
        switch (intent) {
          ReplyIntent.acknowledgeAndRequestExtension =>
            'I acknowledge receipt of your letter. I am requesting a short '
                'extension of the deadline to [new date] so that I can '
                'gather the information required.',
          ReplyIntent.provideRequestedDocument =>
            'Please find enclosed the document you requested. If anything '
                'further is needed, please let me know.',
          ReplyIntent.dispute =>
            'I am writing to formally object to this matter and request a '
                'review. [Add the specific point you disagree with.]',
          ReplyIntent.confirmReceipt =>
            'I am writing to confirm that I have received your letter.',
        } +
        closing;
  }

  String _german(ReplyIntent intent, String ref) {
    final opening = 'Sehr geehrte Damen und Herren,\n\nZeichen: $ref\n\n';
    const closing = '\n\nMit freundlichen Grüßen,\n[Ihr Name]';
    return opening +
        switch (intent) {
          ReplyIntent.acknowledgeAndRequestExtension =>
            'hiermit bestätige ich den Erhalt Ihres Schreibens. Ich bitte '
                'um eine kurze Fristverlängerung bis zum [neues Datum].',
          ReplyIntent.provideRequestedDocument =>
            'anbei übersende ich Ihnen das angeforderte Dokument. Für '
                'Rückfragen stehe ich gerne zur Verfügung.',
          ReplyIntent.dispute =>
            'hiermit lege ich förmlich Einspruch ein und bitte um '
                'Überprüfung. [Bitte den strittigen Punkt ergänzen.]',
          ReplyIntent.confirmReceipt =>
            'hiermit bestätige ich den Erhalt Ihres Schreibens.',
        } +
        closing;
  }

  String _spanish(ReplyIntent intent, String ref) {
    final opening = 'Estimados señores:\n\nReferencia: $ref\n\n';
    const closing = '\n\nAtentamente,\n[Su nombre]';
    return opening +
        switch (intent) {
          ReplyIntent.acknowledgeAndRequestExtension =>
            'Acuso recibo de su carta y solicito una breve prórroga del '
                'plazo hasta el [nueva fecha].',
          ReplyIntent.provideRequestedDocument =>
            'Adjunto el documento solicitado. Quedo a su disposición para '
                'cualquier aclaración.',
          ReplyIntent.dispute =>
            'Por la presente formulo una objeción formal y solicito una '
                'revisión. [Añada el punto concreto que rebate.]',
          ReplyIntent.confirmReceipt => 'Le confirmo que he recibido su carta.',
        } +
        closing;
  }

  String _french(ReplyIntent intent, String ref) {
    final opening = 'Madame, Monsieur,\n\nRéférence : $ref\n\n';
    const closing =
        '\n\nVeuillez agréer mes salutations distinguées,\n[Votre nom]';
    return opening +
        switch (intent) {
          ReplyIntent.acknowledgeAndRequestExtension =>
            "J'accuse réception de votre courrier et sollicite un bref "
                "délai supplémentaire jusqu'au [nouvelle date].",
          ReplyIntent.provideRequestedDocument =>
            'Veuillez trouver ci-joint le document demandé. Je reste à '
                'votre disposition pour toute précision.',
          ReplyIntent.dispute =>
            'Je conteste formellement cette décision et sollicite un '
                'réexamen. [Précisez le point contesté.]',
          ReplyIntent.confirmReceipt =>
            'Je vous confirme la bonne réception de votre courrier.',
        } +
        closing;
  }

  String _urdu(ReplyIntent intent, String ref) {
    final opening = 'محترم جناب،\n\nحوالہ: $ref\n\n';
    const closing = '\n\nآپ کا مخلص،\n[آپ کا نام]';
    return opening +
        switch (intent) {
          ReplyIntent.acknowledgeAndRequestExtension =>
            'میں آپ کے خط کی وصولی کی تصدیق کرتا ہوں اور مہلت میں مختصر '
                'توسیع کی درخواست کرتا ہوں۔ [نئی تاریخ]',
          ReplyIntent.provideRequestedDocument =>
            'مطلوبہ دستاویز منسلک ہے۔ مزید کسی معلومات کی صورت میں مطلع '
                'فرمائیں۔',
          ReplyIntent.dispute =>
            'میں اس معاملے پر باضابطہ اعتراض درج کراتا ہوں اور نظرثانی کی '
                'درخواست کرتا ہوں۔ [متنازعہ نکتہ شامل کریں۔]',
          ReplyIntent.confirmReceipt =>
            'میں آپ کے خط کی وصولی کی تصدیق کرتا ہوں۔',
        } +
        closing;
  }
}
