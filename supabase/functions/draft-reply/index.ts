// draft-reply: drafts a concise, factual, procedural reply to an official
// letter, written in the LETTER's original language (never the reader's).
// The app never sends it — the user reviews, personalizes, and sends it
// themselves. All secrets stay server-side.
import Anthropic from 'npm:@anthropic-ai/sdk';
import { createClient } from 'npm:@supabase/supabase-js@2';

import { corsHeaders } from '../_shared/cors.ts';
import { type DraftedReply, parseReply } from './validate.ts';

const MODEL = 'claude-sonnet-4-6';

// Human-readable intent for the prompt, keyed by the app's ReplyIntent wire
// names. Deliberately factual/procedural — there is no "argue my case".
const INTENT_DESCRIPTIONS: Record<string, string> = {
  acknowledge_request_extension:
    'acknowledge the letter and request a short extension of the deadline',
  provide_document: 'state that the requested document is being provided',
  dispute: 'formally object and request a review, without arguing legal merits',
  confirm_receipt: 'confirm receipt of the letter',
};

function systemPrompt(originalLanguage: string): string {
  return `Draft a concise, polite, factual reply to this official letter, written in
${originalLanguage} (the language of the original letter, not the reader's
language) and in a register appropriate for the issuing body. State only facts
the user has confirmed; do not invent personal details — use a bracketed
[placeholder] where the user must fill something in. Do not offer legal
arguments or strategy — keep it procedural and factual. Output the letter body
ready for the user to review, add any personal details, and send.

Return JSON only: { "reply_language": "${originalLanguage}", "content": string }`;
}

const STRICT_RETRY = `Your previous response was malformed. Respond with ONLY the JSON object
{ "reply_language": string, "content": string } — no markdown fences, no
commentary. reply_language MUST be the original letter's language.`;

interface DraftRequest {
  document_id: string;
  intent: string;
  // The explanation JSON summary + reference number, sent by the app so the
  // reply engine has context without re-reading the letter image.
  explanation_summary: string;
  reference_number: string | null;
  original_language: string;
}

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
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

    const body = (await req.json()) as DraftRequest;
    if (
      !body.document_id ||
      !body.intent ||
      !body.original_language ||
      !INTENT_DESCRIPTIONS[body.intent]
    ) {
      return jsonResponse({ error: 'invalid_request' }, 400);
    }

    // The document must belong to the caller (RLS returns nothing otherwise).
    const { data: document, error: documentError } = await authClient
      .from('documents')
      .select('id')
      .eq('id', body.document_id)
      .maybeSingle();
    if (documentError) throw documentError;
    if (!document) return jsonResponse({ error: 'forbidden' }, 403);

    const reply = await draftWithClaude(body);
    if (!reply || reply.reply_language !== body.original_language) {
      // Degrade gracefully — never present an unusable reply as ready.
      return jsonResponse(
        {
          error: 'draft_failed',
          message:
            "We couldn't draft this reply in the letter's own language. " +
            'Please write your reply manually or ask someone you trust for '
            + 'help.',
        },
        422,
      );
    }

    const { error: insertError } = await authClient
      .from('drafted_replies')
      .insert({
        document_id: body.document_id,
        user_id: userId,
        reply_language: reply.reply_language,
        content: reply.content,
        status: 'draft',
      });
    if (insertError) throw insertError;

    return jsonResponse(reply);
  } catch (error) {
    console.error('draft-reply failed:', error);
    return jsonResponse({ error: 'internal_error' }, 500);
  }
});

function jsonResponse(payload: unknown, status = 200): Response {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

async function draftWithClaude(
  request: DraftRequest,
): Promise<DraftedReply | null> {
  const anthropic = new Anthropic({
    apiKey: Deno.env.get('ANTHROPIC_API_KEY')!,
  });

  const userMessage =
    `Letter summary: ${request.explanation_summary}\n` +
    `Reference number: ${request.reference_number ?? 'none'}\n` +
    `User's intent: ${INTENT_DESCRIPTIONS[request.intent]}`;

  for (let attempt = 0; attempt < 2; attempt++) {
    const response = await anthropic.messages.create({
      model: MODEL,
      max_tokens: 1024,
      system:
        attempt === 0
          ? systemPrompt(request.original_language)
          : `${systemPrompt(request.original_language)}\n\n${STRICT_RETRY}`,
      messages: [{ role: 'user', content: userMessage }],
    });

    const text = response.content
      .filter((block) => block.type === 'text')
      .map((block) => (block as { text: string }).text)
      .join('');

    const result = parseReply(text);
    if (result.ok) return result.value;
    console.warn(`draft attempt ${attempt + 1} malformed: ${result.reason}`);
  }
  return null;
}
