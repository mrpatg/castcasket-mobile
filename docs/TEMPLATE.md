# Using this repo as a base for new apps

The repo is split so the generic parts can be lifted into any new project.

| Layer | Folder | Reusable? |
|---|---|---|
| Foundation | `packages/app_core` | Yes, as-is |
| API client | `packages/castcasket_api` | Pattern only; replace per API |
| App | `apps/castcasket` | Pattern only (structure, flavors, router, providers) |
| CI / tooling | `.github/`, `Makefile`, `tool/`, `.vscode/` | Yes, rename paths |

## Rules that keep `app_core` reusable

- It must never import an app or API package.
- Anything brand-specific (colours, names, URLs) comes in as a parameter or
  from `AppConfig`.
- New generic pieces (analytics wrapper, crash reporting, feature flags,
  pagination helpers, auth session controller) go here with a test.

## Starting a new app from this repo

1. Create the new repo from this one (GitHub "Use this template", or copy).
2. Rename the app:
   ```bash
   cd apps && flutter create --org com.example --project-name myapp --platforms android,ios myapp
   ```
   Copy `lib/`, `config/` and `test/` from `apps/castcasket`, and the
   `productFlavors` block from `android/app/build.gradle.kts`, then delete
   `apps/castcasket`.
3. Replace `packages/castcasket_api` with a client for the new API. If the API
   has an OpenAPI spec you can generate one:
   ```bash
   npx @openapitools/openapi-generator-cli generate \
     -i https://example.com/openapi.json -g dart-dio -o packages/myapi_api
   ```
   or keep the hand-written style used here (small, lenient models).
4. Update `workspace:` in the root `pubspec.yaml`, paths in `Makefile`,
   `.vscode/launch.json` and `.github/workflows/ci.yml`.
5. Set `brandSeed` in `lib/src/app.dart` and the values in `config/*.json`.

Later, once a second app exists, `app_core` can move to its own repo and be
pulled in as a git dependency:

```yaml
app_core:
  git: { url: https://github.com/<owner>/app_core.git, ref: v0.1.0 }
```
