#!/usr/bin/env bash
# Ubuntu/Debian, Python 3.12. Run in VeloMaps source directory.
set -euo pipefail
cd "$(dirname "$0")"
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
mkdir -p data
for city in moscow kazan; do
  if [[ ! -s "data/$city.osm.pbf" ]]; then
    command -v osmium >/dev/null || { echo "Install osmium-tool first"; exit 1; }
    readarray -t args < <(python -c 'import json,sys;r=json.load(open("regions.json"))[sys.argv[1]];print(r["source"]);print(",".join(map(str,r["bounds"])))' "$city")
    curl -fL --retry 3 "${args[0]}" -o "data/$city-region.osm.pbf.part"
    mv "data/$city-region.osm.pbf.part" "data/$city-region.osm.pbf"
    osmium extract --strategy smart -S types=multipolygon,restriction --bbox "${args[1]}" --set-bounds -o "data/$city.osm.pbf" -O "data/$city-region.osm.pbf"
    osmium fileinfo -e -j "data/$city.osm.pbf" > "data/$city-fileinfo.json"
  fi
  python import_osm.py "$city"
  python build_graph.py "$city" --threads "${VELO_GRAPH_THREADS:-2}"
done
python -m unittest discover -s tests -v
