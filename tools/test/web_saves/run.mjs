// Drives the web_saves harness in headless Chromium (run by run.sh). For each case it puts values in localStorage
// the way the three.js game writes them, loads the page, reads the harness's "WEB_SAVES {json}" line, and checks
// what the Godot code read and what it wrote back. The three.js readers at the bottom are copied from
// sabbivikas/csu-sim (branch campus-interiors): src/character.js cleanLook, src/settings.js load, src/school.js.
import { readFileSync } from 'node:fs';
import { createRequire } from 'node:module';

const { chromium } = createRequire(import.meta.url)('playwright');   // a global install (npm i -g playwright) works too

const PAGE = process.argv[2];
const here = new URL('.', import.meta.url).pathname;
const SCHOOL = readFileSync(here + '../school_old_save.json', 'utf8').trim();

// What the three.js editor saves: JSON.stringify(cleanLook(...)), colours as decimal ints.
const OLD_LOOK = { name: 'Zoë K.', body: 'f', top: 'jacket', hair: 'braids', bottom: 'skirt', hat: 'hijab', shoes: 'boots',
  bag: 'backpack', glasses: 'frames', height: 'tall', face: 'angular', facialHair: 'none', lanyard: 'yes',
  hairColor: 0x8e3f26, skin: 0x54372a, topColor: 0x9c2b2b, pants: 0x1c1d21, hatColor: 0x27406b, shoeColor: 0x7a4a2c };
// An early save, before height / face / facial hair / lanyard existed.
const EARLY_LOOK = { name: 'viking', body: 'm', top: 'hoodie', hair: 'pony', bottom: 'shorts', hat: 'cap', shoes: 'hightops',
  bag: 'none', glasses: 'shades', hairColor: 0xd8bb78, skin: 0xf1d3b8, topColor: 0x006747, pants: 0x2c3646, hatColor: 0x006747, shoeColor: 0xe9e6de };
const OLD_SETTINGS = { keys: { forward: 'KeyZ', back: 'KeyS', left: 'KeyQ', right: 'KeyD', sprint: 'ShiftRight', jump: 'Space',
  bike: 'KeyF', callBike: 'KeyB', shoulder: 'KeyA', firstPerson: 'KeyV', map: 'Tab', time: 'KeyT', run: 'KeyG', chat: 'Enter',
  character: 'KeyC', swing: 'KeyR', charge: 'KeyX' }, quality: 'low', showFps: true, northUp: true, leaves: 'off',
  volume: 1, ambient: 0, tags: false, chat: true, doubleJump: true, glider: false, swing: false, wallRun: true, ledgeGrab: false, chargeJump: false };

const CASES = [
  { name: 'saves from the three.js game', store: { 'csu.look': JSON.stringify(OLD_LOOK), 'csu.school.v2': SCHOOL,
      'csu.settings': JSON.stringify(OLD_SETTINGS), 'csu.run': JSON.stringify({ foot: 83.4, any: 61 }), 'csu.home': '1' },
    check(r, after, t) {
      for (const k in OLD_LOOK) t(r.look[k] === OLD_LOOK[k], `look.${k} read (${r.look[k]})`);
      const s = JSON.parse(SCHOOL);
      t(r.school_loaded === true, 'school progress loaded');
      for (const k of ['type', 'subject', 'attended', 'late', 'sga', 'senator']) t(r.school[k] === s[k], `school.${k} read (${r.school[k]})`);
      t(same(r.school.items, s.items), 'school timetable read exactly');
      t(same(r.school.done, s.done) && same(r.school.rec, s.rec), 'school attendance and records read');
      t(r.settings.quality === 'low' && r.settings.showFps === true && r.settings.volume === 1 && r.settings.ambient === 0, 'settings values read');
      t(same(r.settings.keys, OLD_SETTINGS.keys), 'rebound keys read');
      t(r.run.foot === 83.4 && r.run.any === 61, 'Viking Run best times read');
      t(r.home === true, 'home visit read');
      // What the Godot build wrote back must read the same in the three.js game.
      t(same(oldLoadLook(after['csu.look']), OLD_LOOK), 'look written back reads the same in the three.js game');
      const o = oldLoadSchool(after['csu.school.v2']);
      for (const k in s) t(same(o[k], s[k]), `school.${k} written back reads the same in the three.js game` + (same(o[k], s[k]) ? '' : `: ${JSON.stringify(o[k])} vs ${JSON.stringify(s[k])}`));
      const st = oldLoadSettings(after['csu.settings']);
      for (const k in OLD_SETTINGS) t(same(st[k], OLD_SETTINGS[k]), `settings.${k} written back reads the same in the three.js game`);
    } },
  { name: 'an early look save (fewer fields)', store: { 'csu.look': JSON.stringify(EARLY_LOOK) },
    check(r, after, t) {
      for (const k in EARLY_LOOK) t(r.look[k] === EARLY_LOOK[k], `look.${k} read`);
      t(r.look.height === 'medium' && r.look.face === 'oval' && r.look.lanyard === 'no', 'missing fields take defaults');
      t(same(oldLoadLook(after['csu.look']), { ...OLD_DEFAULT, ...EARLY_LOOK }), 'written back reads in the three.js game');
    } },
  { name: 'nothing saved (first visit)', store: {},
    check(r, after, t) {
      t(r.look.body === 'm' && r.look.top === 'hoodie' && r.look.name === '', 'default look');
      t(r.school_loaded === false && r.school.items === null, 'no school progress');
      t(r.settings.quality === 'auto' && r.settings.keys.forward === 'KeyW', 'default settings');
      t(r.home === false && Object.keys(r.run).length === 0, 'no home visit, no run times');
      t(after['csu.school.v2'] === null, 'no school save written before a choice');
    } },
  { name: 'damaged or foreign values', store: { 'csu.look': '{"body":"robot","skin":123,"hair":"long","name":"<b>x</b>"}',
      'csu.school.v2': 'null', 'csu.settings': '{not json', 'csu.run': '[1,2]' },
    check(r, after, t, c) {
      t(r.look.body === 'm' && r.look.skin === OLD_DEFAULT.skin && r.look.hair === 'long', 'bad look values fall back, good ones kept');
      t(r.look.name === oldLoadLook(c.store['csu.look']).name, `name cleaned as the old game does (${r.look.name})`);
      t(r.school_loaded === false, 'school "null" is a fresh start');
      t(r.settings.quality === 'auto', 'broken settings fall back to defaults');
    } },
  { name: 'storage blocked (privacy mode)', block: true, store: {},
    check(r, after, t) {
      t(r.web === true && r.look.body === 'm' && r.school_loaded === false && r.settings.quality === 'auto', 'starts with defaults, no error');
    } },
];

// ---- the three.js game's readers (sabbivikas/csu-sim campus-interiors) ----
const OPTIONS = {
  body: ['m', 'f', 'slim', 'broad'], top: ['hoodie', 'tee', 'jacket', 'coat'], bottom: ['trousers', 'shorts', 'skirt'],
  hat: ['none', 'cap', 'beanie', 'turban', 'hijab'], shoes: ['sneakers', 'hightops', 'boots'], bag: ['none', 'backpack'],
  glasses: ['none', 'shades', 'frames'], hair: ['short', 'long', 'pony', 'buzz', 'wavy', 'curly', 'coily', 'fade', 'bob', 'bun', 'braids', 'locs', 'bald'],
  face: ['oval', 'round', 'angular', 'narrow'], facialHair: ['none', 'beard', 'moustache'], height: ['medium', 'short', 'tall'], lanyard: ['no', 'yes'],
  hairColor: [0x241c18, 0x0e0d0f, 0x4a3324, 0x7d5a3a, 0xb58a4e, 0xd8bb78, 0x8e3f26, 0xbcb7b0, 0x3f7a6a, 0x7a4a8f],
  skin: [0xc99a76, 0xf1d3b8, 0xe0b48f, 0xa9764f, 0x7d5236, 0x54372a, 0x38261f, 0x694332, 0x93684d, 0xb28362, 0xd9ab88, 0xf5dcc8],
  topColor: [0x006747, 0xf2efe7, 0x1e2024, 0x70757d, 0x27406b, 0x9c2b2b, 0xd7a739, 0xc7673c, 0x6a4c8c, 0x7fb1cf, 0xe0a3b6],
  pants: [0x2c3646, 0x1c1d21, 0x6b6f76, 0x7a6a52, 0x3d4f3a], hatColor: [0x1e2024, 0x006747, 0xf2efe7, 0x9c2b2b, 0x27406b, 0xd7a739],
  shoeColor: [0xe9e6de, 0x1c1d21, 0x7a4a2c, 0x9c2b2b, 0x27406b, 0x006747],
};
const KINDS = ['body', 'top', 'hair', 'bottom', 'hat', 'shoes', 'bag', 'glasses', 'height', 'face', 'facialHair', 'lanyard'];
const COLOURS = ['hairColor', 'skin', 'topColor', 'pants', 'hatColor', 'shoeColor'];
const OLD_DEFAULT = { name: '', ...Object.fromEntries([...KINDS, ...COLOURS].map((k) => [k, OPTIONS[k][0]])) };
function oldLoadLook(text) {
  let o; try { o = JSON.parse(text); } catch { return { ...OLD_DEFAULT }; }
  o = o && typeof o === 'object' ? o : {}; const out = { ...OLD_DEFAULT };
  for (const k of [...KINDS, ...COLOURS]) if (OPTIONS[k].includes(o[k])) out[k] = o[k];
  if (typeof o.name === 'string') out.name = o.name.replace(/[^\p{L}\p{N} _.-]/gu, '').trim().slice(0, 16);
  return out;
}
function oldLoadSchool(text) {
  let st = { type: null, subject: null, items: null, done: {}, attended: 0, late: 0, sga: 0, rec: {}, senator: false };
  try { const raw = JSON.parse(text); if (raw && typeof raw === 'object') st = { ...st, ...raw }; } catch { /* fresh */ }
  return st;
}
function oldLoadSettings(text) {
  let saved = {}; try { saved = JSON.parse(text) || {}; } catch { /* defaults */ }
  const out = { keys: {} };
  for (const k in OLD_SETTINGS) if (k !== 'keys' && typeof saved[k] === typeof OLD_SETTINGS[k]) out[k] = saved[k];
  for (const id in OLD_SETTINGS.keys) if (typeof saved.keys?.[id] === 'string') out.keys[id] = saved.keys[id];
  return out;
}
function same(a, b) {
  if (a === b) return true;
  if (typeof a !== 'object' || typeof b !== 'object' || !a || !b || Array.isArray(a) !== Array.isArray(b)) return false;
  const ka = Object.keys(a), kb = Object.keys(b);
  return ka.length === kb.length && ka.every((k) => same(a[k], b[k]));
}

// ---- run ----
const browser = await chromium.launch(process.env.CHROME_CHANNEL ? { channel: process.env.CHROME_CHANNEL } : {}); // wardrobe2: test the installed browser on this Mac
let failed = 0, passed = 0;
for (const c of CASES) {
  const page = await (await browser.newContext()).newPage();
  const logs = [];
  page.on('console', (m) => logs.push(m.text()));
  page.on('pageerror', (e) => logs.push('PAGE ERROR ' + e.message));
  await page.addInitScript(({ store, block }) => {
    if (sessionStorage.getItem('seeded')) return;
    if (block) { Object.defineProperty(window, 'localStorage', { get() { throw new DOMException('blocked', 'SecurityError'); } }); return; }
    localStorage.clear();
    for (const [k, v] of Object.entries(store)) localStorage.setItem(k, v);
  }, { store: c.store, block: !!c.block });
  await page.goto(PAGE);
  let line;
  for (let i = 0; i < 300 && !line; i++) { line = logs.find((l) => l.startsWith('WEB_SAVES ')); if (!line) await page.waitForTimeout(100); }
  console.log(`\n# ${c.name}`);
  if (!line) { failed++; console.log('FAIL harness printed nothing\n' + logs.join('\n')); await page.close(); continue; }
  const r = JSON.parse(line.slice(10));
  const after = c.block ? {} : await page.evaluate(() => Object.fromEntries(['csu.look', 'csu.school.v2', 'csu.settings', 'csu.run', 'csu.home'].map((k) => [k, localStorage.getItem(k)])));
  for (const l of logs) if (/ERROR|SCRIPT ERROR/.test(l)) { failed++; console.log('FAIL console: ' + l); }
  c.check(r, after, (ok, what) => { if (ok) passed++; else failed++; console.log((ok ? 'ok   ' : 'FAIL ') + what); }, c);
  await page.close();
}
await browser.close();
console.log(`\n${passed} passed, ${failed} failed`);
process.exit(failed ? 1 : 0);
