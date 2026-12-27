import { pg } from "./adapter.ts";
const base=Deno.env.get("SUPABASE_URL"),service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY"),anon=Deno.env.get("SUPABASE_ANON_KEY");
const reply=(body:unknown,status=200)=>Response.json(body,{status,headers:{"Cache-Control":"no-store","X-Content-Type-Options":"nosniff"}});
const valid=(s:unknown):s is string=>typeof s==="string"&&/^[A-Za-z0-9_-]{43}$/.test(s);
const hash=async(s:string)=>Array.from(new Uint8Array(await crypto.subtle.digest("SHA-256",new TextEncoder().encode(s))),x=>x.toString(16).padStart(2,"0")).join("");
const random=()=>btoa(String.fromCharCode(...crypto.getRandomValues(new Uint8Array(32)))).replace(/=/g,"").replace(/\+/g,"-").replace(/\//g,"_");
const fail=(msg:string,status=400)=>reply({error:msg},status);
const ADMIN_ID="242919c3-8225-493c-9467-74db3dfda13a";
type Role="customer"|"courier"|"admin"|"restaurant";
type Account={auth_id:string;email:string;role:Role};
const emailOK=(v:unknown)=>typeof v==="string"&&v.length<=254&&/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(v);
function authRequest(path:string,body:unknown,admin=false,method="POST"){
 const key=admin?service:anon;if(!base||!key)throw Error("Auth configuration unavailable");
 return fetch(base+"/auth/v1/"+path,{method,headers:{"apikey":key,"Authorization":"Bearer "+key,"Content-Type":"application/json"},body:method==="DELETE"?undefined:JSON.stringify(body)});
}
async function throttle(key:string,max:number,windowMs:number){
 const now=Date.now();const [r]=await pg.unsafe(`insert into velo.velo_auth_limits(key,window_start,attempts) values($1,$2,1)
 on conflict(key) do update set window_start=case when velo_auth_limits.window_start<$3 then $2 else velo_auth_limits.window_start end,
 attempts=case when velo_auth_limits.window_start<$3 then 1 else velo_auth_limits.attempts+1 end returning attempts`,[key,now,now-windowMs]);
 return r.attempts<=max;
}
async function createAccount(email:string,password:string,role:Role){
 const res=await authRequest("admin/users",{email,password,email_confirm:true},true);
 if(!res.ok)return null;
 const data=await res.json(),id=data.id||data.user?.id;
 if(typeof id!=="string"||!/^[-a-f0-9]{36}$/i.test(id))throw Error("Unexpected user");
 try{await pg.unsafe("insert into velo.velo_accounts(auth_id,email,role) values($1,$2,$3)",[id,email,role]);}
 catch{await authRequest("admin/users/"+id,null,true,"DELETE").catch(()=>{});return null}
 return {auth_id:id,email,role};
}
async function session(a:Account,channel:string){
 const token=random(),expires=Date.now()+((a.role==="admin"?1:14)*86400000);
 await pg.begin(async tx=>{
  await tx.unsafe("delete from velo.velo_account_sessions where expires<$1",[Date.now()]);
  await tx.unsafe("insert into velo.velo_account_sessions(hash,auth_id,expires,channel) values($1,$2,$3,$4)",[await hash(token),a.auth_id,expires,channel]);
 });
 return reply({token,expires,email:a.email,role:a.role});
}
export async function accountIdentity(req:Request,channel:string):Promise<Account|null>{
 const token=req.headers.get("x-velo-session");if(!valid(token))return null;
 const rows=await pg.unsafe("select a.auth_id::text,a.email,a.role from velo.velo_account_sessions s join velo.velo_accounts a on a.auth_id=s.auth_id where s.hash=$1 and s.expires>$2 and s.channel=$3",[await hash(token),Date.now(),channel]);
 const account=rows[0] as unknown as Account|undefined;
 return account&&(account.role!=="admin"||account.auth_id===ADMIN_ID)?account:null;
}
export async function accountAuth(req:Request,owner:boolean){
 const u=new URL(req.url),parts=u.pathname.split("/").filter(Boolean),channel=parts[3],action=parts[4];
 if(!["web","native"].includes(channel)||!["register","login","bootstrap","logout"].includes(action))return fail("Маршрут не найден",404);
 if(req.method!=="POST")return fail("Метод не поддерживается",405);
 if(req.headers.get("sec-fetch-site")==="cross-site"||req.headers.get("origin")&&req.headers.get("origin")!==u.origin||channel==="web"&&req.headers.get("origin")!==u.origin)return fail("Сторонний запрос отклонён",403);
 if(!req.headers.get("content-type")?.includes("application/json"))return fail("Неверный формат",415);
 if(action==="bootstrap")return fail("Регистрация администратора закрыта. Войдите по выданному логину и паролю",409);
 if(action==="logout"){
  const t=req.headers.get("x-velo-session");
  if(valid(t)){const a=await accountIdentity(req,channel);const portal=req.headers.get("x-velo-portal");if(a&&(!portal||portal===a.role))await pg.unsafe("delete from velo.velo_account_sessions where hash=$1 and channel=$2",[await hash(t),channel]);}
  return reply({ok:true});
 }
 let b:any;try{const raw=await req.text();if(raw.length>4096)return fail("Слишком большой запрос",413);b=JSON.parse(raw)}catch{return fail("Неверный запрос")}
 const email=typeof b?.email==="string"?b.email.trim().toLowerCase():"",password=b?.password;
 if(!emailOK(email)||typeof password!=="string"||password.length<8||password.length>72||new TextEncoder().encode(password).length>72)return fail("Введите корректную почту и пароль от 8 до 72 символов");
 const role=b.role as Role;const portal=req.headers.get("x-velo-portal");if(channel==="web"&&portal&&portal!==role)return fail("Выбран другой кабинет",403);if(!["customer","courier","admin","restaurant"].includes(role)||channel==="native"&&role==="admin")return fail("Недопустимый тип аккаунта");
 if(!await throttle("global:"+action,action==="login"?500:50,3600000))return fail("Слишком много запросов. Попробуйте позже",429);
 if(!await throttle(action+":"+await hash(email),action==="login"?15:4,900000))return fail("Слишком много попыток. Попробуйте через 15 минут",429);
 if(action==="register"){
  if(role==="admin"||role==="restaurant")return fail("Регистрация закрыта. Обратитесь к администратору Velo",403);
  const a=await createAccount(email,password,role);
  return a?session(a,channel):fail("Не удалось зарегистрировать аккаунт. Попробуйте другую почту или войдите",409);
 }
 if(action==="login"){
  const response=await authRequest("token?grant_type=password",{email,password});
  if(!response.ok)return fail("Неверная почта или пароль",401);
  const data=await response.json();const id=data.user?.id;
  if(typeof id!=="string")return fail("Неверная почта или пароль",401);
  const rows=await pg.unsafe("select auth_id::text,email,role from velo.velo_accounts where auth_id=$1 and role=$2",[id,role]);
  if(!rows.length||role==="admin"&&id!==ADMIN_ID)return fail("Аккаунт не найден для выбранного кабинета",401);
  return session(rows[0] as unknown as Account,channel);
 }
 return fail("Маршрут не найден",404);
}


export async function provisionRestaurant(req:Request){
 if(req.method!=="POST"||req.headers.get("sec-fetch-site")==="cross-site"||req.headers.get("origin")!==new URL(req.url).origin)return fail("Запрос отклонён",403);
 let b:any;try{b=await req.json()}catch{return fail("Неверный запрос")}
 const email=typeof b.email==="string"?b.email.trim().toLowerCase():"",password=b.password,city=b.city,rid=b.restaurant;
 if(!emailOK(email)||typeof password!=="string"||password.length<12||new TextEncoder().encode(password).length>72||!["moscow","kazan"].includes(city)||!Number.isInteger(rid)||rid<0||rid>19)return fail("Укажите почту, пароль от 12 символов, город и ресторан");
 const a=await createAccount(email,password,"restaurant");if(!a)return fail("Не удалось создать аккаунт. Возможно, почта уже занята",409);
 try{await pg.unsafe("insert into velo.velo_restaurant_staff(auth_id,city,restaurant_id) values($1,$2,$3)",[a.auth_id,city,rid]);}
 catch{await pg.unsafe("delete from velo.velo_accounts where auth_id=$1",[a.auth_id]);await authRequest("admin/users/"+a.auth_id,null,true,"DELETE").catch(()=>{});return fail("Не удалось привязать ресторан",500)}
 return reply({ok:true,email,city,restaurant:rid},201);
}
