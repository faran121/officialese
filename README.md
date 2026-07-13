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

## Features

- **Verdict-first triage** — routine / action-needed / urgent, with every
  extracted deadline or amount backed by the original-language snippet it
  came from, and low-confidence reads honestly disclosed rather than
  presented as fact.
- **Deadline reminders** — a local notification scheduled automatically for
  any confident, future deadline; toggleable in Settings.
- **Reply drafting** — a reply written in the letter's own original language,
  reviewed and sent by the user (the app never sends anything itself).
- **Case timeline** — suggests, but never auto-creates, links between letters
  that appear to belong to the same case (e.g. a fine and its reminder).
- **Sample letters** — a bundled 22-letter, 6-language calibration set so the
  whole product works fully offline with zero setup.
- **Offline-first** — already-scanned letters, reminders, and the case
  timeline stay fully usable without a connection; only new live capture
  needs one, and the app says so honestly rather than hanging.
- **Data control** — delete any single letter (cascading to its reminder and
  case links) or wipe everything on the device, each behind a confirmation
  dialog since deletion is irreversible.
- **Officialese Pro** — unlimited scans (vs. a free monthly limit, adjustable
  server-side via Remote Config without a release), extra explanation
  languages, via RevenueCat.
- **Accessibility & theming** — large text, high contrast, and light/dark
  appearance, all following the system by default.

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
  with zero per-test boilerplate. A fresh checkout with no external accounts
  (no Supabase, RevenueCat, or Firebase project) still runs the complete
  product against mocks.
- No secret ever ships in the app bundle. `SUPABASE_URL` / `SUPABASE_ANON_KEY`
  and the RevenueCat SDK key are public-by-design client values injected via
  `--dart-define`; the Anthropic key lives only in Supabase Edge Function env
  vars. CI runs `gitleaks` and `osv-scanner` on every push to catch
  regressions.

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
- Deadlines, amounts, and other extracted data are never invented — only
  surfaced when backed by a source snippet.

## Development

```bash
flutter pub get
flutter analyze --fatal-infos --fatal-warnings
flutter test
flutter run
```

Run without any `--dart-define` flags to use the mock-first providers (no
backend, RevenueCat, or Firebase project needed). To wire up real services:

```bash
flutter run \
  --dart-define=SUPABASE_URL=... \
  --dart-define=SUPABASE_ANON_KEY=... \
  --dart-define=REVENUECAT_API_KEY=... \
  --dart-define=FIREBASE_ENABLED=true   # also requires `flutterfire configure`
```

`seed/mock_letters/` holds the 22-letter calibration set (generically
written samples, no real correspondence) the understanding engine is built
and tuned against — including deliberately illegible, no-deadline, and
cross-language cases.

iOS targets a minimum deployment version of **15.0** (required by the
Firebase SDKs); Android/iOS builds, linting, and a coverage-gated test run
happen on every push via GitHub Actions (`.github/workflows/ci.yml`).

## Backend

- Schema + RLS: `supabase/migrations/`
- Edge Functions: `supabase/functions/`
  (`analyze-letter`, `draft-reply`, `link-case`)
