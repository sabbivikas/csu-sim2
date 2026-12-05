// Exercise the local exported game through Chrome input. The optional offline inspection view is read-only.
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
import { cpus, totalmem } from 'node:os';
import { resolve } from 'node:path';
import { setTimeout as pause } from 'node:timers/promises';
const { chromium } = createRequire(import.meta.url)('playwright-core');
const base = new URL(process.env.LIFE_BASE || 'http://127.0.0.1:18473/');
assert.equal(base.hostname, '127.0.0.1');
const views = JSON.parse(await readFile(new URL('./views.json', import.meta.url)));
const gameTour = await readFile(new URL('./home-game.json', import.meta.url),'utf8');
for (const view of views) {
  if (view.tour === 'home-game') view.steps = JSON.parse(gameTour.replaceAll('{team}', view.team));
}
const chosen = new Set(process.argv.slice(2));
const out = resolve(process.env.LIFE_OUTPUT || 'shots/life');
await mkdir(out, { recursive: true });
const browser = await chromium.launch({ channel: 'chrome', headless: false, args: [
  '--disable-backgrounding-occluded-windows', '--disable-renderer-backgrounding', '--disable-background-timer-throttling'
] });
const exportedPack = await fetch(new URL('index.pck', base));
assert.ok(exportedPack.ok, 'Could not read the served game package');
const run = { base:base.href, started: new Date().toISOString(), cpu: cpus()[0].model, ramGiB: Math.round(totalmem() / 2**30),
  chrome: browser.version(), pckSha256: createHash('sha256').update(new Uint8Array(await exportedPack.arrayBuffer())).digest('hex'), views: [] };

async function inspect(page) {
  await page.evaluate(() => { window.csuLifeRequest = true; });
  await page.waitForFunction(() => window.csuLife && !window.csuLifeRequest, null, { timeout: 15000 });
  return page.evaluate(() => window.csuLife);
}
async function clickGameButton(page, pattern) {
  const rx = new RegExp(pattern,'i');
  const deadline = Date.now() + 9000;
  let state;
  while (Date.now() < deadline) {
    state = await inspect(page);
    const button = state.controls.find(c => rx.test(c.text));
    if (button) {
      const rect = await page.locator('canvas').first().boundingBox();
      await page.mouse.click(rect.x + rect.width * button.x / state.viewport[0], rect.y + rect.height * button.y / state.viewport[1]);
      await pause(350);
      return;
    }
    await pause(100);
  }
  throw new Error(`Missing button /${pattern}/. Visible: ${state.controls.map(c => c.text).join(', ')}`);
}
// Walk the real character to a reported aisle or a point in the museum. Collision stays enabled.
async function walkTo(page, goal) {
  for (let attempt=0; attempt<55; attempt++) {
    const state = await inspect(page);
    const at = Array.isArray(goal) ? goal : state.components.arenas.positions[goal];
    assert.ok(at, `missing target ${goal}`);
    const dx=at[0]-state.player[0], dz=at[2]-state.player[2];
    if (Math.hypot(dx,dz)<1.25) return;
    const c=Math.cos(state.yaw), s=Math.sin(state.yaw);
    const right=dx*c-dz*s, forward=-dx*s-dz*c;
    const key=Math.abs(right)>Math.abs(forward) ? (right>0?'ArrowRight':'ArrowLeft') : (forward>0?'ArrowUp':'ArrowDown');
    await page.keyboard.down(key);
    await pause(Math.min(1600,Math.max(150,Math.max(Math.abs(right),Math.abs(forward))*360)));
    await page.keyboard.up(key);
    await pause(140);
  }
  throw new Error(`Could not walk to ${JSON.stringify(goal)}`);
}
async function measure(page, cdp, rate) {
  await cdp.send('Emulation.setCPUThrottlingRate', { rate });
  await pause(2500);
  const before = await inspect(page);
  const reading = await page.evaluate(() => new Promise(done => {
    let start, previous;
    const intervals = [], engine = [];
    function frame(t) {
      if (start === undefined) start = t;
      else intervals.push(t-previous);
      previous = t;
      if (intervals.length % 15 === 0) engine.push(window.csuStats?.fps);
      if (t-start < 8000) return requestAnimationFrame(frame);
      const ordered = [...intervals].sort((a,b)=>a-b);
      done({frames: intervals.length, elapsedMs:t-start, fps: +(1000*intervals.length/(t-start)).toFixed(2),
        p95ms: +ordered[Math.floor(ordered.length*.95)].toFixed(2), engineFps: engine,
        drawCalls: window.csuStats.draw_calls, triangles: window.csuStats.primitives});
    }
    requestAnimationFrame(frame);
  }));
  const after = await inspect(page);
  reading.renderedFps = +((after.frame-before.frame)*1e6/(after.ticks_us-before.ticks_us)).toFixed(2);
  return reading;
}
async function runView(v) {
  const ctx = await browser.newContext({ viewport:{width:1280,height:720}, deviceScaleFactor:1 });
  const page = await ctx.newPage();
  const errors = [];
  const row = {name:v.name, time:v.time, shots:[], errors};
  run.views.push(row);
  try {
    await ctx.route('**/*', route => new URL(route.request().url()).origin === base.origin ? route.continue() : route.abort());
    await ctx.routeWebSocket('**/*', ws => ws.close());
    page.on('pageerror', error => errors.push(error.message));
    page.on('console', msg => { if (/SCRIPT ERROR|Parse Error|Could not start downtown life component/.test(msg.text())) errors.push(msg.text()); });
    const url = new URL(base);
    url.search = new URLSearchParams({ 'notitle':'', 'server':'off', 'life-inspect':'', time:v.time, at:v.at.join(','),
      yaw:String(v.look ? Math.atan2(v.at[0]-v.look[0],v.at[1]-v.look[1]) : (v.yaw ?? 0)), ...v.query });
    await page.goto(url.href);
    await page.waitForFunction(()=>window.csuPlayableAt>0,null,{timeout:90000});
    await pause(3500);
    for (const step of v.steps) {
      if (step.walkTo) await walkTo(page,step.walkTo);
      if (step.click) await clickGameButton(page, step.click);
      if (step.key) await page.keyboard.press(step.key);
      if (step.walk) {
        await page.keyboard.down(step.walk);
        await pause(step.ms);
        await page.keyboard.up(step.walk);
      }
      if (step.wait) await pause(step.wait);
      if (step.assert || step.shot) {
        const state = await inspect(page);
        if (step.assert) {
          const value = step.assert.path.split('.').reduce((obj, key) => obj?.[key],state);
          if ('equals' in step.assert) assert.deepEqual(value, step.assert.equals, step.assert.path);
          if ('matches' in step.assert) assert.match(String(value), new RegExp(step.assert.matches), step.assert.path);
          if ('min' in step.assert) assert.ok(value >= step.assert.min, `${step.assert.path}=${value}`);
        }
        if (step.shot) {
          await page.screenshot({path:resolve(out,step.shot+'.jpg'),type:'jpeg',quality:88});
          row.shots.push({name:step.shot,player:state.player,clock:state.clock,components:state.components});
        }
      }
      if (step.fps) {
        const cdp = await ctx.newCDPSession(page);
        for (const rate of [1,4]) row['fps'+rate] = await measure(page,cdp,rate);
        await cdp.send('Emulation.setCPUThrottlingRate',{rate:1});
        await cdp.detach();
      }
    }
    assert.equal(errors.length,0,errors.join('\n'));
  } catch(error) {
    row.error = String(error);
    await page.screenshot({path:resolve(out,v.name+'-failure.jpg')}).catch(()=>{});
    row.lastState = await inspect(page).catch(()=>null);
  } finally { await ctx.close(); }
}
try {
  for (const v of views.filter(v=>!chosen.size || chosen.has(v.name))) {
    await runView(v);
    const r = run.views.at(-1);
    console.log(v.name, r.error || [r.fps1?.fps,r.fps4?.fps].filter(Boolean).join(' / ') || 'passed');
    await writeFile(resolve(out,'chrome.json'), JSON.stringify(run,null,2)+'\n');
  }
} finally { await browser.close(); }
assert.ok(run.views.length>0,'no matching views');
if (run.views.some(r=>r.error || (r.fps1 && (Math.round(Math.min(r.fps1.fps,r.fps1.renderedFps))<60 || Math.min(r.fps4.fps,r.fps4.renderedFps)<30)))) process.exitCode = 1;
