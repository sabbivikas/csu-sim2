// Real SQLite transactions and the production version trigger. Promise barriers force competing
// writers to solve against the same initial state, including an existing non-food economy action.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { DatabaseSync } from 'node:sqlite';
import test from 'node:test';
import { runFood, serving, POSITION_MAX_AGE_MS } from '../src/food.js';
import { runActions, loadState } from '../src/econ.js';
import { domains } from '../src/gen/domains.js';
import DATA from '../src/gen/data.js';
import { FOOD_CATALOG_VERSION as version, FOOD_VENUES as venues } from '../src/gen/food.js';

const lunch = Date.parse('2026-12-03T12:00:00-05:00');
function fixture(balance = 25000) {
  const sql = new DatabaseSync(':memory:');
  sql.exec(readFileSync(new URL('../schema.sql', import.meta.url), 'utf8'));
  const insert = sql.prepare('INSERT INTO players(pid, money, created, extra) VALUES (?, ?, 0, ?)');
  for (const pid of ['alice', 'bob']) insert.run(pid, balance, '{"saved":"original"}');
  const db = {
    prepare(query) {
      const stmt = sql.prepare(query);
      return { bind(...params) { return {
        first: async () => stmt.get(...params), all: async () => ({results: stmt.all(...params)}),
        run: () => stmt.run(...params),
      }; } };
    },
    async batch(statements) {
      if (db.beforeBatch) await db.beforeBatch();
      sql.exec('BEGIN');
      try { for (const s of statements) s.run(); sql.exec('COMMIT'); }
      catch (e) { sql.exec('ROLLBACK'); throw e; }
    },
  };
  return { sql, db, state: (pid = 'alice') => loadState(db, pid) };
}

const retailVenue = 'Café Ah-Roma';
const retailItem = Object.keys(venues[retailVenue].items)[0];
const order = (order_id, venue = retailVenue, item = retailItem) => ({catalog: version, order_id, venue, item});
const eat = order_id => ({catalog: version, order_id});
function position(venue, at = lunch) {
  const {counter: [x, y, z], normal: [nx, , nz]} = venues[venue];
  return {x: x + nx, y: y - 1, z: z + nz, at};
}
function act(db, action, p, pid = 'alice', pos = position(retailVenue), time = lunch) {
  return runFood(db, pid, action, p, () => pos, () => time);
}

test('Cleveland hours, date/period/weekly precedence, midnight wrap and meal windows', () => {
  const week = Array.from({length: 7}, () => [[600, 720]]);
  const late = week.map(() => [[1320, 1560]]);
  const hours = {week, days: {'2026-12-08': []}, periods: [{from:'2026-12-08', to:'2026-12-10', week:late}], meals:{}};
  const isOpen = (s, meal = '') => serving(hours, meal, Date.parse(s));
  assert.equal(isOpen('2026-12-07T10:00:00-05:00'), true);
  assert.equal(isOpen('2026-12-07T12:00:00-05:00'), false);
  assert.equal(isOpen('2026-12-08T22:10:00-05:00'), false);
  assert.equal(isOpen('2026-12-09T01:00:00-05:00'), false);
  hours.meals.dinner = late;
  assert.equal(isOpen('2026-12-10T01:59:00-05:00', 'dinner'), true);
  assert.equal(isOpen('2026-12-11T02:00:00-05:00', 'dinner'), false);
  assert.equal(isOpen('2026-12-11T01:59:00-05:00', 'missing'), false);
  hours.meals = {};
  assert.equal(isOpen('2026-07-04T14:05:00Z'), true); // EDT
  hours.days['2026-03-07'] = [[1380, 1530]];
  assert.equal(isOpen('2026-03-08T01:29:00-05:00'), true);
  assert.equal(isOpen('2026-03-08T03:00:00-04:00'), false);
});

test('authoritative catalog, location, service, funds, bounded ledger and recovered meal', async () => {
  const {sql, db, state} = fixture();
  const pos = position(retailVenue);
  const p = order('r1');
  for (const [params, location] of [
    [{...p, catalog:'old'}, pos], [{...p, item:'absent'}, pos], [{...p, venue:'constructor'}, pos],
    [{...p, item:'__proto__'}, pos], [{...p, order_id:''}, pos], [p, null],
    [p, {...pos, at:lunch-POSITION_MAX_AGE_MS-1}], [p, {...pos, x:pos.x+8}], [p, {...pos, y:pos.y+4}],
    [p, {x:2*venues[retailVenue].counter[0]-pos.x, y:pos.y, z:2*venues[retailVenue].counter[2]-pos.z, at:lunch}],
  ]) assert.equal((await act(db, 'food.buy', params, 'alice', location)).ok, false);
  const venue = 'market_0', item = Object.keys(venues[venue].items).find(i => venues[venue].items[i].period === 'breakfast');
  assert.equal((await act(db,'food.buy',order('breakfast',venue,item),'alice',position(venue))).error, 'not serving');
  assert.equal((await act(db,'food.eat',eat('empty'))).ok, false);
  assert.equal((await state()).money, 25000);
  assert.equal(sql.prepare('SELECT count(*) AS n FROM food_receipts').get().n, 0);
  sql.prepare('UPDATE players SET ver=ver+1, ledger=? WHERE pid=?').run(JSON.stringify(Array(50).fill([1,-1,'old'])), 'alice');
  const buy = await act(db,'food.buy',{...p, cents:1, shape:'other', now:0, money:999999});
  assert.equal(buy.receipt.cents, venues[retailVenue].items[retailItem].cents);
  const s = await state();
  assert.equal(s.money, 25000 - buy.receipt.cents);
  assert.equal(s.ledger.length, 50);
  assert.deepEqual(s.ledger.at(-1), [lunch/1000, -buy.receipt.cents, retailVenue + ' · ' + retailItem]);
  assert.deepEqual(s.meal, {venue:retailVenue,name:retailItem,shape:venues[retailVenue].items[retailItem].shape,serving_id:'r1'});
  assert.equal(s.saved, 'original');
  assert.equal(s.food_catalog, version);
  assert.equal((await act(db,'food.buy',order('new'))).error, 'finish your meal first');
  const eaten = await act(db,'food.eat',eat('e1'));
  assert.deepEqual(eaten.receipt.meal, s.meal);
  assert.equal(eaten.receipt.cents, 0);
  assert.equal((await state()).meal, undefined);
  assert.deepEqual(await act(db,'food.buy',p,'alice',null,lunch+86400000), buy);
  assert.deepEqual(await act(db,'food.eat',eat('e1')), eaten);
  assert.equal((await act(db,'food.eat',eat('r1'))).error, 'order_id already used');
  assert.equal((await act(db,'food.buy',{...p, item:'changed'})).error, 'order_id already used');
  assert.equal((await state()).meal, undefined);
  assert.equal((await act(fixture(0).db,'food.buy',p)).error, 'not enough money');
});

test('shared checkout fixtures use the same serving periods and online prices as the game', async () => {
  const cases = JSON.parse(readFileSync(new URL('../../tools/food/checkout_cases.json', import.meta.url), 'utf8'));
  for (const {utc, venue, item, online_cents} of cases) {
    const {db, state} = fixture();
    const time = Date.parse(utc);
    const pos = venues[venue] ? position(venue, time) : null;
    const r = await act(db, 'food.buy', order('fixture', venue, item), 'alice', pos, time);
    assert.equal(r.ok, online_cents > 0, venue + ' at ' + utc);
    assert.equal((await state()).money, 25000 - online_cents);
    assert.equal((await state()).ledger.length, Number(r.ok));
    if (r.ok) assert.equal(r.receipt.cents, online_cents);
  }
});

test('Marketplace entry uses a jobs swipe and takeout uses catalog cents', async () => {
  for (const period of ['lunch', '']) {
    const venue = 'market_1', name = Object.keys(venues[venue].items).find(i => venues[venue].items[i].period === period);
    const {db, state} = fixture();
    const r = await act(db,'food.buy',order('m',venue,name),'alice',position(venue));
    assert.equal(r.receipt.cents, period ? DATA.jobs.costs.swipe_cents : venues[venue].items[name].cents);
    assert.equal((await state()).money, 25000-r.receipt.cents);
  }
});

// Pause the first two D1 batches immediately before committing.
function collide(db) {
  let arrive = 0, resume;
  const both = new Promise(resolve => { resume = resolve; });
  db.beforeBatch = () => { if (++arrive === 2) { db.beforeBatch = null; resume(); } return both; };
}

test('racing duplicate and distinct nonces on one player; same nonce independent across players', async () => {
  const {db, sql, state} = fixture();
  collide(db);
  const p = order('same');
  const [a,b] = await Promise.all([act(db,'food.buy',p), act(db,'food.buy',p)]);
  assert.deepEqual(a, b);
  assert.equal(a.ok, true);
  assert.equal((await state()).ledger.length, 1);
  collide(db);
  const eats = await Promise.all([act(db,'food.eat',eat('1')),act(db,'food.eat',eat('2'))]);
  assert.equal(eats.filter(r=>r.ok).length, 1);
  collide(db);
  const orders = await Promise.all([act(db,'food.buy',order('next')),act(db,'food.buy',order('other'))]);
  assert.equal(orders.filter(r=>r.ok).length, 1);
  assert.equal((await state()).ledger.length, 2);
  assert.equal(sql.prepare('SELECT count(*) n FROM food_receipts').get().n, 3); // losing INSERTs rolled back
  assert.equal((await act(db,'food.buy',p,'bob')).ok, true);
  assert.equal((await state('bob')).ledger.length, 1);
  // An earlier eat receipt replays without consuming the next purchase.
  const winningEat = eats.find(r=>r.ok);
  assert.deepEqual(await act(db,'food.eat',eat(winningEat.receipt.order_id)), winningEat);
  const newMeal = orders.find(r => r.ok).receipt.meal;
  assert.deepEqual((await state()).meal, newMeal);
  assert.equal((await act(db,'food.eat',{...eat('delayed'), serving_id:a.receipt.meal.serving_id})).error, 'serving has changed');
  assert.deepEqual((await state()).meal, newMeal);
});

test('overlapping food and jobs writes keep both ledger entries and held item', async () => {
  const {db, state} = fixture();
  collide(db);
  const [food, jobs] = await Promise.all([
    act(db,'food.buy',order('buy')),
    runActions(db,'alice',[['jobs.buy_food',{kind:'swipe'}]],lunch/1000,DATA,domains),
  ]);
  assert.equal(food.ok && jobs.ok, true);
  const s = await state();
  assert.equal(s.money, 25000 - food.receipt.cents - DATA.jobs.costs.swipe_cents);
  assert.equal(s.ledger.length, 2);
  assert.deepEqual(s.meal, food.receipt.meal);
});

test('polish dining room registers accept the guest side of all nine counters', async () => {
  const {counters} = JSON.parse(readFileSync(new URL('../../world/manifest_parts/polish_restaurants.json', import.meta.url)));
  const dinner = Date.parse('2026-12-02T18:00:00-05:00');
  assert.equal(Object.keys(counters).length, 9);
  for (const [name, {counter:[x,y,z], normal:[nx,,nz]}] of Object.entries(counters)) {
    const {db, sql} = fixture();
    const item = Object.keys(venues[name].items)[0];
    const bought = await act(db, 'food.buy', order('indoors',name,item), 'alice', {x:x+nx,y:y-1,z:z+nz,at:dinner}, dinner);
    assert.equal(bought.ok, true, name+' '+(bought.error || ''));
    sql.close();
  }
});
