// Pure delivery rules shared by the API and its CI tests. All timestamps are epoch ms.
export type Point=[number,number];
export type DeliveryMeta={assignedAt?:number;startedAt?:number;arrivedRestaurantAt?:number;enteredRestaurantAt?:number;readyAt?:number;pickedAt?:number;arrivedHomeAt?:number;enteredHomeAt?:number;deliveredAt?:number;plannedStart?:number;plannedReady?:number;promisedAt?:number;problem?:string|null;updatedAt?:number};
export const ARRIVAL_RADIUS=80,MAX_ACCURACY=45,MAX_LOCATION_AGE=30_000;
export const distance=(a:number[],b:number[])=>Math.hypot((a[0]-b[0])*111320,(a[1]-b[1])*111320*Math.cos(a[0]*Math.PI/180));
export function near(target:number[]|null,point:number[]|null,accuracy:number|undefined,recorded:number|undefined,now:number){return !!target&&!!point&&typeof accuracy==='number'&&Number.isFinite(accuracy)&&accuracy>=0&&accuracy<=MAX_ACCURACY&&typeof recorded==='number'&&now-recorded>=0&&now-recorded<=MAX_LOCATION_AGE&&distance(target,point)<=ARRIVAL_RADIUS;}
export function nextStep(offset:number){return [20,53,61,86,112,208,223,235].find(s=>s>offset);}
export function roadLength(route:number[][]|null|undefined){return Array.isArray(route)&&route.length>1?route.slice(1).reduce((sum,p,i)=>sum+distance(route[i],p),0):0;}
// Do not fabricate a live traffic feed. This is a conservative mode-specific planning estimate.
export function estimatedTravel(route:number[][]|null|undefined,vehicle:string|undefined){let m=roadLength(route);return m>0?Math.max(120,Math.round(m/(vehicle==='walk'?1.1:vehicle==='scooter'?3.1:3.0)*1.13+75)):null;}
export function remainingFraction(point:number[]|undefined,route:number[][]|undefined|null){if(!point||!route||route.length<2)return null;let len=0,best=Infinity,along=0;const k=111320*Math.cos(point[0]*Math.PI/180);for(let i=1;i<route.length;i++){const a=route[i-1],b=route[i],dx=(b[1]-a[1])*k,dy=(b[0]-a[0])*111320,L=Math.hypot(dx,dy);if(!L)continue;const x=(point[1]-a[1])*k,y=(point[0]-a[0])*111320,t=Math.max(0,Math.min(1,(x*dx+y*dy)/(L*L))),d=Math.hypot(x-dx*t,y-dy*t);if(d<best){best=d;along=len+t*L}len+=L;}return best<=95&&len>0?Math.max(0,1-along/len):null;}
export function preparationMinutes(bag:{n:number}[]){return Math.min(25,Math.max(8,8+Math.ceil(bag.reduce((sum,b)=>sum+b.n,0)*1.5)));}
export function plan(meta:DeliveryMeta,offset:number,created:number,payload:any,vehicle:string|undefined,gps:{point?:number[];route?:number[][]|null;recorded?:number;duration?:number}|null,now:number){
 const assigned=meta.assignedAt,prep=preparationMinutes(payload.bag||[])*60_000,deliverySec=estimatedTravel(payload.route,vehicle);
 let approach:number|null=null,remaining:number|null=null;
 if(gps&&typeof gps.recorded==='number'&&now-gps.recorded>=0&&now-gps.recorded<=35_000&&gps.duration&&gps.duration>0){const f=remainingFraction(gps.point,gps.route);if(f!==null){const seconds=Math.max(0,Math.round(gps.duration*f));if(offset<61)approach=seconds;else if(offset>=112&&offset<208)remaining=seconds;}}
 const arrival=meta.arrivedRestaurantAt??(approach===null?null:now+approach*1000),start=meta.startedAt??meta.plannedStart??(assigned?Math.max(assigned,(arrival??assigned)-prep):null),ready=meta.readyAt??meta.plannedReady??(start?start+prep:null),pickup=meta.pickedAt??(ready&&arrival?Math.max(ready,arrival)+60_000:null);
 const delivery=meta.deliveredAt??(offset>=208?now+120_000:remaining!==null?now+(remaining+120)*1000:pickup&&deliverySec?pickup+(deliverySec+120)*1000:null);
 const delayed=!!(meta.promisedAt&&delivery&&delivery>meta.promisedAt+180_000)||!!(meta.plannedReady&&!meta.readyAt&&now>meta.plannedReady+180_000);
 return {assignedAt:assigned??null,startedAt:meta.startedAt??null,plannedStart:start,plannedReady:ready,readyAt:meta.readyAt??null,restaurantArrival:arrival,arrivedRestaurantAt:meta.arrivedRestaurantAt??null,pickup,pickedAt:meta.pickedAt??null,delivery,deliveredAt:meta.deliveredAt??null,arrivalAt:meta.arrivedHomeAt??null,enteredAt:meta.enteredHomeAt??null,delayed,problem:meta.problem??(!assigned&&now-created>300_000?'Ищем курьера дольше обычного':null),remainingSeconds:remaining,approachSeconds:approach};
}
