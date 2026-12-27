export const OFFER_MS=90_000, REFUSAL_PAUSE_MS=180_000, REFUSAL_POINTS=5;
export type RefusalReason="unavailable"|"safety"|"technical";
export function validReason(v:unknown):v is RefusalReason{return v==="unavailable"||v==="safety"||v==="technical";}
export function refusal(score:number,reason:RefusalReason,now:number) {
  return reason==="unavailable"?{score:Math.max(0,score-REFUSAL_POINTS),pausedUntil:now+REFUSAL_PAUSE_MS,online:true}:{score,pausedUntil:0,online:false};
}
export function activeOffer(expiresAt:number,now:number){return expiresAt>now;}
