import type {D1Database,R2Bucket} from "./adapter.ts";
export type Application={user_id:string;full_name:string;phone:string;city:string;adult:number;consent:number;document_key:string|null;selfie_key:string|null;checks:string;status:string;reason:string|null;created:number;updated:number};
const result=(data:unknown,status=200)=>new Response(JSON.stringify(data),{status,headers:{"Content-Type":"application/json; charset=utf-8","Cache-Control":"no-store","X-Content-Type-Options":"nosniff"}});
const invalid=(error:string,status=400)=>result({error},status);
export const application=async(db:D1Database,uid:string)=>db.prepare("SELECT * FROM velo_applications WHERE user_id=?").bind(uid).first<Application>();
export function appPublic(a:Application|null){return a?{status:a.status,city:a.city,created:a.created,updated:a.updated,reason:a.reason,documents:!!(a.document_key&&a.selfie_key),demo:isDemoApplication(a)}:null}
export async function applicationView(db:D1Database,bucket:R2Bucket|undefined,uid:string,kind?:string){
 const a=await application(db,uid);if(!a||kind||!isDemoApplication(a))return invalid("Заявка не найдена",404);
 return result({application:{...appPublic(a),fullName:a.full_name,phone:null,checks:{demo:true},adult:false}});
}
export async function decideApplication(db:D1Database,bucket:R2Bucket|undefined,uid:string,approved:boolean,reason:string){
 const a=await application(db,uid);
 if(a&&a.status==="pending"&&isDemoApplication(a)){
  if(!approved&&!reason)return invalid("Укажите причину возврата");
  await db.batch([
   db.prepare("UPDATE velo_applications SET status=?,reason=?,updated=? WHERE user_id=? AND status='pending'").bind(approved?"approved":"rejected",approved?null:reason.slice(0,240),Date.now(),uid),
   db.prepare("UPDATE velo_couriers SET status=?,online=0 WHERE user_id=?").bind(approved?"approved":"pending",uid)
  ]);
  return result({ok:true,demo:true});
 }
 return invalid("Нет учебной заявки на рассмотрении",409);
}


export function isDemoApplication(a:Application|null){
 if(!a)return false;try{return JSON.parse(a.checks)?.demo===true}catch{return false}
}
export async function registerDemoApplication(req:Request,db:D1Database,uid:string){
 if(req.method!=="POST"||!req.headers.get("content-type")?.includes("application/json"))return invalid("Неверный формат",415);
 let body:any;try{const raw=await req.text();if(raw.length>2048)return invalid("Слишком большой запрос",413);body=JSON.parse(raw)}catch{return invalid("Неверная анкета")}
 const alias=typeof body?.alias==="string"?body.alias.trim():"",city=body?.city,vehicle=body?.vehicle;
 if(alias.length<2||alias.length>40||!["moscow","kazan"].includes(city)||!["bike","walk","scooter"].includes(vehicle)||body.demo!==true||Object.keys(body).some(k=>!["alias","city","vehicle","demo"].includes(k)))return invalid("Заполните тестовую анкету без персональных документов");
 const prior=await application(db,uid);
 if(prior&&prior.status!=="rejected")return invalid("Заявка уже существует",409);
 const at=Date.now(),checks=JSON.stringify({demo:true,documents:"not_collected"});
 await db.batch([
  db.prepare("INSERT INTO velo_couriers(user_id,alias,vehicle,status,online,created) VALUES(?,?,?,'pending',0,?) ON CONFLICT(user_id) DO UPDATE SET alias=excluded.alias,vehicle=excluded.vehicle,status='pending',online=0").bind(uid,alias,vehicle,at),
  db.prepare("INSERT INTO velo_applications(user_id,full_name,phone,city,adult,consent,document_key,selfie_key,checks,status,created,updated) VALUES(?,?,?, ?,0,0,NULL,NULL,?,'pending',?,?) ON CONFLICT(user_id) DO UPDATE SET full_name=excluded.full_name,phone='',city=excluded.city,adult=0,consent=0,document_key=NULL,selfie_key=NULL,checks=excluded.checks,status='pending',reason=NULL,updated=excluded.updated").bind(uid,alias,"",city,checks,at,at)
 ]);
 return result({application:appPublic(await application(db,uid))},201);
}

