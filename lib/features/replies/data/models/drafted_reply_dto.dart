import 'dart:convert';

import '../../domain/entities/drafted_reply.dart';

/// Raised when a draft-reply response violates the contract. The caller
/// retries once, then degrades to the cautious failure — a reply the app
/// can't verify is never shown as ready to send.
class MalformedReplyException implements Exception {
  const MalformedReplyException(this.reason);

  final String reason;

  @override
  String toString() => 'MalformedReplyException: $reason';
}

/// Strips markdown code fences the model may wrap around its JSON.
String stripReplyFences(String raw) {
  var text = raw.trim();
  final fence = RegExp(r'^```[a-zA-Z]*\s*\n([\s\S]*?)\n?```$');
  final match = fence.firstMatch(text);
  if (match != null) text = match.group(1)!.trim();
  return text;
}

/// DTO for the draft-reply response. Hand-written: the contract requires
/// that the reply language and body both be present and non-empty, which is
/// cross-field validation codegen can't express.
class DraftedReplyDto {
  const DraftedReplyDto({required this.replyLanguage, required this.content});

  factory DraftedReplyDto.fromModelOutput(String raw) {
    final Object? decoded;
    try {
      decoded = jsonDecode(stripReplyFences(raw));
    } on FormatException catch (e) {
      throw MalformedReplyException('response is not valid JSON: $e');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const MalformedReplyException('response is not a JSON object');
    }
    return DraftedReplyDto.fromJson(decoded);
  }

  factory DraftedReplyDto.fromJson(Map<String, dynamic> json) {
    final language = json['reply_language'];
    if (language is! String || language.trim().isEmpty) {
      throw const MalformedReplyException(
        'reply_language must be a non-empty string',
      );
    }
    final content = json['content'];
    if (content is! String || content.trim().isEmpty) {
      throw const MalformedReplyException('content must be a non-empty string');
    }
    return DraftedReplyDto(replyLanguage: language, content: content);
  }

  final String replyLanguage;
  final String content;

  DraftedReply toEntity({
    required String letterId,
    required ReplyIntent intent,
  }) {
    return DraftedReply(
      letterId: letterId,
      replyLanguage: replyLanguage,
      intent: intent,
      content: content,
    );
  }
}
