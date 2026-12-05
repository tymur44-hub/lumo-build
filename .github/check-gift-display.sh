#!/usr/bin/env bash
set -euo pipefail

app=ru.volshebnymir.lumo
mkdir -p gift-check
adb install -r Lumo.apk
adb shell pm grant "$app" android.permission.POST_NOTIFICATIONS || true
adb shell am start -W -n "$app/.MainActivity" --ez demo true --es screen gifts
sleep 5
trap 'adb exec-out screencap -p > gift-check/last.png || true' EXIT

snapshot() { adb exec-out screencap -p > "gift-check/$1.png"; }
find_text() {
    local expected="$1"
    for attempt in {1..15}; do
        adb shell rm -f /sdcard/gift-window.xml
        if adb shell uiautomator dump /sdcard/gift-window.xml &&
           adb shell cat /sdcard/gift-window.xml > gift-check/window.xml &&
           grep -Fq "$expected" gift-check/window.xml; then
            return
        fi
        sleep 1
    done
    cat gift-check/window.xml
    return 1
}

find_text 'Не сейчас'
read -r skip_x skip_y < <(python - <<'PY'
import re, xml.etree.ElementTree as ET
root = ET.parse('gift-check/window.xml').getroot()
skip = next(n for n in root.iter() if n.get('text') == 'Не сейчас')
x1,y1,x2,y2 = map(int,re.findall(r'\d+',skip.get('bounds')))
print((x1+x2)//2, (y1+y2)//2)
PY
)
adb shell input tap "$skip_x" "$skip_y"
find_text 'Неоновый закат'
snapshot catalog
sleep 1
snapshot catalog-next
python - <<'PY' > gift-check/tap
import re, xml.etree.ElementTree as ET
root = ET.parse('gift-check/window.xml').getroot()
parents = {node: parent for parent in root.iter() for node in parent}
node = next(n for n in root.iter() if 'Северная звезда' in n.get('text',''))
card = node
while card.get('clickable') != 'true':
    card = parents[card]
x1,y1,x2,y2 = map(int,re.findall(r'\d+',card.get('bounds')))
print((x1+x2)//2, y1+(x2-x1)//2, x1, y1, x2)
PY
read -r x y x1 y1 x2 < gift-check/tap
adb shell input tap "$x" "$y"
find_text 'Осталось 100 из 100'
snapshot preview
sleep 1
snapshot preview-next
python - <<'PY'
import re, xml.etree.ElementTree as ET
from PIL import Image, ImageChops

_, _, x1, y1, x2 = map(int,open('gift-check/tap').read().split())
w = x2-x1
root = ET.parse('gift-check/window.xml').getroot()
label = next(n for n in root.iter() if 'Осталось 100 из 100' in n.get('text',''))
_, label_top, _, _ = map(int,re.findall(r'\d+',label.get('bounds')))
canvas_width = Image.open('gift-check/preview.png').width

def check_motion(name, box):
    first = Image.open('gift-check/'+name+'.png').convert('RGB').crop(box)
    next_ = Image.open('gift-check/'+name+'-next.png').convert('RGB').crop(box)
    assert len(set(first.getdata())) > 64, name+' is blank'
    changes = sum(max(p)>8 for p in ImageChops.difference(first,next_).getdata())
    assert changes > 100, f'{name} has no visible animation ({changes} pixels changed)'
    print(f'{name}: artwork visible, {changes} pixels changed')

check_motion('catalog',(x1+w//4,y1+w//4,x2-w//4,y1+3*w//4))
check_motion('catalog',(canvas_width-x2+w//4,y1+w//4,canvas_width-x1-w//4,y1+3*w//4))
check_motion('preview',(canvas_width*3//8, label_top-canvas_width*5//8, canvas_width*5//8, label_top-canvas_width*3//8))
PY
