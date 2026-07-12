// Validation for the analyze-letter model response. Dependency-free so it can
// be unit-tested with `deno test` (or any TS runtime) in isolation.
//
// This mirrors the client-side validation in
// lib/features/letters/data/models/letter_analysis_dto.dart — the two must
// agree: a response the server persists must always be one the app accepts.

export const CATEGORIES = [
  'tax',
  'fine',
  'visa_immigration',
  'bank',
  'school',
  'debt_collection',
  'insurance',
  'legal_court',
  'other',
] as const;

export const URGENCY_TIERS = ['routine', 'action_needed', 'urgent'] as const;

export const FIELD_TYPES = ['deadline', 'amount'] as const;

export interface ExtractedField {
  field_type: (typeof FIELD_TYPES)[number];
  value: string;
  source_snippet: string;
  confidence: number;
}

export interface LetterAnalysis {
  original_language: string;
  issuing_body: string;
  reference_number: string | null;
  category: (typeof CATEGORIES)[number];
  urgency_tier: (typeof URGENCY_TIERS)[number];
  verdict_summary: string;
  full_explanation: string;
  extracted_fields: ExtractedField[];
  consequence_if_ignored: string | null;
  action_checklist: string[];
  professional_consultation_recommended: boolean;
}

export type ParseResult =
  | { ok: true; value: LetterAnalysis }
  | { ok: false; reason: string };

/** Strips a markdown code fence the model may wrap around its JSON. */
export function stripCodeFences(raw: string): string {
  const text = raw.trim();
  const match = text.match(/^```[a-zA-Z]*\s*\n([\s\S]*?)\n?```$/);
  return match ? match[1].trim() : text;
}

function requireString(
  obj: Record<string, unknown>,
  key: string,
): string | null {
  const value = obj[key];
  if (typeof value !== 'string' || value.trim().length === 0) return null;
  return value;
}

/**
 * Parses and strictly validates raw model output. Any violation — most
 * critically a deadline or amount without a non-empty source_snippet — makes
 * the WHOLE response malformed. The caller retries once with a stricter
 * instruction; an unverifiable extracted field is never persisted silently.
 */
export function parseAnalysis(raw: string): ParseResult {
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

  for (const key of [
    'original_language',
    'issuing_body',
    'verdict_summary',
    'full_explanation',
  ]) {
    if (requireString(obj, key) === null) {
      return { ok: false, reason: `"${key}" must be a non-empty string` };
    }
  }

  const referenceNumber = obj['reference_number'];
  if (referenceNumber !== null && typeof referenceNumber !== 'string') {
    return { ok: false, reason: 'reference_number must be a string or null' };
  }

  const category = obj['category'];
  if (
    typeof category !== 'string' ||
    !(CATEGORIES as readonly string[]).includes(category)
  ) {
    return { ok: false, reason: `unknown category "${String(category)}"` };
  }

  const tier = obj['urgency_tier'];
  if (
    typeof tier !== 'string' ||
    !(URGENCY_TIERS as readonly string[]).includes(tier)
  ) {
    return { ok: false, reason: `unknown urgency_tier "${String(tier)}"` };
  }

  const rawFields = obj['extracted_fields'];
  if (!Array.isArray(rawFields)) {
    return { ok: false, reason: 'extracted_fields must be a list' };
  }
  const fields: ExtractedField[] = [];
  for (const rawField of rawFields) {
    if (typeof rawField !== 'object' || rawField === null) {
      return { ok: false, reason: 'extracted field must be a JSON object' };
    }
    const field = rawField as Record<string, unknown>;

    const fieldType = field['field_type'];
    if (
      typeof fieldType !== 'string' ||
      !(FIELD_TYPES as readonly string[]).includes(fieldType)
    ) {
      return { ok: false, reason: `unknown field_type "${String(fieldType)}"` };
    }

    // The core safety rule: no snippet, no field, no response.
    const snippet = field['source_snippet'];
    if (typeof snippet !== 'string' || snippet.trim().length === 0) {
      return {
        ok: false,
        reason: `${fieldType} field is missing its source_snippet`,
      };
    }

    const value = requireString(field, 'value');
    if (value === null) {
      return { ok: false, reason: `${fieldType} field has an empty value` };
    }

    const confidence = field['confidence'];
    if (typeof confidence !== 'number' || confidence < 0 || confidence > 1) {
      return {
        ok: false,
        reason: `${fieldType} field has an invalid confidence`,
      };
    }

    fields.push({
      field_type: fieldType as ExtractedField['field_type'],
      value,
      source_snippet: snippet,
      confidence,
    });
  }

  const consequence = obj['consequence_if_ignored'];
  if (consequence !== null && typeof consequence !== 'string') {
    return {
      ok: false,
      reason: 'consequence_if_ignored must be a string or null',
    };
  }

  const checklist = obj['action_checklist'];
  if (
    !Array.isArray(checklist) ||
    checklist.some((item) => typeof item !== 'string')
  ) {
    return { ok: false, reason: 'action_checklist must be a list of strings' };
  }

  const consultation = obj['professional_consultation_recommended'];
  if (typeof consultation !== 'boolean') {
    return {
      ok: false,
      reason: 'professional_consultation_recommended must be a boolean',
    };
  }

  return {
    ok: true,
    value: {
      original_language: obj['original_language'] as string,
      issuing_body: obj['issuing_body'] as string,
      reference_number: (referenceNumber ?? null) as string | null,
      category: category as LetterAnalysis['category'],
      urgency_tier: tier as LetterAnalysis['urgency_tier'],
      verdict_summary: obj['verdict_summary'] as string,
      full_explanation: obj['full_explanation'] as string,
      extracted_fields: fields,
      consequence_if_ignored: (consequence ?? null) as string | null,
      action_checklist: checklist as string[],
      professional_consultation_recommended: consultation,
    },
  };
}
