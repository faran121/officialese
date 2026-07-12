// deno test supabase/functions/analyze-letter/validate_test.ts
import { assert, assertEquals } from 'jsr:@std/assert';

import { parseAnalysis, stripCodeFences } from './validate.ts';

function validResponse(): Record<string, unknown> {
  return {
    original_language: 'de',
    issuing_body: 'Finanzamt Musterstadt',
    reference_number: '123/456/78901',
    category: 'tax',
    urgency_tier: 'action_needed',
    verdict_summary: 'One document is needed before mid-August.',
    full_explanation: 'The tax office needs one receipt.',
    extracted_fields: [
      {
        field_type: 'deadline',
        value: '2026-08-15',
        source_snippet: 'bis zum 15.08.2026 nachzureichen',
        confidence: 0.95,
      },
    ],
    consequence_if_ignored: 'The deduction may be refused.',
    action_checklist: ['Find the receipt.', 'Send it before 15.08.2026.'],
    professional_consultation_recommended: false,
  };
}

Deno.test('parses a valid response', () => {
  const result = parseAnalysis(JSON.stringify(validResponse()));
  assert(result.ok);
  assertEquals(result.value.category, 'tax');
  assertEquals(result.value.extracted_fields[0].value, '2026-08-15');
});

Deno.test('strips markdown fences', () => {
  const wrapped = '```json\n' + JSON.stringify(validResponse()) + '\n```';
  assertEquals(stripCodeFences(wrapped), JSON.stringify(validResponse()));
  assert(parseAnalysis(wrapped).ok);
});

Deno.test('REJECTS a deadline missing its source snippet', () => {
  const response = validResponse();
  (response.extracted_fields as Record<string, unknown>[])[0] = {
    field_type: 'deadline',
    value: '2026-08-15',
    confidence: 0.95,
  };
  const result = parseAnalysis(JSON.stringify(response));
  assert(!result.ok);
  assert(result.reason.includes('source_snippet'));
});

Deno.test('REJECTS a blank source snippet', () => {
  const response = validResponse();
  ((response.extracted_fields as Record<string, unknown>[])[0] as Record<
    string,
    unknown
  >).source_snippet = '   ';
  assert(!parseAnalysis(JSON.stringify(response)).ok);
});

Deno.test('REJECTS invalid confidence values', () => {
  for (const bad of [-0.1, 1.5, 'high', null]) {
    const response = validResponse();
    ((response.extracted_fields as Record<string, unknown>[])[0] as Record<
      string,
      unknown
    >).confidence = bad;
    assert(!parseAnalysis(JSON.stringify(response)).ok);
  }
});

Deno.test('REJECTS unknown enums', () => {
  for (const [key, value] of [
    ['category', 'parking'],
    ['urgency_tier', 'panic'],
  ]) {
    const response = validResponse();
    response[key] = value;
    assert(!parseAnalysis(JSON.stringify(response)).ok);
  }
});

Deno.test('REJECTS non-JSON and non-object output', () => {
  assert(!parseAnalysis('I could not read this letter.').ok);
  assert(!parseAnalysis('[1, 2, 3]').ok);
});

Deno.test('accepts null reference_number and empty fields list', () => {
  const response = validResponse();
  response.reference_number = null;
  response.consequence_if_ignored = null;
  response.extracted_fields = [];
  const result = parseAnalysis(JSON.stringify(response));
  assert(result.ok);
  assertEquals(result.value.reference_number, null);
  assertEquals(result.value.extracted_fields.length, 0);
});

Deno.test('REJECTS a non-boolean consultation flag', () => {
  const response = validResponse();
  response.professional_consultation_recommended = 'yes';
  assert(!parseAnalysis(JSON.stringify(response)).ok);
});
