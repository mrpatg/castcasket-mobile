# CastCasket mobile roadmap

Based on the v1 API (`https://castcasket.com/openapi.json`, 42 operations).
Each phase ends with something installable.

## Phase 0: Foundation (this PR)

- [x] Flutter workspace: `app_core` (generic), `castcasket_api` (typed client),
      `apps/castcasket` (app)
- [x] dev/prod flavors that install side by side
- [x] CI: format, analyze, tests, dev + prod APK artifacts on every PR
- [x] Read-only screens: home lists, search, movie/show, person, about (TMDB credit)
- [x] Wireless adb script and Linux Mint setup guide

## Phase 1: Solid read-only app (MVP, sideload to your phone)

Uses only public endpoints, no account needed.

Website API additions (site PRs 24-34, 47 operations), done:

- [x] Lists: endless scroll (`page`, `hasMore`) and filters (movie/TV, genre
      from the response's `genres` counts, years, share of cast dead)
- [x] Search: `nextPage` paging behind Show more, same filters, cast bar
      from `tally`
- [x] Person: full filmography (`/person/{id}/credits`) with genre chips,
      filters and sort
- [x] Collections (`/collections`, `/collections/{slug}`): featured on Home,
      a Collections tab in Browse with live and archive
- [x] Report a mistake (`POST /reports`) from person, movie and show screens

Website changes since (site PRs 35-87), done:

- [x] Dates only as exact as the record (`bornPrecision`, `diedPrecision`),
      "date unknown" for a death without one
- [x] Notice with "Check again" when the API sends `warnings`
- [x] Home examples rotate hourly with the site's and open the title
- [x] About: how alive or dead is decided, privacy and terms
- [x] Colours and corner radii from `/styleguide.json`

- **Home**: `GET /lists/{name}` tabs: recent deaths, recent losses, most gone,
  last one standing, still here. Pull to refresh.
- **Search**: `GET /search` with paging (`page`), people via `/people/search`.
- **Title detail**: `GET /movie/{id}`, `GET /tv/{id}`: poster/backdrop header,
  cast stats ring (alive/dead/unknown, `verdict`, `tone`), last survivor,
  latest death, cast list with filters (alive/dead, main vs guest).
- **TV drill-down**: seasons (`/tv/{id}/season/{n}`) and episodes
  (`/season/{n}/episode/{e}`), including guest stars.
- **Person detail**: `GET /person/{id}`: status, dates (respect
  `bornPrecision`/`diedPrecision`), photos, known for, recent credits.
- **Where to watch**: `watch` block on titles, with JustWatch attribution
  (required by the API terms).
- **Theming**: use the title/person `accent` colours for per-page tint.
- **Polish**: image caching, skeleton loaders, offline/error states, handle
  429 rate limit politely.
- **Release plumbing**: upload keystore as GitHub secrets and sign release
  APKs in CI; app icon + splash; versioning from git tags.

## Phase 2: Accounts and personal features

Auth is Better Auth with bearer tokens (`set-auth-token` header, 60-day
sessions). `app_core` already stores the token and sends it.

- Sign up / sign in / sign out (`/api/auth/sign-up/email`, `sign-in/email`,
  `sign-out`, `get-session`); forgot password; resend confirmation.
- [x] Google sign-in on Android with the system account picker
      (`/api/auth/sign-in/social` with an ID token; see SETUP.md). iOS needs
      its own OAuth client.
- **Following**: follow/unfollow movies, shows, people
  (`/me/favorites`, up to 500). "Following" tab with live status.
- [x] **My score**: tally from `/me/stats` (alive/dead across what you follow
      and pick) in the header, on Account and on My picks, with your photo.
- **Pick lists** ("dead pool" style lists, max 20 people, 50 lists):
  create, rename, reorder (drag), notes, add/remove people (`/me/picks/*`).
- **Followed lists**: follow other users' pick lists (`/me/followed-picks`).
- **Profile**: public toggle, handle, bio (`/me/profile`); view others'
  profiles (`/users/{handle}`).

## Phase 3: Engagement

- **Sharing**: share sheet with the site URL; the server already renders OG
  images (`/og/{kind}/{file}`), so shared links preview nicely.
- **Deep links**: open castcasket.com links in the app (paths already match
  the app routes: `/movie/{id}`, `/tv/{id}`, `/person/{id}`, `/picks/{id}`).
  Needs `assetlinks.json` served by the Worker.
- **Alerts**: email alert toggle exists (`/me/alerts`). Push notifications
  for deaths of followed people would need a new API piece: an endpoint to
  register FCM/APNs device tokens, and the Worker's cron to send pushes.
  This is the biggest API change on the roadmap.
- Home screen widget: "latest death among people you follow".

## Phase 4: Store releases

- Play Console: internal testing track, then production. CI uploads AAB on
  tag (`flutter build appbundle` + Fastlane or `r0adkll/upload-google-play`).
- Build the Play version without `UPDATE_REPO` (it is set only in
  `release.yml`), so the Home update card, which links to the GitHub APKs,
  stays off. Play requires updates to come from Play.
- Privacy policy and data safety form (email, account data).
- **iOS**: same codebase. `.github/workflows/ios.yml` builds it on a macOS
  runner and screenshots it in the simulator. Still needed: an Apple developer
  account, signing, and TestFlight via CI. Xcode schemes for dev/prod only if
  both should install side by side.

## API notes and suggested API additions

- Rate limit is 120 lookups/min per IP; search is debounced in the app.
- v1 only adds fields, so lenient models are safe. Breaking changes go to
  `/api/v2`.
- Worth adding server-side later:
  - device-token registration for push (phase 3)
  - `GET /api/v1/me/feed` (recent events across followed titles/people) so
    the app can show a timeline without many calls
  - a CI contract check: download `openapi.json` on each PR and fail if a path
    the app uses disappears. The app side is done: see
    [API_CONTRACT.md](API_CONTRACT.md); the website needs the workflow there.
