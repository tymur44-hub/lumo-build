import {pg} from "./adapter.ts";
import {reserveOffer,claimOffer,declineOffer,releaseOffer} from "./dispatch.ts";
import {validReason} from "./dispatch-rules.ts";
import {near,nextStep,plan,preparationMinutes,estimatedTravel,type DeliveryMeta} from "./delivery.ts";
import type {D1Database,R2Bucket} from "./adapter.ts";
import { zones, zoneAt, cities } from "./zones.ts";
import {application,appPublic,applicationView,decideApplication} from "./verification.ts";
const TIMES=[0,5,14,20,53,61,72,86,98,112,185,208,223,235];
const RESTAURANTS=["Бургерная №1","Pizza Napoli","Суши Море","Poke House","Хинкали & Хачапури","Pasta Fresca","Лаваш Grill","Сырники и кофе","Кусочек","Бодрый день","Рамен-бар","Зелень","Smash Club","Мама Пицца","Токио","Aloha Bowl","Сакартвело","Джулия","Угли","Бранч"];
const FOOD="Двойной чизбургер|Пепперони|Филадельфия|Поке с лососем|Хачапури по-аджарски|Карбонара|Шаурма с курицей|Панкейки с ягодами|Шоколадный торт|Капучино|Рамен с яйцом|Цезарь с курицей|Чикен бургер|Маргарита|Нигири с тунцом|Поке с креветками|Хинкали с говядиной|Пенне с томатами|Шашлык из говядины|Яйца Бенедикт|Чизкейк с клубникой|Айс-латте|Том ям|Греческий салат".split("|");
const PRICE=[490,690,620,550,480,540,320,350,290,210,560,420,430,580,310,590,440,460,650,410,330,260,660,390];
const HUBS=["Тверской бульвар, 7","Большая Никитская, 15","Маросейка, 9/2 с8"];
const LABELS=["Заказ принят","Готовится","Поиск курьера","Курьер едет в ресторан","Курьер у ресторана","Входит в ресторан","Ждёт у стойки","Заказ получен","Выходит из ресторана","Курьер в пути","Курьер рядом","У адреса","Передача заказа","Доставлен"];
const now=()=>Date.now();
const validPoint=(p:any):p is [number,number]=>Array.isArray(p)&&p.length===2&&Number.isFinite(p[0])&&Number.isFinite(p[1])&&p[0]>=55.4&&p[0]<=56.1&&((p[1]>=37.2&&p[1]<=38.1)||(p[1]>=48.7&&p[1]<=49.5));
const meters=(a:number[],b:number[])=> Math.hypot((a[0]-b[0])*111320,(a[1]-b[1])*111320*Math.cos(a[0]*Math.PI/180));
async function getZones(db:D1Database){
 const result=await db.prepare("SELECT zone_id,enabled FROM velo_delivery_zones").all<{zone_id:string;enabled:number}>();
 return Object.fromEntries(zones.map(z=>[z.id,result.results.find(x=>x.zone_id===z.id)?.enabled!==0]));
}
const str=(v:unknown,n=160)=>typeof v==="string"?v.trim().slice(0,n):"";
const int=(v:unknown,min:number,max:number)=>typeof v==="number"&&Number.isInteger(v)&&v>=min&&v<=max;
const response=(data:unknown,status=200)=>new Response(JSON.stringify(data),{status,headers:{"Content-Type":"application/json; charset=utf-8","Cache-Control":"no-store","X-Content-Type-Options":"nosniff"}});
class ApiError extends Error{status:number;constructor(message:string,status=400){super(message);this.status=status;}}
const requireValue=(ok:unknown,message:string,status=400)=>{if(!ok)throw new ApiError(message,status)};
type Row = {id:number;order_key:string;customer:string;payload:string;mode:string;offset:number;speed:number;stage_limit:number;courier:string|null;cancelled:number;complete:number;review:string|null;created:number;updated:number;alias?:string;vehicle?:string;live_point?:string;live_accuracy?:number;live_heading?:number;live_recorded?:number;live_route?:string;live_route_updated?:number;live_route_duration?:number;contact_phone?:string;delivery_meta?:DeliveryMeta};
type Courier={user_id:string;alias:string;vehicle:string;status:string;online:number;created:number;dispatch_score?:number;dispatch_paused_until?:number};
function progress(o:Row){return Math.max(0,Math.min(o.stage_limit,o.offset+Math.max(0,now()-o.updated)/1000*o.speed))}
function out(o:Row){
  const payload=JSON.parse(o.payload),p=progress(o),stage=TIMES.findLastIndex(t=>p>=t);
  const city=payload.city==="kazan"?"kazan":"moscow",hub=cities[city].hubs[payload.r%3],live=!!(o.courier&&!o.cancelled&&!o.complete&&p<235&&o.mode==="manual");
  const gps=live&&o.live_point&&o.live_recorded?{point:JSON.parse(o.live_point),accuracy:o.live_accuracy,heading:o.live_heading,recorded:o.live_recorded,route:o.live_route?JSON.parse(o.live_route):null,routeUpdated:o.live_route_updated,duration:o.live_route_duration}:null;
  const meta=o.delivery_meta||{},timeline=payload.pick?null:plan(meta,p,o.created,payload,o.vehicle,gps,now());
  const label=payload.pick?LABELS[Math.max(0,stage)]:p>=235?"Доставлен":p>=223?"Курьер вошёл в дом":p>=208?"Курьер у адреса":p>=112?"Курьер едет к вам":meta.readyAt?"Заказ собран":p>=86?"Курьер в ресторане":p>=61?"Курьер у ресторана":meta.startedAt?"Готовится":o.courier?"Курьер найден":"Ищем курьера";
  return {key:o.order_key,id:1000+o.id,...payload,restaurant:RESTAURANTS[payload.r],restaurantAddress:payload.hubAddress||hub.name,restaurantPoint:payload.restaurantPoint||hub.point,city,gps,timeline,courierPhone:live?o.contact_phone||null:null,items:payload.bag.map((b:any)=>({...b,name:FOOD[b.d]})),
    mode:o.mode,elapsed:p,speed:o.speed,limit:o.stage_limit,stage,status:o.cancelled?"Отменён":payload.pick&&p>=14?"Готов к выдаче":label,cancelled:!!o.cancelled,completed:!!o.complete,
    courier:o.alias||null,vehicle:o.vehicle||null,assigned:!!o.courier,review:o.review?JSON.parse(o.review):null,created:o.created,updated:o.updated};
}
function payloadFor(b:any){
  requireValue(int(b.r,0,19)&&Array.isArray(b.bag)&&b.bag.length>=1&&b.bag.length<=40,"Неверный состав заказа");
  const bag=b.bag.map((x:any)=>{requireValue(x&&int(x.d,0,23)&&x.r===b.r&&int(x.n,1,30),"Неверное блюдо");const base=PRICE[x.d]+(b.r%4)*10;requireValue(int(x.price,base,base+350),"Неверная стоимость блюда");return {d:x.d,r:b.r,n:x.n,price:x.price,opt:str(x.opt,200)}});
  let subtotal=bag.reduce((a:number,x:any)=>a+x.n*x.price,0),pick=!!b.pick;
  let f=pick||subtotal>=1200||b.r===1||b.r%3===0?0:99;
  let off=int(b.off,0,Math.min(500,Math.round(subtotal*.3)))?b.off:0;
  let use=int(b.use,0,Math.floor((subtotal-off)*.25))?b.use:0;
  const city=b.city==="kazan"?"kazan":"moscow",hub=cities[city].hubs[b.r%3];
  let address=pick?hub.name:str(b.address,160);
  requireValue(address,"Выберите адрес доставки");
  let route=null;
  if(!pick&&b.route!==null&&b.route!==undefined){requireValue(Array.isArray(b.route)&&b.route.length>=2&&b.route.length<=5000&&b.route.every((p:any)=>Array.isArray(p)&&p.length===2&&Number.isFinite(p[0])&&Number.isFinite(p[1])&&p[0]>=55.4&&p[0]<=56.1&&((p[1]>=37.2&&p[1]<=38.1)||(p[1]>=48.7&&p[1]<=49.5))),"Недоступный маршрут");route=b.route;}
  const destination=pick?null:b.destination;
  requireValue(pick||validPoint(destination),"Укажите точную точку доставки");
  const zone=pick?null:zoneAt(destination);
  requireValue(pick||zone?.city===city,"Этот адрес вне зоны доставки");
  requireValue(pick||route&&meters(route.at(-1),destination)<=150&&meters(route[0],Array.from(hub.point))<=200,"Маршрут не соответствует выбранным адресам");
  const flat=Array.isArray(b.flat)?b.flat.slice(0,3).map((x:unknown)=>str(x,20)):[];
  requireValue(pick||flat.length===3&&flat.every(Boolean),"Укажите квартиру, подъезд и этаж (или «нет»)");
  return {r:b.r,bag,pick,address,route,destination,city,hubAddress:hub.name,restaurantPoint:hub.point,zone:zone?.id||null,flat,how:str(b.how,80),comment:str(b.comment,160),pay:["Карта","СБП","При получении","Карта · демо","СБП · демо"].includes(b.pay)?b.pay.replace(" · демо",""):"Карта",f,off,use,total:subtotal+f-off-use};
}
async function event(db:D1Database,id:number,detail:string){await db.prepare("INSERT INTO velo_events(order_id, detail, created) VALUES (?, ?, ?)").bind(id,detail,now()).run();}
const select="SELECT o.*, c.alias, c.vehicle, g.point AS live_point,g.accuracy AS live_accuracy,g.heading AS live_heading,g.recorded AS live_recorded,g.route AS live_route,g.route_updated AS live_route_updated,g.route_duration AS live_route_duration,a.phone AS contact_phone FROM velo_orders o LEFT JOIN velo_couriers c ON c.user_id=o.courier LEFT JOIN velo_live_tracking g ON g.order_id=o.id AND g.courier=o.courier LEFT JOIN velo_applications a ON a.user_id=o.courier AND a.status='approved'";
async function getOrder(db:D1Database,key:string){return db.prepare(select+" WHERE o.order_key=?").bind(key).first<Row>()}
const courierPublic=(c:Courier)=>({id:c.user_id,alias:c.alias,vehicle:c.vehicle,status:c.status,online:!!c.online,created:c.created,dispatchScore:c.dispatch_score??100,pausedUntil:c.dispatch_paused_until??0});
const safeKey=(v:unknown)=>typeof v==="string"&&/^[a-f0-9-]{36}$/i.test(v);
const stageLimit=(t:number,pick:boolean)=>pick?14:t===20?52:t===112?207: t;
export async function veloApi(req:Request,db:D1Database|undefined,user:string|null,bucket?:R2Bucket,adminEmail?:string){
 try{
   requireValue(db,"База данных не подключена",503);const database=db!;
   requireValue(user,"Войдите в аккаунт Velo",401);const uid=user!;
   const url=new URL(req.url),parts=url.pathname.split("/").filter(Boolean).slice(2);
   if(req.method!=="GET"){requireValue(req.method==="POST","Метод не поддерживается",405);requireValue(req.headers.get("sec-fetch-site")!=="cross-site","Сторонний запрос отклонён",403);const origin=req.headers.get("origin");requireValue(!origin||origin===url.origin,"Сторонний запрос отклонён",403);requireValue(req.headers.get("content-type")?.includes("application/json"),"Неверный формат данных",415)}
   // Public Site: never elevate the first visitor. Dispatch supplies authenticated identity.
   const email=req.headers.get("oai-authenticated-user-email")?.trim().toLowerCase();
   const admin=!!adminEmail&&!!email&&email===adminEmail.trim().toLowerCase();
   if(admin)await database.prepare("INSERT INTO velo_workspace (id,admin) VALUES (1,?) ON CONFLICT(id) DO UPDATE SET admin=excluded.admin").bind(uid).run();
   const self=async()=>await database.prepare("SELECT * FROM velo_couriers WHERE user_id=?").bind(uid).first<Courier>();
   const requireAdmin=()=>requireValue(admin,"Нужны права администратора",403);
   let body:any={};
   if(req.method==="POST"){let raw=await req.text();requireValue(raw.length<=300000,"Слишком большой запрос",413);try{body=JSON.parse(raw)}catch{throw new ApiError("Неверный JSON")}requireValue(body&&typeof body==="object","Неверные данные");}
   if(parts[0]==="session"&&req.method==="GET"){const c=await self();return response({connected:true,admin,courier:c?courierPublic(c):null,application:appPublic(await application(database,uid))})}
   if(parts[0]==="zones"&&req.method==="GET")return response({zones:await getZones(database)});
   if(parts[0]==="orders"&&parts.length===1){
     if(req.method==="GET"){const list=await database.prepare(select+" WHERE o.customer=? ORDER BY o.id DESC LIMIT 100").bind(uid).all<Row>();return response({orders:list.results.map(out)})}
     requireValue(safeKey(body.key),"Неверный номер заказа");const prior=await getOrder(database,body.key);if(prior){requireValue(prior.customer===uid,"Нет доступа",403);return response({order:out(prior)})}
     const p=payloadFor(body),mode=p.pick?"auto":"manual",t=now(),limit=p.pick?14:235;
     if(!p.pick){const z=await getZones(database);requireValue(z[p.zone!]!==false,"Доставка в этот район временно приостановлена",409)}
     const existing=await database.prepare("SELECT id FROM velo_orders WHERE customer=? AND cancelled=0 AND complete=0 AND (mode='manual' AND offset < CASE WHEN json_extract(payload,'$.pick') THEN 14 ELSE 235 END OR mode='auto' AND MIN(stage_limit,offset+MAX(0,?-updated)/1000.0*speed)<CASE WHEN json_extract(payload,'$.pick') THEN 14 ELSE 235 END) LIMIT 1").bind(uid,t).first();
     requireValue(!existing,"У вас уже есть активный серверный заказ",409);
     const inserted=await database.prepare("INSERT INTO velo_orders(order_key,customer,payload,mode,offset,speed,stage_limit,created,updated) SELECT ?,?,?,?,0,?,?,?,? WHERE ? IS NULL OR NOT EXISTS (SELECT 1 FROM velo_delivery_zones WHERE zone_id=? AND enabled=0)").bind(body.key,uid,JSON.stringify(p),mode,mode==="auto"?1:0,mode==="auto"?limit:0,t,t,p.zone,p.zone).run();
     requireValue(inserted.meta.changes===1,"Доставка в этот район временно приостановлена",409);
     const o=(await getOrder(database,body.key))!;await event(database,o.id,"Заказ оформлен");return response({order:out(o)},201)
   }
   if(parts[0]==="orders"&&parts.length>=2){
     const key=parts[1];requireValue(safeKey(key),"Некорректный заказ");let o=await getOrder(database,key);requireValue(o,"Заказ не найден",404);const row=o!;
     const customer=row.customer===uid,assigned=row.courier===uid;requireValue(customer||admin||assigned,"Нет доступа к заказу",403);
     const pick=!!JSON.parse(row.payload).pick,max=pick?14:235,p=progress(row),action=parts[2];
     if(action==="messages"){
       const channel=req.method==="GET"?url.searchParams.get("channel")||"courier":body.channel;
       requireValue(channel==="courier"||channel==="support","Неизвестный чат");
       requireValue(channel==="support"?(customer||admin):(customer||assigned),"Нет доступа к переписке",403);
       if(req.method==="POST" && body.readThrough!==undefined){
         requireValue(int(body.readThrough,0,2147483647),"Неверная отметка прочтения");
         const [last]=await pg.unsafe("select coalesce(max(id),0) as last from velo.velo_order_messages where order_id=$1 and channel=$2",[row.id,channel]);
         await pg.unsafe("insert into velo.velo_message_reads(order_id,channel,reader,last_id) values($1,$2,$3,$4) on conflict(order_id,channel,reader) do update set last_id=greatest(velo_message_reads.last_id,excluded.last_id)",[row.id,channel,uid,Math.min(Number(last.last),body.readThrough)]);
       }else if(req.method==="POST"){
         requireValue(!row.cancelled&&!row.complete&&p<max,"Переписка по завершённому заказу закрыта",409);
         requireValue(channel==="support"||!!row.courier,"Курьер ещё не назначен",409);
         const message=str(body.text,500);requireValue(message,"Введите сообщение");
         const last=await database.prepare("SELECT created FROM velo_order_messages WHERE order_id=? AND sender=? ORDER BY id DESC LIMIT 1").bind(row.id,uid).first<{created:number}>();requireValue(!last||now()-last.created>700,"Подождите немного",429);
         await database.prepare("INSERT INTO velo_order_messages(order_id,channel,sender,text,created) VALUES(?,?,?,?,?)").bind(row.id,channel,uid,message,now()).run();
       }
       const msgs=await database.prepare("SELECT id,sender,text,created FROM velo_order_messages WHERE order_id=? AND channel=? ORDER BY id DESC LIMIT 80").bind(row.id,channel).all<{id:number;sender:string;text:string;created:number}>();
       const [unread]=await pg.unsafe("select count(*)::int as count from velo.velo_order_messages m where m.order_id=$1 and m.channel=$2 and m.sender<>$3 and m.id>coalesce((select last_id from velo.velo_message_reads where order_id=$1 and channel=$2 and reader=$3),0)",[row.id,channel,uid]);
       return response({unread:Number(unread.count),messages:msgs.results.reverse().map(m=>({id:m.id,text:m.text,created:m.created,mine:m.sender===uid,from:m.sender===row.customer?"Клиент":channel==="support"?"Поддержка":"Курьер"}))});
     }
     if(req.method==="GET"){const e=await database.prepare("SELECT detail,created FROM velo_events WHERE order_id=? ORDER BY id DESC LIMIT 35").bind(row.id).all();return response({order:out(row),events:e.results})}
     requireValue(!row.cancelled,"Заказ отменён",409);
     if(action==="control"){
       requireValue(customer&&row.mode==="auto"&&!row.complete,"Доступно только для автоматической демонстрации",403);
       requireValue(int(body.offset,0,max)&&[0,1,5,15].includes(body.speed),"Неверные параметры");
       await database.prepare("UPDATE velo_orders SET offset=?,speed=?,stage_limit=?,updated=? WHERE id=? AND mode='auto' AND complete=0").bind(body.offset,body.speed,max,now(),row.id).run();
     }else if(action==="finish"){
       requireValue(customer,"Нет доступа",403);requireValue(p>=max,"Доставка ещё не завершена",409);
       await database.prepare("UPDATE velo_orders SET complete=1,offset=?,speed=0,stage_limit=?,updated=? WHERE id=?").bind(max,max,now(),row.id).run();await database.prepare("DELETE FROM velo_live_tracking WHERE order_id=?").bind(row.id).run();
     }else if(action==="review"){
       requireValue(customer&&row.complete,"Оценить можно завершённый заказ",403);requireValue(int(body.stars,1,5),"Выберите оценку");
       const review={stars:body.stars,review:str(body.review,500),tags:Array.isArray(body.tags)?body.tags.slice(0,8).map((x:unknown)=>str(x,60)):[]};
       await database.prepare("UPDATE velo_orders SET review=? WHERE id=?").bind(JSON.stringify(review),row.id).run();
     }else if(action==="cancel"){
       requireValue((admin||customer)&&!row.complete&&p<max,"Нельзя отменить завершённый заказ",409);
       await database.prepare("UPDATE velo_orders SET cancelled=1,speed=0,updated=? WHERE id=?").bind(now(),row.id).run();await database.prepare("DELETE FROM velo_live_tracking WHERE order_id=?").bind(row.id).run();await event(database,row.id,"Заказ отменён");
     }else if(action==="stage"){
       requireValue(admin,"Нужны права администратора",403);const t=body.offset;requireValue(!row.complete&&!row.cancelled&&TIMES.includes(t)&&t<=max,"Неверный этап");
       const cap=t;
       await database.prepare("UPDATE velo_orders SET mode='manual',offset=?,speed=?,stage_limit=?,updated=? WHERE id=?").bind(t,cap>t?1:0,cap,now(),row.id).run();if(t>=235)await database.prepare("DELETE FROM velo_live_tracking WHERE order_id=?").bind(row.id).run();await event(database,row.id,"Администратор: "+LABELS[TIMES.indexOf(t)]);
     }else if(action==="assign"){
       requireAdmin();requireValue(!pick&&!row.complete&&p<max&&p<53,"Назначение недоступно после прибытия в ресторан");
       const c=await database.prepare("SELECT * FROM velo_couriers WHERE user_id=? AND status='approved' AND online=1").bind(str(body.courier,200)).first<Courier>();requireValue(c,"Курьер не на линии");const a=await application(database,c!.user_id);requireValue(a?.status==="approved"&&a.city===(JSON.parse(row.payload).city||"moscow"),"Курьер не прошёл проверку или работает в другом городе");
       const occupied=await database.prepare("SELECT id FROM velo_orders WHERE courier=? AND id<>? AND cancelled=0 AND complete=0 AND offset<235 LIMIT 1").bind(c!.user_id,row.id).first();
       requireValue(!occupied,"У курьера уже есть активный заказ",409);
       const assignedResult=await database.prepare("UPDATE velo_orders SET courier=?,mode='manual',offset=20,speed=0,stage_limit=20,updated=?,delivery_meta=jsonb_build_object('assignedAt',?::bigint) WHERE id=? AND cancelled=0 AND complete=0 AND offset<53 AND NOT EXISTS (SELECT 1 FROM velo_orders WHERE courier=? AND id<>? AND cancelled=0 AND complete=0 AND offset<235)").bind(c!.user_id,now(),now(),row.id,c!.user_id,row.id).run();
       requireValue(assignedResult.meta.changes===1,"Заказ или курьер уже недоступен",409);await database.prepare("DELETE FROM velo_live_tracking WHERE order_id=?").bind(row.id).run();await event(database,row.id,"Назначен курьер: "+c!.alias);
     }else throw new ApiError("Неизвестная операция",404);
     o=await getOrder(database,key);return response({order:out(o!)});
   }
   if(parts[0]==="courier"){
     const c=await self(),action=parts[1];
     const app=await application(database,uid);
     if(action==="dashboard"&&req.method==="GET"){
       if(!c||c.status!=="approved")return response({courier:c?courierPublic(c):null,application:appPublic(app),available:[],mine:[]});
       const mine=await database.prepare(select+" WHERE o.courier=? ORDER BY o.id DESC LIMIT 80").bind(uid).all<Row>();
       const offer=c.online&&app?.status==="approved"?await reserveOffer(uid,app.city):null;
       let available:any[]=[];
       if(offer){
         const row=await database.prepare(select+" WHERE o.id=? AND o.courier IS NULL AND o.cancelled=0 AND o.complete=0").bind(offer.order_id).first<Row>();
         if(row){const x=out(row);available=[{key:x.key,id:x.id,restaurant:x.restaurant,restaurantAddress:x.restaurantAddress,address:x.address,city:x.city,zone:x.zone,restaurantPoint:x.restaurantPoint,destination:x.destination,route:x.route,distance:x.route?x.route.slice(1).reduce((sum:number,p:number[],i:number)=>sum+meters(x.route[i],p),0):null,created:x.created,status:x.status,offerId:offer.id,expiresAt:offer.expires_at}];}
       }
       return response({courier:courierPublic((await self())!),application:appPublic(app),available,mine:mine.results.map(out)});
     }
     requireValue(c?.status==="approved","Дождитесь одобрения администратора",403);
     if(action==="online"&&req.method==="POST"){
       requireValue(typeof body.online==="boolean","Неверное состояние смены");if(body.online)requireValue(app?.status==="approved","Дождитесь одобрения заявки",403);
       if(!body.online){const active=await database.prepare("SELECT id FROM velo_orders WHERE courier=? AND cancelled=0 AND complete=0 AND offset<235 LIMIT 1").bind(uid).first();requireValue(!active,"Сначала завершите текущую доставку",409)}
       await database.prepare("UPDATE velo_couriers SET online=? WHERE user_id=?").bind(body.online?1:0,uid).run();if(!body.online)await releaseOffer(uid);return response({courier:courierPublic((await self())!)})}
     if(action==="accept"&&req.method==="POST"){
       requireValue(c!.online,"Сначала выйдите на смену");requireValue(app?.status==="approved","Дождитесь одобрения заявки",403);requireValue(safeKey(body.key),"Неверный заказ");
       requireValue(body.offerId===undefined||typeof body.offerId==="string"&&/^[a-f0-9-]{36}$/i.test(body.offerId),"Неверное предложение");
       const oid=await claimOffer(uid,body.key,body.offerId,app!.city);
       requireValue(oid,"Предложение истекло или заказ уже недоступен. Обновите список",409);
       await event(database,oid!,"Курьер принял заказ");return response({order:out((await getOrder(database,body.key))!)});
     }
     if(action==="decline"&&req.method==="POST"){
       requireValue(app?.status==="approved"&&safeKey(body.key),"Заказ недоступен",403);
       requireValue(validReason(body.reason),"Укажите причину отказа");
       requireValue(typeof body.offerId==="string"&&/^[a-f0-9-]{36}$/i.test(body.offerId),"Неверное предложение");
       requireValue(await declineOffer(uid,body.key,body.offerId,body.reason),"Предложение уже изменилось или истекло",409);
       return response({courier:courierPublic((await self())!)});
     }
     if((action==="location"||action==="route")&&req.method==="POST"){
       requireValue(c!.online&&safeKey(body.key),"Активная смена необходима",403);const o=await getOrder(database,body.key);
       requireValue(o&&o.courier===uid&&!o.cancelled&&!o.complete&&o.offset<235&&o.mode==="manual","Нет активной доставки",403);
       const order=o!,payload=JSON.parse(order.payload),city=payload.city==="kazan"?"kazan":"moscow",bounds=cities[city].bbox;
       const inCity=(p:any)=>validPoint(p)&&p[0]>=bounds[1]&&p[0]<=bounds[3]&&p[1]>=bounds[0]&&p[1]<=bounds[2];
       if(action==="location"){
         requireValue(inCity(body.point)&&typeof body.accuracy==="number"&&Number.isFinite(body.accuracy)&&body.accuracy>=0&&body.accuracy<=1000,"Недоступные GPS-координаты");
         const at=now(),old=await database.prepare("SELECT recorded FROM velo_live_tracking WHERE order_id=?").bind(order.id).first<{recorded:number}>();
         if(old&&at-old.recorded<1800)return response({ok:true});
         await database.prepare("INSERT INTO velo_live_tracking(order_id,courier,point,accuracy,heading,recorded) SELECT ?,?,?,?,?,? WHERE EXISTS(SELECT 1 FROM velo_orders WHERE id=? AND courier=? AND cancelled=0 AND complete=0 AND offset<235) ON CONFLICT(order_id) DO UPDATE SET courier=excluded.courier,point=excluded.point,accuracy=excluded.accuracy,heading=excluded.heading,recorded=excluded.recorded").bind(order.id,uid,JSON.stringify(body.point),Math.round(body.accuracy),Number.isFinite(body.heading)?Math.round(body.heading)%360:null,at,order.id,uid).run();
         return response({ok:true});
       }
       const g=await database.prepare("SELECT point,recorded,route_updated FROM velo_live_tracking WHERE order_id=? AND courier=?").bind(order.id,uid).first<{point:string;recorded:number;route_updated:number|null}>();
       requireValue(g&&now()-g.recorded<30000,"Сначала включите GPS",409);
       const target=order.offset>=112?payload.destination:payload.restaurantPoint||cities[city].hubs[payload.r%3].point;
       const route=body.route;requireValue(Array.isArray(route)&&route.length>=2&&route.length<=5000&&route.every(inCity)&&meters(route[0],JSON.parse(g!.point))<=250&&meters(route.at(-1),target)<=150,"Маршрут не совпадает с текущей позицией или адресом");
       requireValue(!g!.route_updated||now()-g!.route_updated>8000,"Маршрут уже обновлён",429);
       const routeDuration=int(body.duration,1,14400)?body.duration:estimatedTravel(route,c!.vehicle);
       await database.prepare("UPDATE velo_live_tracking SET route=?,route_updated=?,route_duration=? WHERE order_id=? AND courier=?").bind(JSON.stringify(route),now(),routeDuration,order.id,uid).run();
       if(order.offset>=112&&order.offset<208&&routeDuration){
         const due=now()+routeDuration*1000+120000;await pg.unsafe(`update velo.velo_orders set delivery_meta=delivery_meta || jsonb_build_object('deliveryDueAt',coalesce((delivery_meta->>'deliveryDueAt')::bigint,$1::bigint)) where id=$2 and courier=$3 and "offset">=112 and "offset"<208`,[due,order.id,uid]);
       }
       if(order.offset<61&&routeDuration){
        const at=now(),prep=preparationMinutes(payload.bag)*60000,start=Math.max(at,at+routeDuration*1000-prep),ready=start+prep,ride=estimatedTravel(payload.route,c!.vehicle);
        await pg.unsafe(`update velo.velo_orders set delivery_meta=delivery_meta || jsonb_build_object('plannedStart',$1::bigint,'plannedReady',$2::bigint,'restaurantDueAt',coalesce((delivery_meta->>'restaurantDueAt')::bigint,$6::bigint),'promisedAt',coalesce((delivery_meta->>'promisedAt')::bigint,$3::bigint)) where id=$4 and courier=$5 and "offset"<61 and not (delivery_meta ? 'startedAt')`,[start,ready,Math.max(ready,at+routeDuration*1000)+((ride??600)+180)*1000,order.id,uid,at+routeDuration*1000+60_000]);
       }
       return response({ok:true});
     }
     if(action==="advance"&&req.method==="POST"){
       requireValue(safeKey(body.key),"Неверный заказ");const o=await getOrder(database,body.key);requireValue(o&&o.courier===uid&&!o.cancelled&&!o.complete,"Нет доступного заказа",403);
       const order=o!,payload=JSON.parse(order.payload),meta=order.delivery_meta||{},at=now(),t=nextStep(order.offset);
       requireValue(t!==undefined,"Заказ уже доставлен",409);
       requireValue(body.expected===undefined||body.expected===order.offset,"Этап уже изменился. Обновите заказ",409);
       const point=order.live_point?JSON.parse(order.live_point):null;
       const target=t!<=112?payload.restaurantPoint||cities[payload.city==='kazan'?'kazan':'moscow'].hubs[payload.r%3].point:payload.destination;
       const close=near(target,point,order.live_accuracy,order.live_recorded,at);
       const validFix=typeof order.live_recorded==="number"&&at-order.live_recorded>=0&&at-order.live_recorded<=30000&&typeof order.live_accuracy==="number"&&order.live_accuracy<=45;
       const recent=(v:number|undefined)=>!validFix&&typeof v==='number'&&at-v>=0&&at-v<=20*60_000;
       if(t===61||t===208)requireValue(close,"Подойдите к адресу (до 80 м). Нужен свежий точный GPS",409);
       if(t===86)requireValue(close||recent(meta.arrivedRestaurantAt),"Сначала подтвердите прибытие к ресторану",409);
       if(t===112){
         requireValue(close||recent(meta.enteredRestaurantAt),"Получение заказа подтвердите у ресторана",409);
         const [staff]=await pg.unsafe("select count(*)::int as count from velo.velo_restaurant_staff where city=$1 and restaurant_id=$2",[payload.city,payload.r]);
         if(Number(staff.count)>0)requireValue(!!meta.readyAt,"Ресторан ещё не отметил готовность заказа",409);
       }
       if(t===223)requireValue(close||recent(meta.arrivedHomeAt),"Сначала подтвердите прибытие к дому",409);
       if(t===235)requireValue(close||recent(meta.enteredHomeAt),"Завершите доставку у адреса клиента",409);
       const patch:DeliveryMeta=t===61?{arrivedRestaurantAt:at}:t===86?{enteredRestaurantAt:at}:t===112?{pickedAt:at,readyAt:meta.readyAt??at}:t===208?{arrivedHomeAt:at}:t===223?{enteredHomeAt:at}:t===235?{deliveredAt:at}:{};
       const labels:Record<number,string>={53:"Курьер начал движение",61:"Курьер у ресторана",86:"Курьер вошёл в ресторан",112:"Курьер забрал заказ",208:"Курьер у дома",223:"Курьер вошёл в дом",235:"Заказ передан"};
       const result=await database.prepare("UPDATE velo_orders SET mode='manual',offset=?,speed=0,stage_limit=?,updated=?,delivery_meta=delivery_meta || ?::jsonb WHERE id=? AND offset=? AND courier=? AND cancelled=0 AND complete=0").bind(t,t,at,JSON.stringify(patch),order.id,order.offset,uid).run();
       requireValue(result.meta.changes===1,"Статус изменился, обновите страницу",409);
       if(t===235){await database.prepare("DELETE FROM velo_live_tracking WHERE order_id=?").bind(order.id).run();await pg.unsafe("UPDATE velo.velo_couriers SET dispatch_score=least(100,dispatch_score+1) WHERE user_id=$1",[uid]);}else if(t===112)await database.prepare("UPDATE velo_live_tracking SET route=NULL,route_updated=NULL,route_duration=NULL WHERE order_id=?").bind(order.id).run();
       await event(database,order.id,labels[t!]);return response({order:out((await getOrder(database,body.key))!)});
     }throw new ApiError("Неизвестная операция",404);
   }
   if(parts[0]==="restaurant"){
     const memberships=await pg.unsafe("select city,restaurant_id from velo.velo_restaurant_staff where auth_id=$1",[uid]);
     requireValue(memberships.length>0||admin,"Нет доступа к ресторану",403);
     const can=(p:any)=>admin||memberships.some(m=>m.city===p.city&&m.restaurant_id===p.r);
     const kitchenOrder=(r:Row)=>{const x=out(r);return {key:x.key,id:x.id,restaurant:x.restaurant,bag:x.bag,city:x.city,assigned:x.assigned,pick:x.pick,elapsed:x.elapsed,timeline:x.timeline,status:x.status,created:x.created}};
     if(parts[1]==="dashboard"&&req.method==="GET"){
       const list=await database.prepare(select+" WHERE o.cancelled=0 AND o.complete=0 AND o.offset<112 ORDER BY o.created DESC LIMIT 150").all<Row>();return response({orders:list.results.filter(r=>can(JSON.parse(r.payload))).map(kitchenOrder)});
     }
     requireValue(parts[1]==="update"&&req.method==="POST"&&safeKey(body.key),"Неизвестная операция",404);
     const order=await getOrder(database,body.key);requireValue(order&&!order.cancelled&&!order.complete&&order.offset<112&&!JSON.parse(order.payload).pick&&can(JSON.parse(order.payload)),"Заказ недоступен",403);
     const r=order!,p=JSON.parse(r.payload),meta=r.delivery_meta||{},at=now();
     requireValue(p.pick||!!r.courier,"Сначала должен найтись курьер",409);
     let patch:DeliveryMeta;
     if(body.action==="start"){requireValue(!meta.readyAt,"Заказ уже собран",409);requireValue(!meta.startedAt,"Приготовление уже началось",409);patch={startedAt:at,plannedReady:at+preparationMinutes(p.bag)*60_000,problem:null};}
     else if(body.action==="ready"){requireValue(!meta.readyAt,"Заказ уже готов",409);requireValue(!!meta.startedAt,"Сначала начните приготовление",409);patch={readyAt:at};}
     else if(body.action==="delay"){requireValue(!meta.readyAt&&int(body.minutes,1,60),"Укажите время ожидания",409);patch={plannedReady:Math.max(at,meta.plannedReady??at)+body.minutes*60_000,problem:"Ресторану нужно больше времени"};}
     else throw new ApiError("Неизвестный этап",400);
     const change=await database.prepare("UPDATE velo_orders SET delivery_meta=delivery_meta || ?::jsonb WHERE id=? AND cancelled=0 AND complete=0 AND offset<112 AND delivery_meta=?::jsonb").bind(JSON.stringify(patch),r.id,JSON.stringify(meta)).run();requireValue(change.meta.changes===1,"Заказ уже изменился",409);
     await event(database,r.id,body.action==="ready"?"Ресторан подтвердил готовность":body.action==="start"?"Ресторан начал приготовление":"Ресторан обновил время приготовления");return response({order:kitchenOrder((await getOrder(database,body.key))!)});
   }
   if(parts[0]==="admin"){
     requireAdmin();
     if(parts[1]==="dashboard"&&req.method==="GET"){const [orders,c]=await Promise.all([database.prepare(select+" ORDER BY o.id DESC LIMIT 150").all<Row>(),database.prepare("SELECT * FROM velo_couriers ORDER BY created DESC LIMIT 150").all<Courier>()]);return response({orders:orders.results.map(o=>({...out(o),courierId:o.courier})),couriers:await Promise.all(c.results.map(async c=>({...courierPublic(c),application:appPublic(await application(database,c.user_id))}))),zones:await getZones(database)})}
     if(parts[1]==="applications"&&parts[2]){
       const target=decodeURIComponent(parts[2]);
       if(req.method==="GET")return applicationView(database,bucket,target,parts[3]);
       requireValue(typeof body.approved==="boolean","Выберите решение");
       return decideApplication(database,bucket,target,body.approved,str(body.reason,240));
     }
     if(parts[1]==="zones"&&req.method==="POST"){
       requireValue((body.all===true||zones.some(z=>z.id===body.id))&&typeof body.enabled==="boolean","Неизвестная зона");
       if(body.all===true){
         requireValue(body.city==="moscow"||body.city==="kazan","Выберите город");
         await database.batch(zones.filter(z=>z.city===body.city).map(z=>database.prepare("INSERT INTO velo_delivery_zones(zone_id,enabled,updated) VALUES(?,?,?) ON CONFLICT(zone_id) DO UPDATE SET enabled=excluded.enabled,updated=excluded.updated").bind(z.id,body.enabled?1:0,now())));
         return response({zones:await getZones(database)});
       }
       await database.prepare("INSERT INTO velo_delivery_zones(zone_id,enabled,updated) VALUES(?,?,?) ON CONFLICT(zone_id) DO UPDATE SET enabled=excluded.enabled,updated=excluded.updated").bind(body.id,body.enabled?1:0,now()).run();
       return response({zones:await getZones(database)});
     }
     if(parts[1]==="courier"&&req.method==="POST"){
       requireValue(["approved","blocked","pending"].includes(body.status),"Неизвестный статус");if(body.status==="approved")requireValue((await application(database,str(body.id,200)))?.status==="approved","Сначала рассмотрите заявку",409);
       if(body.status!=="approved"){const active=await database.prepare("SELECT id FROM velo_orders WHERE courier=? AND cancelled=0 AND complete=0 AND offset<235 LIMIT 1").bind(str(body.id,200)).first();requireValue(!active,"Сначала завершите или переназначьте активную доставку",409)}
       const r=await database.prepare("UPDATE velo_couriers SET status=?,online=CASE WHEN ?='approved' THEN online ELSE 0 END WHERE user_id=?").bind(body.status,body.status,str(body.id,200)).run();requireValue(r.meta.changes===1,"Профиль не найден",404);return response({ok:true});
     }
   }
   throw new ApiError("Маршрут не найден",404);
 }catch(e){if(e instanceof ApiError)return response({error:e.message},e.status);console.error("Velo API failed");return response({error:"Сервер временно недоступен"},500)}
}


