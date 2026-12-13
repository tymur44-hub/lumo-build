// M.S Workspace: Supabase Auth credentials are never stored in application tables.
// Separate private workspace namespace; no changes to other applications' Auth configuration.
const env=(k:string)=>Deno.env.get(k)||"";
const base=env("SUPABASE_URL");
const publicKey=()=>env("SUPABASE_ANON_KEY");
const reply=(status:number,obj:unknown)=>new Response(JSON.stringify(obj),{status,headers:{"content-type":"application/json","cache-control":"no-store"}});
const hash=async(s:string)=>Array.from(new Uint8Array(await crypto.subtle.digest("SHA-256",new TextEncoder().encode(s))),b=>b.toString(16).padStart(2,"0")).join("");
const auth=async(path:string,body?:object,token?:string,method="POST")=>fetch(base+"/auth/v1/"+path,{method,headers:{apikey:publicKey(),Authorization:"Bearer "+(token||publicKey()),"content-type":"application/json"},body:body===undefined?undefined:JSON.stringify(body),redirect:"error"});
async function rpc(name:string,args:object){
 const k=env("SUPABASE_SERVICE_ROLE_KEY");
 const r=await fetch(base+"/rest/v1/rpc/ms_workspace_"+name,{method:"POST",headers:{apikey:k,Authorization:"Bearer "+k,"content-type":"application/json"},body:JSON.stringify(args),redirect:"error"});
 if(!r.ok)throw Error("workspace_db");
 return await r.json();
}
function publicProfile(v:any){
 if(!v||typeof v!=="object")throw Error("profile");
 const str=(key:string,max:number,required=false)=>{
  const x=v[key];if(typeof x!=="string"||x.trim().length>max||(required&&!x.trim()))throw Error("profile");
  return x.trim();
 };
 const points=v.points, goal=v.monthlyGoal;
 if(!Number.isInteger(points)||points<0||points>100000||!Number.isFinite(goal)||goal<0||goal>1e12)throw Error("profile");
 const goals=v.goals;
 if(!Array.isArray(goals)||goals.length>8||goals.some((g:any)=>typeof g!=="string"||g.length>100))throw Error("profile");
 const createdAt=typeof v.createdAt==="number"&&Number.isFinite(v.createdAt)?v.createdAt:(Date.now()/1000-978307200);
 return {name:str("name",100,true),shopName:str("shopName",160,true),city:str("city",120),country:str("country",100,true),role:str("role",100,true),industry:str("industry",100,true),points,monthlyGoal:goal,goals,createdAt};
}
function session(data:any){
 if(typeof data.access_token!=="string"||typeof data.refresh_token!=="string"||typeof data.user?.id!=="string"||!data.user.email_confirmed_at)return null;
 return {accessToken:data.access_token,refreshToken:data.refresh_token,userID:data.user.id,email:data.user.email||""};
}
function aal(token:string){
 try{return JSON.parse(atob(token.split(".")[1].replace(/-/g,"+").replace(/_/g,"/"))).aal}catch{return null}
}
function view(data:any){return data?{profile:data.profile,tutorialDone:data.tutorialDone}:null}
Deno.serve(async(req)=>{
 if(req.method!=="POST")return reply(405,{error:"method"});
 if(!publicKey()||!base)return reply(503,{error:"configuration"});
 try{
  if(!(req.headers.get("content-type")||"").startsWith("application/json"))return reply(415,{error:"format"});
  const reader=req.body?.getReader();if(!reader)return reply(400,{error:"body"});
  const bytes=new Uint8Array(24000);let count=0;
  while(true){const {done,value}=await reader.read();if(done)break;if(count+value.length>bytes.length){await reader.cancel();return reply(413,{error:"size"})}bytes.set(value,count);count+=value.length}
  const p=JSON.parse(new TextDecoder().decode(bytes.subarray(0,count)));
  if(["signup","login","recover","reset"].includes(p.action)){
   const email=typeof p.email==="string"?p.email.trim().toLowerCase():"";
   if(email.length>254||!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email))return reply(400,{error:"email"});
   if(p.action!=="recover"&&(typeof p.password!=="string"||p.password.length<8||p.password.length>128))return reply(400,{error:"password"});
   if(p.action==="signup"){
    const r=await auth("signup",{email,password:p.password});
    if(!r.ok)return reply(r.status===429?429:400,{error:r.status===429?"rate":"signup"});
    // Never use an unverified signup response to create an authenticated workspace.
    const d=await r.json();const s=session(d);
    return reply(200,s?{session:s}:{verificationRequired:true});
   }
   if(p.action==="recover"){
    const r=await auth("recover",{email});
    return reply(r.status===429?429:200,r.status===429?{error:"rate"}:{sent:true});
   }
   if(p.action==="reset"){
    if(typeof p.code!=="string"||!/^\d{6,10}$/.test(p.code))return reply(400,{error:"code"});
    const verified=await auth("verify",{email,token:p.code,type:"recovery"});
    if(!verified.ok)return reply(400,{error:"code"});
    const d=await verified.json();
    if(typeof d.access_token!=="string")return reply(400,{error:"code"});
    const r=await auth("user",{password:p.password},d.access_token,"PUT");
    return reply(r.ok?200:400,r.ok?{sent:true}:{error:"password"});
   }
   const r=await auth("token?grant_type=password",{email,password:p.password});
   if(!r.ok)return reply(r.status===429?429:401,{error:r.status===429?"rate":"login"});
   const s=session(await r.json());return s?reply(200,{session:s}):reply(401,{error:"confirm"});
  }
  if(p.action==="refresh"){
   if(typeof p.refreshToken!=="string"||p.refreshToken.length>4096)return reply(400,{error:"session"});
   const r=await auth("token?grant_type=refresh_token",{refresh_token:p.refreshToken});
   if(!r.ok)return reply(r.status===429?429:401,{error:"session"});
   const s=session(await r.json());return s?reply(200,{session:s}):reply(401,{error:"session"});
  }
  const token=(req.headers.get("authorization")||"").replace(/^Bearer /,"");
  if(!token||token.length>8192)return reply(401,{error:"session"});
  const r=await auth("user",undefined,token,"GET");
  if(!r.ok)return reply(401,{error:"session"});
  const u=await r.json();if(!u.id||!u.email_confirmed_at)return reply(401,{error:"confirm"});
  if(p.action==="logout"){await auth("logout?scope=local",{},token);return reply(200,{sent:true})}
  // Auth /user has validated the token. Preserve old clients only until a factor is enrolled.
  const factors=Array.isArray(u.factors)?u.factors:[];
  const verified=factors.filter((f:any)=>f.status==="verified");
  if(p.action==="mfa_status")return reply(200,{factorID:verified.find((f:any)=>f.factor_type==="totp")?.id??null,requiresMFA:aal(token)!=="aal2"});
  if(p.action==="mfa_enroll"){
   if(verified.length)return reply(409,{error:"mfa"});
   for(const f of factors.filter((x:any)=>x.status==="unverified"&&x.factor_type==="totp")){
    const deleted=await auth("factors/"+f.id,undefined,token,"DELETE");
    if(!deleted.ok)return reply(409,{error:"mfa"});
   }
   const e=await auth("factors",{factor_type:"totp",friendly_name:"M.S Report"},token);
   if(!e.ok)return reply(e.status===429?429:400,{error:e.status===429?"rate":"mfa"});
   const d=await e.json();return reply(200,{factorID:d.id,secret:d.totp?.secret});
  }
  if(p.action==="mfa_verify"){
   if(typeof p.factorID!=="string"||!/^[a-f0-9-]{36}$/i.test(p.factorID)||typeof p.code!=="string"||!/^\d{6}$/.test(p.code)||!factors.some((f:any)=>f.id===p.factorID&&f.factor_type==="totp"))return reply(400,{error:"mfa"});
   const c=await auth("factors/"+p.factorID+"/challenge",{},token);
   if(!c.ok)return reply(c.status===429?429:400,{error:c.status===429?"rate":"mfa"});
   const challenge=await c.json();
   const v=await auth("factors/"+p.factorID+"/verify",{challenge_id:challenge.id,code:p.code},token);
   if(!v.ok)return reply(v.status===429?429:400,{error:v.status===429?"rate":"mfa"});
   const d=await v.json(); const s=session({...d,user:d.user??u});
   if(!s||aal(s.accessToken)!=="aal2")return reply(401,{error:"mfa"});
   return reply(200,{session:s});
  }
  if(verified.length && aal(token)!=="aal2")return reply(403,{error:"mfa"});
  if(p.action==="get")return reply(200,{workspace:view(await rpc("get",{p_user:u.id}))});
  if(p.action==="setup"){
   let profile;try{profile=publicProfile(p.profile)}catch{return reply(400,{error:"profile"})}
   const legacy=typeof p.legacy==="string"&&/^[a-f0-9]{64}$/.test(p.legacy)?await hash(p.legacy):null;
   const data=await rpc("setup",{p_user:u.id,p_hash:await hash("ms-workspace:"+u.id),p_legacy:legacy,p_profile:profile});
   return reply(200,{workspace:view(data)});
  }
  if(p.action==="update"){
   let profile=null;try{if(p.profile!=null)profile=publicProfile(p.profile)}catch{return reply(400,{error:"profile"})}
   return reply(200,{workspace:view(await rpc("update",{p_user:u.id,p_profile:profile,p_tutorial:p.tutorialDone===true}))});
  }
  return reply(400,{error:"action"});
 }catch{return reply(503,{error:"unavailable"})}
});