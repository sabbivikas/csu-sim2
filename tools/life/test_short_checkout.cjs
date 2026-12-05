// Run against a local Web export. Each case drives the staffed Browns counter with a new offline account.
const assert = require('node:assert/strict');
const {mkdir} = require('node:fs/promises');
const path = require('node:path');
const {chromium} = require('playwright-core');

async function verify(browser, base, width, height, touch) {
  const device = width < 1000 ? 'iPhone; CPU iPhone OS 18_7' : 'iPad; CPU OS 18_7';
  const ctx = await browser.newContext({viewport:{width,height},screen:{width,height},deviceScaleFactor:1,
    hasTouch:true,isMobile:true,userAgent:'Mozilla/5.0 ('+device+' like Mac OS X) AppleWebKit/605.1.15 Version/26.5 Mobile/15E148 Safari/604.1'});
  const dir = path.resolve("shots/life/short-checkout");
  await mkdir(dir,{recursive:true});
  const page = await ctx.newPage();
  try {
    const errors = [];
    page.on('pageerror',e=>errors.push(e.message));
    page.on('console',m=>{if (/SCRIPT ERROR|Parse Error/.test(m.text())) errors.push(m.text());});
    await ctx.route('**/*',route=>new URL(route.request().url()).origin === base.origin ? route.continue() : route.abort());
    const url = new URL('index.html',base);
    url.search = new URLSearchParams({at:'-1968,-294',time:'2026-12-06T13:00',server:'off',notitle:'','life-inspect':''});
    await page.goto(url.href);
    await page.bringToFront();
    await page.waitForFunction(()=>window.csuPlayableAt>0,null,{timeout:90000});
    await page.waitForTimeout(3500);

    async function inspect() {
      await page.evaluate(()=>{window.csuLifeRequest=true;});
      await page.waitForFunction(()=>!window.csuLifeRequest && window.csuLife);
      return page.evaluate(()=>window.csuLife);
    }

    async function click(pattern) {
      const end = Date.now()+15000;
      let state;
      do {
        state = await inspect();
        const button = state.controls.find(b=>pattern.test(b.text));
        if (!button) continue;
        const rect = await page.locator('canvas').boundingBox();
        const x = rect.x + button.x * rect.width/state.viewport[0];
        const y = rect.y + button.y * rect.height/state.viewport[1];
        if (touch) await page.touchscreen.tap(x,y);
        else await page.evaluate(async ([clientX,clientY])=>{
          const canvas=document.querySelector('canvas');
          canvas.focus();
          const opts={view:window,bubbles:true,cancelable:true,button:0,clientX,clientY};
          canvas.dispatchEvent(new MouseEvent('mousedown',{...opts,buttons:1}));
          await new Promise(done=>setTimeout(done,100));
          canvas.dispatchEvent(new MouseEvent('mouseup',{...opts,buttons:0}));
        },[x,y]);
        await page.waitForTimeout(350);
        return;
      } while (Date.now()<end);
      throw Error('Missing '+pattern+' in '+state.controls.map(b=>b.text).join(', '));
    }

    await click(/^Join ticket line$/);
    await click(/^Talk to Drew Ellis$/);
    const before = (await inspect()).components.purchases;
    assert.equal(before.channel,'counter');
    assert.equal(before.completed,0);
    const prefix = path.join(dir,width+'x'+height+(touch?'-tap':''));
    await page.screenshot({path:prefix+'-prices.jpg',quality:90});
    await click(/^Upper endzone.*\$70\.00/);
    const after = (await inspect()).components.purchases;
    assert.equal(after.completed,1);
    assert.equal(after.section,'upper_endzone');
    assert.equal(after.balance_cents,before.balance_cents-7000);
    assert.match(after.message,/Paid \$70\.00/);
    await page.screenshot({path:prefix+'-receipt.jpg',quality:90});
    await click(/^Close$/);
    assert.equal((await inspect()).components.purchases.open,false);
    assert.deepEqual(errors,[]);
    console.log('PASS',width+'×'+height,touch?'touchscreen tap':'simulator mouse events',before.balance_cents,'→',after.balance_cents,after.section);
  } catch (error) {
    await page.screenshot({path:path.join(dir,width+'x'+height+'-failure.jpg')});
    throw error;
  } finally {await ctx.close();}
}

(async()=>{
  const base = new URL(process.argv[2]);
  assert.equal(base.hostname,'127.0.0.1');
  const browser = await chromium.launch({channel:'chrome',headless:false,args:['--disable-renderer-backgrounding','--disable-backgrounding-occluded-windows']});
  try {
    await verify(browser,base,1180,688,false);
    await verify(browser,base,874,292,false);
    await verify(browser,base,874,292,true);
  } finally {await browser.close();}
})().catch(error=>{console.error(error);process.exitCode=1;});
