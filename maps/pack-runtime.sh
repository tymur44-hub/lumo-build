#!/usr/bin/env bash
# Export a read-only runtime for the public Python Docker image. Data is
# compressed losslessly, graph tiles retain their original format.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p /export/runtime/{data,libs,fonts,system,tests} /export/source-data
for city in moscow kazan; do
  python compact_db.py "data/$city.sqlite" "/export/runtime/data/$city.vdb"
  cp -a --sparse=always --reflink=never "data/graph-$city" "data/$city-valhalla.json" "data/$city-admins.sqlite" "data/$city-graph.ready" "data/$city-fileinfo.json" /export/runtime/data/
  cp "data/$city.osm.pbf" "data/$city-fileinfo.json" /export/source-data/
done
cp server.py compact_db.py regions.json /export/runtime/
cp tests/test_maps.py /export/runtime/tests/
cp /usr/share/fonts/truetype/dejavu/{DejaVuSans,DejaVuSans-Bold}.ttf /export/runtime/fonts/
cp -a --sparse=always --reflink=never /usr/local/lib/python3.12/site-packages/. /export/runtime/libs/
rm -rf /export/runtime/libs/{pip,pip-*,setuptools,setuptools-*,osmium,osmium.libs,osmium-*,valhalla/bin,apsw/tests,numpy/tests}
# CPython uses the C extension; alternate CFFI and optional SQLite extensions
# are not part of the serving runtime.
rm -f /export/runtime/libs/zstandard/_cffi*.so
rm -rf /export/runtime/libs/apsw/sqlite_extra_binaries
find /export/runtime/libs -type d -name __pycache__ -prune -exec rm -rf {} +
# Runtime image does not need build tools; package common C++ shared libs if present.
for lib in /usr/lib/x86_64-linux-gnu/libstdc++.so.6 /lib/x86_64-linux-gnu/libgcc_s.so.1; do
  if [[ -e "$lib" ]]; then cp -L --sparse=always "$lib" /export/runtime/system/; fi
done
# This is a hard release gate. Prevent a bundle too large for Free from shipping.
used=$(du -sB1 /export/runtime | cut -f1)
echo "Physical runtime bytes: $used"
test "$used" -lt 900000000
printf '%s\n' 'OpenStreetMap contributors | ODbL 1.0 | https://www.openstreetmap.org/copyright' 'Source extracts: Geofabrik | https://download.geofabrik.de/russia/' > /export/source-data/LICENSE.txt
