#!/usr/bin/env python3
"""Velo Maps: own raster/vector tiles, address/entrance lookup and Valhalla routing.
The client sends no account credentials. Logs do not include addresses or coordinates.
"""
from __future__ import annotations
import argparse, io, json, math, os, re, sqlite3, threading, socket
from functools import lru_cache
from http.server import BaseHTTPRequestHandler,ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlparse,parse_qs
from PIL import Image,ImageDraw,ImageFont
from shapely import wkb
from shapely.geometry import box, Point
from shapely.ops import transform, nearest_points
import mapbox_vector_tile
import valhalla

ROOT=Path(__file__).resolve().parent
REGIONS=json.loads((ROOT/'regions.json').read_text())
ATTRIBUTION='© OpenStreetMap contributors · ODbL 1.0'
DATA=ROOT/'data'
FONT=os.environ.get('VELO_FONT','/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf')
FONT_BOLD=os.environ.get('VELO_FONT_BOLD','/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf')
SQL='SELECT f.* FROM spatial s CROSS JOIN feature f ON f.id=s.id WHERE s.minx<=? AND s.maxx>=? AND s.miny<=? AND s.maxy>=?'
MAX_Z=20
MIN_Z=9
ACTORS={}
ACTOR_LOCKS={city:threading.Lock() for city in REGIONS}
class MapError(Exception):
    def __init__(self,status,reason):super().__init__(reason);self.status=status

def connection(city):
    if city not in REGIONS:raise MapError(400,'Unknown city')
    path=DATA/(city+'.sqlite')
    packed=DATA/(city+'.vdb')
    if packed.is_file():
        import compact_db
        return compact_db.connect(packed)
    if not path.is_file():raise MapError(503,'Map index is not ready')
    c=sqlite3.connect(path.resolve().as_uri()+'?mode=ro',uri=True);c.row_factory=sqlite3.Row
    return c

def inside(city,p):
    x,y=p; a,b,c,d=REGIONS[city]['bounds'];return a<=x<=c and b<=y<=d

def city_for(p,q=None):
    for city in REGIONS:
        if inside(city,p) and (q is None or inside(city,q)):return city
    raise MapError(400,'Points must be within one supported city')

def distance(a,b):
    # Geographic distance, suitable for short offsets and route endpoints.
    lat1,lat2=map(math.radians,(a[1],b[1]));dlat=lat2-lat1;dlon=math.radians(b[0]-a[0])
    h=math.sin(dlat/2)**2+math.cos(lat1)*math.cos(lat2)*math.sin(dlon/2)**2
    return 12742000*math.asin(min(1,math.sqrt(h)))

def coords(q,lonkey='lon',latkey='lat'):
    try:p=(float(q[lonkey][0]),float(q[latkey][0]))
    except (KeyError,ValueError,TypeError):raise MapError(400,'Invalid coordinates')
    if not all(map(math.isfinite,p)) or not (-180<=p[0]<=180 and -85<=p[1]<=85):raise MapError(400,'Invalid coordinates')
    return p

def around(p,meters):
    dlat=meters/111320;dlon=dlat/max(.1,math.cos(math.radians(p[1])))
    return (p[0]-dlon,p[1]-dlat,p[0]+dlon,p[1]+dlat)

def rows(city,bounds,tail='',args=()):
    a,b,c,d=bounds
    with connection(city) as db:return db.execute(SQL+' '+tail,(c,a,d,b,*args)).fetchall()

def representative(row):
    g=wkb.loads(row['geom']); return g.representative_point()

def as_result(row,city):
    p=representative(row);name=', '.join(x for x in (row['street'],row['house']) if x) or row['name']
    return {'name':name,'caption':REGIONS[city]['name'],'point':[p.y,p.x],'street':row['street'] or row['name'] or None,'house':row['house']}

def norm(s):return re.sub(r'[^а-яa-z0-9/]+',' ',(s or '').casefold().replace('ё','е')).strip()
STOP=set('москва казань город г ул улица дом д пер переулок проспект пр бульвар бул площадь пл наб набережная'.split())

def house_key(s):
    return norm(s).replace('корпус','к').replace('строение','с').replace('стр','с').replace(' ','')

def search(city,q):
    # FTS prefix matching in the local, city-specific index; rank exact house first.
    terms=[t for t in norm(q).split() if t not in STOP][:12]
    if not terms:return []
    clause=' AND '.join('"'+t.replace('"','')+'"*' for t in terms)
    with connection(city) as db:
        records=db.execute('SELECT f.* FROM search s JOIN feature f ON f.id=s.rowid WHERE search MATCH ? ORDER BY CASE WHEN f.house IS NOT NULL THEN 0 ELSE 1 END,bm25(search) LIMIT 120',(clause,)).fetchall()
    result=[]
    wanted=norm(q)
    # A full house number is never silently replaced by another building.
    m=re.search(r'(?:^|\s)(\d+[а-яa-z]?(?:/\d+[а-яa-z]?)?(?:\s*(?:к(?:орпус)?|с(?:тр(?:оение)?)?)\s*\d+[а-яa-z]?)?)$',wanted)
    if m:
        wanted_house=house_key(m.group(1))
        wanted_street=[t for t in wanted[:m.start()].split() if t not in STOP]
        def street_key(r):return sorted(t for t in norm(r['street'] or r['name']).split() if t not in STOP)
        same_street=[r for r in records if r['house'] and street_key(r)==sorted(wanted_street)]
        exact=[r for r in same_street if house_key(r['house'])==wanted_house]
        # If no exact house, only offer real explicit sub-buildings of this house.
        # Never suggest another street or a different number as an exact match.
        records=exact or [r for r in same_street if wanted_house.isdigit() and re.fullmatch(re.escape(wanted_house)+r'(?:[/кс][0-9]+[а-яa-z]?|[а-яa-z])',house_key(r['house']))]
    def score(r):
        h=norm(r['house']); st=[t for t in norm(r['street'] or r['name']).split() if t not in STOP]
        return (0 if h and wanted.endswith(h) and set(st).issubset(terms) else 1,0 if r['layer']=='building' else 1)
    for r in sorted(records,key=score):
        out=as_result(r,city)
        if not out['name'] or not inside(city,tuple(reversed(out['point']))):continue
        if any(out['name']==v['name'] and distance(tuple(reversed(out['point'])),tuple(reversed(v['point'])))<35 for v in result):continue
        result.append(out)
        if len(result)==12:break
    return result

def nearest_building(city,p):
    geom=Point(*p); candidates=rows(city,around(p,30),"AND f.layer='building'")
    best=None
    for r in candidates:
        g=wkb.loads(r['geom'])
        # Only the building actually containing the point, or its very near outline.
        near=nearest_points(g,geom)[0];gap=distance(p,(near.x,near.y))
        rank=(0 if g.covers(geom) else 1,gap,g.area)
        if gap<=12 and (best is None or rank<best[0]):best=(rank,r,g)
    return best

def reverse(city,p):
    b=nearest_building(city,p)
    if b and b[1]['street'] and b[1]['house']:return as_result(b[1],city)
    cand=rows(city,around(p,45),"AND f.layer='address' AND f.street IS NOT NULL AND f.house IS NOT NULL")
    if not cand:return None
    r=min(cand,key=lambda f:distance(p,(representative(f).x,representative(f).y)))
    return as_result(r,city) if distance(p,(representative(r).x,representative(r).y))<=45 else None

def entrances(city,p):
    b=nearest_building(city,p)
    if not b:return {'building':None,'entrances':[],'note':'No mapped building at this point'}
    _,r,g=b;a,bottom,c,d=g.bounds
    # Match mapped entrance to the chosen building boundary, not to the nearest unrelated building.
    pad=.00008
    candidates=rows(city,(a-pad,bottom-pad,c+pad,d+pad),"AND f.layer='entrance'")
    out=[]
    for f in candidates:
        t=json.loads(f['props']); e=wkb.loads(f['geom'])
        if t.get('access')=='no':continue
        # Boundary distance in meters; no invented entrance or private access code.
        near=nearest_points(g.boundary,e)[0]
        if distance((e.x,e.y),(near.x,near.y))>2.5:continue
        out.append({'id':f['osm_id'],'point':[e.y,e.x],'kind':f['kind'],'ref':t.get('ref'),'level':t.get('level'),'access':t.get('access'),'source':'OpenStreetMap'})
    out.sort(key=lambda e:distance(p,tuple(reversed(e['point']))))
    return {'building':{'id':r['osm_id'],'name':r['name'],'street':r['street'],'house':r['house']},'entrances':out[:30]}

def xy(lon,lat,z):
    n=2**z;lat=max(-85.05112878,min(85.05112878,lat))
    return ((lon+180)/360*n,(1-math.asinh(math.tan(math.radians(lat)))/math.pi)/2*n)
def lat_y(y,z):return math.degrees(math.atan(math.sinh(math.pi*(1-2*y/2**z))))
def bounds(z,x,y,pad=0):
    return ((x-pad)/2**z*360-180,lat_y(y+1+pad,z),(x+1+pad)/2**z*360-180,lat_y(y-pad,z))
def tile_rows(city,z,x,y):
    if not MIN_Z<=z<=MAX_Z or not (0<=x<2**z and 0<=y<2**z):raise MapError(400,'Tile out of range')
    b=bounds(z,x,y,.07);r=REGIONS[city]['bounds']
    if b[2]<r[0] or b[0]>r[2] or b[3]<r[1] or b[1]>r[3]:return []
    return rows(city,b,"AND f.minzoom<=?",(z,))
def project(g,z,x,y,size):
    return transform(lambda lon,lat,*rest: ((xy(lon,lat,z)[0]-x)*size,(xy(lon,lat,z)[1]-y)*size),g)

def text_height(t):
    try:
        v=float(str(t.get('height','')).lower().replace('m','').strip())
        return v if 0<v<1000 else None
    except (TypeError,ValueError):
        try:
            v=float(t.get('building:levels',''))*3
            return v if 0<v<1000 else None
        except (TypeError,ValueError):return None

@lru_cache(maxsize=96)
def vector_tile(city,z,x,y):
    layers={}
    for row in tile_rows(city,z,x,y):
        try:g=project(wkb.loads(row['geom']),z,x,y,4096).intersection(box(-128,-128,4224,4224))
        except Exception:continue
        if g.is_empty or g.geom_type=='GeometryCollection':continue
        g=g.simplify(1,preserve_topology=True)
        props=json.loads(row['props']);props.update({'kind':row['kind'],'osm_id':row['osm_id']})
        if row['name']:props['name']=row['name']
        if row['layer'] in ('building','building_part'):
            h=text_height(props)
            if h is not None:props['render_height']=h
        layers.setdefault(row['layer'],[]).append({'geometry':g,'properties':props,'id':row['id']})
    return mapbox_vector_tile.encode([{'name':name,'features':features} for name,features in layers.items()],default_options={'y_coord_down':True,'extents':4096})

@lru_cache(maxsize=16)
def font(size,bold=False):
    return ImageFont.truetype(FONT_BOLD if bold else FONT,size)
def parts(g):
    if g.geom_type.startswith('Multi') or g.geom_type=='GeometryCollection':
        for p in g.geoms:yield from parts(p)
    else:yield g

COL={'land':'#eaece5','green':'#d0e5c7','water':'#b9dbe5','building':'#dedbd0','building_part':'#d6d3c7','pedestrian_area':'#e6dfce','railway':'#a3aba9','barrier':'#b9b7ad','road':'#ffffff','path':'#f6ead1','bike':'#a0cbbb'}
RANK={'green':0,'water':1,'pedestrian_area':2,'waterway':3,'railway':4,'road':5,'building':6,'building_part':7,'barrier':8,'entrance':9,'infrastructure':10,'address':11,'place':12,'poi':13}
@lru_cache(maxsize=96)
def raster_tile(city,z,x,y):
    size=512;img=Image.new('RGB',(size,size),COL['land']);d=ImageDraw.Draw(img);labels=[];used=[]
    rr=sorted(tile_rows(city,z,x,y),key=lambda r:RANK.get(r['layer'],99))
    for r in rr:
        layer=r['layer'];kind=r['kind']
        try:g=project(wkb.loads(r['geom']),z,x,y,size).intersection(box(-16,-16,size+16,size+16))
        except Exception:continue
        if g.is_empty:continue
        for p in parts(g):
            if p.geom_type=='Polygon':
                color=COL.get(layer,COL['land'])
                d.polygon(list(p.exterior.coords),fill=color,outline='#c6c5b9' if layer.startswith('building') and z>=16 else color,width=1)
                for hole in p.interiors:d.polygon(list(hole.coords),fill=COL['land'])
            elif p.geom_type=='LineString':
                if layer=='road':
                    primary=kind in ('motorway','trunk','primary','secondary','tertiary')
                    small=kind in ('footway','path','pedestrian','steps','cycleway','corridor')
                    width=max(2,min(22,(10 if primary else 6 if not small else 3)*2**max(-1,min(1,(z-15)/2))))
                    # Show actual mapped road access, not inferred permissions.
                    color=COL['bike'] if kind=='cycleway' else COL['path'] if small else '#fff0d3' if primary else COL['road']
                    d.line(list(p.coords),fill='#cbd0c6',width=int(width+2),joint='curve')
                    d.line(list(p.coords),fill=color,width=int(width),joint='curve')
                else:d.line(list(p.coords),fill=COL.get(layer,'#b9c9c1'),width=3 if layer!='barrier' else 1)
            elif p.geom_type=='Point':
                px,py=p.x,p.y
                if layer=='entrance' and z>=17:d.ellipse((px-3,py-3,px+3,py+3),fill='#167254',outline='white',width=1)
                if layer=='infrastructure':
                    col='#bb594c' if kind=='traffic_signals' else '#527b8b' if kind=='crossing' else '#6d7f75'
                    d.rounded_rectangle((px-3,py-3,px+3,py+3),radius=2,fill=col,outline='white',width=1)
        if layer=='road' and r['name'] and z>=14:
            p=g.representative_point();labels.append((3,r['name'],p.x,p.y,14,False,'#68766b'))
        if layer=='place' and r['name']:
            p=g.representative_point();labels.append((0,r['name'],p.x,p.y,20,True,'#3b5f50'))
        if z>=17 and layer in ('building','address') and r['house']:
            p=g.representative_point();labels.append((1,r['house'],p.x,p.y,13,False,'#837f72'))
        if z>=18 and layer=='entrance':
            t=json.loads(r['props'])
            if t.get('ref'):
                p=g.representative_point();labels.append((0,'Вход '+t['ref'],p.x,p.y-9,12,True,'#12674b'))
    for _,s,x0,y0,fs,bold,col in sorted(labels,key=lambda a:a[0]):
        f=font(fs,bold);tw=d.textlength(s,font=f);rect=(x0-tw/2-3,y0-fs/2-2,x0+tw/2+3,y0+fs/2+2)
        if rect[0]<2 or rect[1]<2 or rect[2]>size-2 or rect[3]>size-2:continue
        if any(not(rect[2]<a or rect[0]>c or rect[3]<b or rect[1]>e) for a,b,c,e in used):continue
        d.text((x0,y0),s,font=f,anchor='mm',fill=col,stroke_width=1,stroke_fill='#f8f8f1')
        used.append(rect)
    out=io.BytesIO();img.save(out,'PNG',optimize=False);return out.getvalue()

def decode_shape(s):
    out=[];val=[0,0];i=0
    while i<len(s):
        for coord in (0,1):
            shift=res=0
            while True:
                k=ord(s[i])-63;i+=1;res|=(k&31)<<shift;shift+=5
                if k<32:break
            val[coord]+=~(res>>1) if res&1 else res>>1
        out.append([val[1]/1e6,val[0]/1e6])
    return out

def actor(city):
    if not (DATA/f'{city}-graph.ready').exists():raise MapError(503,'Routing graph is not ready')
    if city not in ACTORS:
        cfg=json.loads((DATA/f'{city}-valhalla.json').read_text())
        cfg['mjolnir']['tile_dir']=str((DATA/f'graph-{city}').resolve())
        cfg['mjolnir']['admin']=str((DATA/f'{city}-admins.sqlite').resolve())
        # Two cities share <1 GB trial RAM; evict routing tiles instead of caching an entire graph.
        cfg['mjolnir'].update(max_cache_size=64*1024*1024,use_lru_mem_cache=True,lru_mem_cache_hard_control=False,use_simple_mem_cache=False)
        if 'logging' in cfg:cfg['logging']['type']=''
        ACTORS[city]=valhalla.Actor(cfg)
    return ACTORS[city]

# OSRM-shaped output allows the existing native Swift turn instruction system to use the local graph.
TURN={9:'slight right',10:'right',11:'sharp right',12:'uturn',13:'uturn',14:'sharp left',15:'left',16:'slight left',17:'right',18:'left',20:'right',21:'left',23:'slight right',24:'slight left'}
def route(p,q,mode):
    city=city_for(p,q);cost={'foot':'pedestrian','walk':'pedestrian','bike':'bicycle','car':'auto'}.get(mode)
    if cost is None:raise MapError(400,'Invalid travel profile')
    if distance(p,q)>50000:raise MapError(400,'Route is too long')
    req={'locations':[{'lon':v[0],'lat':v[1],'radius':50,'search_cutoff':65} for v in (p,q)],'costing':cost,'units':'kilometers','language':'ru-RU','shape_format':'polyline6','directions_type':'instructions'}
    if cost=='bicycle':req['costing_options']={'bicycle':{'bicycle_type':'Hybrid','use_roads':.25,'use_hills':.5}}
    if cost=='pedestrian':req['costing_options']={'pedestrian':{'walking_speed':5.0}}
    try:
        with ACTOR_LOCKS[city]:out=actor(city).route(req)
    except MapError:raise
    except Exception:raise MapError(422,'No routable path for the selected transport')
    if isinstance(out,str):out=json.loads(out)
    trip=out.get('trip',{});legs=trip.get('legs',[])
    if not legs:raise MapError(422,'No route found')
    coordinates=[];response_legs=[]
    for leg in legs:
        pp=decode_shape(leg['shape'])
        if len(pp)<2:continue
        coordinates+=pp if not coordinates else pp[1:]
        steps=[]
        for m in leg.get('maneuvers',[]):
            idx=max(0,min(len(pp)-1,m.get('begin_shape_index',0)));t=m.get('type',0)
            typ='depart' if t in (1,2,3) else 'arrive' if t in (4,5,6) else 'turn'
            steps.append({'name':(m.get('street_names') or [''])[0],'distance':m.get('length',0)*1000,'duration':m.get('time',0),'instruction':m.get('instruction',''),'maneuver':{'type':typ,'modifier':TURN.get(t,'straight'),'location':pp[idx]}})
        response_legs.append({'steps':steps})
    if len(coordinates)<2:raise MapError(422,'No usable route geometry')
    start_gap=distance(p,coordinates[0]);end_gap=distance(q,coordinates[-1])
    if start_gap>65 or end_gap>35:raise MapError(422,'No mapped access to the selected point. Confirm a reachable entrance.')
    summary=trip['summary']
    return {'code':'Ok','source':'Velo Maps / OpenStreetMap / Valhalla','profile':cost,'waypoints':[{'distance':start_gap,'location':coordinates[0]},{'distance':end_gap,'location':coordinates[-1]}],'routes':[{'distance':summary['length']*1000,'duration':summary['time'],'geometry':{'type':'LineString','coordinates':coordinates},'legs':response_legs}],'destination_gap_m':round(end_gap,1),'attribution':ATTRIBUTION}

def nearby_infrastructure(points):
    out={}
    if not points or len(points)>24:raise MapError(400,'Invalid point count')
    city=city_for(points[0])
    for p in points:
        if not inside(city,p):continue
        for f in rows(city,around(p,130),"AND (f.layer='infrastructure' OR (f.layer='road' AND f.kind IN ('steps','footway','pedestrian')))"):
            tags=json.loads(f['props'])
            if f['layer']=='road' and tags.get('tunnel') not in ('yes','building_passage'):continue
            g=wkb.loads(f['geom']);r=g.representative_point()
            if distance(p,(r.x,r.y))>140:continue
            k='signal' if f['kind']=='traffic_signals' or tags.get('crossing')=='traffic_signals' else 'underpass' if f['layer']=='road' else 'crossing' if f['kind']=='crossing' else f['kind']
            if k not in ('signal','underpass','crossing','elevator'):continue
            out[f['osm_id']]={'id':f['osm_id'],'point':[r.y,r.x],'kind':k}
    return {'features':list(out.values())[:150]}

class Handler(BaseHTTPRequestHandler):
    server_version='VeloMaps/1.1'
    timeout=15
    def log_message(self,*args):pass
    def send(self,status,data,mime='application/json',cache='no-store'):
        if mime=='application/json':data=json.dumps(data,ensure_ascii=False,separators=(',',':')).encode()
        self.send_response(status);self.send_header('Content-Type',mime);self.send_header('Content-Length',str(len(data)));self.send_header('Cache-Control',cache);self.send_header('X-Content-Type-Options','nosniff');self.send_header('Access-Control-Allow-Origin','*');self.end_headers()
        try:self.wfile.write(data)
        except (BrokenPipeError,ConnectionResetError,socket.timeout):pass
    def do_POST(self):
        try:
            if urlparse(self.path).path!='/v1/infrastructure':raise MapError(404,'Unknown endpoint')
            n=int(self.headers.get('Content-Length','0'))
            if not 0<n<=8192:raise MapError(400,'Invalid request body')
            body=json.loads(self.rfile.read(n));points=[(float(p[1]),float(p[0])) for p in body['points'] if isinstance(p,list) and len(p)==2]
            if any(not all(map(math.isfinite,p)) for p in points):raise MapError(400,'Invalid coordinates')
            return self.send(200,nearby_infrastructure(points))
        except MapError as e:self.send(e.status,{'error':str(e)})
        except (ValueError,TypeError,KeyError):self.send(400,{'error':'Invalid request'})
    def do_GET(self):
        try:
            if len(self.path)>4096:raise MapError(414,'Request too long')
            u=urlparse(self.path);q=parse_qs(u.query);pp=u.path.strip('/').split('/')
            if pp in (['health'],['']):
                regions={c:{'map':((DATA/(c+'.sqlite')).is_file() or (DATA/(c+'.vdb')).is_file()),'routing':(DATA/(c+'-graph.ready')).is_file()} for c in REGIONS}
                ready=all(r['map'] and r['routing'] for r in regions.values())
                return self.send(200 if ready else 503,{'service':'Velo Maps','ready':ready,'regions':regions,'attribution':ATTRIBUTION,'source':'https://download.geofabrik.de/russia/'})
            if pp==['v1','data-info']:
                return self.send(200,{'regions':{c:json.loads((DATA/(c+'-fileinfo.json')).read_text())['data']['timestamp'] for c in REGIONS},'attribution':ATTRIBUTION,'license':'https://www.openstreetmap.org/copyright','sources':{c:r['source'] for c,r in REGIONS.items()}},cache='public,max-age=3600')
            if len(pp)==6 and pp[:2]==['v1','tiles']:
                _,_,city,z,x,yy=pp
                if city not in REGIONS:raise MapError(400,'Unknown city')
                y,ext=yy.rsplit('.',1);z,x,y=map(int,(z,x,y))
                if ext=='png':return self.send(200,raster_tile(city,z,x,y),'image/png','public,max-age=3600')
                if ext=='mvt':return self.send(200,vector_tile(city,z,x,y),'application/vnd.mapbox-vector-tile','public,max-age=3600')
            if pp==['v1','search']:
                city=q.get('city',[''])[0];text=q.get('q',[''])[0][:160]
                if city not in REGIONS:raise MapError(400,'Unknown city')
                return self.send(200,{'results':search(city,text),'attribution':ATTRIBUTION})
            if pp in (['v1','reverse'],['v1','entrances']):
                p=coords(q);city=q.get('city',[city_for(p)])[0]
                if city not in REGIONS or not inside(city,p):raise MapError(400,'Outside coverage')
                return self.send(200,{'result':reverse(city,p)} if pp[-1]=='reverse' else entrances(city,p))
            if pp==['v1','route']:
                p=coords(q,'from_lon','from_lat');v=coords(q,'to_lon','to_lat')
                return self.send(200,route(p,v,q.get('mode',['foot'])[0]))
            raise MapError(404,'Unknown endpoint')
        except MapError as e:self.send(e.status,{'error':str(e)})
        except (ValueError,KeyError):self.send(400,{'error':'Invalid request'})
        except (BrokenPipeError,ConnectionResetError):pass
        except Exception as e:
            print('Request failed:',type(e).__name__,flush=True)
            self.send(500,{'error':'Map service temporary error'})

class BoundedHTTPServer(ThreadingHTTPServer):
    daemon_threads=True
    request_queue_size=32
    # Backpressure protects free-tier RAM while clients request lots of tiles.
    def __init__(self,*args,**kwargs):
        self.slots=threading.BoundedSemaphore(int(os.environ.get('VELO_MAX_REQUESTS','6')))
        super().__init__(*args,**kwargs)
    def process_request(self,request,client_address):
        if not self.slots.acquire(timeout=3):
            try:request.sendall(b'HTTP/1.1 503 Service Unavailable\r\nConnection: close\r\nRetry-After: 2\r\nContent-Length: 0\r\n\r\n')
            except OSError:pass
            self.shutdown_request(request);return
        try:super().process_request(request,client_address)
        except BaseException:self.slots.release();raise
    def process_request_thread(self,request,client_address):
        try:super().process_request_thread(request,client_address)
        finally:self.slots.release()

def main():
    global DATA
    p=argparse.ArgumentParser();p.add_argument('--data',type=Path,default=DATA);p.add_argument('--host',default='127.0.0.1');p.add_argument('--port',type=int,default=int(os.environ.get('PORT','8080')));a=p.parse_args();DATA=a.data.resolve()
    print(f'Velo Maps running on {a.host}:{a.port}',flush=True)
    BoundedHTTPServer((a.host,a.port),Handler).serve_forever()
if __name__=='__main__':main()
