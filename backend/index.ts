import {catalogResponse,profileResponse} from "./profile.ts";
import { pg,database,documents,ensureBucket } from "./adapter.ts";
import { migrate,migrationStatus } from "./migration.ts";
import { allowedPortalRoute } from "./portal-policy.ts";
import { veloApi } from "./velo-api.ts";
import {accountAuth,accountIdentity,provisionRestaurant} from "./account-auth.ts";
import {registerDemoApplication} from "./verification.ts";
const ORIGIN="https://velo-food-supabase.acutesorrel65.chatgpt.site";
const reply=(body:unknown,status=200)=>Response.json(body,{status,headers:{"Cache-Control":"no-store","X-Content-Type-Options":"nosniff"}});
async function trusted(req:Request){
 const token=req.headers.get("x-velo-bridge-key");
 if(!token||!/^[a-f0-9]{64}$/.test(token))return false;
 const digest=new Uint8Array(await crypto.subtle.digest("SHA-256",new TextEncoder().encode(token)));
 const hex=Array.from(digest,x=>x.toString(16).padStart(2,"0")).join("");
 const expected=Deno.env.get("VELO_BRIDGE_SHA256") ?? "";
 if(expected.length!==64)return false;
 let delta=0;for(let i=0;i<expected.length;i++)delta|=hex.charCodeAt(i)^expected.charCodeAt(i);return delta===0;
}
Deno.serve(async incoming=>{
 try{
  if(!await trusted(incoming))return reply({error:"Forbidden"},403);
  const path=incoming.headers.get("x-velo-original-path")||"";
  if(path==="/__migration/status"){return reply({ready:await migrationStatus(),backend:"supabase"})}
  if(path==="/__migration/probe"){await pg.unsafe("select 1");await ensureBucket();return reply({ok:true,backend:"supabase"})}
  if(path==="/__migration/import")return reply({error:"Fresh start: import disabled"},403)
  if(!path.startsWith("/api/velo/")||path.startsWith("//"))return reply({error:"Маршрут не найден"},404);
  if(!await migrationStatus())return reply({error:"База Velo ещё не инициализирована"},503);
  if(path==="/api/velo/health")return reply({ok:true,backend:"supabase"});
  if(path==="/api/velo/catalog"&&incoming.method==="GET")return catalogResponse();
  const url=new URL(path,ORIGIN);if(url.origin!==ORIGIN)return reply({error:"Forbidden"},403);
  const h=new Headers();for(const key of ["content-type","origin","sec-fetch-site","x-velo-session","x-velo-portal","oai-authenticated-user-id","oai-authenticated-user-email"]){const v=incoming.headers.get(key);if(v)h.set(key,v)}
  // Only the trusted Sites gateway can supply identity or an admin match.
  const user=h.get("oai-authenticated-user-id");
  const actual=new Request(url,{method:incoming.method,headers:h,body:incoming.method==="GET"||incoming.method==="HEAD"?undefined:incoming.body});
  if(url.pathname.startsWith("/api/velo/auth/"))return await accountAuth(actual,!!user&&incoming.headers.get("x-velo-admin-verified")==="yes");
  if(incoming.headers.get("x-velo-auth-v2")==="yes"){
   if(url.pathname.startsWith("/api/velo/native/"))return reply({error:"Обновите приложение Velo до новой версии"},410);
   const channel=incoming.headers.get("x-velo-channel")==="web"?"web":"native";
   const account=await accountIdentity(actual,channel);
   if(!account)return reply({error:"Войдите в аккаунт Velo"},401);
   const portal=channel==="web"?actual.headers.get("x-velo-portal"):null;
   if(portal&&portal!==account.role)return reply({error:"Аккаунт не имеет доступа к этому кабинету"},403);
   if(!allowedPortalRoute(account.role,url.pathname,actual.method))return reply({error:"Операция недоступна в этом кабинете"},403);
   if(url.pathname==="/api/velo/account"&&actual.method==="GET")return reply({email:account.email,role:account.role});
   if(url.pathname==="/api/velo/courier/register-demo"){
    if(account.role!=="courier")return reply({error:"Операция недоступна"},403);
    if(actual.headers.get("origin")&&actual.headers.get("origin")!==ORIGIN||actual.headers.get("sec-fetch-site")==="cross-site")return reply({error:"Запрос отклонён"},403);
    return await registerDemoApplication(actual,database,account.auth_id);
   }
   if(url.pathname==="/api/velo/courier/register")return reply({error:"В демоверсии загрузка паспортов отключена"},403);
   if(url.pathname==="/api/velo/profile"){if(account.role==="admin")return reply({error:"Операция недоступна"},403);return await profileResponse(actual,account.auth_id);}
   if(account.role==="admin"){
    if(url.pathname==="/api/velo/admin/restaurant-staff")return await provisionRestaurant(actual);
    actual.headers.set("oai-authenticated-user-email",account.email);
    return await veloApi(actual,database,account.auth_id,documents,account.email);
   }
   return await veloApi(actual,database,account.auth_id,documents,undefined);
  }
  return reply({error:"Обновите приложение Velo до новой версии"},410);
 }catch(e){console.error("Velo service failed",e instanceof Error?e.name:"Error");return reply({error:"Сервис Velo временно недоступен"},503)}
});


