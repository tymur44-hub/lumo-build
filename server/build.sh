set -eu
osmium tags-filter "$1" w/railway=rail n/railway=station,halt -o filtered.osm.pbf --overwrite
python3 server/extract.py filtered.osm.pbf
