"""Pack a filtered OSM PBF into a small indexed graph. No invented links."""
import osmium,struct,json,sys,os
from array import array
assert sys.byteorder=='little'
ids={}
coords=array('f')
edges=array('I')
stations=[]
class Extract(osmium.SimpleHandler):
 def node(self,n):
  t=n.tags
  if t.get('railway') in ('station','halt') and t.get('station') not in ('subway','light_rail','monorail') and t.get('name'):
   stations.append(dict(name=t.get('name:ru',t['name']),lat=n.location.lat,lon=n.location.lon,major=t['railway']=='station',aliases=' '.join(t.get(k,'') for k in ('alt_name','official_name','name:en','ref','uic_ref','esr:user','addr:city','addr:region'))))
  ids[n.id]=len(ids)
  coords.extend((n.location.lat,n.location.lon))
 def way(self,w):
  t=w.tags
  if t.get('railway')!='rail' or t.get('service') in ('yard','spur','siding','crossover') or t.get('usage') in ('industrial','military','test'):return
  flags=sum(1<<i for i,k in enumerate(('bridge','tunnel','electrified')) if t.get(k,'no')!='no')
  last=None
  for n in w.nodes:
   j=ids.get(n.ref)
   if last is not None and j is not None and last!=j: edges.extend((last,j,flags))
   last=j
Extract().apply_file(sys.argv[1])
# Compact unused freight/siding geometry before shipping to iOS.
remap=array('I',[0])*len(ids)
compact=array('f')
for i in range(len(edges)):
 if i%3==2:continue
 old=edges[i]
 if not remap[old]:
  compact.extend(coords[old*2:old*2+2])
  remap[old]=len(compact)//2
 edges[i]=remap[old]-1
coords=compact
count=len(coords)//2
print(count,len(edges)//3,len(stations))
assert stations and edges
os.makedirs('Data',exist_ok=True)
with open('Data/rail.bin','wb') as f:
 f.write(struct.pack('<II',count,len(edges)//3))
 coords.tofile(f)
 edges.tofile(f)
with open('Data/stations.json','w') as f:json.dump(stations,f,ensure_ascii=False)
