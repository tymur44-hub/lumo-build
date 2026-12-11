import assert from "node:assert/strict";
globalThis.Deno={serve:()=>{},env:{get:()=>undefined}};
const {verify}=await import("./index.ts");
// Public test vector from YooMoney's documentation; not a production secret.
const fixture = new URLSearchParams("amount=98.00&codepro=false&currency=643&datetime=2013-12-26T08%3A28%3A34Z&label=ML23045&notification_type=p2p-incoming&operation_id=441361714955017004&sender=41000000000&sha1_hash=ac13833bd6ba9eff1fa9e4bed76f3d6ebb57f6c0&unaccepted=false&withdraw_amount=100.00&sign=a452af731650e2c5b39abcdc7c28dd27db7b3b654c2230ad2c386e64afb98605");
assert(await verify(fixture,"secret123"));
assert(!(await verify(fixture,"incorrect")));
const tampered=new URLSearchParams(fixture);tampered.set("withdraw_amount","1500.00");
assert(!(await verify(tampered,"secret123")));
const duplicate=new URLSearchParams(fixture);duplicate.append("label","another");
assert(!(await verify(duplicate,"secret123")));
console.log("YooMoney signature verification passed");
