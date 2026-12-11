import assert from "node:assert/strict";
globalThis.Deno={serve:()=>{}};
const {analyze}=await import("./edge-v3.ts");
const input={mode:"report", revenue:900, days:28, refunds:100, checks:5,estimated:true,average:200,sourceRows:6,parsedRows:5,leader:{name:"Тест",revenue:600},findings:[],limitations:[],topics:{},sections:[
{key:"managers",count:2,leader:"Лидер группы",top:600,total:1000,profitKnown:false},
{key:"months",count:3,leader:"апрель",top:500,total:900,profitKnown:false},
{key:"regions",count:2,leader:"Москва",top:600,total:1000,profitKnown:false},
{key:"items",count:3,leader:"Тест",top:600,total:1000,profitKnown:false},
{key:"hours",count:5,leader:"10:00",top:200,total:500,profitKnown:false}
]};
const result=analyze(input);
assert.equal(result.version,3);
for(const key of ["managers","months","regions","items","hours"])assert(result.cards.some(c=>c.section===key));
assert(result.cards.every(c=>c.explanation&&c.nextStep));
assert(result.cards.length<=30);
assert(result.cards.some(c=>c.title==="Продажи по менеджерам"&&c.detail.includes("не подтверждена")));
assert(!result.cards.some(c=>c.title==="Валовая прибыль"));
assert(analyze({...input,mode:"question",question:"Продажи по менеджерам"}).cards.some(c=>c.section==="managers"));
console.log("Intelligence v3 detailed contract passed");
