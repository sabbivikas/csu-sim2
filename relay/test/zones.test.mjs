// Zone boundaries and hysteresis (src/zones.js), checked at real places from data/places.json.
import { zoneOf, layout, shards, shardDist, ZONES } from '../src/zones.js';
let pass = 0, fail = 0;
const ok = (c, w) => { c ? pass++ : fail++; console.log(`${c ? 'PASS' : 'FAIL'} ${w}`); };
const at = { 'Allen Theatre': [-525.8, 112.1, 'playhouse'], 'Hofbräuhaus Cleveland': [-500.3, -39.6, 'playhouse'],
  'Krenzler Field': [-288.9, -213.4, 'west'], 'Law Library': [-268, 33, 'west'], '1900 Euclid Lofts': [-186.5, 145.3, 'residential'],
  'The Edge': [-332.8, 186.2, 'residential'], 'Student Center': [-13, 35, 'lawn'], 'Berkman Hall': [54, -99, 'lawn'],
  'The Langston': [48.4, -214.1, 'lawn'], 'Fenn Tower': [257, 13, 'east'], 'Euclid Commons': [273.5, 120, 'east'],
  'University Studios': [571.3, -37.6, 'residential'], 'spawn': [-3.2, 66.5, 'lawn'] };
for (const [n, [x, z, want]] of Object.entries(at)) ok(zoneOf(x, 0, z) === want, `${n} is ${want} (${zoneOf(x, 0, z)})`);
ok(zoneOf(0, 4.6, 0) === 'interiors', 'Innerlink height (y 4.6) is interiors');
ok(zoneOf(0, 3.0, 0, 'interiors') === 'interiors' && zoneOf(0, 2.0, 0, 'interiors') === 'lawn', 'interiors height hysteresis');
ok(zoneOf(160, 0, 0, 'lawn') === 'lawn' && zoneOf(166, 0, 0, 'lawn') === 'east', 'border hysteresis 15 m (lawn -> east at x 165)');
ok(zoneOf(140, 0, 0, 'east') === 'east' && zoneOf(134, 0, 0, 'east') === 'lawn', 'border hysteresis back (east -> lawn at x 135)');
ok(shards('one').length === 1 && shards('zones').length === ZONES.length, 'layouts: one shard, or one per zone');
ok(shardDist('zones', 'z-east', 0, 0) === 150 && shardDist('zones', 'z-interiors', 0, 0) === 0, 'distance to a shard\'s zones');
ok(layout('one').lawn === 'campus', 'default shard is campus');
console.log(`zones: ${pass} passed, ${fail} failed`); process.exit(fail ? 1 : 0);
