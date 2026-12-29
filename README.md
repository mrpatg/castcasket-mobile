# CastCasket mobile

Flutter app for [castcasket.com](https://castcasket.com): is the cast still alive?
Android first; the same code builds for iOS.

## Layout

```
apps/castcasket/          The app: screens, routing, flavors (dev/prod)
packages/app_core/        Reusable foundation, no CastCasket code:
                          config, HTTP client, auth tokens, theme, async UI
packages/castcasket_api/  Pure-Dart typed client for the CastCasket API
docs/                     SETUP (Linux + wireless adb), TEMPLATE, ROADMAP,
                          API_CONTRACT (catching website API breaks)
contract/                 What the app needs from the API (checked by CI)
tool/adb-wireless.sh      Pair/connect to a phone over Wi-Fi
tool/api-contract/        Checks an OpenAPI spec against contract/
.github/workflows/ci.yml  Format, analyze, test, build dev+prod APKs
.github/workflows/ios.yml Build for iPhone (unsigned), simulator screenshots
```

It is a [Dart pub workspace](https://dart.dev/tools/pub/workspaces): one
`flutter pub get` at the root resolves every package.

## Quick start

```bash
make get
make check            # what CI runs
./tool/adb-wireless.sh
make run              # FLAVOR=dev by default
```

First time on a new machine: [docs/SETUP.md](docs/SETUP.md).

## Workflow

1. Branch from `main`, open a PR.
2. CI runs format, analyze, tests, then builds dev and prod APKs. Download them
   from the run's **Artifacts** to sideload.
3. Merge when green.

## Branding

- Colours and logo path: `apps/castcasket/lib/src/brand.dart`
- Logo: `apps/castcasket/assets/brand/logo.png` (transparent, 1024px) and
  `splash_android12.png` (1152px, logo inside the middle 640px)
- After replacing them, regenerate the native splash:
  `cd apps/castcasket && dart run flutter_native_splash:create`
- App icon: the site's `favicon.svg`. iOS uses `AppIcon.appiconset/AppIcon.png`;
  Android uses `drawable/ic_launcher_foreground.xml` on the colour in
  `values/ic_launcher_background.xml`, and `mipmap-*/ic_launcher.png` before Android 8

## Reusing this as a base

See [docs/TEMPLATE.md](docs/TEMPLATE.md).

## Attribution

This product uses the TMDB API but is not endorsed or certified by TMDB.
Watch-provider data (when shown) comes from JustWatch.
