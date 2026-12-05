// Run from the food worktree. See docs/codex/food-performance.md for setup.
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { mkdir, rename, writeFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
import { cpus, release, platform } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const { chromium } = createRequire(import.meta.url)('playwright-core');
const root = fileURLToPath(new URL('../../', import.meta.url));
const base = new URL(process.argv[2] ?? 'http://127.0.0.1:18462/');
if (base.protocol !== 'http:' || base.hostname !== '127.0.0.1' || !base.pathname.endsWith('/')) {
  throw new Error('Supply the loopback HTTP directory URL for the food export.');
}
const label = process.argv[3] ?? 'food';
if (!/^[a-z0-9][a-z0-9_-]*$/.test(label)) throw new Error('Invalid run directory name');
const output = join(root, 'shots/codex', label);

// Read the real game catalog through Godot so changes in counts, names and coordinates carry through.
const lines = execFileSync('godot', ['--headless', '--path', root, '--script', 'res://tools/food/bench_views.gd'],
  { encoding: 'utf8' }).split('\n');
const anchors = JSON.parse(lines.find(line => line.startsWith('BENCH_VIEWS ')).slice('BENCH_VIEWS '.length));
const titles = { starbucks: 'Starbucks', chick_fil_a: 'Chick-fil-A', viking_express: 'Viking Express' };
const cases = anchors.map(anchor => {
  const { venue, camera, chunk, floor, streetfront, spawn } = anchor;
  const station = /^market_(\d+)$/.exec(venue);
  const name = station ? 'Viking Marketplace station ' + (Number(station[1]) + 1) : titles[venue] ?? venue;
  const id = venue.normalize('NFKD').replace(/\p{M}/gu, '').toLowerCase().replace(/[^a-z0-9]+/g, '_').replace(/_$/, '');
  return { id, name, camera, chunk, floor, streetfront, spawn };
});
// Two wider views also capture the diners, seating and serving area at lunch.
cases.unshift(
  { id: 'viking_marketplace', name: 'Viking Marketplace (dining room)', camera: [-42.72, 6.6, 30.48, -31.92, 5.6, 36.17],
    chunk: 'in_SC_hall', floor: 4.7, streetfront: false },
  // Across the front booth, looking toward the seated guest and their plate.
  { id: 'yourstruly', name: 'Yours Truly (occupied booth)', camera: [-717.251, 1.62, 223.622, -715.258, 0.95, 221.09],
    chunk: 'in_R_yourstruly', floor: 0.1, streetfront: false },
);
if (new Set(cases.map(c => c.id)).size !== cases.length) throw new Error('Duplicate screenshot names');
const selection = process.argv.slice(4);
// A lower supplemental camera reads the deli menu beneath the station's horizontal glass rail.
if (selection.includes('market_3_menu')) {
  const deli = cases.find(c => c.id === 'market_3');
  const camera = [...deli.camera];
  camera[1] = deli.floor + 1.08;
  cases.push({ ...deli, id: 'market_3_menu', name: deli.name + ' (menu detail)', camera });
}
const selected = cases.filter(c => !selection.length || selection.includes(c.id));
if (selection.some(id => !cases.some(c => c.id === id))) throw new Error('Unknown venue in selection');
const viewport = { width: 1280, height: 720 };
const time = '2026-12-02T12:15';
const settleMs = 12000;
const sampleMs = 10000;
async function hashAsset(path) {
  const response = await fetch(new URL(path, base), { redirect: 'error' });
  if (!response.ok) throw new Error(path + ' HTTP ' + response.status);
  return createHash('sha256').update(Buffer.from(await response.arrayBuffer())).digest('hex');
}

async function measure(browser, venue) {
  const context = await browser.newContext({ viewport, deviceScaleFactor: 1, serviceWorkers: 'block' });
  try {
    await context.route('**/*', route => {
      const url = new URL(route.request().url());
      return url.origin === base.origin ? route.continue() : route.abort();
    });
    await context.routeWebSocket('**/*', socket => socket.close());
    const page = await context.newPage();
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    page.on('console', message => {
      if (/SCRIPT ERROR|Parse Error|Failed loading resource/.test(message.text())) errors.push(message.text());
    });
    const { camera, floor, chunk } = venue;
    const [x, z] = venue.spawn ?? [camera[0], camera[2]];
    const url = new URL(base);
    url.search = new URLSearchParams({
      server: 'off', time, notitle: '', cam: camera.join(','), fov: '70',
      ...(venue.streetfront ? { at: [x, z].join(',') }
        : { 'inside-at': [x, floor, z, 0].join(',') }),
    });
    const chunkPath = 'chunks/' + chunk + '.pck';
    const chunkUrl = new URL(chunkPath, base).href;
    const gotChunk = chunk && page.waitForResponse(r => r.url() === chunkUrl && r.ok(), { timeout: 90000 });
    await Promise.all([
      gotChunk,
      page.goto(url.href, { waitUntil: 'domcontentloaded', timeout: 90000 }),
    ]);
    await page.waitForFunction(() => window.csuPlayableAt > 0 && window.csuStats?.draw_calls > 0,
      null, { timeout: 90000 });
    await page.waitForTimeout(settleMs);
    const sample = await page.evaluate(ms => new Promise((resolve, reject) => {
      const timeout = setTimeout(() => reject(new Error('Chrome frame sample timed out')), ms + 20000);
      const intervals = [];
      const engineSamples = [];
      let start, last, nextEngineSample;
      function frame(t) {
        if (last !== undefined) intervals.push(t - last);
        else {
          start = t;
          nextEngineSample = t + 1000;
        }
        if (t >= nextEngineSample) {
          engineSamples.push(window.csuStats.fps);
          nextEngineSample += 1000;
        }
        last = t;
        if (t - start < ms) return requestAnimationFrame(frame);
        clearTimeout(timeout);
        intervals.sort((a, b) => a - b);
        const stats = window.csuStats;
        resolve({
          frames: intervals.length, elapsedMs: +(t - start).toFixed(1),
          fps: +(intervals.length * 1000 / (t - start)).toFixed(2),
          p95Ms: +intervals[Math.ceil(intervals.length * 0.95) - 1].toFixed(2),
          worstMs: +intervals.at(-1).toFixed(2),
          engineSamples, engineMeanFps: +(engineSamples.reduce((sum, fps) => sum + fps, 0) / engineSamples.length).toFixed(1),
          engineFps: stats.fps, draws: stats.draw_calls, primitives: stats.primitives,
          renderer: stats.renderer, online: stats.net?.online, visibility: document.visibilityState,
        });
      }
      requestAnimationFrame(frame);
    }), sampleMs);
    if (errors.length || sample.online !== false || sample.visibility !== 'visible' || sample.draws <= 0) {
      throw new Error(JSON.stringify({ errors, sample }));
    }
    await page.screenshot({ path: join(output, venue.id + '.jpg'), type: 'jpeg', quality: 88, timeout: 15000 });
    return { ...venue, ...sample, chunkSha256: chunk ? await hashAsset(chunkPath) : null };
  } finally {
    await context.close();
  }
}

await mkdir(join(root, 'shots/codex'), { recursive: true });
await mkdir(output);  // Keep every run together and protect earlier measurements.
const browser = await chromium.launch({
  channel: 'chrome', headless: false,
  args: ['--disable-backgrounding-occluded-windows', '--disable-renderer-backgrounding', '--disable-background-timer-throttling'],
});
try {
  const run = {
    startedUtc: new Date().toISOString(), chrome: browser.version(), cpu: cpus()[0].model,
    os: platform() + ' ' + release(), time, viewport, settleMs, sampleMs,
    indexPckSha256: await hashAsset('index.pck'), requested: selected.map(c => c.id), cases: [], errors: [],
    complete: false,
  };
  async function save() {
    const file = join(output, 'results.json');
    await writeFile(file + '.tmp', JSON.stringify(run, null, 2) + '\n');
    await rename(file + '.tmp', file);
  }
  await save();
  for (const venue of selected) {
    try {
      const row = await measure(browser, venue);
      run.cases.push(row);
      console.log(venue.name, row.fps, 'FPS', row.p95Ms, 'ms p95');
    } catch (error) {
      run.errors.push({ id: venue.id, error: error.message });
      console.error(venue.name, error.message);
    }
    await save();
  }
  if (await hashAsset('index.pck') !== run.indexPckSha256) throw new Error('Export changed during run');
  run.complete = run.errors.length === 0;
  await save();
  if (!run.complete) process.exitCode = 1;
} finally {
  await browser.close();
}
