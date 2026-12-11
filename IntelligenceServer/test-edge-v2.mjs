import assert from "node:assert/strict";
globalThis.Deno = { serve: () => {} };
const { analyze } = await import("./edge-v2.ts");
const input = { mode:"report", revenue:900, days:28, refunds:100, checks:5,
  estimated:true, average:200, sourceRows:6, parsedRows:5, leader:{name:"Тест",revenue:600},
  findings:[], limitations:[], topics:{} };
const output = analyze(input);
assert.equal(output.version, 2);
assert.equal(output.mode, "rules");
assert(output.cards.some(c => c.kind === "summary"));
assert(output.cards.some(c => c.kind === "risk" && c.title === "Зависимость от лидера"));
assert(output.cards.some(c => c.kind === "missing" && c.title === "Прибыль не подтверждена"));
assert(output.cards.some(c => c.title === "Лидер продаж" && c.fraction === 0.6));
assert(output.cards.some(c => c.title === "Полнота обработки" && c.fraction === 5/6));
assert(!output.cards.some(c => c.title === "Валовая прибыль"));
assert.equal(new Set(output.cards.map(c => c.kind + ":" + c.title)).size, output.cards.length);
assert(output.cards.every(c => c.fraction === undefined || c.fraction >= 0 && c.fraction <= 1));
const response = analyze({...input, mode:"question", question:"Какая прибыль?"});
assert(response.cards.some(c => c.kind === "missing"));
assert(!response.cards.some(c => c.title === "Главное за период"));
assert.throws(() => analyze({...input, revenue:Infinity}));
console.log("Intelligence v2 contract passed");
