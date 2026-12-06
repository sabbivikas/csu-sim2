// node tools/life/test_economy_server.mjs — loopback WebSocket, real Worker, isolated local D1.
import assert from 'node:assert/strict';
import {readFileSync, writeFileSync, rmSync, mkdtempSync} from 'node:fs';
import {spawn, execFileSync} from 'node:child_process';
import {createServer} from 'node:net';
import {once} from 'node:events';
import {dirname, join} from 'node:path';
import {setTimeout as delay} from 'node:timers/promises';
import {stage} from './server/stage.mjs';
import {Client, LOOK} from '../../relay/test/client.mjs';

const dir = stage();
const catalog = JSON.parse(readFileSync(join(dir,'src/gen/life.json')));
const teams = ['browns','guardians','cavaliers','monsters'];
// Test-only clock control for the isolated worker. No action can change a ticket or balance here.
writeFileSync(join(dir,'fixture.js'), `import actual from './src/index.js';
import {Shard as Base} from './src/shard.js';
import {shards} from './src/zones.js';
export default {async fetch(req,env){
  const u=new URL(req.url);
  if(u.pathname==='/fixture-clock' && u.hostname==='127.0.0.1' && req.method==='POST'){
    const at=Number(await req.text());
    await Promise.all(shards('zones').map(s=>env.SHARD.get(env.SHARD.idFromName(s)).setFixtureClock(at)));
    return new Response('ok');
  }
  return actual.fetch(req,env);
}};
export class Shard extends Base {
  constructor(ctx,env){
    super(ctx,env);
    this.offset=0;
    ctx.blockConcurrencyWhile(async()=>{this.offset=await ctx.storage.get('fixture-offset') || 0;});
    this.foodClock=()=>Date.now()+this.offset;
  }
  async setFixtureClock(at){this.offset=at-Date.now();await this.ctx.storage.put('fixture-offset',this.offset);}
  async readClevelandWeather(){return {t:'weather',current:null};}
}`);
const portServer = createServer();
portServer.listen(0,'127.0.0.1');
await once(portServer,'listening');
const port = portServer.address().port;
await new Promise(r=>portServer.close(r));
const url = 'ws://127.0.0.1:'+port;
const env = {...process.env,npm_config_offline:'true',WRANGLER_SEND_METRICS:'false'};
const clients = [];
let worker;
let rid = 0;
async function connect(credentials = {}, shard='z-playhouse') {
  const c = await new Client(url+'/?shard='+shard).open();
  clients.push(c);
  c.send({t:'acct',...credentials});
  const acct = await c.wait('acct',8000,true);
  assert.equal(acct.st.life_catalog,catalog.version);
  c.send({t:'hello',look:LOOK});
  await c.wait('welcome',8000,true);
  return [c,acct];
}
async function act(c,a,p) {
  await delay(260);
  const id = ++rid;
  const result = c.wait(m=>m.t==='res' && m.rid===id,8000);
  c.send({t:'act',rid:id,a,p});
  return result;
}
function sample(c,[x,y,z]) {c.send({t:'s',x,y,z,h:0,v:0,r:0});}
try {
  execFileSync('npx',['-y','wrangler@4','d1','migrations','apply','life-test','--local'],{cwd:dir,env,stdio:'pipe'});
  worker = spawn('npx',['-y','wrangler@4','dev','fixture.js','--local','--ip','127.0.0.1','--port',String(port),'--var','SHARDS:zones'],{cwd:dir,env,detached:true,stdio:['ignore','pipe','pipe']});
  let log = '';
  worker.stdout.on('data',d=>{log+=d;});
  worker.stderr.on('data',d=>{log+=d;});
  for(let i=0; !log.includes('Ready on') && i<1200; i++) await delay(100);
  assert.ok(log.includes('Ready on'),'Worker startup timed out: '+log);
  if (process.argv.includes('--phone')) {
    await datedPresale();
    await nativePhone();
  } else {
    const museumOnly = process.argv.includes('--museum-only');
    if (!museumOnly) await datedPresale();
    for (const team of (museumOnly ? ['rockhall'] : ['rockhall',...teams])) {
      await checkout(team);
    }
    if (!museumOnly) for (const team of teams) await promotions(team);
  }
} finally {
  for(const c of clients)c.close();
  if(worker) {try{process.kill(-worker.pid,'SIGTERM');}catch{} await delay(300);}
  rmSync(dirname(dir),{recursive:true,force:true});
}

async function checkout(team) {
  const rowsForTeam = catalog.data.teams[team];
  const sport = Object.entries(catalog.data.events).find(([id,g]) => g.team === team &&
    !rowsForTeam.concessions.some(r=>r.eligible_game_ids?.includes(id)));
  if (team !== 'rockhall') {
    assert.ok(sport,'Missing nonpromotion fixture for '+team);
    assert.ok(rowsForTeam.concessions.some(r=>Number.isInteger(r.price_cents) && !r.eligible_game_ids),
      'Missing regular concession for '+team);
  }
  const instant = sport ? (sport[1].opens+60)*1000 : Date.parse('2026-12-05T12:00:00-05:00');
  await clockAt(instant);
  let [c,acct] = await connect();
  const venue = sport ? sport[1].venue : 'rockhall';
  const rows = sport && catalog.data.teams[sport[1].team];
  const section = sport ? rows.sections.find(r=>Number.isInteger(r.price_cents)) : {id:'student',price_cents:4000};
  const order = {catalog:catalog.version,order_id:'ticket_1',event_id:sport ? sport[0] : 'rockhall-2026-12-05',venue,item:section.id};
  const seller = sport && Object.entries(catalog.data.venues[venue].box_offices)[0];
  const gate = sport ? seller[1].point : catalog.data.venues[venue].kiosk;
  if (sport) Object.assign(order,{office_id:seller[0],channel:seller[1].channel});
  assert.equal((await act(c,'life.ticket',{...order,position:gate,cents:1})).ok,false);
  if (!sport) {
    const entrance = catalog.data.venues.rockhall.entrance;
    sample(c,[entrance[0],0,entrance[1]]);
    assert.equal((await act(c,'life.ticket',order)).ok,false);
    c.close();
    [c] = await connect({id:acct.id,key:acct.key},'z-interiors');
  }
  sample(c,gate);
  assert.equal((await act(c,'life.ticket',{...order,catalog:'old'})).ok,false);
  if (!sport) {
    for (const unsupported of [{item:'adult'}, {channel:'assisted_mobile'}]) {
      assert.equal((await act(c,'life.ticket',{...order,...unsupported})).ok,false);
    }
  }
  assert.equal((await act(c,'life.ticket',{...order,cents:1})).err,'Unsupported order field.');
  const bought = await act(c,'life.ticket',order);
  assert.ok(bought.ok,bought.err);
  assert.equal(bought.receipt.cents,section.price_cents);
  assert.equal(bought.st.money,acct.st.money-section.price_cents);
  assert.equal(bought.st.life_tickets[order.event_id].section,section.id);
  const cred = {id:acct.id,key:acct.key};
  c.close();
  await delay(200);
  const [resumed,back] = await connect(cred,sport ? 'z-playhouse' : 'z-interiors');
  assert.deepEqual(back.st.life_tickets,bought.st.life_tickets);
  const replay = await act(resumed,'life.ticket',order);
  assert.deepEqual(replay.receipt,bought.receipt);
  assert.deepEqual(replay.st.ledger,bought.st.ledger);
  sample(resumed,gate);
  assert.equal((await act(resumed,'life.ticket',{...order,order_id:'other'})).ok,false);
  if (sport) {
    const snack = rows.concessions.find(r=>Number.isInteger(r.price_cents) && !r.eligible_game_ids);
    const p = {...order,channel:'counter',office_id:'',order_id:'snack',item:snack.id};
    const counter = catalog.data.venues[venue].concession;
    assert.equal((await act(resumed,'life.concession',p)).ok,false);
    const [counterPeer] = await connect(cred,'z-interiors');
    const [unauthorized] = await connect({},'z-interiors');
    sample(counterPeer,counter);
    sample(unauthorized,counter);
    assert.equal((await act(counterPeer,'life.concession',{...p,channel:'phone'})).ok,false);
    assert.equal((await act(unauthorized,'life.concession',p)).ok,false);
    for (const promo of rows.concessions.filter(r=>r.eligible_game_ids)) {
      const denied = await act(counterPeer,'life.concession',{...p,item:promo.id,order_id:'promo_'+promo.id});
      assert.equal(denied.ok,false);
      assert.equal(denied.st.money,bought.st.money);
    }
    const r = await act(counterPeer,'life.concession',p);
    assert.ok(r.ok,r.err);
    assert.equal(r.st.meal.serving_id,p.order_id);
    assert.equal(r.st.money,bought.st.money-snack.price_cents);
    const eat = await act(counterPeer,'food.eat',{catalog:r.st.food_catalog,order_id:'eat',serving_id:p.order_id});
    assert.ok(eat.ok,eat.err);
    const again = await act(resumed,'life.concession',p);
    assert.deepEqual(again.receipt,r.receipt);
    assert.equal(again.st.meal,undefined);
    assert.deepEqual(again.st.ledger,r.st.ledger);
  }
  if (process.argv.includes('--game')) {
    const root = process.cwd();
    const profile = mkdtempSync(join(dir,'game-profile-'));
    const local = Object.fromEntries(new Intl.DateTimeFormat('en-US',{timeZone:'America/New_York',
      year:'numeric',month:'2-digit',day:'2-digit',hour:'2-digit',minute:'2-digit',hourCycle:'h23'})
      .formatToParts(instant).map(p=>[p.type,p.value]));
    const date = local.year+'-'+local.month+'-'+local.day+'T'+local.hour+':'+local.minute;
    // Other connected customers still stand at office.point. Enter at the public end of the queue.
    const entrance = sport ? [gate[0]+3.9*Math.sin(seller[1].yaw), gate[2]+3.9*Math.cos(seller[1].yaw)] : catalog.data.venues[venue].entrance;
    execFileSync('godot',['--headless','--path',root,'--log-file',join(profile,'game.log'),
      '--script','res://tools/life/test_economy_game.gd','--','--server='+url,'--notitle','--weather=off',
      '--time='+date,'--at='+entrance.join(',')],{cwd:root,stdio:'inherit',timeout:210000,
      env:{...env,HOME:profile,CFFIXED_USER_HOME:profile,XDG_DATA_HOME:join(profile,'data'),
        CSU_LIFE_TEST_PROFILE:profile,CSU_LIFE_TEST_URL:url,CSU_LIFE_TEST_VENUE:venue,CSU_LIFE_TEST_EVENT:order.event_id,CSU_LIFE_SECTION_CENTS:String(section.price_cents),
        CSU_LIFE_SNACK_CENTS:String(sport ? rows.concessions.find(r=>Number.isInteger(r.price_cents) && !r.eligible_game_ids).price_cents : 0)}});
  }
  if (!sport) {
    await clockAt(Date.parse('2027-01-18T08:59:00-05:00'));
    const [visitor,account] = await connect({},'z-interiors');
    const free = {...order,event_id:'rockhall-2027-01-18',order_id:'free-day'};
    sample(visitor,gate);
    assert.equal((await act(visitor,'life.ticket',free)).ok,false);
    await clockAt(Date.parse('2027-01-18T09:00:00-05:00'));
    sample(visitor,gate);
    const admitted = await act(visitor,'life.ticket',free);
    assert.ok(admitted.ok,admitted.err);
    assert.equal(admitted.receipt.cents,0);
    assert.equal(admitted.st.money,account.st.money);
    assert.equal(admitted.st.life_tickets[free.event_id].section,'student');
    console.log('PASS Rock Hall free day, 9 am opening, zero debit and dated ticket');
  }
  console.log('PASS loopback D1 '+team+' ticket, position, version, one debit, persisted gate, duplicate and reconnect'+(sport?', concessions, account isolation, food.eat and replay':''));
  for(const c of clients.splice(0)) c.close();
}

async function clockAt(instant) {
  const res = await fetch('http://127.0.0.1:'+port+'/fixture-clock',{method:'POST',body:String(instant)});
  assert.equal(res.status,200);
}

async function promotions(team) {
  const inventory = catalog.data.teams[team];
  for (const promo of inventory.concessions.filter(r=>r.eligible_game_ids?.length)) {
    const event_id = promo.eligible_game_ids[0];
    const game = catalog.data.events[event_id];
    const venue = catalog.data.venues[game.venue];
    const order = {catalog:catalog.version,event_id,venue:game.venue,order_id:'ticket',
      item:inventory.sections.find(row=>Number.isInteger(row.price_cents)).id};
    await clockAt((game.opens-60)*1000);
    const [c,account] = await connect();
    const ticket = await act(c,'life.ticket',{...order,channel:'phone'});
    assert.ok(ticket.ok,ticket.err);
    const [inside] = await connect({id:account.id,key:account.key},'z-interiors');
    const p = {...order,order_id:'promo',item:promo.id};
    sample(inside,venue.concession);
    assert.equal((await act(inside,'life.concession',p)).ok,false);
    await clockAt(game.opens*1000);
    sample(inside,venue.concession);
    const sale = await act(inside,'life.concession',p);
    assert.ok(sale.ok,sale.err);
    assert.equal(sale.st.money,ticket.st.money-promo.price_cents);
    assert.equal(sale.receipt.cents,promo.price_cents);
    assert.ok((await act(inside,'food.eat',{catalog:sale.st.food_catalog,order_id:'eat',serving_id:'promo'})).ok);
    await clockAt(game.ends*1000);
    sample(inside,venue.concession);
    assert.equal((await act(inside,'life.concession',{...p,order_id:'after'})).ok,false);
    console.log('PASS promotion',promo.id,event_id,promo.price_cents,'cents, both service boundaries');
    for(const client of clients.splice(0)) client.close();
  }
}


async function datedPresale() {
  const [event_id, presale] = Object.entries(catalog.data.presales).sort((a,b)=>a[1].until-b[1].until)[0];
  assert.equal(catalog.data.events[event_id],undefined);
  const {venue,until} = presale;
  const {concession} = catalog.data.venues[venue];
  const {sections,concessions} = catalog.data.teams[presale.team];
  const section = sections.find(row=>Number.isInteger(row.price_cents));
  const snack = concessions.find(row=>Number.isInteger(row.price_cents) && !row.eligible_game_ids);
  const order = {venue,event_id,catalog:catalog.version,order_id:'advance',item:section.id,channel:'phone'};
  await clockAt(Date.parse('2026-12-05T12:00:00-05:00'));
  const [c,account] = await connect();
  for (const [action,fields,error] of [
    ['life.ticket',{venue:'rocket'},'Unavailable for this event.'],
    ['life.ticket',{item:'unlisted-section'},'Unavailable for this event.'],
    ['life.ticket',{channel:'counter'},'Unavailable through this channel.'],
    ['life.ticket',{cents:1},'Unsupported order field.'],
    ['life.ticket',{price_cents:1},'Unsupported order field.'],
  ]) {
    const denied = await act(c,action,{...order,...fields});
    assert.equal(denied.err,error);
    assert.equal(denied.st.money,account.st.money);
    assert.deepEqual(denied.st.life_tickets,account.st.life_tickets);
    assert.deepEqual(denied.st.ledger,account.st.ledger);
    console.log('PASS WebSocket rejected',fields,'without debit or ticket');
  }
  const buy = await act(c,'life.ticket',order);
  assert.ok(buy.ok,buy.err);
  assert.equal(buy.st.money,account.st.money-section.price_cents);
  assert.equal(buy.st.life_tickets[event_id].section,section.id);
  const duplicate = await act(c,'life.ticket',{...order,order_id:'second'});
  assert.equal(duplicate.err,'You already have a ticket.');
  assert.deepEqual(duplicate.st.ledger,buy.st.ledger);
  await clockAt(until*1000);
  const [other,newAccount] = await connect();

  const stopped = await act(other,'life.ticket',order);
  assert.equal(stopped.err,'Unavailable for this event.');
  assert.equal(stopped.st.money,newAccount.st.money);
  const [inside,back] = await connect({id:account.id,key:account.key},'z-interiors');
  assert.deepEqual(back.st.life_tickets,buy.st.life_tickets);
  sample(inside,concession);
  const closed = await act(inside,'life.concession',{...order,channel:'counter',order_id:'food',item:snack.id});
  assert.equal(closed.err,'Unavailable for this event.');
  const replay = await act(inside,'life.ticket',order);
  assert.deepEqual(replay.receipt,buy.receipt);
  assert.deepEqual(replay.st.ledger,buy.st.ledger);
  console.log('PASS dated Guardians advance ticket',event_id,section.price_cents,'cents: recover, duplicate, cutoff, concessions closed');
  for (const client of clients.splice(0)) client.close();
}

// Use one persistent native account across two app launches and two Cleveland dates.
async function nativePhone() {
  const profile = mkdtempSync(join(dir,'phone-profile-'));
  const root = process.cwd();
  for (const [phase,date,offset] of [
    ['buy','2026-12-05T12:00','-05:00'],['scan','2026-12-06T18:02','-05:00'],
  ]) {
    await clockAt(Date.parse(date+':00'+offset));
    const display = process.argv.includes('--shots') ? ['--resolution','402x800'] : ['--headless'];
    execFileSync('godot',[...display,'--path',root,'--log-file',join(profile,phase+'.log'),
      '--script','res://tools/life/test_phone_relay.gd','--','--server='+url,'--notitle','--weather=off',
      '--phone','--time='+date,'--at=-865,730'],{stdio:'inherit',timeout:150000,
      env:{...env,HOME:profile,CFFIXED_USER_HOME:profile,XDG_DATA_HOME:join(profile,'data'),
        CSU_LIFE_TEST_PROFILE:profile,CSU_LIFE_TEST_URL:url,CSU_PHONE_PHASE:phase}});
  }
}
