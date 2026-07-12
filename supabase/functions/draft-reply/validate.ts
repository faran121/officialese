// Validation for the draft-reply model response. Dependency-free so it can
// be verified in isolation. Mirrors
// lib/features/replies/data/models/drafted_reply_dto.dart — the two must
// agree: a reply the server persists is one the app accepts.

export interface DraftedReply {
  reply_language: string;
  content: string;
}

export type ParseResult =
  | { ok: true; value: DraftedReply }
  | { ok: false; reason: string };

export function stripCodeFences(raw: string): string {
  const text = raw.trim();
  const match = text.match(/^```[a-zA-Z]*\s*\n([\s\S]*?)\n?```$/);
  return match ? match[1].trim() : text;
}

/**
 * Parses and validates raw model output. `reply_language` and `content` must
 * both be present and non-empty. The caller additionally checks that
 * reply_language equals the original letter's language before persisting —
 * a reply the issuing body can't read is never shown as "ready to send".
 */
export function parseReply(raw: string): ParseResult {
  let decoded: unknown;
  try {
    decoded = JSON.parse(stripCodeFences(raw));
  } catch {
    return { ok: false, reason: 'response is not valid JSON' };
  }
  if (typeof decoded !== 'object' || decoded === null || Array.isArray(decoded)) {
    return { ok: false, reason: 'response is not a JSON object' };
  }
  const obj = decoded as Record<string, unknown>;

  const language = obj['reply_language'];
  if (typeof language !== 'string' || language.trim().length === 0) {
    return { ok: false, reason: 'reply_language must be a non-empty string' };
  }
  const content = obj['content'];
  if (typeof content !== 'string' || content.trim().length === 0) {
    return { ok: false, reason: 'content must be a non-empty string' };
  }
  return { ok: true, value: { reply_language: language, content } };
}
