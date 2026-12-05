import { createRequire } from 'node:module';
import { readFileSync, mkdirSync } from 'node:fs';
import { join } from 'node:path';

const { chromium } = createRequire(import.meta.url)('playwright');
const [before, after, fixture, folder, only] = process.argv.slice(2);
const scenes = JSON.parse(readFileSync(fixture));
const cameras = { lawn: [7, 5, 10], 'lawn-close': [2.5, 1.7, 3.5], 'lawn-seat': [-.3, 1.5, -3.13], lunch: [-4, 2.7, 5], group: [2.4, 1.6, 3.6] };
mkdirSync(folder, { recursive: true });
const browser = await chromium.launch({ channel: 'chrome', headless: true, args: ['--enable-gpu'] });
try {
  for (const [version, local] of [['before', before], ['after', after]]) {
    const origin = new URL(local).origin;
    const context = await browser.newContext({viewport:{width:1280,height:720}});
    await context.route('**/*', route => new URL(route.request().url()).origin === origin ? route.continue() : route.abort());
    for (const [key, offset] of Object.entries(cameras)) {
      if (only && key !== only) continue;
      const outdoor = key.startsWith('lawn');
      const scene = scenes[key === 'lawn-close' ? 'lawn' : key];
      const page = await context.newPage();
      const errors = [];
      page.on('console', msg => { if (/SCRIPT ERROR|SHADER ERROR|Parse Error/.test(msg.text())) errors.push(msg.text()); });
      await page.addInitScript(unix => {
        const BrowserDate = Date;
        window.Date = class extends BrowserDate {
          constructor(...args) { super(...(args.length ? args : [Math.floor(unix * 1000)])); }
          static now() { return Math.floor(unix * 1000); }
        };
      }, scene.unix);
      // wardrobe2: reproduce the historical noon dining-room view across both builds.
      const pos = key === 'lunch' ? [-31.92, 4.7, 36.17] : scene.p;
      const eye = key === 'lunch' ? [-42.72, 6.6, 30.48] : pos.map((n, i) => n + offset[i]);
      const aim = [pos[0], pos[1] + (key === 'lawn-seat' ? .48 : .95), pos[2]];
      const params = new URLSearchParams({notitle:'',nohud:'',server:'off','econ-offline':'',weather:'off',cam:[...eye,...aim].join(','),fov:'63',at:[eye[0],eye[2]].join(',')});
      if (key === 'lawn-seat') {
        params.set('fov', '34');
        params.set('at', [eye[0] - 2, eye[2] + 1].join(','));
      }
      if (key === 'lunch') {
        params.set('time','2026-12-02T12:15');
        params.set('fov','70');
      }
      if (!outdoor) {
        params.set('inside','');
        params.set('inside-at',[eye[0],pos[1]+.12,eye[2],0].join(','));
      }
      await page.goto(origin + '/?' + params);
      await page.waitForFunction(() => window.csuPlayableAt && window.csuStats, {}, {timeout:90000});
      await page.waitForTimeout(key === 'lunch' ? 12000 : 6500);
      if (errors.length) throw Error(errors.join('\n'));
      await page.screenshot({path:join(folder,version+'-'+key+'.jpg'),type:'jpeg',quality:90});
      await page.close();
      console.log(version, key);
    }
    await context.close();
  }
} finally { await browser.close(); }
