"""Lossless random-access SQLite pack for read-only Velo Maps.
Each independent 64 KiB zstd frame can be read by the SQLite VFS; the original
SQLite database is never held in RAM or written to disk by the web service.
"""
from __future__ import annotations
import argparse, os, struct, time
from functools import lru_cache
from pathlib import Path
import apsw
import zstandard as zstd

MAGIC=b'VELODB01'
HEADER=struct.Struct('<8sQII')
BLOCK=65536

def pack(src:Path,dst:Path):
    size=src.stat().st_size
    n=(size+BLOCK-1)//BLOCK
    compressor=zstd.ZstdCompressor(level=7)
    dst.parent.mkdir(parents=True,exist_ok=True)
    tmp=dst.with_suffix(dst.suffix+'.tmp')
    offsets=[]
    with src.open('rb') as f,tmp.open('w+b') as out:
        out.write(HEADER.pack(MAGIC,size,BLOCK,n))
        out.seek(HEADER.size+8*(n+1))
        while True:
            data=f.read(BLOCK)
            if not data:break
            offsets.append(out.tell());out.write(compressor.compress(data))
        offsets.append(out.tell())
        assert len(offsets)==n+1
        out.seek(HEADER.size)
        out.write(struct.pack('<'+'Q'*(n+1),*offsets))
    tmp.replace(dst)
    print(f'{src.name}: {size:,} -> {dst.stat().st_size:,} bytes',flush=True)

@lru_cache(maxsize=8)
def header(path):
    with open(path,'rb') as f:
        magic,size,block,n=HEADER.unpack(f.read(HEADER.size))
        if magic!=MAGIC or block!=BLOCK or n!=(size+block-1)//block or n>1000000:
            raise OSError('Invalid Velo index header')
        offsets=struct.unpack('<'+'Q'*(n+1),f.read(8*(n+1)))
        if offsets[0]!=HEADER.size+8*(n+1) or offsets[-1]!=os.path.getsize(path):
            raise OSError('Invalid Velo index offsets')
        if any(b<=a or b-a>block+4096 for a,b in zip(offsets,offsets[1:])):
            raise OSError('Malformed Velo index')
    return size,block,offsets

@lru_cache(maxsize=384) # <=24 MiB shared across SQLite connections
def chunk(path,idx):
    size,block,offsets=header(path)
    with open(path,'rb') as f:
        f.seek(offsets[idx]);data=f.read(offsets[idx+1]-offsets[idx])
    expected=min(block,size-idx*block)
    raw=zstd.ZstdDecompressor().decompress(data,max_output_size=expected)
    if len(raw)!=expected:raise OSError('Truncated Velo index block')
    return raw

class PackedFile(apsw.VFSFile):
    def __init__(self,name,flags):
        # Only the main, immutable compressed SQLite file is ever opened.
        self.path=name.filename() if isinstance(name,apsw.URIFilename) else str(name)
        self.size,self.block,_=header(self.path)
        super().__init__('unix',name,flags)
    def xFileSize(self): return self.size
    def xRead(self,amount,offset):
        if offset<0 or amount<0:raise apsw.IOError('Invalid read')
        end=min(self.size,offset+amount)
        parts=[]
        while offset<end:
            i,j=divmod(offset,self.block)
            data=chunk(self.path,i)
            take=min(end-offset,len(data)-j)
            parts.append(data[j:j+take]);offset+=take
        return b''.join(parts).ljust(amount,b'\0')
    def xWrite(self,*args):raise apsw.ReadOnlyError('Read-only map')
    def xTruncate(self,*args):raise apsw.ReadOnlyError('Read-only map')
    def xDeviceCharacteristics(self):return apsw.SQLITE_IOCAP_IMMUTABLE

class PackedVFS(apsw.VFS):
    def __init__(self):super().__init__('velodb','unix')
    def xOpen(self,name,flags):
        if isinstance(name,apsw.URIFilename) and name.filename().endswith('.vdb'):
            return PackedFile(name,flags)
        return super().xOpen(name,flags)

VFS=PackedVFS()

class Row:
    __slots__=('columns','values')
    def __init__(self,columns,values):self.columns=columns;self.values=values
    def __getitem__(self,key):
        return self.values[key] if isinstance(key,int) else self.values[self.columns[key]]

def connect(path):
    uri=Path(path).resolve().as_uri()+'?immutable=1'
    db=apsw.Connection(uri,flags=apsw.SQLITE_OPEN_READONLY|apsw.SQLITE_OPEN_URI,vfs='velodb')
    db.execute('PRAGMA query_only=ON')
    db.execute('PRAGMA cache_size=-4096')
    # Keep one column map per result shape so rows retain SQLite Row semantics.
    columns={}
    def rowtrace(cur,row):
        desc=cur.get_description()
        col=columns.get(desc)
        if col is None:col={d[0]:i for i,d in enumerate(desc)};columns[desc]=col
        return Row(col,row)
    db.set_row_trace(rowtrace)
    return db

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('source',type=Path);p.add_argument('destination',type=Path);a=p.parse_args()
    pack(a.source,a.destination)
