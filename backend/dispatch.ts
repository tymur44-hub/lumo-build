import {pg} from "./adapter.ts";
import {OFFER_MS,REFUSAL_PAUSE_MS,refusal,type RefusalReason} from "./dispatch-rules.ts";
type Offer={id:string;order_id:number;expires_at:number;courier:string};
const candidate="o.mode='manual' AND o.courier IS NULL AND o.cancelled=0 AND o.complete=0 AND o.\"offset\"<235 AND NOT COALESCE((o.payload::jsonb->>'pick')::boolean,false)";
async function clearExpired(tx:any,at:number){
 await tx.unsafe("UPDATE velo.velo_dispatch_offers SET state='expired',resolved_at=$1 WHERE state='offered' AND expires_at<=$1",[at]);
}
export async function reserveOffer(uid:string,city:string):Promise<Offer|null>{
 return pg.begin(async tx=>{
  const [c]=await tx.unsafe("SELECT c.dispatch_paused_until,c.online,c.status,a.city,a.status AS application_status FROM velo.velo_couriers c JOIN velo.velo_applications a ON a.user_id=c.user_id WHERE c.user_id=$1 FOR UPDATE OF c",[uid]);
  const at=Date.now();if(!c||!c.online||c.status!=="approved"||c.application_status!=="approved"||c.city!==city||c.dispatch_paused_until>at)return null;
  await clearExpired(tx,at);
  const [busy]=await tx.unsafe('SELECT id FROM velo.velo_orders WHERE courier=$1 AND complete=0 AND cancelled=0 AND "offset"<235 LIMIT 1',[uid]);if(busy)return null;
  // Release obsolete reservations only for this courier; an admin assignment can override an offer.
  await tx.unsafe("UPDATE velo.velo_dispatch_offers f SET state='released',resolved_at=$2 WHERE courier=$1 AND state='offered' AND NOT EXISTS(SELECT 1 FROM velo.velo_orders o WHERE o.id=f.order_id AND "+candidate+")",[uid,at]);
  const [existing]=await tx.unsafe("SELECT id::text,order_id,expires_at,courier FROM velo.velo_dispatch_offers WHERE courier=$1 AND state='offered' AND expires_at>$2",[uid,at]);if(existing)return existing as Offer;
  const [order]=await tx.unsafe("SELECT o.id FROM velo.velo_orders o WHERE "+candidate+" AND COALESCE(o.payload::jsonb->>'city','moscow')=$1 AND NOT EXISTS(SELECT 1 FROM velo.velo_dispatch_offers f WHERE f.order_id=o.id AND f.state='offered') AND NOT EXISTS(SELECT 1 FROM velo.velo_dispatch_offers f WHERE f.order_id=o.id AND f.courier=$2 AND f.state IN ('declined','expired') AND f.resolved_at>$3) ORDER BY o.created,o.id LIMIT 1 FOR UPDATE OF o SKIP LOCKED",[city,uid,at-REFUSAL_PAUSE_MS]);
  if(!order)return null;
  const [offer]=await tx.unsafe("INSERT INTO velo.velo_dispatch_offers(order_id,courier,created_at,expires_at) VALUES($1,$2,$3,$4) ON CONFLICT DO NOTHING RETURNING id::text,order_id,expires_at,courier",[order.id,uid,at,at+OFFER_MS]);return offer as Offer??null;
 });
}
export async function claimOffer(uid:string,key:string,offerId:string|undefined,city:string){
 return pg.begin(async tx=>{
  const [c]=await tx.unsafe("SELECT c.online,c.status,c.dispatch_paused_until,a.city,a.status AS application_status FROM velo.velo_couriers c JOIN velo.velo_applications a ON a.user_id=c.user_id WHERE c.user_id=$1 FOR UPDATE OF c",[uid]);const at=Date.now();
  if(!c||!c.online||c.status!=="approved"||c.application_status!=="approved"||c.city!==city||c.dispatch_paused_until>at)return null;
  const [o]=await tx.unsafe("SELECT o.id,f.id::text AS offer_id FROM velo.velo_dispatch_offers f JOIN velo.velo_orders o ON o.id=f.order_id WHERE f.courier=$1 AND o.order_key=$2 AND f.state='offered' AND f.expires_at>$3 AND ($4::text IS NULL OR f.id::text=$4) AND "+candidate+" AND COALESCE(o.payload::jsonb->>'city','moscow')=$5 FOR UPDATE OF o,f",[uid,key,at,offerId??null,city]);
  if(!o)return null;
  const [assigned]=await tx.unsafe(`UPDATE velo.velo_orders SET courier=$1,mode='manual',"offset"=20,speed=0,stage_limit=20,updated=$2,delivery_meta=jsonb_build_object('assignedAt',$2::bigint) WHERE id=$3 AND courier IS NULL AND cancelled=0 AND complete=0 AND NOT EXISTS(SELECT 1 FROM velo.velo_orders WHERE courier=$1 AND cancelled=0 AND complete=0 AND "offset"<235) RETURNING id`,[uid,at,o.id]);
  if(!assigned)return null;
  await tx.unsafe("UPDATE velo.velo_dispatch_offers SET state='accepted',resolved_at=$2 WHERE id=$1::uuid",[o.offer_id,at]);return Number(o.id);
 });
}
export async function declineOffer(uid:string,key:string,offerId:string|undefined,reason:RefusalReason){
 return pg.begin(async tx=>{
  const [c]=await tx.unsafe("SELECT dispatch_score,online,status FROM velo.velo_couriers WHERE user_id=$1 FOR UPDATE",[uid]),at=Date.now();
  if(!c||!c.online||c.status!=="approved")return false;
  const [o]=await tx.unsafe("SELECT f.id::text FROM velo.velo_dispatch_offers f JOIN velo.velo_orders o ON o.id=f.order_id WHERE f.courier=$1 AND o.order_key=$2 AND f.state='offered' AND f.expires_at>$3 AND ($4::text IS NULL OR f.id::text=$4) AND "+candidate+" FOR UPDATE OF o,f",[uid,key,at,offerId??null]);
  if(!o)return false;
  const result=refusal(c.dispatch_score,reason,at);
  await tx.unsafe("UPDATE velo.velo_dispatch_offers SET state='declined',resolved_at=$2,reason=$3 WHERE id=$1::uuid",[o.id,at,reason]);
  await tx.unsafe("UPDATE velo.velo_couriers SET dispatch_score=$2,dispatch_paused_until=$3,online=$4 WHERE user_id=$1",[uid,result.score,result.pausedUntil,result.online?1:0]);return true;
 });
}
export async function releaseOffer(uid:string){
 await pg.unsafe("UPDATE velo.velo_dispatch_offers SET state='released',resolved_at=$2,reason='offline' WHERE courier=$1 AND state='offered'",[uid,Date.now()]);
}
