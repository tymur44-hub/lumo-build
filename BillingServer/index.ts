import {appleReady,appleStatus} from "./apple.ts";
// Deployment is fail-closed for payments until the merchant config is set.
const encoder=new TextEncoder();
const base="https://suopocomuouoqegimzwu.supabase.co/functions/v1/ms-billing";
const json=(status:number,data:unknown)=>new Response(JSON.stringify(data),{status,headers:{"Content-Type":"application/json","Cache-Control":"no-store"}});
const env=(k:string)=>Deno.env.get(k)||"";
const hex=(bytes:ArrayBuffer)=>Array.from(new Uint8Array(bytes),b=>b.toString(16).padStart(2,"0")).join("");
const uuid=/^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/i;
const plans=new Set(["Start","Business","Pro"]);
const receiver=()=>env("MS_YOOMONEY_RECEIVER").trim();
function readiness(){
  return {
    enabledFlag:env("MS_YOOMONEY_ENABLED").trim().toLowerCase()==="true",
    receiverValid:/^\d{11,20}$/.test(receiver()),
    webhookConfigured:env("MS_YOOMONEY_WEBHOOK_SECRET").length>=8
  };
}
function enabled(){return Object.values(readiness()).every(Boolean);}
async function rpc(name:string,args:object){
  const key=env("SUPABASE_SERVICE_ROLE_KEY");
  if(!key)throw Error("config");
  const result=await fetch(env("SUPABASE_URL")+"/rest/v1/rpc/ms_billing_"+name,{method:"POST",headers:{apikey:key,Authorization:"Bearer "+key,"Content-Type":"application/json"},body:JSON.stringify(args)});
  if(!result.ok)throw Error("db");
  return await result.json();
}
async function workspaceRPC(name:string,args:object){
  const key=env("SUPABASE_SERVICE_ROLE_KEY");
  const result=await fetch(env("SUPABASE_URL")+"/rest/v1/rpc/ms_workspace_"+name,{method:"POST",headers:{apikey:key,Authorization:"Bearer "+key,"Content-Type":"application/json"},body:JSON.stringify(args),redirect:"error"});
  if(!result.ok)throw Error("workspace_db");
  return await result.json();
}
function encode(value:string){return encodeURIComponent(value).replace(/[!'()*]/g,c=>"%"+c.charCodeAt(0).toString(16).toUpperCase());}
export async function verify(params:URLSearchParams,secret:string){
  const entries=[...params.entries()];
  if(entries.length>40||new Set(entries.map(([k])=>k)).size!==entries.length)return false;
  const signature=params.get("sign")||"";
  if(!/^[a-f0-9]{64}$/.test(signature))return false;
  const canonical=entries.filter(([k])=>k!=="sign").sort(([a],[b])=>a<b?-1:a>b?1:0).map(([k,v])=>k+"="+encode(v)).join("&");
  const key=await crypto.subtle.importKey("raw",encoder.encode(secret),{name:"HMAC",hash:"SHA-256"},false,["verify"]);
  const bytes=new Uint8Array(signature.match(/../g)!.map(x=>parseInt(x,16)));
  return await crypto.subtle.verify("HMAC",key,bytes,encoder.encode(canonical));
}
function cents(s:string|null):number|null{
  if(!s||!/^\d{1,8}(\.\d{1,2})?$/.test(s))return null;
  const [whole,fraction=""]=s.split(".");
  return Number(whole)*100+Number(fraction.padEnd(2,"0"));
}
function html(message:string,status=200){return new Response("<!doctype html><html lang='ru'><meta charset='utf-8'><meta name='viewport' content='width=device-width, initial-scale=1'><title>M.S Intelligence</title><style>body{background:#101113;color:#fff;font:17px system-ui;padding:28px;max-width:480px;margin:auto}button{background:#dfbf82;color:#161616;padding:16px;border:0;border-radius:14px;width:100%;font:bold 17px system-ui;margin-top:12px}small{color:#aaa}</style>"+message+"</html>",{status,headers:{"Content-Type":"text/html; charset=utf-8","Cache-Control":"no-store","Referrer-Policy":"no-referrer","X-Content-Type-Options":"nosniff","Content-Security-Policy":"default-src 'none'; style-src 'unsafe-inline'; form-action https://yoomoney.ru; frame-ancestors 'none'; base-uri 'none'"} });}
let minute=0,calls=0;
Deno.serve(async(req)=>{
  const url=new URL(req.url);
  try{
    if(req.method==="GET"){
      if(url.searchParams.get("health")==="1")return json(200,{service:"ms-billing",checkoutAvailable:enabled(),formVersion:2,checks:readiness(),appleConfigured:appleReady()});
      if(url.searchParams.get("complete")==="1")return html("<h1>Проверяем оплату</h1><p>Вернитесь в M.S Отчёт. Тариф активируется после подтверждения перевода.</p>");
      const order=url.searchParams.get("order")||"";
      if(!enabled()||!uuid.test(order))return html("<h2>Оплата пока недоступна</h2>",503);
      const data=await rpc("checkout",{p_order:order});
      if(!data||!plans.has(data.plan)||!((data.plan==="Start"&&data.amount===150000)||(data.plan==="Business"&&[200,250000].includes(data.amount))||(data.plan==="Pro"&&data.amount===350000)))return html("<h2>Заказ недоступен</h2><p>Вернитесь в приложение и создайте новый заказ.</p>",404);
      const amount=(data.amount/100).toFixed(2);
      const payment=new URL("https://yoomoney.ru/quickpay/confirm");
      payment.search=new URLSearchParams({receiver:receiver(),"quickpay-form":"button",paymentType:"AC",sum:amount,label:"ms_"+order,successURL:base+"?complete=1"}).toString();
      return new Response(null,{status:302,headers:{Location:payment.toString(),"Cache-Control":"no-store","Referrer-Policy":"no-referrer"}});
    }
    if(req.method!=="POST")return json(405,{error:"method"});
    const kind=req.headers.get("content-type")||"";
    if(Number(req.headers.get("content-length")||0)>8192)return json(413,{error:"size"});
    const reader=req.body?.getReader();
    if(!reader)return json(400,{error:"body"});
    const bytes=new Uint8Array(8192);let size=0;
    while(true){const {done,value}=await reader.read();if(done)break;if(size+value.length>bytes.length){await reader.cancel();return json(413,{error:"size"});}bytes.set(value,size);size+=value.length;}
    const raw=new TextDecoder().decode(bytes.subarray(0,size));
    if(kind.startsWith("application/x-www-form-urlencoded")){
      // Signed provider notifications only; never trust redirects or client claims.
      // Accept signed provider test notifications even while live checkout is disabled.
      // Test notifications must never create or activate a paid entitlement.
      const secret=env("MS_YOOMONEY_WEBHOOK_SECRET");
      if(secret.length<8)return json(503,{error:"unconfigured"});
      const p=new URLSearchParams(raw);
      if(!await verify(p,secret))return json(401,{error:"signature"});
      if(p.get("test_notification")==="true"){
        console.info("MS_BILLING_SIGNED_TEST_OK");
        return new Response("OK",{status:200});
      }
      if(p.has("test_notification")&&p.get("test_notification")!=="false")return json(400,{error:"test_flag"});
      if(!enabled())return json(503,{error:"unconfigured"});
      const label=p.get("label")||"";
      if(!label.startsWith("ms_"))return new Response("OK",{status:200});
      const order=label.slice(3),operation=p.get("operation_id")||"",amount=cents(p.get("withdraw_amount")),credited=cents(p.get("amount"));
      if(!uuid.test(order)||!operation||operation.length>100||p.get("currency")!=="643"||p.get("codepro")!=="false"||p.get("unaccepted")!=="false"||!["p2p-incoming","card-incoming"].includes(p.get("notification_type")||"")||amount===null||credited===null||credited<=0||credited>amount)return json(400,{error:"notification"});
      const result=await rpc("confirm",{p_order:order,p_operation:operation,p_amount:amount});
      if(result==="paid"||result==="duplicate")return new Response("OK",{status:200});
      // Leave mismatched or duplicate independent payments for manual reconciliation.
      return json(409,{error:"review"});
    }
    if(!kind.startsWith("application/json"))return json(415,{error:"type"});
    const now=Math.floor(Date.now()/60000);if(now!==minute){minute=now;calls=0;}if(++calls>180)return json(429,{error:"busy"});
    const auth=req.headers.get("authorization")||"";
    let hash:string; let userID:string|null=null; let isAAL2=false;
    if(/^Bearer [a-f0-9]{64}$/.test(auth)){
      hash=hex(await crypto.subtle.digest("SHA-256",encoder.encode(auth.slice(7))));
      // Old builds continue working until their installation is explicitly linked to an account.
      if(await workspaceRPC("legacy_allowed",{p_hash:hash})!==true)return json(401,{error:"account_required"});
    }else{
      const token=auth.startsWith("Bearer ")?auth.slice(7):"";
      if(!token||token.length>8192)return json(401,{error:"identity"});
      const user=await fetch(env("SUPABASE_URL")+"/auth/v1/user",{headers:{apikey:env("SUPABASE_ANON_KEY"),Authorization:"Bearer "+token},redirect:"error"});
      if(!user.ok)return json(401,{error:"identity"});
      const u=await user.json();
      if(!u.id||!u.email_confirmed_at)return json(401,{error:"identity"});
      let aal;try{aal=JSON.parse(atob(token.split(".")[1].replace(/-/g,"+").replace(/_/g,"/"))).aal}catch{return json(401,{error:"identity"})}
      isAAL2=aal==="aal2";
      if(Array.isArray(u.factors)&&u.factors.some((f:any)=>f.status==="verified")&&!isAAL2)return json(403,{error:"mfa"});
      userID=u.id;
      const account=await workspaceRPC("get",{p_user:u.id});
      if(!account||!(/^[a-f0-9]{64}$/).test(account.billingHash))return json(403,{error:"setup"});
      hash=account.billingHash;
    }
    const p=JSON.parse(raw);
    if(p.action==="status"||p.action==="apple_sync"){
      const status=await rpc("status",{p_hash:hash});
      let apple=null;
      let appleCheckFailed=false;
      if(userID&&isAAL2&&appleReady()){
        if(p.action==="apple_sync"){
          if(typeof p.transactionID!=="string"||!/^\d{1,32}$/.test(p.transactionID))return json(400,{error:"transaction"});
          apple=await appleStatus(p.transactionID,userID);
          if(!apple)return json(409,{error:"apple_unconfirmed"});
          await rpc("apple_link",{p_user:userID,p_original:apple.original});
        }else{
          const original=await rpc("apple_link",{p_user:userID,p_original:null});
          if(original){try{apple=await appleStatus(original,userID)}catch{appleCheckFailed=true;}}
        }
      }else if(p.action==="apple_sync")return json(503,{error:"apple_configuration"});
      const yooActive=!!status.plan;
      const rank:Record<string,number>={Start:1,Business:2,Pro:3};
      if(apple&&(!status.plan||rank[apple.plan]>rank[status.plan]||(apple.plan===status.plan&&apple.expires>(status.expiresAt??0)))){
       status.plan=apple.plan;status.expiresAt=apple.expires;
      }
      return json(200,{...status,checkoutAvailable:enabled()&&!apple&&!appleCheckFailed,appleAvailable:!!userID&&isAAL2&&appleReady()&&!yooActive&&!appleCheckFailed});
    }
    if(p.action==="checkout"&&enabled()&&plans.has(p.plan)){
      if(userID&&appleReady()){
        const original=await rpc("apple_link",{p_user:userID,p_original:null});
        if(original&&await appleStatus(original,userID))return json(409,{error:"apple_active"});
      }
      const order=await rpc("order",{p_hash:hash,p_plan:p.plan});
      if(typeof order!=="string"||!uuid.test(order))return json(409,{error:"order"});
      const invoice=await rpc("checkout",{p_order:order}); if(!invoice||invoice.plan!==p.plan)return json(409,{error:"order"}); return json(200,{...await rpc("status",{p_hash:hash}),checkoutAvailable:true,order,checkoutURL:base+"?order="+order,checkoutForm:{receiver:receiver(),label:"ms_"+order,sum:(invoice.amount/100).toFixed(2)}});
    }
    return json(503,{error:"unavailable"});
  }catch{return json(503,{error:"unavailable"});}
});
