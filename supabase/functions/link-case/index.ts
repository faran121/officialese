// link-case: triggered after a new letter is analyzed. Looks at the user's
// other documents for a matching reference number or a related issuing
// body + category within a time window, and returns proposed links for the
// user to confirm. It NEVER writes a case_links row itself — the case
// timeline is a suggestion the user approves in the app.
import { createClient } from 'npm:@supabase/supabase-js@2';

import { corsHeaders } from '../_shared/cors.ts';
import { type DocumentRow, suggestCaseLinks } from './match.ts';

interface LinkRequest {
  document_id: string;
}

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const authClient = createClient(
      Deno.env.get('SUPABASE_URL')!,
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

    const body = (await req.json()) as LinkRequest;
    if (!body.document_id) return jsonResponse({ error: 'invalid_request' }, 400);

    // RLS scopes every read to the caller's own documents automatically.
    const { data: rows, error } = await authClient
      .from('documents')
      .select('id, issuing_body, category, reference_number, created_at');
    if (error) throw error;

    const documents = (rows ?? []) as DocumentRow[];
    const newDoc = documents.find((d) => d.id === body.document_id);
    if (!newDoc) return jsonResponse({ error: 'forbidden' }, 403);

    const suggestions = suggestCaseLinks(
      newDoc,
      documents.filter((d) => d.id !== newDoc.id),
    );

    // Suggestions only — the app persists a case_links row when the user
    // confirms one, subject to RLS requiring both endpoints be theirs.
    return jsonResponse({ suggestions });
  } catch (error) {
    console.error('link-case failed:', error);
    return jsonResponse({ error: 'internal_error' }, 500);
  }
});

function jsonResponse(payload: unknown, status = 200): Response {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}
