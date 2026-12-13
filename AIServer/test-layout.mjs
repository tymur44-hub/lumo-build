import assert from "node:assert/strict";
let handler;
globalThis.Deno={env:{get:k=>({"SUPABASE_URL":"https://example.invalid","SUPABASE_ANON_KEY":"synthetic","SUPABASE_SERVICE_ROLE_KEY":"synthetic","MS_AI_CLOUDFLARE_ACCOUNT_ID":"00000000000000000000000000000000","MS_AI_CLOUDFLARE_TOKEN":"synthetic"})[k]||""},serve:fn=>{handler=fn}};
const {validateLayout}=await import("./index.ts");
const valid={name:"Test",width:10,depth:8,assumptions:"Approximate",pieces:[{kind:"desk",name:"Desk",x:-2,z:1,angle:0,scale:1,tint:0}]};
assert.equal(validateLayout(valid,24)?.pieces[0]?.kind,"desk");
assert.equal(validateLayout(JSON.stringify(valid),24)?.width,10);
for(const patch of [{kind:"arbitrary"},{x:99},{z:4},{scale:3},{angle:-1},{tint:6},{x:NaN}]){
 assert.equal(validateLayout({...valid,pieces:[{...valid.pieces[0],...patch}]},24),null);
}
assert.equal(validateLayout({...valid,width:0},24),null);
assert.equal(validateLayout({...valid,pieces:[]},24),null);
assert.equal(validateLayout({...valid,pieces:Array(25).fill(valid.pieces[0])},24),null);
assert.equal(validateLayout("not JSON",24),null);
const denied=await handler(new Request("https://example.invalid",{method:"POST",body:"{}",headers:{"content-type":"application/json"}}));
assert.equal(denied.status,401);
console.log("MS AI layout validation and unauthorized request tests passed");
