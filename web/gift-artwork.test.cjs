const {chromium}=require('playwright'),fs=require('node:fs'),assert=require('node:assert/strict');
const dir=process.argv[2]||'native-work';
const android=fs.readFileSync(dir+'/GiftsUi.kt','utf8'),ios=fs.readFileSync(dir+'/Gifts.swift','utf8');
const cssIn=s=>s.match(/body\{display:grid;place-items:center\}body>svg\{[^}]+\}/)?.[0];
assert(cssIn(android)&&cssIn(ios));
(async()=>{const browser=await chromium.launch({executablePath:process.env.CHROMIUM_EXECUTABLE||undefined,headless:true,args:['--no-sandbox']});
for(const [platform,source] of [['Android',android],['iPhone',ios]])for(const id of ['aurora_star','vicesun']){
 const page=await browser.newPage({viewport:{width:160,height:160}});
 const svg=fs.readFileSync(dir+'/'+id+'.svg','utf8');
 await page.setContent('<!doctype html><meta name="viewport" content="width=device-width,initial-scale=1"><meta http-equiv="Content-Security-Policy" content="default-src \'none\'; style-src \'unsafe-inline\'; img-src data:"><style>html,body{width:100%;height:100%;margin:0;overflow:hidden}'+cssIn(source)+'</style>'+svg);
 for(const side of [104,160,230,320]){
  await page.setViewportSize({width:side,height:side});
  const result=await page.locator('svg').evaluate(s=>({w:s.getBoundingClientRect().width,h:s.getBoundingClientRect().height,viewBox:s.getAttribute('viewBox'),animation:s.getAnimations({subtree:true}).length}));
  assert(Math.abs(result.w-side)<1&&Math.abs(result.h-side)<1&&result.animation>0&&result.viewBox==='0 0 800 800',JSON.stringify(result));console.log(platform,id,side,result.animation);
 }
 await page.close();
}
await browser.close();console.log('PASS: new gift art scales across thumbnail and detail sizes; CSS animations present')})().catch(e=>{console.error(e);process.exit(1)});
