// Food checkout uses the same player version trigger as the other economy actions. The receipt is
// durable separately from the last 50 ledger entries; a reconnect can replay it after eating.
import { FOOD_CATALOG_VERSION, FOOD_VENUES } from './gen/food.js';

// polish: indoor tills supplement the existing pickup windows for the same menu.
import diningRooms from '../../world/manifest_parts/polish_restaurants.json' with { type: 'json' };

const fail = (error) => ({ ok: false, error });
export const POSITION_MAX_AGE_MS = 10000;
const localClock = new Intl.DateTimeFormat('en-US', {
  timeZone: 'America/New_York', year: 'numeric', month: '2-digit', day: '2-digit',
  hour: '2-digit', minute: '2-digit', hourCycle: 'h23',
});

function dayRanges(hours, day) {
  const date = day.toISOString().slice(0, 10);
  if (Object.hasOwn(hours.days, date)) return hours.days[date];
  const period = hours.periods.find(p => p.from <= date && date <= p.to);
  return (period ? period.week : hours.week)[day.getUTCDay()];
}

export function serving(hours, mealPeriod, nowMs) {
  const local = Object.fromEntries(localClock.formatToParts(nowMs).map(p => [p.type, p.value]));
  const today = new Date(Date.UTC(+local.year, +local.month - 1, +local.day));
  const minute = +local.hour * 60 + +local.minute;
  const contains = (ranges, m) => ranges?.some(([start, end]) => start <= m && m < end);
  // Use calendar dates for the previous service day, including around DST transitions.
  const yesterday = new Date(today.valueOf() - 86400000);
  const open = contains(dayRanges(hours, today), minute) || contains(dayRanges(hours, yesterday), minute + 1440);
  if (!open) return false;
  const periods = mealPeriod ? [hours.meals[mealPeriod]] : Object.values(hours.meals);
  // Marketplace walk-up service (including pizza to go) requires a current serving period.
  return periods.length === 0 || periods.some(days => contains(days?.[today.getUTCDay()], minute) || contains(days?.[yesterday.getUTCDay()], minute + 1440));
}

function atCounter(pos, venue, nowMs, name) {
  if (!pos || nowMs < pos.at || nowMs - pos.at > POSITION_MAX_AGE_MS) return false;
  return nearTill(pos, venue) || (Object.hasOwn(diningRooms.counters, name) && nearTill(pos, diningRooms.counters[name]));
}

function nearTill(pos, venue) {
  const [cx, cy, cz] = venue.counter;
  const [nx, ny, nz] = venue.normal;
  const dx = pos.x - cx, dy = pos.y - cy, dz = pos.z - cz;
  return Math.hypot(dx, dz) < 3.4 && Math.abs(dy + 1) <= 1.6 && dx * nx + dy * ny + dz * nz >= -0.45;
}

// getPosition reads the socket's latest accepted sample after each D1 read (including retries).
export async function runFood(db, pid, action, p, getPosition, clock = Date.now) {
  const buy = action === 'food.buy';
  if (!buy && action !== 'food.eat') return fail('unknown action');
  if (typeof p.order_id !== 'string' || !/^[A-Za-z0-9_-]{1,96}$/.test(p.order_id)) return fail('invalid order_id');
  if (typeof p.catalog !== 'string' || (buy && (typeof p.venue !== 'string' || typeof p.item !== 'string'))) return fail('bad params');
  if (!buy && p.serving_id !== undefined && typeof p.serving_id !== 'string') return fail('bad params');
  const request = JSON.stringify(buy ? [action, p.catalog, p.venue, p.item] : [action, p.catalog, p.serving_id ?? null]);

  for (let attempt = 0; attempt < 5; attempt++) {
    // Read the account and this nonce at one snapshot. A refusal based on a full/empty hand
    // must see the receipt too when a competing copy of the same operation has just committed.
    const row = await db.prepare(`
      SELECT p.money, p.extra, p.ledger, p.ver, f.request, f.receipt FROM players p
      LEFT JOIN food_receipts f ON f.pid=p.pid AND f.order_id=? WHERE p.pid=?`).bind(p.order_id, pid).first();
    if (!row) return fail('no such player');
    if (row.receipt) return row.request === request
      ? { ok: true, receipt: JSON.parse(row.receipt) } : fail('order_id already used');
    if (p.catalog !== FOOD_CATALOG_VERSION) return fail('food catalog changed');
    const nowMs = clock();
    const at = Math.floor(nowMs / 1000);
    const extra = JSON.parse(row.extra);
    const ledger = JSON.parse(row.ledger);
    let cents = 0;
    let meal = extra.meal;
    if (buy) {
      if (!Object.hasOwn(FOOD_VENUES, p.venue)) return fail('unknown venue');
      const venue = FOOD_VENUES[p.venue];
      if (!Object.hasOwn(venue.items, p.item)) return fail('item unavailable');
      const item = venue.items[p.item];
      if (!atCounter(getPosition(), venue, nowMs, p.venue)) return fail('move to the counter');
      if (!serving(venue.hours, item.period, nowMs)) return fail('not serving');
      if (meal && Object.keys(meal).length) return fail('finish your meal first');
      cents = item.cents;
      if (!Number.isSafeInteger(cents) || cents <= 0) return fail('item unavailable');
      if (row.money < cents) return fail('not enough money');
      meal = { venue: p.venue, name: p.item, shape: item.shape, serving_id: p.order_id };
      extra.meal = meal;
      ledger.push([at, -cents, p.venue + ' · ' + p.item]);
    } else {
      if (!meal || !Object.keys(meal).length) return fail('no meal to eat');
      if (p.serving_id !== undefined && p.serving_id !== meal.serving_id) return fail('serving has changed');
      delete extra.meal;
      extra.last_meal_at = at;
    }
    const receipt = { order_id: p.order_id, action, catalog: p.catalog, at, cents, meal };
    try {
      await db.batch([
        db.prepare('INSERT INTO food_receipts(pid, order_id, request, receipt) VALUES(?,?,?,?)')
          .bind(pid, p.order_id, request, JSON.stringify(receipt)),
        db.prepare('UPDATE players SET money=?, ledger=?, extra=?, ver=? WHERE pid=?')
          .bind(row.money - cents, JSON.stringify(ledger.slice(-50)), JSON.stringify(extra), row.ver + 1, pid),
      ]);
      return { ok: true, receipt };
    } catch (e) {
      if (!/conflict|UNIQUE constraint/i.test(String(e?.message) + ' ' + String(e?.cause?.message))) throw e;
    }
  }
  return fail('busy, try again');
}
