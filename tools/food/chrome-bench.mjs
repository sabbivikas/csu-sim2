// Run from the food worktree. See docs/codex/food-performance.md for setup.
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { mkdir, readFile, rename, writeFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
import { arch, cpus, release, platform, totalmem } from 'node:os';
import { basename, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const { chromium } = createRequire(import.meta.url)('playwright-core');
const root = fileURLToPath(new URL('../../', import.meta.url));
const base = new URL(process.argv[2] ?? 'http://127.0.0.1:18462/');
if (base.protocol !== 'http:' || base.hostname !== '127.0.0.1' || !base.pathname.endsWith('/')) {
  throw new Error('Supply the loopback HTTP directory URL for the food export.');
}
const label = process.argv[3] ?? 'food';
if (!/^[a-z0-9][a-z0-9_-]*$/.test(label)) throw new Error('Invalid run directory name');
const options = process.argv.slice(4);
const paired = options.includes('--paired');
const evening = options.includes('--evening');
const clockOption = options.find(arg => arg.startsWith('--time='));
if (clockOption && (evening || !/^--time=(?:[01][0-9]|2[0-3]):[0-5][0-9]$/.test(clockOption))) {
  throw new Error('Use one Cleveland clock time as --time=HH:MM or --evening');
}
const clock = clockOption?.slice('--time='.length) ?? (evening ? '18:00' : '12:15');
const time = '2026-12-02T' + clock;
const captureUnix = Date.parse(time + ':00-05:00') / 1000;
const outputRoot = join(root, paired ? 'shots/codex/food' : 'shots/codex');
const output = join(outputRoot, label);

// Read the real game catalog through Godot so changes in counts, names and coordinates carry through.
async function loadAnchors() {
  if (process.env.FOOD_BENCH_ANCHORS) {
    return JSON.parse(await readFile(process.env.FOOD_BENCH_ANCHORS, 'utf8'));
  }
  const args = ['--headless', '--path', root, '--script', 'res://tools/food/bench_views.gd'];
  if (evening || clockOption) args.push('--', '--at-unix=' + captureUnix);
  const lines = execFileSync('godot', args,
    { encoding: 'utf8' }).split('\n');
  const line = lines.find(line => line.startsWith('BENCH_VIEWS '));
  if (!line) throw new Error('Godot did not return the food counter anchors');
  return JSON.parse(line.slice('BENCH_VIEWS '.length));
}
const anchors = await loadAnchors();
if (anchors.some(anchor => (evening || clockOption || anchor.capture_unix !== undefined) && anchor.capture_unix !== captureUnix)) {
  throw new Error('The availability metadata and Chrome capture clocks differ.');
}
function openAtCapture(anchor) {
  if (typeof anchor.open_at_capture === 'boolean') return anchor.open_at_capture;
  if (evening || clockOption) throw new Error('The selected clock needs matching capture-time availability');
  return anchor.open_at_lunch;
}
const closedPacks = new Set(anchors.filter(anchor => openAtCapture(anchor) === false).map(anchor => anchor.menu_pack));
const titles = { starbucks: 'Starbucks', chick_fil_a: 'Chick-fil-A', viking_express: 'Viking Express' };
const cases = anchors.map(anchor => {
  const { venue, camera, chunk, floor, streetfront, spawn } = anchor;
  const station = /^market_(\d+)$/.exec(venue);
  const name = station ? 'Viking Marketplace station ' + (Number(station[1]) + 1) : titles[venue] ?? venue;
  const id = venue.normalize('NFKD').replace(/\p{M}/gu, '').toLowerCase().replace(/[^a-z0-9]+/g, '_').replace(/_$/, '');
  const view = { id, name, camera, chunk, floor, streetfront, spawn, openAtLunch: anchor.open_at_lunch, openAtCapture: openAtCapture(anchor) };
  // Closed counters are room-only views. Keep the camera and let the game decide what to stream.
  if (view.openAtCapture === false) return { ...view, roomMenus: [], closedMenuPack: anchor.menu_pack };
  return { ...view, detail: anchor.detail, menuPack: anchor.menu_pack };
});
function roomMenus(ids) {
  return ids.flatMap(id => {
    const counter = cases.find(view => view.id === id);
    if (!counter) throw new Error('Unknown counter in dining room: ' + id);
    return counter.openAtCapture === false ? [] : [counter.menuPack];
  });
}
// Two wider views also capture the diners, seating and serving area at lunch.
cases.unshift(
  { id: 'viking_marketplace', name: 'Viking Marketplace (dining room)', camera: [-42.72, 6.6, 30.48, -31.92, 5.6, 36.17],
    chunk: 'in_SC_hall', floor: 4.7, streetfront: false,
    roomMenus: roomMenus(['market_0', 'market_1', 'market_2', 'market_3']) },
  // Across the front booth, looking toward the seated guest and their plate.
  { id: 'yourstruly', name: 'Yours Truly (occupied booth)', camera: [-717.251, 1.62, 223.622, -715.258, 0.95, 221.09],
    chunk: 'in_R_yourstruly', floor: 0.1, streetfront: false,
    roomMenus: roomMenus(['yours_truly']) },
);
if (new Set(cases.map(c => c.id)).size !== cases.length) throw new Error('Duplicate screenshot names');
const quick = options.includes('--quick');
const profiling = options.includes('--profile');
const disable = options.find(option => option.startsWith('--disable='))?.slice('--disable='.length);
if (disable && (!profiling || !/^[a-z_]+(,[a-z_]+)*$/.test(disable))) {
  throw new Error('Use --disable=feature with --profile for diagnostic runs');
}
const selection = options.filter(option => !['--quick', '--paired', '--profile', '--evening'].includes(option) &&
  !option.startsWith('--disable=') && !option.startsWith('--time='));
// A lower supplemental camera reads the deli menu beneath the station's horizontal glass rail.
if (selection.includes('market_3_menu')) {
  const deli = cases.find(c => c.id === 'market_3');
  const camera = [...deli.camera];
  camera[1] = deli.floor + 1.08;
  cases.push({ ...deli, id: 'market_3_menu', name: deli.name + ' (menu detail)', camera });
}
const selected = cases.filter(c => {
  if (selection.length) return selection.includes(c.id);
  if (evening) return c.openAtLunch === false && c.openAtCapture === true;
  return true;
});
if (!selected.length) throw new Error('No views match the requested capture time and selection');
if (selection.some(id => !cases.some(c => c.id === id))) throw new Error('Unknown venue in selection');
if (paired && selected.some(c => c.roomMenus ? !c.roomMenus.every(Boolean) : !c.menuPack)) {
  throw new Error('A counter is missing its signature menu. Use anchors from the final signature export.');
}
const viewport = { width: 1280, height: 720 };
const settleMs = quick ? 6000 : 12000;
const sampleMs = quick ? 6000 : 10000;
async function hashAsset(path) {
  const response = await fetch(new URL(path, base), { redirect: 'error' });
  if (!response.ok) throw new Error(path + ' HTTP ' + response.status);
  return createHash('sha256').update(Buffer.from(await response.arrayBuffer())).digest('hex');
}

// Sample host activity outside the timing window. Keep process names and CPU usage only.
function hostActivity() {
  const lines = execFileSync('ps', ['-A', '-o', 'pcpu=,comm='], { encoding: 'utf8' }).trim().split('\n');
  return lines.map(line => line.trim().match(/^([\d.]+)\s+(.+)$/)).filter(Boolean)
    .map(([, cpu, name]) => ({ process: basename(name), cpuPercent: Number(cpu) }))
    .sort((a, b) => b.cpuPercent - a.cpuPercent).slice(0, 6);
}

async function frameSample(page) {
  return page.evaluate(ms => new Promise((resolve, reject) => {
    const timeout = setTimeout(() => reject(new Error('Chrome frame sample timed out')), ms + 20000);
    const intervals = [];
    const engineSamples = [];
    const engineTimings = [];
    let stayedForeground = document.visibilityState === 'visible' && document.hasFocus();
    const lostFocus = () => { stayedForeground = false; };
    window.addEventListener('blur', lostFocus);
    document.addEventListener('visibilitychange', lostFocus);
    let start, last, nextEngineSample;
    function frame(t) {
      if (last !== undefined) intervals.push(t - last);
      else {
        start = t;
        nextEngineSample = t + 1000;
      }
      if (t >= nextEngineSample) {
        const stats = window.csuStats;
        engineSamples.push(stats.fps);
        engineTimings.push({ processMs: stats.process_ms, physicsMs: stats.physics_ms,
          renderCpuMs: stats.render_cpu_ms, renderGpuMs: stats.render_gpu_ms,
          draws: stats.draw_calls, primitives: stats.primitives });
        nextEngineSample += 1000;
      }
      last = t;
      if (t - start < ms) return requestAnimationFrame(frame);
      clearTimeout(timeout);
      window.removeEventListener('blur', lostFocus);
      document.removeEventListener('visibilitychange', lostFocus);
      intervals.sort((a, b) => a - b);
      const stats = window.csuStats;
      resolve({
        frames: intervals.length, elapsedMs: +(t - start).toFixed(1),
        fps: +(intervals.length * 1000 / (t - start)).toFixed(2),
        p95Ms: +intervals[Math.ceil(intervals.length * 0.95) - 1].toFixed(2),
        p99Ms: +intervals[Math.ceil(intervals.length * 0.99) - 1].toFixed(2),
        worstMs: +intervals.at(-1).toFixed(2),
        over60Budget: intervals.filter(dt => dt > 1000 / 60).length,
        over30Budget: intervals.filter(dt => dt > 1000 / 30).length,
        engineMinFps: Math.min(...engineSamples),
        stayedForeground, engineTimings, engineSamples, engineMeanFps: +(engineSamples.reduce((sum, fps) => sum + fps, 0) / engineSamples.length).toFixed(1),
        engineFps: stats.fps, draws: stats.draw_calls, primitives: stats.primitives,
        renderer: stats.renderer, shadows: stats.shadows, loadedChunks: stats.chunks, online: stats.net?.online, visibility: document.visibilityState,
      });
    }
    requestAnimationFrame(frame);
  }), sampleMs);
}

async function measure(browser, venue) {
  const context = await browser.newContext({ viewport, deviceScaleFactor: 1, serviceWorkers: 'block' });
  try {
    await context.route('**/*', route => {
      const url = new URL(route.request().url());
      return url.origin === base.origin ? route.continue() : route.abort();
    });
    await context.routeWebSocket('**/*', socket => socket.close());
    // These cameras are stationary. Keep stray desktop input from opening the game's menus.
    await context.addInitScript(() => {
      const suppress = event => { event.stopImmediatePropagation(); event.preventDefault(); };
      for (const type of ['keydown', 'keyup', 'keypress', 'pointerdown', 'pointerup', 'mousedown',
        'mouseup', 'click', 'dblclick', 'wheel', 'touchstart', 'touchend']) {
        window.addEventListener(type, suppress, { capture: true, passive: false });
      }
    });
    const page = await context.newPage();
    const requestedMenuPacks = new Set();
    page.on('request', request => {
      const url = new URL(request.url());
      const match = url.pathname.match(/\/chunks\/(menu_[0-9a-f]{16})\.pck$/);
      if (url.origin === base.origin && match) requestedMenuPacks.add(match[1]);
    });
    const errors = [];
    const profileLines = [];
    page.on('pageerror', error => errors.push(error.message));
    page.on('console', message => {
      if (profiling && /^(PROF |FRAMES |HITCH )/.test(message.text())) profileLines.push(message.text());
      if (/SCRIPT ERROR|Parse Error|Failed loading resource|Invalid assignment of property|Invalid call\./i.test(message.text())) errors.push(message.text());
    });
    const { camera, floor, chunk } = venue;
    const [x, z] = venue.spawn ?? [camera[0], camera[2]];
    const url = new URL(base);
    url.search = new URLSearchParams({
      ...(profiling ? { prof: '', framelog: '' } : {}),
      ...(disable ? { nofeature: disable } : {}),
      server: 'off', time, notitle: '', cam: camera.join(','), fov: '70',
      ...(venue.streetfront ? { at: [x, z].join(',') }
        : { 'inside-at': [x, floor, z, 0].join(',') }),
    });
    const chunkPath = 'chunks/' + chunk + '.pck';
    const menuPath = venue.menuPack ? 'chunks/' + venue.menuPack + '.pck' : '';
    const menus = venue.roomMenus ?? [venue.menuPack];
    const expected = chunk ? [chunkPath] : [];
    if (paired) expected.push(...menus.map(pack => 'chunks/' + pack + '.pck'));
    const served = {};
    async function visit() {
      const downloads = expected.map(path => {
        const address = new URL(path, base).href;
        return page.waitForResponse(r => r.url() === address && r.ok(), { timeout: 90000 })
          .then(async response => {
            const body = await response.body();
            const sha256 = createHash('sha256').update(body).digest('hex');
            if (!body.length || sha256 !== await hashAsset(path)) throw new Error('Pack mismatch: ' + path);
            served[path] = { status: response.status(), bytes: body.length, sha256 };
          });
      });
      await Promise.all([
        ...downloads,
        page.goto(url.href, { waitUntil: 'domcontentloaded', timeout: 90000 }),
      ]);
      await page.waitForFunction(() => window.csuPlayableAt > 0 && window.csuStats?.draw_calls > 0,
        null, { timeout: 90000 });
    }
    await visit();
    const cdp = paired ? await context.newCDPSession(page) : null;
    const rates = paired ? [1, 4] : [1];
    const directory = paired ? join(output, venue.id) : output;
    if (paired) await mkdir(directory);
    const measurements = [];
    for (const rate of rates) {
      if (cdp) await cdp.send('Emulation.setCPUThrottlingRate', { rate });
      await page.bringToFront();
      await page.waitForFunction(() => document.visibilityState === 'visible' && document.hasFocus());
      const hostBefore = hostActivity();
      await page.waitForTimeout(settleMs);
      const profileStart = profileLines.length;
      const sample = await frameSample(page);
      sample.finishedUtc = new Date().toISOString();
      sample.hostBefore = hostBefore;
      sample.hostAfter = hostActivity();
      if (profiling) sample.profile = profileLines.slice(profileStart);
      if (errors.length || sample.online !== false || sample.visibility !== 'visible' || sample.draws <= 0 ||
          sample.engineSamples.length !== sampleMs / 1000 || !sample.engineSamples.every(Number.isFinite)) {
        throw new Error(JSON.stringify({ errors, rate, sample }));
      }
      const filename = paired ? 'view-' + rate + 'x.jpg' : venue.id + '.jpg';
      const screenshot = await page.screenshot({ path: join(directory, filename), type: 'jpeg', quality: 88, timeout: 15000 });
      measurements.push({ ...sample, cpuRate: rate, screenshotSha256: createHash('sha256').update(screenshot).digest('hex') });
    }
    let dishSha256;
    if (paired && venue.menuPack && !profiling) {
      if (!venue.detail?.model) throw new Error('Missing signature close-up camera for ' + venue.name);
      await cdp.send('Emulation.setCPUThrottlingRate', { rate: 1 });
      url.searchParams.set('cam', venue.detail.camera.join(','));
      url.searchParams.set('fov', venue.detail.fov);
      url.searchParams.set('nohud', '');
      await visit();
      // Allow nearby streamed displays to instantiate before photographing the serving.
      await page.waitForTimeout(2000);
      const dish = await page.screenshot({ path: join(directory, 'signature.jpg'), type: 'jpeg', quality: 94 });
      dishSha256 = createHash('sha256').update(dish).digest('hex');
      if (errors.length) throw new Error(errors.join('\n'));
    }
    const [normal, throttled] = measurements;
    return { ...venue, served, requestedMenuPacks: [...requestedMenuPacks].sort(), dishSha256, ...normal, ...(throttled && { throttled }), chunkSha256: chunk ? await hashAsset(chunkPath) : null,
      menuSha256: paired && menuPath ? await hashAsset(menuPath) : null };
  } finally {
    await context.close();
  }
}

await mkdir(outputRoot, { recursive: true });
await mkdir(output);  // Keep every run together and protect earlier measurements.
const browser = await chromium.launch({
  channel: 'chrome', headless: false,
  args: ['--disable-backgrounding-occluded-windows', '--disable-renderer-backgrounding', '--disable-background-timer-throttling'],
});
try {
  const run = {
    startedUtc: new Date().toISOString(), chrome: browser.version(), cpu: cpus()[0].model,
    arch: arch(), logicalCpus: cpus().length, ramGiB: Math.round(totalmem() / 2 ** 30),
    os: platform() + ' ' + release(), time, captureUnix, viewport, settleMs, sampleMs,
    indexPckSha256: await hashAsset('index.pck'), requested: selected.map(c => c.id), cases: [], errors: [],
    cpuRates: paired ? [1, 4] : [1], profiling, disabledFeatures: disable ?? '', availabilityFailures: [], complete: false,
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
      const requestedClosedPacks = row.requestedMenuPacks.filter(pack => closedPacks.has(pack));
      if (requestedClosedPacks.length) {
        run.availabilityFailures.push({ id: venue.id, requestedClosedPacks });
        console.warn(venue.name, 'requested closed venue menu packs:', requestedClosedPacks.join(', '));
      }
      console.log(venue.name, row.fps, 'FPS at 1x (engine min ' + row.engineMinFps + ')',
        paired ? row.throttled.fps + ' FPS at 4x (engine min ' + row.throttled.engineMinFps + ')' : '');
      if (row.engineMinFps < 60 || (paired && row.throttled.engineMinFps < 30)) {
        console.warn('Engine minimum below target at ' + venue.name);
      }
    } catch (error) {
      run.errors.push({ id: venue.id, error: error.message });
      console.error(venue.name, error.message);
    }
    await save();
  }
  if (await hashAsset('index.pck') !== run.indexPckSha256) throw new Error('Export changed during run');
  run.complete = run.errors.length === 0;
  await save();
  if (!run.complete || run.availabilityFailures.length) process.exitCode = 1;
} finally {
  await browser.close();
}
