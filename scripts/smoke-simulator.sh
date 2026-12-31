#!/usr/bin/env bash
set -euo pipefail

# CI uses a fresh available iPhone simulator. No user data is required.
device="$(xcrun simctl list devices available -j | python3 -c '
import json, re, sys
devices = json.load(sys.stdin)["devices"]
for runtime in sorted(devices, key=lambda x: tuple(map(int, re.findall(r"\d+", x))), reverse=True):
    if ".iOS-" not in runtime:
        continue
    for device in devices[runtime]:
        if device.get("isAvailable") and device["name"].startswith("iPhone"):
            print(device["udid"])
            sys.exit(0)
raise SystemExit("No available iPhone simulator")
')"
if [[ "${1:-}" == "--device-only" ]]; then
  printf "%s\n" "$device"
  exit 0
fi
app="$1"
test -d "$app"
bundle_id="$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Info.plist")"
xcrun simctl bootstatus "$device" -b
trap 'xcrun simctl terminate "$device" "$bundle_id" >/dev/null 2>&1 || true' EXIT
xcrun simctl install "$device" "$app"
xcrun simctl launch --terminate-running-process "$device" "$bundle_id"
# Capture the initial screen, not a claim of an interactive UI test.
sleep 3
xcrun simctl io "$device" screenshot "${RUNNER_TEMP:-/tmp}/jumpon-launch.png"
