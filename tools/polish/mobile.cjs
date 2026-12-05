// Local exported game only. NODE_PATH may point at a separate playwright-core install.
const {chromium} = require('playwright-core');
const fs = require('node:fs');
const path = require('node:path');
const root = path.resolve(__dirname, '../..');
const read = p => JSON.parse(fs.readFileSync(path.join(root,p)));
const [phase, mode = 'proof'] = process.argv.slice(2);
if (!['before','after'].includes(phase)) throw Error('Use before or after');
const port = phase === 'before' ? 8965 : Number(process.env.POLISH_PORT || 8964);
const restaurants = read('world/manifest_parts/restaurants.json');
const housing = read('world/manifest_parts/housing.json');
const unit = housing.homes['ec:4bd2ba'];
const hall = housing.doors.find(d => d.building === 'ec');
const approach = (a,b) => [...a,Math.atan2(a[0]-b[0],a[2]-b[2])];
const view = restaurants.views.bombay;
// Customer-side camera in the simulated Rascal House, aimed at the stocked register.
const rascal = [-229.187,1.57,144.033,-228.448,1.65,149.147];
const street = [view[0]+(view[0]-view[3])*1.4,0.1,view[2]+(view[2]-view[5])*1.4];
const entry = hall.street;
const outside = entry.map((v,i) => i===1 ? 0.1 : v+(v-hall.lobby[i])*1.6);
const scenes = [
 ['apartment',approach(unit.at,unit.at.map((n,i)=>n-unit.face[i]))],
 ['building-entrance',approach(outside,hall.lobby)],
 ['restaurant-entrance',approach(street,restaurants.spots.bombay)],
 ['restaurant-interior',[...restaurants.spots.rascal,3],rascal],
 ['corridor',approach(unit.door,hall.path.at(-2))],
 ['stairs',approach(hall.path[2].map((v,i)=>(v+hall.path[3][i])*0.5),hall.path[3])],
];
const views = read('tools/perf/interior_views.json').map(v=>[v.name,v.at]);
const profiles = mode === 'fps' ? [['ipad-landscape',1180,820]] :
 [['iphone-portrait',402,874],['ipad-landscape',1180,820],['iphone-landscape',874,402],['ipad-portrait',820,1180]];
async function run(){
 const browser = await chromium.launch({channel:'chrome',headless:true,args:['--enable-gpu','--disable-background-timer-throttling']});
 try {
 for (const [label,width,height] of profiles){
 const out = path.join(root,'shots/polish',phase,label);
 fs.mkdirSync(out,{recursive:true});
 const context=await browser.newContext({viewport:{width,height},hasTouch:true,isMobile:true,deviceScaleFactor:1});
 const page=await context.newPage();
 page.on('pageerror',e=>console.error(e.message));
 const cdp=await context.newCDPSession(page);
 for (const [name,at,cam] of (mode==='fps'?views:scenes)){
 if (process.env.POLISH_SCENES && !process.env.POLISH_SCENES.split(',').includes(name)) continue;
 const url='http://127.0.0.1:'+port+'/?notitle&server=off&phone&touch&time=2026-12-02T12:15&inside-at='+at.join(',')+(cam?'&cam='+cam.join(','):'');
 await page.goto(url);
 await page.waitForFunction('window.csuStats?.playable_ms >= 0 && window.csuStats.draw_calls > 0',null,{timeout:90000});
 await page.waitForTimeout(mode==='fps'?2300:1400);
 if(mode==='fps'){
 const samples=[];
 for(let i=0;i<5;i++){await page.waitForTimeout(1020);samples.push(await page.evaluate(()=>({fps:csuStats.fps,p95_ms:csuStats.p95_ms,draws:csuStats.draw_calls})));}
 console.log(JSON.stringify({label,name,samples})); continue;
 }
 await page.screenshot({path:path.join(out,name+'.jpg'),quality:78});
 if(name==='corridor'){
 const touch=(type,touchPoints)=>cdp.send('Input.dispatchTouchEvent',{type,touchPoints});
 const fingers=[{x:width*.16,y:height*.72,id:1},{x:width*.62,y:height*.52,id:2}];
 await touch('touchStart',fingers);
 for(let i=1;i<=8;i++){await touch('touchMove',[{...fingers[0],y:fingers[0].y-i*3},{...fingers[1],x:fingers[1].x+i*4}]);await page.waitForTimeout(32);}
 await touch('touchEnd',[]);
 await page.screenshot({path:path.join(out,'after-drag.jpg'),quality:78});
 }
 console.log(phase,label,name);
 }
 await context.close();
 }
 }finally{await browser.close();}
}
run().catch(e=>{console.error(e);process.exitCode=1});
