// Public, stateless pilot. No database, environment secrets, paid model or external requests.
// Only client-supplied aggregates are processed; no persistent storage.
type Card = {kind:string;title:string;detail:string;value?:string;fraction?:number;section?:string;explanation?:string;nextStep?:string};
const num=(v:unknown):v is number=>typeof v==="number"&&Number.isFinite(v)&&Math.abs(v)<=1e15;
const str=(v:unknown,n=600):string=>typeof v==="string"?v.trim().slice(0,n):"";
const cash=(n:number)=>new Intl.NumberFormat("ru-RU",{maximumFractionDigits:2}).format(n)+" ₽";
const percent=(n:number)=>new Intl.NumberFormat("ru-RU",{style:"percent",maximumFractionDigits:1}).format(n);
const json=(status:number,body:unknown)=>new Response(JSON.stringify(body),{status,headers:{"Content-Type":"application/json; charset=utf-8","Cache-Control":"no-store"}});
export function analyze(p:any) {
  if(!p||typeof p!=="object"||!["report","question"].includes(p.mode)||!num(p.revenue)||!num(p.days)||p.days<1||p.days>100000||!num(p.refunds)||p.refunds<0) throw Error("invalid");
  const cards:Card[]=[];
  const add=(kind:string,title:string,detail:string,value?:string,fraction?:number)=>{
    if(!detail||cards.length>=30||cards.some(c=>c.kind===kind&&c.title===title))return;
    cards.push({kind,title,detail,...(value!==undefined?{value}:{}),...(fraction!==undefined?{fraction}: {})});
  };
  const revenue=p.revenue as number, gross=revenue+p.refunds;
  const question=str(p.question,1000).toLowerCase().replace(/ё/g,"е");
  const overview=p.mode==="report"||/итог|обзор|общий отчет|главн|расскажи о бизнесе|рекомендац|совет|улучш|риски|находки/.test(question);
  const wants=(r:RegExp)=>overview||r.test(question);
  const profitKnown=num(p.grossProfit);
  const leader= p.leader && typeof p.leader==="object" && num(p.leader.revenue) && p.leader.revenue>0 && str(p.leader.name,120) ? p.leader : null;
  const leaderShare=leader&&gross>0?leader.revenue/gross:null;
  // Detailed section cards are selected by the engine before secondary recommendations.
  const sectionSpecs: [string,string,RegExp,string,string][] = [
    ["months","Динамика по месяцам",/месяц|месяч|динамик|рост|паден/,"Суммы за доступные даты с учётом возвратов. Неполные месяцы могут быть несопоставимы.","Сравните одинаковые календарные периоды; проверьте количество продаж и среднюю сумму."],
    ["days","Динамика по дням",/дн|динамик|дат|аномали/,"Выручка за даты с записями, включая отражённые возвраты. Отсутствие записи не означает нулевые продажи.","Сверьте необычные даты с акциями, закрытиями и возвратами."],
    ["managers","Продажи по менеджерам",/менеджер|сотрудник|кассир|продавец/,"Рейтинг по положительным продажам до возвратов. Прибыль показывается только при полной себестоимости и корректном учёте возвратов.","Сравнивайте сотрудников с учётом смен, ассортимента и количества операций. Выручка не доказывает личную эффективность."],
    ["regions","Продажи по регионам",/регион|город/,"Положительные продажи по указанным регионам до возвратов.","Проверьте различия в ассортименте, ценах и числе торговых точек."],
    ["items","Анализ товаров",/товар|ассортимент|позици|меню/,"Положительные продажи по товарам, доля и количество при наличии. Валовая маржа — только при наличии себестоимости.","Сравните доли, маржу и остатки перед изменением ассортимента."],
    ["categories","Продажи по категориям",/категори/,"Положительные продажи по категориям до возвратов.","Сравните ассортимент, маржинальность и наличие товаров."],
    ["stores","Продажи по точкам",/точк|магазин|филиал/,"Положительные продажи по указанным точкам до возвратов.","Сравните сопоставимые часы работы, площадь и трафик."],
    ["hours","Продажи по часам",/час|пик|загруз/,"Средняя положительная выручка по часам за даты с записями; это не количество посетителей.","Проверьте график работы и наличие почасовых данных."],
    ["weekdays","Продажи по дням недели",/недел|дн/,"Средняя выручка по доступным датам каждого дня недели.","Сравните одинаковое число рабочих дней и режим работы."]
  ];
  const sections=Array.isArray(p.sections)?p.sections.slice(0,9):[];
  for(const [key,title,pattern,explanation,nextStep] of sectionSpecs) {
    if(!wants(pattern))continue;
    const s=sections.find((x:any)=>x?.key===key);
    if(!s||!num(s.count)||s.count<1||!Number.isInteger(s.count)||!num(s.top)||!num(s.total))continue;
    const group=["managers","regions","items","categories","stores"].includes(key);
    const leaderName=str(s.leader,100);
    const detail=(group ? "Позиций: " : "Интервалов: ")+s.count+". Максимум: "+(key==="managers"?"":leaderName+" — ")+cash(s.top)+
        (group ? ". "+(s.profitKnown===true?"Валовая прибыль доступна в подробном разборе.":"Валовая прибыль по группам не подтверждена.") : ".");
    cards.push({kind:"finding",title,detail,section:key,explanation,nextStep,value:group?cash(s.total):cash(s.top)});
  }
  if(overview) {
    const signals:string[]=[];
    if(leaderShare!==null&&leaderShare>=0.4) signals.push("заметная концентрация продаж на одном товаре");
    if(!profitKnown) signals.push("прибыль пока не подтверждена");
    if(p.parsedRows!==undefined&&num(p.sourceRows)&&num(p.parsedRows)&&p.parsedRows<p.sourceRows) signals.push("часть строк не вошла в расчёт");
    add("summary","Главное за период",signals.length?"Стоит обратить внимание: "+signals.join("; ")+".":"Начните с выручки и выявленных закономерностей. Выводы ограничены представленным периодом.",cash(revenue));
  } else if(!question) throw Error("question required");
  if(wants(/выруч|оборот|продаж|доход|заработ|чек|средн|количество/)) {
    if(!overview)add("metric","Выручка за период","Сумма продаж с учётом возвратов по загруженному файлу.",cash(revenue));
    if(num(p.checks)&&p.checks>=0&&num(p.average)&&p.checks>0) add("metric",p.estimated?"Средняя сумма строки":"Средний чек",p.estimated?"Чеки не идентифицированы. Среднее относится к строкам положительных продаж.":"Средняя сумма положительных продаж на чек.",cash(p.average));
    if(num(p.quantity)&&p.quantity>=0) add("metric","Продано единиц","Количество по доступным данным положительных продаж.",new Intl.NumberFormat("ru-RU",{maximumFractionDigits:2}).format(p.quantity));
  }
  if(wants(/прибыл|марж|рентабель|расход|себестоим/)) {
    if(profitKnown) {
      add("metric","Валовая прибыль","Рассчитана по доступной себестоимости. Чистая прибыль требует учёта расходов и налогов.",cash(p.grossProfit));
      if(revenue>0&&Number.isFinite(p.grossProfit/revenue))add("finding","Валовая маржа","Отношение валовой прибыли к выручке.",percent(p.grossProfit/revenue));
    } else add("missing","Прибыль не подтверждена","Нужны полные данные о себестоимости и возвратах; для чистой прибыли также расходы и налоги.");
  }
  if(wants(/товар|позици|ассортимент|меню|популярн/)&&leader&&leaderShare!==null&&leaderShare>=0&&leaderShare<=1.000001) {
    add("finding","Лидер продаж",str(leader.name,120)+" — "+cash(leader.revenue)+" положительных продаж до возвратов.",percent(leaderShare),Math.min(1,leaderShare));
    if(leaderShare>=0.4) {
      add("risk","Зависимость от лидера","Одна позиция даёт не менее 40% положительных продаж. Снижение её спроса может заметно повлиять на выручку.");
      add("action","Усилить ассортимент","Проверьте наличие лидера и протестируйте продвижение альтернативных товаров. Сравните результаты и маржу.");
    }
  } else if(!overview&&/товар|позици|ассортимент|меню|популярн/.test(question))add("missing","Нет данных о товарах","Нужен столбец с наименованиями товаров.");
  if(wants(/возврат|потер/)&&gross>0&&p.refunds>0) {
    add("finding","Возвраты","Доля возвратов от положительных продаж. Причины возвратов неизвестны.",cash(p.refunds),Math.min(1,p.refunds/gross));
    add("action","Проверить возвраты","Сверьте операции и выясните, повторяются ли причины по отдельным товарам.");
  }
  const findings=Array.isArray(p.findings)?p.findings.slice(0,8):[];
  if(overview||/динамик|паден|рост|месяц|сравн|аномали|дн|скид|возврат/.test(question)) {
    for(const f of findings) {
      const title=str(f?.title,120), detail=str(f?.evidence,1400), action=str(f?.action,650);
      if(!title||!detail||/качество исходных|зависимость от ассортимента|валовая маржа|доля возвратов/.test(title.toLowerCase()))continue;
      if(!overview&&!/динамик|нетипичные|скид|выручка за день/i.test(title))continue;
      add(title==="Нетипичные дни"?"risk":"finding",title,detail);
      if(overview&&action)add("action","Проверка: "+title,action);
    }
  }
  const topics=p.topics&&typeof p.topics==="object"?p.topics:{};
  if(!overview) {
    const rules:[RegExp,string,string][]=[
      [/час|пик|загруз/,"hours","Пиковые часы"],
      [/здоров|индекс/,"health","Индекс продаж"],
      [/менеджер|сотрудник|кассир|продавец/,"managers","Менеджеры"],
      [/регион|город/,"regions","Регионы"],
      [/месяц|январ|феврал|март|апрел|июн|июл|август|сентябр|октябр|ноябр|декабр|май/,"months","Выручка по месяцам"],
      [/скид/,"discounts","Скидки"]
    ];
    for(const [pattern,key,title] of rules)if(pattern.test(question)&&str(topics[key],1800))add("finding",title,str(topics[key],1800));
  }
  if(overview) {
    if(num(p.sourceRows)&&num(p.parsedRows)&&p.sourceRows>0&&p.parsedRows>=0&&p.parsedRows<=p.sourceRows) {
      add(p.parsedRows===p.sourceRows?"finding":"risk","Полнота обработки","Обработано "+p.parsedRows+" из "+p.sourceRows+" строк. Это не гарантирует полноту самой выгрузки.",percent(p.parsedRows/p.sourceRows),p.parsedRows/p.sourceRows);
    }
    const limits=Array.isArray(p.limitations)?p.limitations.slice(0,6):[];
    for(let i=0;i<limits.length;i++) {
      const detail=str(limits[i],1000);
      if(detail&&!detail.startsWith("Валовая прибыль не рассчитана"))add("missing","Уточнение "+(i+1),detail);
    }
    add("action","План проверки","Начните с наиболее существенных находок, затем добавьте недостающие данные. Сравнивайте сопоставимые периоды.");
  }
  if(!cards.length)add("summary","Уточните вопрос","Пока могу анализировать показатели загруженного отчёта. Спросите о выручке, товарах, прибыли, динамике или рисках.");
  const targets: Record<string,string> = {"Главное за период":"overview","Выручка за период":"overview","Средняя сумма строки":"overview","Средний чек":"overview","Продано единиц":"items","Валовая прибыль":"profit","Валовая маржа":"profit","Прибыль не подтверждена":"profit","Лидер продаж":"items","Зависимость от лидера":"items","Усилить ассортимент":"items","Возвраты":"refunds","Проверить возвраты":"refunds","Полнота обработки":"quality","Скидочная нагрузка":"discounts","Нетипичные дни":"days","Динамика последних двух недель":"days","Выручка за день с данными":"days","Менеджеры":"managers","Регионы":"regions","Пиковые часы":"hours","Выручка по месяцам":"months","Скидки":"discounts"};
  for(const card of cards) {
    card.section ||= targets[card.title];
    if(card.title.startsWith("Проверка: ")) card.section ||= targets[card.title.slice(10)];
    card.explanation ||= card.kind==="missing"?"Этот вывод показывает ограничение исходной выгрузки. Отсутствующие сведения не заменяются предположениями.":card.kind==="action"?"Это предложение для проверки, а не гарантированный эффект.":card.kind==="risk"?"Сигнал основан на переданных показателях. Причины требуют отдельной проверки.":"Вывод сделан по рассчитанным показателям загруженного файла за его период.";
    card.nextStep ||= card.kind==="missing"?"Добавьте недостающие столбцы и повторите анализ.":card.kind==="action"?"Проверьте результат на сопоставимом периоде.":"Сверьте вывод с доступными показателями и проверьте контекст.";
  }
  const order=["summary","metric","finding","risk","action","missing"];
  cards.sort((a,b)=>order.indexOf(a.kind)-order.indexOf(b.kind));
  return {version:3,mode:"rules",cards};
}

let minute=0,calls=0;
Deno.serve(async(req)=>{
  if(req.method==="GET")return json(200,{version:3,status:"ready",mode:"rules"});
  if(req.method!=="POST")return json(405,{error:"method"});
  const now=Math.floor(Date.now()/60000);
  if(now!==minute){minute=now;calls=0;}
  if(++calls>30)return json(429,{error:"busy"});
  if(!req.headers.get("content-type")?.startsWith("application/json"))return json(415,{error:"type"});
  if(Number(req.headers.get("content-length")||0)>24000)return json(413,{error:"size"});
  try {
    const reader=req.body?.getReader();
    if(!reader)return json(400,{error:"body"});
    const bytes=new Uint8Array(24000);let size=0;
    while(true){const {done,value}=await reader.read();if(done)break;if(size+value.length>bytes.length){await reader.cancel();return json(413,{error:"size"});}bytes.set(value,size);size+=value.length;}
    return json(200,analyze(JSON.parse(new TextDecoder().decode(bytes.subarray(0,size)))));
  }catch{return json(400,{error:"invalid"});}
});
