#!/usr/bin/env python3
"""Build a native Valhalla graph from the same OSM city extract as Velo's map."""
import argparse, json, os, shutil, subprocess
from pathlib import Path
import valhalla

def main():
    p=argparse.ArgumentParser();p.add_argument('city',choices=['moscow','kazan']);p.add_argument('--data',type=Path,default=Path(__file__).parent/'data');p.add_argument('--threads',type=int,default=2);a=p.parse_args()
    root=a.data.resolve();pbf=root/f'{a.city}.osm.pbf';graph=root/f'graph-{a.city}';config=root/f'{a.city}-valhalla.json';admins=root/f'{a.city}-admins.sqlite';ready=root/f'{a.city}-graph.ready'
    if not pbf.is_file(): raise SystemExit(f'Missing {pbf}')
    ready.unlink(missing_ok=True)
    if graph.exists():shutil.rmtree(graph)
    graph.mkdir();admins.unlink(missing_ok=True)
    cfg=valhalla.get_config(tile_dir=graph,tile_extract='',verbose=True)
    cfg['mjolnir']['concurrency']=a.threads
    cfg['mjolnir']['admin']=str(admins)
    cfg['mjolnir']['timezone']=''
    cfg['mjolnir']['tile_extract']=''
    for mode in ('auto','pedestrian','bicycle'):
        cfg['service_limits'][mode]['max_distance']=100000
    config.write_text(json.dumps(cfg,indent=2))
    env=dict(os.environ);env['PATH']=str(Path(__import__('sys').executable).parent)+os.pathsep+env.get('PATH','')
    subprocess.run(['valhalla_build_admins','-c',str(config),str(pbf)],check=True,env=env)
    subprocess.run(['valhalla_build_tiles','-c',str(config),'-j',str(a.threads),str(pbf)],check=True,env=env)
    # Validate that the graph is readable before making it available.
    actor=valhalla.Actor(cfg);status=actor.status({})
    ready.write_text(json.dumps({'city':a.city,'status':status},default=str))
    print(f'{a.city}: Valhalla graph ready')
if __name__=='__main__':main()
