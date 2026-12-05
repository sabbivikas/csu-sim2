// Validate a paired run's local evidence and print Markdown tables for either Mac.
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import { dirname, join } from 'node:path';

const path = process.argv[2];
if (!path) throw new Error('Supply the path to a paired food run results.json');
const run = JSON.parse(await readFile(path, 'utf8'));
assert(run.complete && !run.errors.length, 'Run is incomplete');
assert.equal(run.availabilityFailures?.length ?? 0, 0, 'Closed counter requested a menu pack');
assert.deepEqual(run.cpuRates, [1, 4]);
assert.deepEqual(run.cases.map(entry => entry.id), run.requested);
assert.equal(new Set(run.requested).size, run.requested.length);

async function check(entry, sample, rate) {
  const name = entry.name + ' at ' + rate + 'x';
  assert.equal(sample.cpuRate, rate, name);
  assert(sample.frames > 0 && sample.elapsedMs >= run.sampleMs && sample.draws > 0, name);
  assert(sample.visibility === 'visible' && sample.online === false, name);
  assert.equal(sample.engineSamples.length, run.sampleMs / 1000, name);
  assert.equal(sample.engineMinFps, Math.min(...sample.engineSamples), name);
  assert(sample.over60Budget >= 0 && sample.over60Budget <= sample.frames, name);
  assert(sample.worstMs >= sample.p99Ms && sample.p99Ms >= sample.p95Ms, name);
  const jpg = await readFile(join(dirname(path), entry.id, 'view-' + rate + 'x.jpg'));
  assert.equal(createHash('sha256').update(jpg).digest('hex'), sample.screenshotSha256, name);
}

console.log('Hardware: ' + run.cpu + ' · ' + run.logicalCpus + ' CPU cores · ' + run.ramGiB + ' GiB · Chrome ' + run.chrome);
console.log('Project pack SHA-256: ' + run.indexPckSha256);
for (const rate of run.cpuRates) {
  const target = rate === 1 ? 60 : 30;
  const intervalCount = rate === 1 ? 'over60Budget' : 'over30Budget';
  const rows = [];
  let enginePass = 0, misses = 0, frames = 0, viewsWithMiss = 0;
  let hasIntervals = true;
  for (const entry of run.cases) {
    const sample = rate === 1 ? entry : entry.throttled;
    await check(entry, sample, rate);
    for (const pack of entry.roomMenus ?? (entry.menuPack ? [entry.menuPack] : [])) {
      const served = entry.served['chunks/' + pack + '.pck'];
      assert(served?.status === 200 && served.bytes > 0 && /^[0-9a-f]{64}$/.test(served.sha256), pack);
    }
    if (entry.chunk) {
      assert.equal(entry.served['chunks/' + entry.chunk + '.pck'].sha256, entry.chunkSha256);
    }
    if (entry.menuPack) {
      assert.equal(entry.served['chunks/' + entry.menuPack + '.pck'].sha256, entry.menuSha256);
      if (rate === 1 && !run.profiling) {
        const dish = await readFile(join(dirname(path), entry.id, 'signature.jpg'));
        assert.equal(createHash('sha256').update(dish).digest('hex'), entry.dishSha256);
      }
    }
    enginePass += Number(sample.engineMinFps >= target);
    const count = sample[intervalCount];
    hasIntervals &&= count !== undefined;
    if (count !== undefined) {
      assert(Number.isInteger(count) && count >= 0 && count <= sample.frames, entry.name);
      viewsWithMiss += Number(count > 0);
      misses += count;
    }
    frames += sample.frames;
    rows.push('| ' + [entry.name, sample.fps.toFixed(2), sample.engineMeanFps.toFixed(1), sample.engineMinFps,
      sample.p95Ms.toFixed(1), sample.p99Ms.toFixed(1), sample.worstMs.toFixed(1),
      count === undefined ? '—' : count + ' / ' + sample.frames].join(' | ') + ' |');
  }
  console.log('\n### ' + (rate === 1 ? 'Normal Chrome CPU speed' : 'Chrome with 4× CDP CPU throttling') + '\n');
  console.log(enginePass + ' of ' + rows.length + ' views held at least ' + target + ' FPS in every one-second engine sample.');
  if (hasIntervals) {
    console.log(viewsWithMiss + ' views recorded a frame interval over ' + (1000 / target).toFixed(2) + ' ms (' +
      misses + ' of ' + frames + ' intervals, ' + (100 * misses / frames).toFixed(1) + '%).');
  }
  if (process.argv.includes('--require-targets') && enginePass !== rows.length) process.exitCode = 1;
  console.log();
  console.log('| View | Chrome FPS | Engine mean FPS | Engine min FPS | p95 ms | p99 ms | Worst ms | Over budget / frames |');
  console.log('| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |');
  console.log(rows.join('\n'));
}
