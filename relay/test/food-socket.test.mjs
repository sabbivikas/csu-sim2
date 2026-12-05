// Run against the local Wrangler/D1 instance created by run-all.mjs.
import assert from 'node:assert/strict';
import { Client, LOOK, sleep } from './client.mjs';
import { FOOD_CATALOG_VERSION as catalog, FOOD_VENUES } from '../src/gen/food.js';
import DATA from '../src/gen/data.js';
import { layout, zoneOf } from '../src/zones.js';

const [base, mode] = process.argv.slice(2);
assert.equal(new URL(base).hostname, '127.0.0.1');
const venue = 'Café Ah-Roma';
const counter = FOOD_VENUES[venue];
const item = Object.keys(counter.items)[0];
const price = counter.items[item].cents;
const [cx, cy, cz] = counter.counter;
const pos = {x: cx + counter.normal[0], y: cy - 1, z: cz + counter.normal[2]};
const shard = layout(mode)[zoneOf(pos.x, pos.y, pos.z)];
const clients = [];
let rid = 0;

async function connect(credentials = {}, target = shard) {
  const client = await new Client(base + '/?shard=' + target, target).open();
  clients.push(client);
  client.send({t:'acct', ...credentials});
  const account = await client.wait('acct', 8000, true);
  assert.equal(account.st.food_catalog, catalog);
  client.send({t:'hello', look:LOOK});
  await client.wait('welcome', 8000, true);
  return {client, account};
}

async function act(client, a, p) {
  await sleep(260); // Keep below the normal socket action rate limit.
  const request = ++rid;
  const result = client.wait(m => m.t === 'res' && m.rid === request, 8000);
  client.send({t:'act', rid:request, a, p});
  return result;
}
const buy = (c, order_id) => act(c, 'food.buy', {order_id, catalog, venue, item, cents:1, ...pos});
const eat = (c, order_id) => act(c, 'food.eat', {order_id, catalog});
const sample = c => c.send({t:'s', ...pos, h:0, r:0, v:0});

try {
  const {client:a, account} = await connect();
  const initial = account.st.money;
  const credentials = {id:account.id, key:account.key};
  assert.equal((await buy(a, 'one')).err, 'move to the counter');
  const {client:b, account:other} = await connect();
  sample(a);
  sample(b);
  const first = await Promise.all([buy(a, 'one'), buy(b, 'one')]);
  for (const [i, r] of first.entries()) {
    assert.equal(r.ok, true, r.err);
    assert.equal(r.receipt.cents, price);
    assert.deepEqual(r.st.meal, r.receipt.meal);
    assert.equal(r.st.money, (i === 0 ? initial : other.st.money) - price);
  }
  assert.equal((await buy(a, 'two')).err, 'finish your meal first');
  b.close();
  a.close();

  const {client:c, account:resumed} = await connect(credentials);
  assert.deepEqual(resumed.st.meal, first[0].receipt.meal);
  assert.deepEqual((await buy(c, 'one')).receipt, first[0].receipt);
  assert.equal((await buy(c, 'two')).err, 'move to the counter');
  const peer = mode === 'zones' ? (await connect(credentials, shard === 'z-lawn' ? 'z-east' : 'z-lawn')).client : c;
  const [e1, e2] = await Promise.all([eat(c, 'bite'), eat(peer, 'bite')]);
  assert.equal(e1.ok, true, e1.err);
  assert.deepEqual(e2.receipt, e1.receipt);
  assert.equal(e2.st.meal, undefined);
  assert.equal((await eat(c, 'one')).err, 'order_id already used');

  sample(c);
  const [second, swipe] = await Promise.all([buy(c, 'two'), act(peer, 'jobs.buy_food', {kind:'swipe'})]);
  assert.equal(second.ok, true, second.err);
  assert.equal(swipe.ok, true, swipe.err);
  const replay = await eat(peer, 'bite');
  assert.deepEqual(replay.receipt, e1.receipt);
  assert.deepEqual(replay.st.meal, second.receipt.meal);
  assert.equal(replay.st.money, initial - 2 * price - DATA.jobs.costs.swipe_cents);
  assert.equal(replay.st.ledger.length, account.st.ledger.length + 3);
  console.log('PASS food sockets (' + mode + '): checkout, account isolation, reconnect, retries and concurrent actions');
} finally {
  for (const c of clients) c.close();
}
