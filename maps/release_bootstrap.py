"""Start the compact Velo service from a versioned public release, no volume.
Only this project's release assets are accepted. Stream extraction avoids a
second copy and honors the free-tier physical disk limit.
"""
import hashlib, json, os, shutil, sys, tarfile, urllib.request, re
from pathlib import Path
from urllib.parse import urlparse
ROOT=Path('/tmp/velo-maps-runtime')
RELEASE=os.environ['VELO_RELEASE_URL'].rstrip('/')
EXPECTED=os.environ['VELO_RELEASE_SHA256'].lower()
if not re.fullmatch(r'[0-9a-f]{64}',EXPECTED):raise SystemExit('Missing pinned checksum')
if not re.fullmatch(r'https://github\.com/tymur44-hub/lumo-build/releases/download/velo-maps-runtime-[0-9a-f]{12}',RELEASE):
    raise SystemExit('Unexpected bundle source')
class HashReader:
    def __init__(self,source):self.source=source;self.sha=hashlib.sha256();self.total=0
    def read(self,n=-1):
        block=self.source.read(n);self.total+=len(block)
        if self.total>700_000_000:raise OSError('Bundle exceeds download cap')
        self.sha.update(block);return block
marker=ROOT/'.release-sha'
if not marker.is_file() or marker.read_text()!=EXPECTED:
    if ROOT.exists():shutil.rmtree(ROOT)
    ROOT.mkdir(mode=0o700,parents=True)
    try:
        req=urllib.request.Request(RELEASE+'/velo-maps-runtime.tar.gz',headers={'User-Agent':'VeloMaps/1.2'})
        print('Downloading verified Velo Maps release',flush=True)
        with urllib.request.urlopen(req,timeout=90) as response:
            if urlparse(response.url).scheme!='https':raise OSError('Insecure download redirect')
            reader=HashReader(response)
            count=total=0
            with tarfile.open(fileobj=reader,mode='r|gz') as archive:
                for member in archive:
                    count+=1;total+=member.size
                    if count>30000 or total>1_400_000_000 or not (member.isfile() or member.isdir()):
                        raise OSError('Unexpected bundle member')
                    archive.extract(member,path=ROOT,filter='data')
            while reader.read(1024*1024):pass
            if reader.sha.hexdigest()!=EXPECTED:raise OSError('Release checksum mismatch')
        required=['server.py','compact_db.py','regions.json','data/moscow.vdb','data/kazan.vdb','data/moscow-graph.ready','data/kazan-graph.ready']
        if not all((ROOT/f).is_file() for f in required):raise OSError('Incomplete Velo package')
        used=sum(p.stat().st_blocks*512 for p in ROOT.rglob('*') if p.is_file())
        if used>900_000_000:raise OSError('Velo package exceeds free disk budget')
        marker.write_text(EXPECTED)
        print(f'Velo package verified: {used:,} bytes',flush=True)
    except BaseException:
        shutil.rmtree(ROOT,ignore_errors=True);raise
os.environ['PYTHONPATH']=str(ROOT/'libs')
os.environ['LD_LIBRARY_PATH']=str(ROOT/'system')
os.environ['VELO_FONT']=str(ROOT/'fonts/DejaVuSans.ttf')
os.environ['VELO_FONT_BOLD']=str(ROOT/'fonts/DejaVuSans-Bold.ttf')
os.environ['PYTHONDONTWRITEBYTECODE']='1'
os.chdir(ROOT)
os.execv(sys.executable,[sys.executable,'server.py','--host','0.0.0.0'])
