# Officialese

Photograph or upload any official letter — a tax notice, visa document, fine,
bank letter, anything in bureaucratic language, in any language — and within
seconds get a calm, plain-language explanation: what it says, how urgent it
is, any deadline (always shown with the original snippet it came from), what
happens if it's ignored, a checklist of what to do, and a drafted reply in the
letter's own official language.

Officialese is an urgency-triage tool that happens to translate. Every screen
leads with the verdict — *routine* / *action needed* / *urgent* — because the
person's real first question is "am I in trouble, and is there a deadline?"

## Architecture

```text
Flutter (Riverpod + go_router)  — capture/upload, verdict UI, case timeline
        │  calls our own backend only (never third-party APIs directly)
        ▼
Supabase — Postgres (RLS) · Auth · Storage · Edge Functions (all secrets)
        └── Anthropic Claude API (vision + text, server-side only)
```

The app follows the feature-first, layered Clean architecture defined in
[flutter_app_coding_standards.md](flutter_app_coding_standards.md) — read it
before contributing; it is mandatory and non-negotiable.

- `lib/features/<feature>/{domain,data,presentation}` with inward-only
  dependencies; the domain layer is pure Dart.
- Providers default to mock implementations; `main.dart` overrides them to
  real backends in exactly one place, so the whole test suite runs offline
  with zero per-test boilerplate.
- No secret ever ships in the app bundle. `SUPABASE_URL` / `SUPABASE_ANON_KEY`
  (public-by-design client values) are injected via `--dart-define`; the
  Anthropic key lives only in Supabase Edge Function env vars.

## Non-negotiable product rules

- Never present an extracted deadline or amount without the exact
  original-language snippet it came from.
- Never present a guess as fact — low-confidence reads are disclosed
  ("please check line X yourself").
- Court, immigration-enforcement, and debt-litigation letters always
  recommend consulting a qualified professional; the app never gives legal,
  tax, or immigration advice or suggests legal strategy.
- Drafted replies are written in the original letter's language and are never
  auto-sent — the user reviews and sends them.
- The explanation language and the letter's original language are independent
  variables everywhere in the architecture.

## Development

```bash
flutter pub get
flutter analyze --fatal-infos --fatal-warnings
flutter test
flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
```

Run without dart-defines to use mock-first providers (no backend needed).

`seed/mock_letters/` holds the 22-letter calibration set (generically
written samples, no real correspondence) the understanding engine is built
and tuned against — including deliberately illegible, no-deadline, and
cross-language cases.

## Backend

- Schema + RLS: `supabase/migrations/`
- Edge Functions (Phase 1+): `supabase/functions/`
  (`analyze-letter`, `draft-reply`, `link-case`)
