# Changelog

## 0.3.3 – Pitch button for phones

- On phones and smaller screens, a lime **Pitch** button replaces the
  laptop presenter panel (and the old reset / all-screens buttons):
  - Tap it for the Player story / Host story toggle, numbered steps with
    talking points, Next step, Demo city, All screens and Reset demo, in
    a sheet that slides up
  - During a story it shows "3/12 · Next" so the presenter can tap
    through one-handed; "Done" on the last step
  - Drag it to move it; long-press to hide it. Profile › Demo tools ›
    Pitch button turns it back on
- The laptop panel and the phone button share the same story progress
- Demo only: never shown on staging or the real app

## 0.3.2 – Pitch-ready demo, round B: hosts

- **Host dashboard** (`/host`) for venue owners: fill rate, games,
  players, pitch hire paid to them, repeat players, no-shows, off-peak
  slots filled, fill by day, upcoming games at the venue, the organisers
  running games there, and weekly payouts. Switch between venues. Amounts
  in the venue's currency
- **Create a game** (`/host/new-game`): venue, pitch, day, kick-off (venue
  time), format, price per player, who it's for, and a live preview of
  the card in Find. "Put it live" opens the new game. In the demo,
  players start booking it every few seconds until one space is left
- Presenter **Host story** now starts with the host dashboard and Create a
  game, then game day, match control, results, operations and impact
- Profile demo tools: "Open host dashboard" when viewing as Organiser or
  Admin. Demo index has both new screens
- Admin: removed the Players, Venues, Finance and Refunds tabs that only
  said "built in milestone M3"
- Real backend: the host screens say "coming in the next update"
  (`NotYetHostRepository`)

## 0.3.1 – Pitch-ready demo, round A

- Ray, the demo player, now lives in London: his game tonight, his week,
  his results, best venue and wallet are all London. London has 10 games
  and two new venues (Canada Water 3G, Brixton Cage)
- Presenter panel (laptop or projector, wide screens):
  - **Player story** and **Host story**: numbered walkthroughs with a
    talking point for each step and a **Next step** button
  - **Demo city**: move Ray to Bristol, London, Cardiff, Nairobi or
    Tbilisi; his games, history and wallet are rebuilt there (prices in
    the local currency) and the app opens on Home
  - Reset keeps the chosen city
- Find and the city leaderboard open on the player's own city, and Find
  follows the city switch
- Buttons that said "comes with the real app" now work on the web:
  - Get directions (game details, booking confirmed, game day) opens
    Google Maps or the Maps app
  - Add to calendar saves an invite with a 2-hour reminder (opens straight
    into Calendar on an iPhone)
  - Share your card: the post-game result card as an image, through the
    phone's share sheet (Instagram, WhatsApp…); downloads on a laptop
  - Invite friends opens the share sheet with an invite message; copies
    it on a laptop
  - Export report (community impact) downloads a CSV for Excel
  - Add photo (profile setup) shows the photo as your avatar everywhere
    for the session (demo only)
  - Delete account (demo) confirms and signs out
- Link previews (WhatsApp, iMessage, LinkedIn) say the right cities and
  show a preview image (`web/og-image.png`). The build fills in the
  site's address; the staging site says "Staging" and is hidden from
  search engines
- "after test" labels removed from the demo index
- New direct dependencies `url_launcher` and `web` (both were already
  installed by `supabase_flutter`, so nothing new downloads)

## 0.3.0 – Real backend, round 1

- The app runs on the real Supabase backend when built with
  `USE_FAKE=false` (`env/local.json`, `env/staging.json`). With no
  settings it's still the demo on dummy data
- Real accounts: email sign-up with a 6-digit code, sign-in, sign-out,
  forgotten password (link opens a new "Choose a new password" screen),
  profile set-up
- Real data: Find, game details and players, booking with wallet credit,
  cancelling, waitlist, My Games, Home, stats, streak, wallet, report and
  block, leaderboards, referrals
- Backend errors show as plain sentences ("This game is full…")
- Not yet on the real backend: Apple and Google sign-in (say "coming
  soon"), match control, admin and impact (say "coming in the next
  update"), card payments, buying Joga+
- Real-backend builds show a STAGING corner label and hide the demo tools
- Vercel build reads `USE_FAKE`, `SUPABASE_URL`,
  `SUPABASE_PUBLISHABLE_KEY` and `ENV_LABEL`, so one repo serves the demo
  site and the staging site
- Backend contract tests (`test/backend/`), run against local Supabase
- New dependency: `supabase_flutter`

## 0.2.3 – Launch cities

- Cities are now Bristol, London, Cardiff, Nairobi and Tbilisi, in that
  order, matching the backend. Swansea, Newport and Wrexham are gone
- Each city has its country, timezone and currency (`City` in
  `data/models/enums.dart`)
- Prices show in the game's currency: £8.00, KSh 500, 15 ₾
- Kick-off times and "Tonight / Tomorrow" use the city's own clock, so a
  Nairobi 7pm game reads 7pm on any phone
- Booking fee is per city. Nairobi and Tbilisi fees are placeholders until
  the PO decides how money works outside the UK
- Wallet credit is offered on UK games only (the wallet holds pounds);
  cancelling a Nairobi or Tbilisi game doesn't refund to the wallet
- Find's price filter uses each city's amount (Under £7, Under KSh 500…)
- Admin revenue and margin totals count UK games (£); each game row shows
  its own currency
- Demo data: venues, games and players in London, Nairobi and Tbilisi with
  the same ids as the backend seed (g-301 to g-502)

## 0.2.2 – English only, fixes

- Removed Welsh completely (language switch, translations, review doc).
  All copy stays in one place, `core/l10n/strings_en.dart`
- Welcome slides no longer overflow on short or narrow screens
- Community impact: monthly chart no longer overflows; labels scale down
- Presenter panel jump-to buttons sign in or out as needed, so they go
  straight to the screen instead of bouncing via the sign-in guard
- Demo data loads faster (shorter simulated delay)

## 0.2.1 – Recreational focus

- Removed ability levels (beginner / intermediate / competitive): Joga is
  recreational football. "Beginner-friendly" is now a game tag
- Removed the Competitive, Over-30s and Welsh-speaking tags
- Deeper stats (city rank, best venue, rates) are free for everyone; Joga+
  is no booking fees, streak freeze and bigger rewards
- Profile setup no longer asks for ability level

## 0.2.0 – Welsh FA demo polish

- Sign-up and sign-in journey: welcome slides, Apple and Google buttons
  (Apple's official widget, Google drawn to its brand guidelines), email
  sign-in and sign-up with 18+ and code-of-conduct consent, forgot
  password, 6-digit email code, profile setup, permissions, sign out
- Router guard driven by auth status
- English (default) and Welsh, switchable on the welcome screen, in
  Settings and in the presenter panel
- Swansea, Newport and Wrexham venues and games; Bristol kept as the
  first city outside Wales
- Inclusive filters: beginner, women's, walking football, Welsh-language,
  mixed, over-30s
- Venue access and safety on game details (step-free, accessible toilet,
  defibrillator, first aid, changing rooms)
- Players list with report and block; player code of conduct
- Community impact dashboard (illustrative data, clearly labelled)
- Settings: language, notifications, privacy and safety, blocked players,
  reduce motion, demo tools
- Presenter mode: phone frame and presenter panel on large screens, demo
  reset
- Polish: skeleton loaders, designed empty states, native page
  transitions, confetti, haptics, larger tap targets, screen-reader labels
- Web: branded splash, app icon, favicon, manifest, link-preview tags
- New tests for auth, safety, impact, strings and language switching

## 0.1.0 – Demo skeleton

- All 18 MVP and after-test screens plus a demo index, on dummy data for Ray
- In-memory fake backend: booking with a 5-minute hold, cancellations,
  match control, stats, weekly streaks, wallet ledger, Joga+
- Repository interfaces ready for Supabase
- Unit tests for formatters and fake repositories, widget smoke test
