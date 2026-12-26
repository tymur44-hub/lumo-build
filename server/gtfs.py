"""Convert permitted static GTFS feeds into a file for local import. Times stay in agency timezone."""
import sys, csv, io, json, zipfile, datetime
_,filename,day,source=sys.argv
date=datetime.date.fromisoformat(day)
feed=zipfile.ZipFile(filename)
def table(name):
    if name+'.txt' in feed.namelist():
        with feed.open(name+'.txt') as file:
            yield from csv.DictReader(io.TextIOWrapper(file,encoding='utf-8-sig'))
d=date.strftime('%Y%m%d')
weekday=['monday','tuesday','wednesday','thursday','friday','saturday','sunday'][date.weekday()]
active={r['service_id'] for r in table('calendar') if r['start_date']<=d<=r['end_date'] and r[weekday]=='1'}
for r in table('calendar_dates'):
    if r['date']==d:
        (active.add if r['exception_type']=='1' else active.discard)(r['service_id'])
routes={r['route_id']:r for r in table('routes') if r['route_type']=='2' or 100<=int(r['route_type'])<118}
stations={r['stop_id']:r['stop_name'] for r in table('stops')}
runs={}
for t in table('trips'):
    if t['service_id'] not in active or t['route_id'] not in routes:continue
    r=routes[t['route_id']]
    runs[t['trip_id']]=dict(number=t.get('trip_short_name') or r.get('route_short_name') or '',name=r.get('route_long_name') or t.get('trip_headsign') or '',source=source,date=day,stops=[])
for s in table('stop_times'):
    if s['trip_id'] in runs and s['stop_id'] in stations:
        if s.get('pickup_type')=='1' and s.get('drop_off_type')=='1':continue
        runs[s['trip_id']]['stops'].append((int(s['stop_sequence']),dict(name=stations[s['stop_id']],arrival=s['arrival_time'],departure=s['departure_time'])))
for run in runs.values():
    run['stops']=[s for _,s in sorted(run['stops'],key=lambda item:item[0])]
json.dump([r for r in runs.values() if len(r['stops'])>1],sys.stdout,ensure_ascii=False)
