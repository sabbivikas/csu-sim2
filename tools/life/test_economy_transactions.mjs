// Exercise normalized receipt uniqueness and the real player version trigger in SQLite.
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import test from 'node:test';
import {runLife} from '../../relay/src/life.mjs';

const sqlText = name => readFileSync(new URL(name,import.meta.url),'utf8');
const museum = JSON.parse(sqlText('../../data/life/museum.json'));
const catalog = {version:'fixture',data:{venues:{rockhall:{name:'Museum',kiosk:[1,0,1]},
  rocket:{name:'Arena',kiosk:[0,0,0],concession:[4,8,4],
    box_offices:{lab:{point:[2,0,2],channel:'counter',shifts:[[90,200,'match']]}}}},museum,
  events:{match:{team:'team',venue:'rocket',opens:100,ends:200}},
  teams:{team:{venue:'rocket',sections:[{id:'basic',label:'Upper bowl',price_cents:1500}],
    concessions:[{id:'snack',label:'Snack',price_cents:250},{id:'unknown',label:'Unpriced',price_cents:null},
      {id:'promo',label:'Promotion',price_cents:100,eligible_game_ids:['other']}]}}}};
const base = {catalog:'fixture',venue:'rocket',event_id:'match',item:'basic',order_id:'t'};
const ticket = {...base,office_id:'lab',channel:'counter'};
function fixture(money=2000) {
  const sql = new DatabaseSync(':memory:');
  sql.exec(sqlText('../../relay/schema.sql'));
  sql.exec(sqlText('../../relay/migrations/0003_life_receipts.sql'));
  const insert = sql.prepare("INSERT INTO players(pid,created,money,extra) VALUES(?,0,?,'{\"saved\":true}')");
  insert.run('test',money);
  const db = {
    prepare(s) {
      const q=sql.prepare(s);
      return {bind(...args){ return {first:async()=>q.get(...args),run:()=>q.run(...args)};}};
    },
    async batch(stmts) {
      sql.exec('BEGIN');
      try { for (const stmt of stmts) stmt.run(); sql.exec('COMMIT'); }
      catch (e) { sql.exec('ROLLBACK'); throw e; }
    },
  };
  return {sql, state:()=>sql.prepare("SELECT * FROM players WHERE pid='test'").get(),
    act:(p=ticket,at=150000,xyz=[2,0,2],action='life.ticket',age=0,menu=catalog)=>
      runLife(db,'test',action,p,()=>xyz && ({x:xyz[0],y:xyz[1],z:xyz[2],at:at-age}),()=>at,menu)};
}

test('same request races, different orders race, duplicate after consumption', async()=>{
  const f=fixture();
  const results=await Promise.all([f.act(),f.act(),f.act({...ticket,order_id:'other'})]);
  assert.deepEqual(results[0].receipt,results[1].receipt);
  assert.ok(results[0].ok);
  assert.equal(results[2].ok,false);
  const snack={...base,item:'snack',order_id:'snack'};
  const sell=p=>f.act(p,150000,[4,8,4],'life.concession');
  const sales=await Promise.all([sell(snack),sell({...snack,order_id:'different'})]);
  assert.equal(sales.filter(r=>r.ok).length,1);
  assert.equal((await f.act({...ticket,item:'unknown'})).ok,false);
  const row=f.state();
  assert.equal(row.money,250);
  assert.equal(JSON.parse(row.ledger).length,2);
  const extra=JSON.parse(row.extra);
  assert.equal(extra.saved,true);
  assert.equal(extra.meal.serving_id,'snack');
  delete extra.meal;
  f.sql.prepare('UPDATE players SET ver=ver+1,extra=?').run(JSON.stringify(extra));
  const replay=await f.act(snack,205000,null,'life.concession');
  assert.deepEqual(replay.receipt,sales[0].receipt);
  assert.equal(JSON.parse(f.state().extra).meal,undefined);
  assert.equal(f.sql.prepare('SELECT COUNT(*) n FROM life_receipts').get().n,2);
});

test('authority, service point, age, window, ticket, empty hand, insufficient balance',async()=>{
  const f=fixture();
  const snack={...base,item:'snack',order_id:'new'};
  for (const r of [
    f.act({...ticket,catalog:'old'}), f.act({...ticket,event_id:'elsewhere'}),
    f.act(ticket,150000,[2,4,2]), f.act(ticket,200000), f.act(ticket,150000,[2,0,2],'life.ticket',10001),
    f.act({...ticket,item:'different'}), f.act(snack,150000,[4,8,4],'life.concession'),
    f.act(ticket,150000,null), f.act({...base,venue:'rockhall'}),
  ]) assert.equal((await r).ok,false);
  assert.equal(f.state().money,2000);
  assert.equal((await f.act({...ticket,cents:1},99000)).error,'Unsupported order field.');
  assert.ok((await f.act(ticket,99000)).ok);
  const after=f.state();
  for(const r of [f.act(snack,99999,[4,8,4],'life.concession'),f.act(snack,200000,[4,8,4],'life.concession'),
    f.act(snack,150000,[4,0,4],'life.concession'),f.act({...snack,item:'unknown'},150000,[4,8,4],'life.concession'),
    f.act({...snack,item:'promo'},150000,[4,8,4],'life.concession')])
    assert.equal((await r).ok,false);
  assert.deepEqual(f.state(),after);
  assert.equal((await fixture(1499).act()).error,'Insufficient funds.');
});

test('museum local date, weekly hours, special early closure, free day and summer',async()=>{
  for (const [stamp,expected] of [
    ['2026-12-05T09:59:00-05:00',null],['2026-12-05T10:00:00-05:00',4000],
    ['2026-12-17T15:59:00-05:00',4000],['2026-12-17T16:00:00-05:00',null],
    ['2026-12-25T12:00:00-05:00',null],['2027-01-18T09:00:00-05:00',0],
    ['2027-07-02T19:59:00-04:00',4000],['2027-07-02T20:00:00-04:00',null],
    ['2027-11-25T12:00:00-05:00',null],
  ]) {
    const f=fixture(5000);
    const r=await f.act({...base,venue:'rockhall',event_id:'rockhall-'+stamp.slice(0,10),item:'student'},Date.parse(stamp),[1,0,1]);
    assert.equal(r.ok,expected!==null,stamp);
    assert.equal(r.receipt?.cents??null,expected);
  }
});

test('published start upgrades the schedule while preserving the original ticket and receipt', async()=>{
  const f = fixture();
  const {match} = catalog.data.events;
  const venue = 'guardians';
  const event_id = 'guardians-853879';
  const presale = {version:'before',data:{
    venues:{[venue]:catalog.data.venues.rocket},
    teams:{guardians:{...catalog.data.teams.team,venue}},
    events:{},presales:{[event_id]:{team:'guardians',venue,until:90}},
  }};
  const p = {...base,channel:'phone',venue,event_id,catalog:presale.version};
  const buy = await f.act(p,89000,[2,0,2],'life.ticket',0,presale);
  assert.ok(buy.ok,buy.err);
  const timed = {version:'after',data:{...presale.data,presales:{},
    events:{[event_id]:{...match,venue,team:'guardians'}}}};
  const prior = await f.act(p,150000,null,'life.ticket',0,timed);
  assert.deepEqual(prior.receipt,buy.receipt);
  const second = await f.act({...p,order_id:'new',catalog:timed.version},150000,[2,0,2],'life.ticket',0,timed);
  assert.equal(second.error,'You already have a ticket.');
  const food = await f.act({...p,channel:'counter',item:'snack',order_id:'food',catalog:timed.version},150000,[4,8,4],'life.concession',0,timed);
  assert.ok(food.ok,food.err);
  assert.equal(f.state().money,250);
  assert.equal(JSON.parse(f.state().extra).life_tickets[event_id].section,'basic');
});

test('phone and staffed sales bind channel to receipt and enforce service boundaries', async()=>{
  const f = fixture();
  const phone = {...base,channel:'phone'};
  const food = {...base,order_id:'snack',item:'snack'};
  const buy = await f.act(phone,80000,null);
  assert.ok(buy.ok);
  assert.equal(buy.receipt.cents,1500);
  assert.deepEqual((await f.act(phone,201000,null)).receipt,buy.receipt);
  assert.equal((await f.act(ticket)).error,'Order ID already used.');
  const after = f.state();
  for (const channel of ['phone','assisted_mobile',null,'']) {
    assert.equal((await f.act({...food,channel},150000,[4,8,4],'life.concession')).ok,false);
  }
  assert.equal((await f.act(food,150000,null,'life.concession')).ok,false);
  assert.deepEqual(f.state(),after);
  const fresh = fixture();
  for (const order of [base,{...ticket,channel:'phone'},{...ticket,channel:'assisted_mobile'},
    {...phone,channel:null},{...phone,channel:'unknown'},{...ticket,office_id:'elsewhere'}]) {
    assert.equal((await fresh.act(order)).ok,false);
  }
  assert.equal((await fresh.act(ticket,80000)).ok,false);
  assert.equal((await fresh.act({...base,channel:'phone',venue:'rockhall',item:'student',
    event_id:'rockhall-2026-12-05'}, Date.parse('2026-12-05T12:00:00-05:00'),[1,0,1])).ok,false);
  assert.equal(fresh.state().money,2000);
});
