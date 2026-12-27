"""Generate demo screenshots from actual city tile indexes and verified local routing."""
import server,io
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import math
OUT=Path(__file__).parent/'delivery'
OUT.mkdir(exist_ok=True)
FONT='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
BOLD='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
def font(n,b=False):return ImageFont.truetype(BOLD if b else FONT,n)
def canvas(city,z,center,extent,w,h,path,p,q):
    cx,cy=server.xy(*center,z)
    xmin,ymin=cx-extent[0]/2,cy-extent[1]/2
    xmax,ymax=cx+extent[0]/2,cy+extent[1]/2
    X,Y=math.floor(xmin),math.floor(ymin);X2,Y2=math.ceil(xmax),math.ceil(ymax)
    big=Image.new('RGB',((X2-X)*512,(Y2-Y)*512),'#eaece5')
    for x in range(X,X2):
        for y in range(Y,Y2):
            t=Image.open(io.BytesIO(server.raster_tile(city,z,x,y)))
            big.paste(t,((x-X)*512,(y-Y)*512))
    crop=big.crop((round((xmin-X)*512),round((ymin-Y)*512),round((xmax-X)*512),round((ymax-Y)*512))).resize((w,h),Image.Resampling.LANCZOS)
    d=ImageDraw.Draw(crop)
    def xy(pt):
        tx,ty=server.xy(*pt,z);return ((tx-xmin)/(xmax-xmin)*w,(ty-ymin)/(ymax-ymin)*h)
    coords=[xy(v) for v in path];d.line(coords,fill='white',width=11,joint='curve');d.line(coords,fill='#107b59',width=7,joint='curve')
    for pt,col,label in [(p,'#283e38','A'),(q,'#107b59','B')]:
        u,v=xy(pt)
        if 12<u<w-12 and 12<v<h-12:
            d.ellipse((u-13,v-13,u+13,v+13),fill=col,outline='white',width=3);d.text((u,v),label,font=font(13,True),anchor='mm',fill='white')
    d.rectangle((0,h-23,w,h),fill='#f8faf2');d.text((8,h-12),'Velo Maps · © OpenStreetMap contributors',font=font(11),anchor='lm',fill='#58685b')
    return crop
def main():
    img=Image.new('RGB',(1260,1040),'#f4f6f1');d=ImageDraw.Draw(img)
    d.text((32,30),'Velo Maps',font=font(39,True),fill='#143b2c')
    d.text((34,83),'Реальная геометрия и маршруты из собственной базы',font=font(19),fill='#4f6859')
    for i,(city,a,b,ref) in enumerate([('moscow','Малый Кисловский переулок 7','Тверская 12 с1','1'),('kazan','Баумана 31','Татарстан 7','4')]):
        p=tuple(reversed(server.search(city,a)[0]['point']));dest=server.search(city,b)[0];en=next(e for e in server.entrances(city,tuple(reversed(dest['point'])))['entrances'] if e['ref']==ref)
        q=tuple(reversed(en['point']));result=server.route(p,q,'foot');r=result['routes'][0];path=r['geometry']['coordinates']
        x=32+i*612;y=131
        d.text((x,y),server.REGIONS[city]['name'],font=font(27,True),fill='#193a2d')
        d.text((x,y+40),a+'  →  '+b,font=font(13),fill='#4f6859')
        z=16;allp=[p,q]+path;coords=[server.xy(*v,z) for v in allp];xx=[v[0] for v in coords];yy=[v[1] for v in coords]
        cxy=((min(xx)+max(xx))/2,(min(yy)+max(yy))/2)
        center=(cxy[0]/2**z*360-180,server.lat_y(cxy[1],z))
        ex=max(max(xx)-min(xx),.5)*1.24;ey=max(max(yy)-min(yy),.5)*1.24
        if ex/ey>564/480:ey=ex*480/564
        else:ex=ey*564/480
        mainmap=canvas(city,z,center,(ex,ey),564,480,path,p,q);img.paste(mainmap,(x,y+65))
        d.text((x,y+565),f'{r["distance"]/1000:.2f} км · {math.ceil(r["duration"]/60)} мин · подъезд {ref}',font=font(23,True),fill='#11694f')
        d.text((x,y+605),f'До входа от конца маршрута: {result["destination_gap_m"]:.1f} м',font=font(16,True),fill='#193a2d')
        close=canvas(city,19,q,(1.55,.66),564,240,path,p,q);img.paste(close,(x,y+632))
    img.save(OUT/'Velo-Maps-preview.png')
if __name__=='__main__':main()
