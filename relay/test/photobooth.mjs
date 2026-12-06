// Run against an isolated local Wrangler relay. The optional "guests" mode joins a rendered tour.
import assert from 'node:assert/strict';
import {setTimeout as wait} from 'node:timers/promises';
import sites from '../../data/photobooths.json' with {type:'json'};
const origin = process.argv[2] ?? 'ws://127.0.0.1:8787';
if (!/^ws:\/\/(127\.0\.0\.1|localhost):\d+$/.test(origin)) throw Error('Use a local test relay');
const clients = [];
const site = process.argv[3] === 'guests' ? 'square' : 'student';
const [x,y,z] = sites[site].at;
async function until(condition) {
  const end = Date.now()+45000;
  while (!condition()) {
    if (Date.now()>end) throw Error('Timed out waiting for '+condition);
    await wait(60);
  }
}
async function connect(i) {
  const ws = new WebSocket(origin);
  const events = [];
  const send = fields => ws.send(JSON.stringify(fields));
  ws.onmessage = e => events.push(JSON.parse(e.data));
  await until(()=>ws.readyState===1);
  send({t:'cover',v:2});
  send({t:'acct'});
  await until(()=>events.some(m=>m.t==='acct'));
  send({t:'hello',look:{name:'Guest '+i,body:['broad','f','slim','f','m'][i],skin:[0xc99a76,0x7d5236,0xf1d3b8,0xa9764f,0x38261f][i],hair:['curly','bob','buzz','braids','afro'][i],top:['jacket','sweater','shirt','tee','puffer'][i],topColor:[0x5d6237,0xe0a3b6,0x7fb1cf,0xd7a739,0x27406b][i]}});
  await until(()=>events.some(m=>m.t==='welcome'));
  send({t:'s',x,y,z,h:0,v:0});
  const c = {ws,events,send,join:()=>send({t:'booth',op:'join',site})};
  clients.push(c);
  return c;
}
try {
  if (process.argv[3]==='guests') {
    for(let i=1;i<=2;i++) (await connect(i)).join();
    await until(()=>clients.every(c=>c.events.some(m=>m.event==='start')));
    for(const [i,c] of clients.entries()){
      const session=c.events.find(m=>m.event==='start').session;
      c.send({t:'booth',op:'pose',session,pose:i?'heart':'wave'});
    }
    await until(()=>clients.every(c=>c.events.filter(m=>m.event==='shot').length===4));
  } else {
    for(let i=0;i<5;i++) await connect(i);
    for(const size of [2,3,4]){
      for(const c of clients) c.events.length=0;
      for(const c of clients.slice(0,size)) c.join();
      await until(()=>clients[0].events.some(m=>m.event==='lobby' && m.people.length===size));
      const session=clients[0].events.find(m=>m.event==='lobby').session;
      if(size===4){
        clients[4].join();
        await until(()=>clients[4].events.some(m=>m.event==='error'));
      }
      clients[0].send({t:'booth',op:'start',session,style:size,layout:'square',caption:'On campus'});
      await until(()=>clients[0].events.some(m=>m.event==='start'));
      clients[1].send({t:'booth',op:'pose',session,pose:'heart'});
      await until(()=>clients.slice(0,size).every(c=>c.events.filter(m=>m.event==='shot').length===4));
      const shots=clients[0].events.filter(m=>m.event==='shot');
      assert.deepEqual(shots.map(m=>m.index),[0,1,2,3]);
      assert(shots.every(m=>m.people.length===size && m.people.some(p=>p.pose==='heart')));
      for(const c of clients.slice(1,size)) assert.deepEqual(c.events.filter(m=>m.event==='shot'),shots);
      for(const c of clients.slice(size)) assert(!c.events.some(m=>['lobby','start','pose','shot'].includes(m.event)));
      console.log(size+' participants: four matching private exposures, spectator excluded');
    }
  }
} finally { for(const c of clients) c.ws.close(); }
