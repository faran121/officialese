// Case-link matching, mirrored from
// lib/features/cases/domain/usecases/suggest_case_links.dart. Dependency-free
// so it can be verified in isolation. This never auto-links — it only
// proposes case_links rows for the user to confirm.

export const CASE_LINK_TIME_WINDOW_MS = 180 * 24 * 60 * 60 * 1000;

export interface DocumentRow {
  id: string;
  issuing_body: string | null;
  category: string;
  reference_number: string | null;
  created_at: string; // ISO 8601
}

export interface CaseLinkSuggestion {
  new_letter_id: string;
  existing_letter_id: string;
  existing_issuing_body: string;
  relationship: 'same_case' | 'follow_up';
  reason: string;
}

function normalize(value: string | null): string | null {
  if (value === null) return null;
  const trimmed = value.trim().toLowerCase();
  return trimmed.length === 0 ? null : trimmed;
}

/**
 * Proposes links between a newly analyzed document and the user's existing
 * documents. Two signals, strongest first:
 * 1. Same reference number -> same_case (ignores the time window).
 * 2. Same issuing body + category within the window -> follow_up.
 */
export function suggestCaseLinks(
  newDoc: DocumentRow,
  existingDocs: DocumentRow[],
): CaseLinkSuggestion[] {
  const suggestions: CaseLinkSuggestion[] = [];
  const newReference = normalize(newDoc.reference_number);
  const newBody = normalize(newDoc.issuing_body);
  const newTime = Date.parse(newDoc.created_at);

  for (const existing of existingDocs) {
    if (existing.id === newDoc.id) continue;

    const existingReference = normalize(existing.reference_number);
    if (newReference !== null && newReference === existingReference) {
      suggestions.push({
        new_letter_id: newDoc.id,
        existing_letter_id: existing.id,
        existing_issuing_body: existing.issuing_body ?? '',
        relationship: 'same_case',
        reason:
          `Same reference number (${existing.reference_number}) as an ` +
          `earlier letter from ${existing.issuing_body ?? 'the same body'}.`,
      });
      continue;
    }

    const sameBody = newBody !== null && normalize(existing.issuing_body) === newBody;
    const sameCategory = existing.category === newDoc.category;
    const within =
      Math.abs(newTime - Date.parse(existing.created_at)) <=
      CASE_LINK_TIME_WINDOW_MS;
    if (sameBody && sameCategory && within) {
      suggestions.push({
        new_letter_id: newDoc.id,
        existing_letter_id: existing.id,
        existing_issuing_body: existing.issuing_body ?? '',
        relationship: 'follow_up',
        reason:
          `Also from ${existing.issuing_body ?? 'the same body'} about a ` +
          `${existing.category.replace(/_/g, ' ')} matter.`,
      });
    }
  }
  return suggestions;
}
