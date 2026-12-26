"""Optional stateless HTTP adapter over the same read-only rail graph."""
from ctypes import Structure, c_double, c_int, c_char_p, CDLL, POINTER
from pathlib import Path
from fastapi import FastAPI, HTTPException, Query
from functools import lru_cache
import json
from threading import BoundedSemaphore
base=Path(__file__).resolve().parents[1]
class Point(Structure):
    _fields_=[("lat",c_double),("lon",c_double)]
lib=CDLL(str(base/'server/librail.so'))
lib.railLoad.argtypes=[c_char_p]
lib.railPath.argtypes=[Point,Point,POINTER(Point),c_int]
if lib.railLoad(bytes(base/'Data/rail.bin'))!=1:
    raise RuntimeError('No valid Data/rail.bin')
stations=json.loads((base/'Data/stations.json').read_text())
app=FastAPI(title="ЖД Навигатор")
slots=BoundedSemaphore(2)

@app.get('/health')
def health():
    return dict(stations=len(stations),attribution='© OpenStreetMap contributors · ODbL')

@app.get('/stations')
def search(q:str=Query(min_length=2,max_length=80)):
    words=q.casefold().replace('ё','е').split()
    if not words: raise HTTPException(422,'Введите название')
    result=[]
    for i,st in enumerate(stations):
        key=(st['name']+' '+st['aliases']).casefold().replace('ё','е')
        if all(w in key for w in words):
            result.append(dict(id=i,**st))
            if len(result)==60:break
    return result

@app.get('/route')
@lru_cache(maxsize=12)
def route(start:int,end:int):
    if not (0<=start<len(stations) and 0<=end<len(stations)):
        raise HTTPException(404,'Станция не найдена')
    if not slots.acquire(False): raise HTTPException(503,'Повторите позже')
    try:
        a,b=[Point(stations[i]['lat'],stations[i]['lon']) for i in [start,end]]
        line=(Point*250000)()
        n=lib.railPath(a,b,line,len(line))
        if n<2: raise HTTPException(404,'Нет связного пути')
        return dict(type='Feature',properties={'kind':'research','attribution':'© OpenStreetMap contributors · ODbL'},
                    geometry={'type':'LineString','coordinates':[[line[i].lon,line[i].lat] for i in range(n)]})
    finally: slots.release()
