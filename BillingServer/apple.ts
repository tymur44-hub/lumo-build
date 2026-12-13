// Production only; sandbox entitlements must never unlock production.
const products: Record<string,string> = {"msreport.start.monthly":"Start","msreport.business.monthly":"Business","msreport.pro.monthly":"Pro"};
const env=(key:string)=>Deno.env.get(key)||"";
export const appleReady=()=>["MS_APPLE_ISSUER_ID","MS_APPLE_KEY_ID","MS_APPLE_PRIVATE_KEY","MS_APPLE_ROOT_CERTS_BASE64","MS_APPLE_BUNDLE_ID","MS_APPLE_APP_ID"].every(k=>!!env(k))&&env("MS_APPLE_ENVIRONMENT")==="Production"&&/^\d+$/.test(env("MS_APPLE_APP_ID"));
export async function appleStatus(transactionID:string,userID:string){
 if(!appleReady()||!/^\d{1,32}$/.test(transactionID))throw Error("apple_config");
 const {AppStoreServerAPIClient,SignedDataVerifier,Environment}=await import("npm:@apple/app-store-server-library@2.0.0");
 const {Buffer}=await import("node:buffer");
 const bundle=env("MS_APPLE_BUNDLE_ID");
 const client=new AppStoreServerAPIClient(env("MS_APPLE_PRIVATE_KEY").replace(/\\n/g,"\n"),env("MS_APPLE_KEY_ID"),env("MS_APPLE_ISSUER_ID"),bundle,Environment.PRODUCTION);
 const verifier=new SignedDataVerifier(env("MS_APPLE_ROOT_CERTS_BASE64").split(",").map(x=>Buffer.from(x.trim(),"base64")),true,Environment.PRODUCTION,bundle,Number(env("MS_APPLE_APP_ID")));
 const result=await client.getAllSubscriptionStatuses(transactionID);
 let selected:{plan:string,expires:number,original:string}|null=null;
 const rank:Record<string,number>={Start:1,Business:2,Pro:3};
 for(const group of result.data??[])for(const item of group.lastTransactions??[]){
  if(!item.signedTransactionInfo)continue;
  const t=await verifier.verifyAndDecodeTransaction(item.signedTransactionInfo);
  if(t.appAccountToken?.toLowerCase()!==userID.toLowerCase()||!t.originalTransactionId||!t.productId||!products[t.productId])continue;
  if(item.status!==1||t.revocationDate||!t.expiresDate||t.expiresDate<=Date.now())continue;
  const candidate={plan:products[t.productId],expires:t.expiresDate/1000,original:t.originalTransactionId};
  if(!selected||rank[candidate.plan]>rank[selected.plan]||(candidate.plan===selected.plan&&candidate.expires>selected.expires))selected=candidate;
 }
 return selected;
}
