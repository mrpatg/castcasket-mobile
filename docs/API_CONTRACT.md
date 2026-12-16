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

Add this to the website repo, e.g. `.github/workflows/mobile-contract.yml`.
It needs the PR's version of `openapi.json`; pick whichever way the website
produces it.

```yaml
name: Mobile app contract
on: pull_request
jobs:
  mobile-contract:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v5

      # Option A: the spec is a file in the repo, or a build step writes one.
      #   - run: npm ci && npm run build:openapi   # writes ./openapi.json

      # Option B: the Worker serves it; start it locally and download it.
      - run: npm ci
      - run: |
          npx wrangler dev --port 8787 &
          for i in $(seq 1 30); do curl -sf localhost:8787/openapi.json -o openapi.json && break; sleep 2; done

      - uses: mrpatg/castcasket-mobile/.github/actions/api-contract@main
        with:
          spec: openapi.json
```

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

[`api-watch.yml`](../.github/workflows/api-watch.yml) checks
`https://castcasket.com/openapi.json` every day at 13:17 UTC, on PRs here that
touch the contract or checker, and on demand. A failing daily run opens an
issue labelled `api-contract` (or comments on the open one). This catches
anything that skipped the website check, such as a hotfix deployed directly.
