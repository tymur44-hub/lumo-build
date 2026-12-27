#!/bin/bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
python3 - "$tmp/navigation-tests.swift" <<'PY'
import sys,pathlib
s=pathlib.Path('VeloApp/CourierLocation.swift').read_text()
a=s.index('struct CourierRouteEstimate:');b=s.index('struct NavigationCue:',a)
tests='''
let half=CourierRouteEstimate.calculate(distance:2400,duration:720,remaining:1200,total:2400,offset:10)
precondition(half?.meters==1200 && half?.seconds==360)
precondition(CourierRouteEstimate.calculate(distance:2400,duration:720,remaining:0,total:2400,offset:0)?.seconds==0)
precondition(CourierRouteEstimate.calculate(distance:2400,duration:720,remaining:3000,total:2400,offset:10)?.meters==2400)
precondition(CourierRouteEstimate.calculate(distance:2400,duration:720,remaining:1200,total:2400,offset:96)==nil)
precondition(CourierRouteEstimate.calculate(distance:2400,duration:720,remaining:0,total:0,offset:0)==nil)
precondition(CourierRouteEstimate.calculate(distance:2400,duration:720,remaining:Double.nan,total:2400,offset:0)==nil)
print("Courier navigation: remaining distance, ETA, arrival and invalid route projection checks passed")
'''
pathlib.Path(sys.argv[1]).write_text('import Foundation\n'+s[a:b]+tests)
PY
xcrun swift "$tmp/navigation-tests.swift"
