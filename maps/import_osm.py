#!/usr/bin/env python3
"""Real OSM features, complete way geometry, multipolygons and search indexes."""
import argparse, json, sqlite3, re, time
from pathlib import Path
from collections import Counter
import osmium
from shapely import wkb
from shapely.geometry import Point,box
from shapely.validation import make_valid

ROOT=Path(__file__).resolve().parent
REGIONS=json.loads((ROOT/'regions.json').read_text())
TAG_KEYS=set('name name:ru addr:street addr:housenumber addr:place addr:city building building:part building:levels building:min_level height min_height entrance ref level indoor highway foot bicycle motor_vehicle motorcar access oneway oneway:bicycle surface smoothness incline steps step_count ramp bridge tunnel covered crossing crossing:signals traffic_signals tactile_paving kerb barrier railway public_transport waterway natural landuse leisure amenity shop tourism lit sidewalk cycleway wheelchair elevator parking service junction maxspeed route'.split())

def norm(s):
    return re.sub(r'[^а-яa-z0-9/]+',' ',(s or '').casefold().replace('ё','е')).strip()

def road_zoom(h):
    if h in ('motorway','trunk','primary','motorway_link','trunk_link'): return 9
    if h in ('secondary','tertiary'): return 11
    if h in ('residential','unclassified','living_street'): return 13
    if h in ('service','track','cycleway','footway','path','pedestrian','steps','bridleway','corridor'):return 15
    return 14

def feature_tags(tags):
    return {k:v for k,v in tags.items() if k in TAG_KEYS}

def address(t):
    return t.get('addr:street') or t.get('addr:place'),t.get('addr:housenumber')

def area_layer(t):
    if t.get('building:part') and t['building:part']!='no':return 'building_part',t['building:part'],16
    if t.get('building') and t['building']!='no': return 'building',t['building'],14
    if t.get('natural') in ('water','wetland') or t.get('water'):return 'water',t.get('water',t.get('natural','water')),9
    if t.get('landuse') in ('forest','grass','meadow','recreation_ground','cemetery','orchard','village_green') or t.get('leisure') in ('park','garden','nature_reserve','playground') or t.get('natural') in ('wood','scrub','grassland'):return 'green',t.get('landuse',t.get('leisure',t.get('natural','green'))),11
    if t.get('highway')=='pedestrian' and t.get('area')=='yes':return 'pedestrian_area','pedestrian',15
    return None

class Importer(osmium.SimpleHandler):
    def __init__(self,db,region):
        super().__init__()
        self.db=db; self.region=region; self.clip=box(*region['bounds']);self.factory=osmium.geom.WKBFactory()
        self.bounds=region['bounds'];self.count=Counter();self.seq=0
        self.db.executescript("""
        PRAGMA journal_mode=OFF; PRAGMA synchronous=OFF; PRAGMA temp_store=MEMORY; PRAGMA cache_size=-262144;
        CREATE TABLE feature(id INTEGER PRIMARY KEY,osm_id TEXT NOT NULL,layer TEXT NOT NULL,kind TEXT,name TEXT,street TEXT,house TEXT,props TEXT NOT NULL,geom BLOB NOT NULL,minzoom INTEGER NOT NULL);
        CREATE VIRTUAL TABLE spatial USING rtree(id,minx,maxx,miny,maxy);
        CREATE VIRTUAL TABLE search USING fts5(title,street,house, tokenize='unicode61 remove_diacritics 2');
        CREATE TABLE metadata(key TEXT PRIMARY KEY,value TEXT NOT NULL);
        """)
        self.batch=[];self.spatial=[];self.search=[]
    def flush(self):
        if not self.batch:return
        self.db.executemany("INSERT INTO feature VALUES (?,?,?,?,?,?,?,?,?,?)",self.batch)
        self.db.executemany("INSERT INTO spatial VALUES (?,?,?,?,?)",self.spatial)
        self.db.executemany("INSERT INTO search(rowid,title,street,house) VALUES (?,?,?,?)",self.search)
        self.batch.clear();self.spatial.clear();self.search.clear()
    def add(self,oid,layer,kind,zoom,t,g):
        if g is None or g.is_empty:return
        minx,miny,maxx,maxy=g.bounds
        a,b,c,d=self.bounds
        if maxx<a or minx>c or maxy<b or miny>d:return
        if not g.is_valid:
            try:g=make_valid(g)
            except Exception:return
        if g.is_empty:return
        props=feature_tags(t);street,house=address(t);name=t.get('name:ru') or t.get('name') or ''
        self.seq+=1;i=self.seq;self.count[layer]+=1
        self.batch.append((i,oid,layer,kind,name,street,house,json.dumps(props,ensure_ascii=False,separators=(',',':')),g.wkb,zoom))
        self.spatial.append((i,minx,maxx,miny,maxy))
        if (house and street and layer in ('building','address')) or (name and layer=='road'):
            self.search.append((i,norm(name),norm(street or name),norm(house)))
        if len(self.batch)>=6000:self.flush()
    def node(self,n):
        if not n.location.valid() or not len(n.tags):return
        a,b,c,d=self.bounds
        if not (a<=n.location.lon<=c and b<=n.location.lat<=d):return
        t=dict(n.tags);p=Point(n.location.lon,n.location.lat);oid='n'+str(n.id)
        h=t.get('highway')
        if t.get('entrance') not in (None,'no') or t.get('door') not in (None,'no'):self.add(oid,'entrance',t.get('entrance','door'),17,t,p)
        if h in ('traffic_signals','crossing','elevator','bus_stop') or t.get('crossing'):
            self.add(oid,'infrastructure',h or 'crossing',16,t,p)
        if t.get('barrier'):self.add(oid,'barrier',t['barrier'],17,t,p)
        if t.get('addr:housenumber'):self.add(oid,'address','house',17,t,p)
        if t.get('place') in ('city','town','suburb','quarter','neighbourhood','village'):
            self.add(oid,'place',t['place'],10 if t['place'] in ('city','town') else 13,t,p)
        if t.get('amenity') in ('restaurant','cafe','fast_food','hospital','pharmacy','parking','school','university') or t.get('shop'):
            self.add(oid,'poi',t.get('amenity',t.get('shop','shop')),16,t,p)
    def way(self,w):
        t=dict(w.tags);layer=None;kind=None;z=15
        h=t.get('highway')
        if h and h not in ('construction','proposed','abandoned','razed','planned','platform'):
            layer,kind,z='road',h,road_zoom(h)
        elif t.get('railway') in ('rail','light_rail','tram','subway'):layer,kind,z='railway',t['railway'],12
        elif t.get('waterway') in ('river','stream','canal'):layer,kind,z='waterway',t['waterway'],12
        elif t.get('barrier'):layer,kind,z='barrier',t['barrier'],17
        if layer:
            try:g=wkb.loads(self.factory.create_linestring(w),hex=True)
            except (RuntimeError,ValueError):return
            self.add('w'+str(w.id),layer,kind,z,t,g)
    def area(self,a):
        t=dict(a.tags);l=area_layer(t)
        if not l:return
        try:g=wkb.loads(self.factory.create_multipolygon(a),hex=True)
        except (RuntimeError,ValueError):return
        self.add(('w' if a.from_way() else 'r')+str(a.orig_id()),*l,t,g)
    def finish(self,source):
        self.flush()
        self.db.execute("CREATE INDEX layer_kind ON feature(layer,kind)")
        self.db.execute("CREATE INDEX address_index ON feature(street,house)")
        self.db.execute("CREATE INDEX zoom_index ON feature(minzoom)")
        for k,v in {'region':self.region,'source_file':source.name,'attribution':'© OpenStreetMap contributors','license':'ODbL 1.0','counts':dict(self.count)}.items():
            self.db.execute("INSERT INTO metadata VALUES (?,?)",(k,json.dumps(v,ensure_ascii=False)))
        self.db.commit()

def main():
    p=argparse.ArgumentParser();p.add_argument('city',choices=REGIONS);p.add_argument('--data',type=Path,default=ROOT/'data');a=p.parse_args()
    src=a.data/(a.city+'.osm.pbf');dest=a.data/(a.city+'.sqlite');tmp=dest.with_suffix('.sqlite.tmp')
    if not src.is_file():raise SystemExit(f'Missing {src}')
    if tmp.exists():tmp.unlink()
    start=time.monotonic()
    with sqlite3.connect(tmp) as db:
        h=Importer(db,REGIONS[a.city])
        # Filter non-feature objects in C++ after location/area assembly, avoiding
        # Python callbacks and geometry creation for millions of raw road nodes.
        keys=('building','building:part','highway','entrance','door','barrier','addr:housenumber','place','amenity','shop','natural','water','landuse','leisure','railway','waterway','crossing')
        fp=osmium.FileProcessor(str(src)).with_locations('flex_mem').with_areas(osmium.filter.KeyFilter('building','building:part','natural','water','landuse','leisure','highway')).with_filter(osmium.filter.KeyFilter(*keys))
        for obj in fp:
            if obj.is_node():h.node(obj)
            elif obj.is_way():h.way(obj)
            elif obj.is_area():h.area(obj)
        h.finish(src)
    tmp.replace(dest)
    print(json.dumps({'city':a.city,'seconds':round(time.monotonic()-start,1),'counts':dict(h.count),'bytes':dest.stat().st_size},ensure_ascii=False))
if __name__=='__main__':main()
