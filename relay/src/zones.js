// Campus zones and shards (overnight build, 4 Dec 2026). World metres: +x east, +z south, origin near the
// Student Center (data/world.json / scripts/geo.gd). Boundaries were drawn from data/places.json and the named
// buildings in data/world.json:
//   playhouse    x < -400                      Playhouse Square theatres (-430..-526), Hofbräuhaus, The Lumen
//   west         -400 <= x < -120 (z < 125)    Law, Business, Levin, Music, Krenzler Field, Tower Press, West Garage
//   lawn         -120 <= x < 150               Student Center, library, Berkman Hall, Main Classroom, The Langston
//   east         150 <= x < 420                Fenn Tower, Euclid Commons, Rec Center, Julka Hall, Washkewicz
//   residential  x >= 420, or -400 <= x < -120 with z >= 125 (the Euclid Ave strip: 1900 Euclid Lofts, The Edge,
//                Rascal House, Comfort Inn), University Studios / University Commons in the east
//   interiors    y >= 3.5 anywhere (the Innerlink runs at y 4.6; upper floors). Ground-floor interiors share the
//                coordinates of the street outside, so they stay in that street's zone.
export const ZONES = ['playhouse', 'west', 'lawn', 'east', 'residential', 'interiors'];
export const SPAWN = { x: -3.2, z: 66.5 };
export const NEAR = 60, FAR = 170, FAR_OUT = 185;   // interest radii (m); FAR_OUT: hysteresis before a 'leave'
export const HYST = 15;                              // metres a player must go past a border before switching zone
const INF = 1e9;
// Horizontal regions: lists of rectangles [x0, x1, z0, z1].
const REGIONS = {
  playhouse: [[-INF, -400, -INF, INF]],
  west: [[-400, -120, -INF, 125]],
  lawn: [[-120, 150, -INF, INF]],
  east: [[150, 420, -INF, INF]],
  residential: [[420, INF, -INF, INF], [-400, -120, 125, INF]],
  interiors: [[-INF, INF, -INF, INF]],
};
const Y_IN = 3.5, Y_OUT = 2.5;

function rectDist(r, x, z) {
  const dx = x < r[0] ? r[0] - x : x > r[1] ? x - r[1] : 0;
  const dz = z < r[2] ? r[2] - z : z > r[3] ? z - r[3] : 0;
  return Math.hypot(dx, dz);
}
// Horizontal distance from a point to a zone (0 inside).
export function regionDist(zone, x, z) {
  let d = INF;
  for (const r of REGIONS[zone] || []) d = Math.min(d, rectDist(r, x, z));
  return d;
}
function ground(x, z) {
  for (const zn of ['playhouse', 'west', 'residential', 'lawn', 'east']) if (regionDist(zn, x, z) === 0) return zn;
  return 'lawn';
}
// The zone at a position, keeping `prev` until the player is HYST metres past its border (or 1 m below / above the
// interiors height band), so walking along a border does not flip zones.
export function zoneOf(x, y, z, prev) {
  if (prev === 'interiors') { if (y >= Y_OUT) return 'interiors'; }
  else if (y >= Y_IN) return 'interiors';
  if (prev && prev !== 'interiors' && regionDist(prev, x, z) <= HYST) return prev;
  return ground(x, z);
}

// Shard layouts: which Durable Object (by name) serves which zones.
//   one:   all zones in "campus" (default: free plan; no cross-shard requests, hand-off is in memory)
//   zones: one Durable Object per zone (scales past one object's ~1,000 requests a second; costs border-feed requests)
export function layout(mode) {
  if (mode === 'zones') return Object.fromEntries(ZONES.map((z) => [z, 'z-' + z]));
  return Object.fromEntries(ZONES.map((z) => [z, 'campus']));
}
export function shards(mode) { return [...new Set(Object.values(layout(mode)))]; }
// Distance from a point to every zone a shard serves.
export function shardDist(mode, shard, x, z) {
  const L = layout(mode);
  let d = INF;
  for (const zn of ZONES) if (L[zn] === shard) d = Math.min(d, regionDist(zn, x, z));
  return d;
}
