# joga-app

Flutter app for Joga Sports: find, book and play recreational football, with
stats, streaks and rewards. One codebase, two builds:

- **Demo** (default): in-memory dummy data for a player called Ray. Used for pitches.
- **Real backend** (`USE_FAKE=false`): Supabase. Staging only, no real users yet.

The GitHub repo is `joga-app`; the local folder and Dart package are `joga_sports`.

## Current priorities (Dec 2026)

1. **Pitch demo** is the main focus.
2. Then: backend round 2 (match control, admin, impact, host), Apple and Google
   sign-in, payments.

How bookings are paid is **undecided**. Don't build on an assumed answer.
Agreed product decisions are in `docs/DECISIONS.md`: update it before the code.

## Stack

Flutter 3.41.4 (pinned for Vercel in `vercel.json`), Dart `^3.6`, `go_router`,
`supabase_flutter`, `sign_in_with_apple`. No state-management package, no
code generation. Hosted on Vercel (web).

## Layout

```
lib/main.dart         Picks demo or real services from Env.useFake
lib/core/             config, di (AppServices), l10n, router, theme, shared widgets
lib/data/models/      Plain immutable models with copyWith
lib/data/repositories/  Interfaces the screens use
lib/data/fake/        Demo implementation and seed data
lib/data/supabase/    Real implementation; db.dart has row, enum and error helpers
lib/features/         One folder per screen or flow; demo/ is the presenter tools
test/                 Unit and widget tests; test/backend/ needs local Supabase
docs/                 SCREENS (routes), DECISIONS, BACKEND_PLAN, DEMO_SCRIPT
```

## Commands

```bash
flutter pub get
flutter run -d chrome                                           # demo
flutter run -d chrome --dart-define-from-file=env/local.json    # local Supabase
flutter run -d chrome --dart-define-from-file=env/staging.json  # staging
flutter analyze
flutter test --timeout 30s
flutter test test/auth_flow_test.dart                           # one file
flutter build web --release

# Contract tests: local Supabase must be running and freshly reset
flutter test test/backend --dart-define-from-file=env/local.json --dart-define=BACKEND_TESTS=true
```

`tool/setup.sh` is first-time setup only: it also runs `dart fix --apply` and
formats everything.

## Conventions

- Screens call `context.services.<repo>`; never import `data/fake` or `data/supabase`
  (only `features/demo/` does).
- A repository interface change needs both the fake and Supabase versions.
  Unwired features use a `NotYet…Repository`.
- Copy comes from `context.s`: add to `app_strings.dart` and `strings_en.dart`.
  English only.
- Colours, spacing and text styles from `core/theme`; routes from `Routes.*`;
  product names and prices from `AppConfig`.
- One screen per file, with its private widgets in the same file.
- Wrap Supabase calls in `guard()` so errors reach screens as readable sentences.
- Add user-visible changes to `CHANGELOG.md`.

## Git

Work on a branch. Never commit, push, open or merge PRs: Richard does those.
Give him the commands.

## Gotchas

- With no `--dart-define`, you get the demo. If real data is missing, check that first.
- Demo tools (presenter panel, Pitch button) must never show on real-backend builds.
- Money is in the minor unit of the game's currency (GBP, KES, GEL). The wallet
  holds pounds and works for UK games only.
- Show kick-offs on the city's clock (`City.wallClock`), not the device's.
- Browser-only code goes in `core/platform/device_actions_web.dart`, with a
  matching stub, or iOS and Android builds break.
- `env/*.json` is committed: publishable keys only, never secrets.
- Vercel limits the build command to 256 characters, so build logic lives in
  `tool/vercel_build.sh`.
- The code isn't fully `dart format`-clean. Format only files you touch, to keep
  diffs small.
- As of 27 Dec 2026, `test/host_test.dart` hangs at its "host dashboard" widget
  test (so plain `flutter test` never finishes), and `demo_polish_test.dart` and
  `pitch_button_test.dart` have failures. Remove this line once fixed.
