import postgres from "npm:postgres@3.4.3";
const url=Deno.env.get("SUPABASE_DB_URL");
if(!url)throw new Error("Missing database configuration");
export const pg=postgres(url,{prepare:false,max:2,connect_timeout:10,idle_timeout:20,types:{bigint:{to:20,from:[20],serialize:(x:unknown)=>String(x),parse:(x:string)=>Number(x)}}});
const namePattern=/\b(velo_(?:couriers|orders|events|workspace|delivery_zones|applications|live_tracking|order_messages|native_codes|native_sessions|profiles))\b/g;
export function queryForPostgres(sql:string){
 let index=0;
 return sql.replace(namePattern,'velo.$1')
 .replace(/\boffset\b/g,'"offset"')
 .replace(/json_extract\(([\w.]+),'[$]\.pick'\)=0/g,"COALESCE(($1::jsonb->>'pick')::boolean,false)=false")
 .replace(/json_extract\(([\w.]+),'[$]\.pick'\)/g,"COALESCE(($1::jsonb->>'pick')::boolean,false)")
 .replace(/\bMIN\(stage_limit,/g,"LEAST(stage_limit,")
 .replace(/MAX\(0,\?-updated\)/g,"GREATEST(0,?::bigint-updated)")
 .replace(/\? IS NULL/g,"?::text IS NULL")
 .replace(/\?/g,()=>"$"+(++index));
}
class Statement {
 constructor(readonly sql:string,readonly params:any[]=[],readonly conn:any=pg){}
 bind(...args:any[]){return new Statement(this.sql,args,this.conn)}
 async result<T=any>(conn=this.conn):Promise<{results:T[];meta:{changes:number}}>{
  const rows=await conn.unsafe(queryForPostgres(this.sql),this.params);
  return {results:Array.from(rows) as T[],meta:{changes:rows.count??rows.length}};
 }
 async first<T=any>():Promise<T|null>{return (await this.result<T>()).results[0]??null}
 async all<T=any>(){return this.result<T>()}
 async run(){return this.result()}
}
export const database={prepare:(q:string)=>new Statement(q),batch:async (statements:Statement[])=>pg.begin(async tx=>{const out=[];for(const s of statements)out.push(await s.result(tx));return out})};
export type D1Database=typeof database;
const base=Deno.env.get("SUPABASE_URL"),key=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY"),bucket="velo-verification";
function objectPath(path:string){
 if(!/^verification\/[a-f0-9-]{36}\/(?:passport|selfie)\.jpg$/i.test(path))throw Error("Invalid document path");
 return path.split("/").map(encodeURIComponent).join("/");
}
const storageRequest=(path:string,init:RequestInit={})=>{
 if(!base||!key)throw Error("Missing storage configuration");
 const headers=new Headers(init.headers);headers.set("apikey",key);headers.set("Authorization","Bearer "+key);
 return fetch(base+"/storage/v1/"+path,{...init,headers});
};
export async function ensureBucket(){
 const old=await storageRequest("bucket/"+bucket);
 if(old.ok){const info=await old.json();if(info.public!==false)throw Error("Document bucket must be private");return}
 if(old.status!==404&&old.status!==400)throw Error("Storage unavailable");
 const res=await storageRequest("bucket",{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify({id:bucket,name:bucket,public:false,file_size_limit:3000000,allowed_mime_types:["image/jpeg"]})});
 if(!res.ok){
  const check=await storageRequest("bucket/"+bucket);if(!check.ok||(await check.json()).public!==false)throw Error("Could not provision private bucket");
 }
}
export const documents={
 async put(path:string,data:Uint8Array,_opts?:unknown){
  const res=await storageRequest("object/"+bucket+"/"+objectPath(path),{method:"POST",headers:{"Content-Type":"image/jpeg","Cache-Control":"no-store","x-upsert":"true"},body:data as any});
  if(!res.ok)throw Error("Document upload failed");
 },
 async get(path:string){
  const res=await storageRequest("object/authenticated/"+bucket+"/"+objectPath(path));
  if(res.status===404||res.status===400)return null;if(!res.ok)throw Error("Document download failed");return {body:res.body};
 },
 async head(path:string){const result=await this.get(path);if(!result)return null;await result.body?.cancel();return {exists:true}},
 async delete(paths:string|string[]){
  const prefixes=(Array.isArray(paths)?paths:[paths]);prefixes.forEach(objectPath);
  const res=await storageRequest("object/"+bucket,{method:"DELETE",headers:{"Content-Type":"application/json"},body:JSON.stringify({prefixes})});if(!res.ok)throw Error("Document deletion failed");
 }
};
export type R2Bucket=typeof documents;


