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
precondition(CourierSlideRule.progress(translation:90,travel:100)==0.9)
precondition(CourierSlideRule.progress(translation:-5,travel:100)==0)
precondition(CourierSlideRule.progress(translation:150,travel:100)==1)
precondition(CourierSlideRule.progress(translation:20,travel:0)==0)
precondition(!CourierSlideRule.confirms(horizontal:77,vertical:0,travel:100))
precondition(CourierSlideRule.confirms(horizontal:78,vertical:0,travel:100))
precondition(!CourierSlideRule.confirms(horizontal:95,vertical:90,travel:100))
precondition(!CourierSlideRule.confirms(horizontal:-100,vertical:0,travel:100))
print("Courier navigation: remaining distance, ETA, arrival, invalid route projection and slide confirmation checks passed")
'''
c=pathlib.Path('VeloApp/CourierViews.swift').read_text()
slide=c[c.index('struct CourierSlideRule{'):c.index('struct CourierSlideAction:')]
pathlib.Path(sys.argv[1]).write_text('import Foundation\n'+s[a:b]+slide+tests)
PY
xcrun swift "$tmp/navigation-tests.swift"
