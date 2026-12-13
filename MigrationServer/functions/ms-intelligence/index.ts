// M.S Lite: isolated Russian-language report assistant; no database or external AI calls.
const KEY_HASH = "8f700497ab8ace75dc93b63f4ecd9e25f68a39453613cde0e3832728d80bfddf";
const model = "ms-lite-rules-v1";
const intents: [string, RegExp][] = [
  ["profit", /прибыл|марж|расход|себестоим|рентабель/],
  ["hours", /час|пиков|загрузк|время работы/],
  ["health", /здоров|индекс/],
  ["managers", /менеджер|продавец|сотрудник|кассир/],
  ["regions", /регион|город/],
  ["months", /месяц|месяц|месяч|по месяц|динамик|сравн|январ|феврал|март|апрел|июн|июл|август|сентябр|октябр|ноябр|декабр|май/],
  ["quantity", /сколько.*(штук|единиц|товар)|количество|продано единиц/],
  ["products", /товар|позици|меню|ассортимент|популярн/],
  ["insights", /совет|рекоменд|улучш|проблем|слаб|что делать|точк.*рост/],
  ["revenue", /выруч|продаж|оборот|чек|скид|возврат|заработ|доход/],
];
const keys = new Set(["profit","hours","health","managers","regions","months","quantity","products","insights","revenue","period"]);
function json(status:number, body:unknown) {
  return new Response(JSON.stringify(body), {status, headers:{"Content-Type":"application/json; charset=utf-8","Cache-Control":"no-store"}});
}
async function authorized(req:Request) {
  const auth=req.headers.get("Authorization") ?? "";
  if(!auth.startsWith("Bearer ") || auth.length > 200) return false;
  const digest=await crypto.subtle.digest("SHA-256",new TextEncoder().encode(auth.slice(7)));
  const hex=Array.from(new Uint8Array(digest), b=>b.toString(16).padStart(2,"0")).join("");
  let diff=0; for(let i=0;i<64;i++) diff |= hex.charCodeAt(i)^KEY_HASH.charCodeAt(i);
  return diff===0;
}
let minute=0, calls=0;
Deno.serve(async(req)=>{
  // No report facts, keys or question are logged.
  if(req.method==="GET") return json(200,{service:"M.S Intelligence Lite",model,status:"ready",generative:false});
  if(req.method!=="POST") return json(405,{error:"method_not_allowed"});
  if(!await authorized(req)) return json(401,{error:"unauthorized"});
  const now=Math.floor(Date.now()/60000);
  if(now!==minute){minute=now;calls=0;}
  if(++calls>30) return json(429,{error:"busy"});
  try {
    const n=Number(req.headers.get("content-length")||"0");
    if(n>48000) return json(413,{error:"request_size"});
    const reader=req.body?.getReader();
    if(!reader) return json(400,{error:"missing_body"});
    const chunks:Uint8Array[]=[]; let total=0;
    while(true){const {done,value}=await reader.read();if(done)break;total+=value.byteLength;
      if(total>48000){await reader.cancel();return json(413,{error:"request_size"});}
      chunks.push(value);
    }
    const data=new Uint8Array(total);let offset=0;
    for(const chunk of chunks){data.set(chunk,offset);offset+=chunk.length;}
    const p=JSON.parse(new TextDecoder().decode(data));
    if(typeof p?.question!=="string"||!p.question.trim()||p.question.length>2000||typeof p.facts!=="string"||p.facts.length>18000)
      return json(400,{error:"invalid_request"});
    const input=JSON.parse(p.facts);
    if(!input||typeof input!=="object"||Array.isArray(input))return json(400,{error:"invalid_facts"});
    const facts:Record<string,string>={};
    for(const [k,v] of Object.entries(input))if(keys.has(k)&&typeof v==="string")facts[k]=v.slice(0,6000);
    const q=p.question.toLowerCase().replace(/ё/g,"е");
    const selected=intents.filter(([_,pattern])=>pattern.test(q)).map(([key])=>key);
    const summary=/итог|общий отчет|обзор|расскажи о бизнесе|что важного/.test(q);
    const topics=summary?["revenue","profit","products","insights"]:selected.slice(0,3);
    const answers=topics.map(key=>facts[key]?.trim()).filter(Boolean);
    const answer=answers.length?answers.join("\n\n"):"Пока я отвечаю по показателям отчёта: выручка, прибыль, товары, менеджеры, регионы, часы, месяцы и рекомендации. Уточните вопрос. Свободный диалог требует отдельной языковой модели.";
    return json(200,{answer,model});
  }catch{return json(400,{error:"invalid_request"});}
});
