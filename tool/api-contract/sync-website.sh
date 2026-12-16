#!/usr/bin/env bash
# Copies the contract and checker into a checkout of the website repo
# (mrpatg/cast-casket), which runs them on every PR. Then commit there.
#   tool/api-contract/sync-website.sh ../cast-casket
set -euo pipefail
here="$(cd "$(dirname "$0")/../.." && pwd)"
site="${1:?usage: sync-website.sh <path to cast-casket checkout>}"
dest="$site/scripts/mobile-contract"
mkdir -p "$dest"
cp "$here/contract/api-contract.json" "$dest/api-contract.json"
cp "$here/tool/api-contract/check.mjs" "$dest/check.mjs"
echo "Updated $dest. Commit it in the website repo and open a PR."
