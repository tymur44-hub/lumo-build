import json, sqlite3, unittest
from pathlib import Path
import server
import mapbox_vector_tile

SAMPLES={
 'moscow':((37.6014,55.7551),(37.600107,55.75141)),
 'kazan':((49.1225,55.7909),(49.1169,55.7958))
}
class MapsTests(unittest.TestCase):
 def test_graph_profiles(self):
  for city,(a,b) in SAMPLES.items():
   for mode in ('foot','bike','car'):
    with self.subTest(city=city,mode=mode):
     r=server.route(a,b,mode);path=r['routes'][0]['geometry']['coordinates']
     self.assertGreater(len(path),2);self.assertGreater(r['routes'][0]['distance'],100);self.assertGreater(r['routes'][0]['duration'],0)
     self.assertLessEqual(r['destination_gap_m'],35);self.assertLessEqual(r['waypoints'][0]['distance'],65)
     self.assertTrue(r['routes'][0]['legs'][0]['steps'][0]['instruction'])
 def test_actual_entrance_routes(self):
  for city,origin,dest,ref in [('moscow','Малый Кисловский переулок 7','Тверская 12 с1','1'),('kazan','Баумана 31','Татарстан 7','4')]:
   with self.subTest(city=city):
    a=server.search(city,origin)[0];b=server.search(city,dest)[0]
    entry=next(e for e in server.entrances(city,tuple(reversed(b['point'])))['entrances'] if e['ref']==ref)
    r=server.route(tuple(reversed(a['point'])),tuple(reversed(entry['point'])),'foot')
    self.assertLess(r['destination_gap_m'],10)
 def test_reject_cross_city_and_bad_snap(self):
  with self.assertRaises(server.MapError):server.route(SAMPLES['moscow'][0],SAMPLES['kazan'][0],'foot')
  with self.assertRaises(server.MapError):server.route(SAMPLES['moscow'][0],(37.5995,55.7514),'foot')
 def test_actual_city_tiles(self):
  for city,(p,_) in SAMPLES.items():
   with self.subTest(city=city):
    z=17;x,y=map(int,server.xy(*p,z));data=server.vector_tile(city,z,x,y);decoded=mapbox_vector_tile.decode(data)
    self.assertTrue(decoded.get('road',{}).get('features'));self.assertTrue(decoded.get('building',{}).get('features'))
    self.assertTrue(server.raster_tile(city,z,x,y).startswith(b'\x89PNG'))
 def test_search_exact_house(self):
  r=server.search('kazan','улица Баумана 31')
  self.assertTrue(r);self.assertEqual(r[0]['house'],'31')
  self.assertTrue(all(v['house']=='31' for v in r))
  r=server.search('moscow','Новый Арбат 8')
  self.assertTrue(r);self.assertTrue(all(v['house']=='8' and 'Новый Арбат' in v['street'] for v in r))
  self.assertFalse(any('Новый Арбат' in v['street'] or 'СНТ' in v['street'] for v in server.search('moscow','Арбат 8')))
  self.assertTrue(server.search('moscow','Малый Кисловский переулок 7'))
 def test_data_and_entrance(self):
  for city in SAMPLES:
   with server.connection(city) as db:
    counts=json.loads(db.execute("SELECT value FROM metadata WHERE key='counts'").fetchone()[0])
    self.assertGreater(counts['building'],10000);self.assertGreater(counts['entrance'],1000)
    # Find a mapped entrance on a named building, never generate a point.
    q=db.execute("SELECT street,house,geom FROM feature WHERE layer='building' AND street IS NOT NULL AND house IS NOT NULL LIMIT 200").fetchall()
   from shapely import wkb
   found=False
   for r in q:
    p=wkb.loads(r['geom']).representative_point()
    if not server.inside(city,(p.x,p.y)):continue
    reply=server.entrances(city,(p.x,p.y))
    if reply['entrances']:
     self.assertTrue(all(e['source']=='OpenStreetMap' for e in reply['entrances']))
     found=True;break
   self.assertTrue(found)
if __name__=='__main__':unittest.main()
