# Keeping the website API and the app compatible

The app is built against the v1 API. Website changes can break installed
apps, and installed apps update slowly, so breaking changes have to be caught
**before** they merge on the website. This repo owns the definition of what
the app needs and the tool that checks it.

```
castcasket-mobile                          castcasket website
─────────────────                          ──────────────────
contract/api-contract.json  ◄── kept in sync by contract_sync_test.dart
tool/api-contract/check.mjs ──► used by website PR checks (blocks merge)
.github/workflows/api-watch.yml ──► daily check of the live API (opens issue)
```

## The contract

[`contract/api-contract.json`](../contract/api-contract.json) lists every
endpoint the app calls, the query/body parameters it sends, and every response
field the models read, with its type. A trailing `?` means the app copes when
the field is missing (it hides that bit of UI), so removing it is a warning.
Fields without `?` are ones the app cannot work without (ids, paths, names).

It is not hand-waved: `packages/castcasket_api/test/contract_sync_test.dart`
fails CI when

- the client calls an endpoint the contract does not list, or the reverse;
- a model reads a JSON field the contract does not list, or the contract lists
  a field no model reads (the test feeds each parser a sample and records
  which keys it touches).

So when you add a field to a model, the test tells you to add it to the
contract, and the website then starts protecting it.

## The pinned spec

[`contract/openapi.snapshot.json`](../contract/openapi.snapshot.json) is the
website's spec the app was last built against (mrpatg/cast-casket `master`
at a8a0cb2, Dec 14). CI checks the contract against it, so the app is always
known to work with at least that version. When the app adopts newer API
features, refresh it from the website repo with
`node scripts/dump-openapi.mjs > openapi.snapshot.json` and copy it here.

## The checker

`node tool/api-contract/check.mjs --spec <openapi.json or URL>` (Node 18+, no
dependencies). `make contract` runs it against the live site.

| Change on the website | Result |
|---|---|
| Endpoint the app uses removed, or its method changed | ❌ error |
| Required field removed or its type changed | ❌ error |
| New required query/body parameter or header | ❌ error |
| A list name the app uses dropped from `/lists/{name}` | ❌ error |
| Optional field removed or retyped | ⚠️ warning |
| New enum value the app does not know (e.g. a new `kind`) | ⚠️ warning |
| Endpoint marked `deprecated` | ⚠️ warning |
| New endpoints, new fields, new optional params | fine |
| Better Auth endpoints (`/api/auth/*`) not in the spec | noted, not checked |

It follows `$ref`, `allOf`/`oneOf`/`anyOf`, nullable types, and matches paths
whether the spec writes them as `/api/v1/search` or as `/search` under a
`servers` URL ending in `/api/v1`. Exit code 0 = compatible, 1 = breaking,
2 = could not read the input. `--strict` turns warnings into failures and
`--json` prints a machine-readable report including `brokenFeatures`.

## Website setup (pre-merge check)

The website builds its spec in code (`publicSpec()` in `src/lib/openapi.ts`
in mrpatg/cast-casket), so CI can check the PR's version without deploying
or starting the site.

1. Add `scripts/dump-openapi.mjs` to the website repo. It bundles
   `src/lib/openapi.ts` with esbuild (already installed through Astro), stubs
   the Worker-only imports, and prints the spec. The full file is in
   [`docs/website/dump-openapi.mjs`](website/dump-openapi.mjs).
2. Add `.github/workflows/mobile-contract.yml`:

```yaml
name: Mobile app contract
on: pull_request
jobs:
  mobile-contract:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: 22
          cache: npm
      - run: npm ci
      - run: node scripts/dump-openapi.mjs > openapi.json
      - uses: mrpatg/castcasket-mobile/.github/actions/api-contract@main
        with:
          spec: openapi.json
```

Checked against the website's `master` at a8a0cb2 (PR 34, Dec 14): compatible,
with one expected warning, shown for lists and collection titles
(`lastSurvivor` has no `died`, which is right for a survivor).

Then make the check required: website repo → Settings → Branches (or Rules)
→ require status check **Mobile app contract / mobile-contract**.

Because castcasket-mobile is private, allow the website repo to use its
action once: castcasket-mobile → Settings → Actions → General → Access →
"Accessible from repositories owned by the user 'mrpatg'".

Pinning `@main` means the website always checks against what the app on
`main` needs. Pin to a release tag instead if you want the website to check
against what has actually shipped.

## When a breaking change is intentional

1. Prefer additive changes: add the new field, keep the old one until the app
   versions that use it are gone.
2. Truly breaking changes go to `/api/v2` (see ROADMAP API notes).
3. If the app is being changed at the same time, merge the app PR (with its
   contract update) first; the website check then passes.

## Daily watch

[`api-watch.yml`](../.github/workflows/api-watch.yml) runs every day at
13:17 UTC, on PRs here that touch the contract or checker, and on demand:

- **Spec check** against `https://castcasket.com/openapi.json`, when the
  deployed site serves it (skipped with a notice otherwise; the live build was
  older than the repo and served none on Dec 16).
- **Live probe** (`tool/api-contract/probe.mjs`): calls the real endpoints
  with the sample requests in the contract (`probe`) and checks the actual
  responses for the fields and types the app needs. This works whatever the
  site publishes, and also catches cases where the code drifts from its own
  spec.

A failing daily run opens an issue labelled `api-contract` (or comments on
the open one). This catches anything that skipped the website check, such as
a hotfix deployed directly.
