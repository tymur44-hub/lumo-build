#!/usr/bin/env bash
# Build the immutable, read-only data during Docker build, not on server start.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p data
for city in moscow kazan; do
  readarray -t args < <(python -c 'import json,sys;r=json.load(open("regions.json"))[sys.argv[1]];print(r["source"]);print(",".join(map(str,r["bounds"])))' "$city")
  # Source PBF comes from Geofabrik's public OSM download; never third-party tiles.
  echo "Preparing $city"
  if [[ ! -s "data/$city.osm.pbf" ]]; then
    curl -fL --retry 3 --connect-timeout 20 --max-time 1200 "${args[0]}" -o "/tmp/$city-region.osm.pbf"
    osmium extract --strategy smart -S types=multipolygon,restriction --bbox "${args[1]}" --set-bounds -o "data/$city.osm.pbf" -O "/tmp/$city-region.osm.pbf"
    rm -f "/tmp/$city-region.osm.pbf"
  fi
  osmium fileinfo -e -j "data/$city.osm.pbf" > "data/$city-fileinfo.json"
  python import_osm.py "$city"
  python build_graph.py "$city" --threads "${VELO_GRAPH_THREADS:-2}"
done
python -m unittest discover -s tests -v
