import { pg,ensureBucket,documents } from "./adapter.ts";
const tables={
 velo_workspace:["id","admin"],velo_couriers:["user_id","alias","vehicle","status","online","created"],
 velo_applications:["user_id","full_name","phone","city","adult","consent","document_key","selfie_key","checks","status","reason","created","updated"],
 velo_orders:["id","order_key","customer","payload","mode","offset","speed","stage_limit","courier","cancelled","complete","review","created","updated"],
 velo_events:["id","order_id","detail","created"],velo_delivery_zones:["zone_id","enabled","updated"],velo_live_tracking:["order_id","courier","point","accuracy","heading","recorded","route","route_updated"],
 velo_order_messages:["id","order_id","channel","sender","text","created"],velo_native_codes:["hash","user_id","challenge","role","expires","used"],velo_native_sessions:["hash","user_id","role","expires"]
} as const;
export async function migrationStatus(){const rows=await pg.unsafe("select id from velo.velo_migration_ledger where id in ('fresh-start-v1','d1-v1')");return rows.length>0}
export async function migrate(input:any){
 if(await migrationStatus())return;
 await ensureBucket();
 if(!input||typeof input.rows!=="object"||!Array.isArray(input.files))throw Error("Invalid migration");
 const documentsExpected=new Set<string>();
 for(const [table,cols] of Object.entries(tables)){
  const rows=input.rows[table];if(!Array.isArray(rows)||rows.length>10000)throw Error("Invalid table snapshot");
  for(const row of rows){if(!row||Object.keys(row).length!==cols.length||!cols.every(k=>Object.hasOwn(row,k)))throw Error("Invalid row shape");if(table==="velo_applications")for(const k of ["document_key","selfie_key"])if(row[k])documentsExpected.add(row[k])}
 }
 if(input.files.length!==documentsExpected.size)throw Error("Missing document");
 const seen=new Set<string>();
 for(const file of input.files){if(!documentsExpected.has(file.path)||seen.has(file.path)||typeof file.data!=="string"||file.data.length>4100000)throw Error("Invalid document transfer");seen.add(file.path);const data=Uint8Array.from(atob(file.data),c=>c.charCodeAt(0));await documents.put(file.path,data)}
 await pg.begin(async tx=>{
  await tx.unsafe("select pg_advisory_xact_lock(73572501)");
  if((await tx.unsafe("select id from velo.velo_migration_ledger where id='d1-v1'")).length)return;
  const counts:Record<string,number>={};
  for(const [table,cols] of Object.entries(tables)){
   const existing=await tx.unsafe("select count(*)::integer as n from velo."+table);
   if(existing[0].n!==0)throw Error("Target is not empty");
   const rows=input.rows[table];counts[table]=rows.length;
   for(let i=0;i<rows.length;i+=100){
    const part=rows.slice(i,i+100);
    const values=part.flatMap((r:any)=>cols.map(c=>r[c]));
    const names=cols.map(c=>'"'+c+'"').join(",");
    const placeholders=part.map((_:any,j:number)=>"("+cols.map((_,k)=>"$"+(j*cols.length+k+1)).join(",")+")").join(",");
    await tx.unsafe("insert into velo."+table+"("+names+") values "+placeholders,values);
   }
  }
  for(const t of ["velo_orders","velo_events","velo_order_messages"]){
   await tx.unsafe("select setval(pg_get_serial_sequence('velo."+t+"','id'), greatest(coalesce(max(id),1),1), count(*)>0) from velo."+t);
  }
  await tx.unsafe("insert into velo.velo_migration_ledger(id,completed_at,counts) values('d1-v1',$1,$2::jsonb)",[Date.now(),JSON.stringify(counts)]);
 });
}


