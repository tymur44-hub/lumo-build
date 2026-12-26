#!/bin/bash
set -euo pipefail
mkdir -p screenshots
xcodebuild -project Rail.xcodeproj -scheme Rail -configuration Debug -destination 'generic/platform=iOS Simulator' -derivedDataPath SimBuild CODE_SIGNING_ALLOWED=NO build >sim.log || { tail -100 sim.log; exit 1; }
xcrun simctl list devices available --json >devices.json
python3 - <<'PY' >devices.txt
import json,os
devices=json.load(open("devices.json"))["devices"]
ios=[k for k in devices if "iOS-" in k and devices[k]]
current=max(ios,key=lambda k:tuple(map(int,k.split("iOS-")[1].split("-"))))
for kind in os.getenv("DEVICES","iPhone iPad").split():
    options=[d for d in devices[current] if kind in d["name"]]
    if not options:raise RuntimeError("no devices for "+kind)
    d=min(options,key=lambda d:len(d["name"]))
    print(kind,d["udid"])
PY
while read -r kind udid;do
  echo "Booting $kind"
  xcrun simctl bootstatus "$udid" -b </dev/null
  xcrun simctl install "$udid" SimBuild/Build/Products/Debug-iphonesimulator/Rail.app
  xcrun simctl launch "$udid" app.railnavigator.passenger -introduced YES -testRide YES -AppleLanguages "(ru)" -AppleLocale ru_RU -mute YES
  sleep 20
  xcrun simctl io "$udid" screenshot "screenshots/$kind.png"
  path="$(xcrun simctl get_app_container "$udid" app.railnavigator.passenger data)"
  test -s "$path/Documents/ride-ok"
  xcrun simctl terminate "$udid" app.railnavigator.passenger
  echo "Validated navigation on $kind"
done <devices.txt
