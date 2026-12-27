import {pg} from "./adapter.ts";
const reply=(data:unknown,status=200)=>Response.json(data,{status,headers:{"Cache-Control":"no-store","X-Content-Type-Options":"nosniff"}});
const string=(v:unknown,n=160)=>typeof v==="string"?v.trim().slice(0,n):"";
const city=(v:unknown)=>v==="moscow"||v==="kazan";
const validId=(v:unknown)=>typeof v==="string"&&/^[a-f0-9-]{36}$/i.test(v);
const int=(v:unknown,min:number,max:number)=>Number.isInteger(v)&&Number(v)>=min&&Number(v)<=max;
const point=(p:any)=>Array.isArray(p)&&p.length===2&&p.every(Number.isFinite)&&p[0]>=55.4&&p[0]<=56.1&&((p[1]>=37.2&&p[1]<=38.1)||(p[1]>=48.7&&p[1]<=49.5));
function patch(input:any){
 if(!input||typeof input!=="object"||Array.isArray(input))throw Error("Некорректный профиль");
 const out:Record<string,unknown>={};
 for(const [k,v] of Object.entries(input)){
  if(k==="city"&&city(v))out[k]=v;
  else if(k==="theme"&&int(v,0,2))out[k]=v;
  else if(k==="selectedAddressID"&&(v===null||validId(v)))out[k]=v;
  else if(k==="addresses"&&Array.isArray(v)&&v.length<=30&&v.every(a=>a&&validId(a.id)&&city(a.city)&&point(a.point)&&typeof a.title==="string"))out[k]=v.map(a=>({id:a.id,city:a.city,title:string(a.title),point:a.point,flat:string(a.flat,20),entrance:string(a.entrance,20),floor:string(a.floor,20),label:string(a.label,60)}));
  else if(k==="bag"&&Array.isArray(v)&&v.length<=40&&v.every(b=>b&&int(b.d,0,23)&&int(b.r,0,19)&&int(b.n,1,30)&&int(b.price,1,2000)&&b.r===v[0]?.r))out[k]=v.map(b=>({d:b.d,r:b.r,n:b.n,price:b.price,opt:string(b.opt,200)}));
  else if((k==="favorites"||k==="favoriteDishes")&&Array.isArray(v)&&v.length<=30&&v.every(x=>int(x,0,k==="favorites"?19:23)))out[k]=Array.from(new Set(v));
  else if(k==="person"&&v&&typeof v==="object"){const p=v as Record<string,unknown>;out[k]={name:string(p.name,100),phone:string(p.phone,40),email:string(p.email,120),note:string(p.note,160)}}
  else throw Error("Некорректное поле профиля");
 }
 return out;
}
export async function catalogResponse(){const rows=await pg.unsafe("SELECT data,revision FROM velo.velo_catalog WHERE id=1");return rows[0]?reply({catalog:rows[0].data,revision:rows[0].revision}):reply({error:"Каталог недоступен"},503)}
export async function profileResponse(req:Request,uid:string|null){
 if(!uid)return reply({error:"Войдите в Velo"},401);
 if(req.method==="GET"){const rows=await pg.unsafe("select data,revision from velo.velo_profiles where user_id=$1",[uid]);return reply({profile:rows[0]?JSON.parse(rows[0].data):{},revision:rows[0]?.revision??0})}
 if(req.method!=="POST")return reply({error:"Метод не поддерживается"},405);
 if(req.headers.get("sec-fetch-site")==="cross-site"||req.headers.get("origin")&&req.headers.get("origin")!==new URL(req.url).origin)return reply({error:"Запрос отклонён"},403);
 let changes;try{const raw=await req.text();if(raw.length>64000)throw Error();changes=patch(JSON.parse(raw).changes)}catch{return reply({error:"Некорректные данные профиля"},400)}
 const rows=await pg.unsafe("insert into velo.velo_profiles as p(user_id,data,revision,updated) values($1,$2,1,$3) on conflict(user_id) do update set data=(p.data::jsonb||excluded.data::jsonb)::text,revision=p.revision+1,updated=excluded.updated returning data,revision",[uid,JSON.stringify(changes),Date.now()]);
 return reply({profile:JSON.parse(rows[0].data),revision:rows[0].revision});
}


