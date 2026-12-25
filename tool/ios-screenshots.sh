#!/usr/bin/env bash
# Runs the app in an iPhone simulator and saves screenshots. Needs macOS with
# Xcode. Usage: tool/ios-screenshots.sh [output folder]
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
out=${1:-$root/build/ios-screenshots}
mkdir -p "$out"
out=$(cd "$out" && pwd)
bundle_id=com.castcasket.app

# The first iPhone of the newest installed iOS.
udid=$(xcrun simctl list devices available --json | python3 -c '
import json, sys
devices = json.load(sys.stdin)["devices"]
version = lambda r: [int(n) for n in r.split("iOS-")[1].split("-")]
runtimes = sorted((r for r in devices if ".iOS-" in r), key=version, reverse=True)
phones = [d for r in runtimes for d in devices[r] if d["name"].startswith("iPhone")]
print(phones[0]["name"], file=sys.stderr)
print(phones[0]["udid"])')

cd "$root/apps/castcasket"

# Built before the simulator starts, because running both at once is very slow
# on GitHub's Macs.
flutter build ios --simulator --debug --dart-define-from-file=config/prod.json

xcrun simctl boot "$udid" 2>/dev/null || true
xcrun simctl bootstatus "$udid" -b >/dev/null
trap 'xcrun simctl shutdown "$udid"' EXIT

shot() { xcrun simctl io "$udid" screenshot "$out/$1.png" 2>/dev/null; }

# The built app as a user sees it: first launch, then its Home Screen icon.
xcrun simctl install "$udid" build/ios/iphonesimulator/Runner.app
xcrun simctl launch "$udid" "$bundle_id"
sleep 15
shot first-launch
xcrun simctl terminate "$udid" "$bundle_id"
sleep 3
shot home-screen-icon

# Then each main screen, driven by the integration test.
done_dir=$(mktemp -d)
flutter test integration_test/screens_test.dart -d "$udid" -r expanded \
  --dart-define-from-file=config/prod.json --dart-define=SHOTS_DIR="$done_dir" |
  while IFS= read -r line; do
    printf '%s\n' "$line"
    if [[ $line =~ (SCREENSHOT|APPEARANCE)\ ([a-z-]+) ]]; then
      name=${BASH_REMATCH[2]}
      if [[ ${BASH_REMATCH[1]} == SCREENSHOT ]]; then
        shot "$name"
      else
        xcrun simctl ui "$udid" appearance "$name"
      fi
      touch "$done_dir/$name.done"
    fi
  done
