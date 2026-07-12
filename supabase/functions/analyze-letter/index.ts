// analyze-letter: reads an official letter (image or PDF) with Claude's
// vision capability, classifies it, extracts verifiable fields, and produces
// the calm, tiered explanation — all in one reasoning pass, entirely
// server-side. The Anthropic API key lives only in this function's env.
import Anthropic from 'npm:@anthropic-ai/sdk';
import { createClient } from 'npm:@supabase/supabase-js@2';

import { corsHeaders } from '../_shared/cors.ts';
import { type LetterAnalysis, parseAnalysis } from './validate.ts';

const MODEL = 'claude-sonnet-4-6';
const FREE_MONTHLY_SCAN_LIMIT = 5;

const SYSTEM_PROMPT = `You help a worried person understand an official letter (tax, legal, government,
financial, or institutional) written in a language that may not be their own.
Read the letter carefully in its original language.

Lead with reassurance where warranted — most official letters are routine.
Never invent a deadline, amount, or consequence that is not clearly stated in
the letter. If something is unclear or the image quality prevents confident
reading, say so explicitly rather than guessing.

For any deadline or amount you extract, you MUST include the exact original-
language snippet it came from, so the person can verify it themselves.

If this letter concerns a court matter, immigration/deportation enforcement,
or debt collection litigation, set professional_consultation_recommended to
true and keep your own guidance strictly factual and procedural — do not
suggest a legal strategy.

Return JSON only:
{
  "original_language": string,
  "issuing_body": string,
  "reference_number": string|null,
  "category": "tax"|"fine"|"visa_immigration"|"bank"|"school"|"debt_collection"|"insurance"|"legal_court"|"other",
  "urgency_tier": "routine"|"action_needed"|"urgent",
  "verdict_summary": string,
  "full_explanation": string,
  "extracted_fields": [
    { "field_type": "deadline"|"amount", "value": string, "source_snippet": string, "confidence": number }
  ],
  "consequence_if_ignored": string|null,
  "action_checklist": [ string ],
  "professional_consultation_recommended": boolean
}

verdict_summary is ONE calm, plain sentence that leads every result.
full_explanation is 2-4 plain-language sentences.
verdict_summary, full_explanation, consequence_if_ignored, and every
action_checklist item are written in the explanation language given in the
user message. source_snippet stays in the letter's original language.`;

const STRICT_RETRY_INSTRUCTION = `Your previous response was malformed. Respond with ONLY the JSON object —
no markdown fences, no commentary. Every "deadline" or "amount" entry in
extracted_fields MUST include a non-empty "source_snippet" containing the
exact original-language text it came from. If you cannot quote a source
snippet for a value, omit that extracted field entirely rather than guessing.`;

interface AnalyzeRequest {
  storage_path: string;
  explanation_language: string;
  source: 'camera' | 'file_upload' | 'share_sheet';
}

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    // Auth client: acts as the caller, so RLS applies to every read/write.
    const authClient = createClient(
      supabaseUrl,
      Deno.env.get('SUPABASE_ANON_KEY')!,
      {
        global: {
          headers: { Authorization: req.headers.get('Authorization') ?? '' },
        },
      },
    );

    const { data: userData, error: userError } =
      await authClient.auth.getUser();
    if (userError || !userData.user) {
      return jsonResponse({ error: 'not_authenticated' }, 401);
    }
    const userId = userData.user.id;

    const body = (await req.json()) as AnalyzeRequest;
    if (!body.storage_path || !body.explanation_language || !body.source) {
      return jsonResponse({ error: 'invalid_request' }, 400);
    }
    // A user may only analyze documents in their own storage folder.
    if (!body.storage_path.startsWith(`${userId}/`)) {
      return jsonResponse({ error: 'forbidden' }, 403);
    }

    // Atomic free-tier cap: raises free_scan_limit_reached and rolls back
    // when two concurrent scans race for the last slot.
    const { error: scanError } = await authClient.rpc('consume_scan', {
      free_monthly_limit: FREE_MONTHLY_SCAN_LIMIT,
    });
    if (scanError) {
      if (scanError.message.includes('free_scan_limit_reached')) {
        return jsonResponse({ error: 'free_scan_limit_reached' }, 402);
      }
      throw scanError;
    }

    // Service client only for storage download; all row writes go through
    // the auth client so RLS stays in force.
    const serviceClient = createClient(
      supabaseUrl,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    );
    const { data: blob, error: downloadError } = await serviceClient.storage
      .from('letters')
      .download(body.storage_path);
    if (downloadError || !blob) {
      return jsonResponse({ error: 'document_not_found' }, 404);
    }

    const bytes = new Uint8Array(await blob.arrayBuffer());
    const mediaType = detectMediaType(body.storage_path, blob.type);
    if (!mediaType) {
      return jsonResponse({ error: 'unsupported_file_type' }, 415);
    }

    const analysis = await analyzeWithClaude(
      bytes,
      mediaType,
      body.explanation_language,
    );
    if (!analysis) {
      // Graceful degradation: a cautious result, never a crash or a guess.
      return jsonResponse(
        {
          error: 'analysis_failed',
          message:
            "We couldn't fully process this letter. Please try a clearer " +
            'photo, or have the letter reviewed by someone you trust.',
        },
        422,
      );
    }

    const documentId = await persistAnalysis(
      authClient,
      userId,
      body,
      analysis,
    );

    return jsonResponse({
      document_id: documentId,
      explanation_language: body.explanation_language,
      ...analysis,
    });
  } catch (error) {
    console.error('analyze-letter failed:', error);
    return jsonResponse({ error: 'internal_error' }, 500);
  }
});

function jsonResponse(payload: unknown, status = 200): Response {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

function detectMediaType(path: string, blobType: string): string | null {
  const known = ['image/jpeg', 'image/png', 'image/webp', 'application/pdf'];
  if (known.includes(blobType)) return blobType;
  const lower = path.toLowerCase();
  if (lower.endsWith('.pdf')) return 'application/pdf';
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.webp')) return 'image/webp';
  if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
  return null;
}

function toBase64(bytes: Uint8Array): string {
  let binary = '';
  const chunkSize = 0x8000;
  for (let i = 0; i < bytes.length; i += chunkSize) {
    binary += String.fromCharCode(...bytes.subarray(i, i + chunkSize));
  }
  return btoa(binary);
}

/**
 * One reasoning pass over the letter. Validates the response strictly and
 * retries once with a stricter instruction on malformed output; returns null
 * when both attempts fail.
 */
async function analyzeWithClaude(
  bytes: Uint8Array,
  mediaType: string,
  explanationLanguage: string,
): Promise<LetterAnalysis | null> {
  const anthropic = new Anthropic({
    apiKey: Deno.env.get('ANTHROPIC_API_KEY')!,
  });

  const data = toBase64(bytes);
  const documentBlock =
    mediaType === 'application/pdf'
      ? {
          type: 'document' as const,
          source: {
            type: 'base64' as const,
            media_type: 'application/pdf' as const,
            data,
          },
        }
      : {
          type: 'image' as const,
          source: {
            type: 'base64' as const,
            media_type: mediaType as 'image/jpeg' | 'image/png' | 'image/webp',
            data,
          },
        };

  const userContent = [
    documentBlock,
    {
      type: 'text' as const,
      text: `Explanation language: ${explanationLanguage}`,
    },
  ];

  for (let attempt = 0; attempt < 2; attempt++) {
    const response = await anthropic.messages.create({
      model: MODEL,
      max_tokens: 4096,
      thinking: { type: 'adaptive' },
      system:
        attempt === 0
          ? SYSTEM_PROMPT
          : `${SYSTEM_PROMPT}\n\n${STRICT_RETRY_INSTRUCTION}`,
      messages: [{ role: 'user', content: userContent }],
    });

    const text = response.content
      .filter((block) => block.type === 'text')
      .map((block) => (block as { text: string }).text)
      .join('');

    const result = parseAnalysis(text);
    if (result.ok) return result.value;
    console.warn(`attempt ${attempt + 1} malformed: ${result.reason}`);
  }
  return null;
}

/** Persists documents + extracted_fields + explanations under the user's RLS. */
async function persistAnalysis(
  client: ReturnType<typeof createClient>,
  userId: string,
  request: AnalyzeRequest,
  analysis: LetterAnalysis,
): Promise<string> {
  const { data: document, error: documentError } = await client
    .from('documents')
    .insert({
      user_id: userId,
      storage_path: request.storage_path,
      original_language: analysis.original_language,
      source: request.source,
      category: analysis.category,
      urgency_tier: analysis.urgency_tier,
      issuing_body: analysis.issuing_body,
      reference_number: analysis.reference_number,
    })
    .select('id')
    .single();
  if (documentError) throw documentError;
  const documentId = (document as { id: string }).id;

  if (analysis.extracted_fields.length > 0) {
    const { error: fieldsError } = await client.from('extracted_fields').insert(
      analysis.extracted_fields.map((field) => ({
        document_id: documentId,
        field_type: field.field_type,
        value: field.value,
        source_snippet: field.source_snippet,
        confidence: field.confidence,
      })),
    );
    if (fieldsError) throw fieldsError;
  }

  const { error: explanationError } = await client.from('explanations').insert({
    document_id: documentId,
    explanation_language: request.explanation_language,
    verdict_summary: analysis.verdict_summary,
    full_explanation: analysis.full_explanation,
    action_checklist: analysis.action_checklist,
    consequence_if_ignored: analysis.consequence_if_ignored,
    professional_consultation_recommended:
      analysis.professional_consultation_recommended,
  });
  if (explanationError) throw explanationError;

  return documentId;
}
