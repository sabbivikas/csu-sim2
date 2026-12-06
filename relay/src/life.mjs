// Executed inside the ordinary authenticated Shard action queue. D1's players_ver trigger
// rejects writes based on a stale player row, including races with existing food/jobs actions.
import {officeAllows} from './box_office.mjs';

const reject = error => ({ok:false, error});
const local = new Intl.DateTimeFormat('en-US', {timeZone:'America/New_York', year:'numeric',
  month:'2-digit', day:'2-digit', hour:'2-digit', minute:'2-digit', hourCycle:'h23'});

export function museumOffer(museum, eventId, at) {
  const d = Object.fromEntries(local.formatToParts(at).map(p => [p.type,p.value]));
  const date = [d.year,d.month,d.day].join('-');
  if (eventId !== 'rockhall-' + date) return;
  const weekday = new Date(date+'T12:00:00Z').getUTCDay();
  const h = museum.hours;
  const holiday = (+d.month === 12 && +d.day === 25) ||
    (+d.month === 11 && weekday === 4 && +d.day >= 22 && +d.day <= 28);
  const range = h.exceptions[date] ?? (holiday ? [] :
    (h.summer_months.includes(+d.month) ? h.summer : h.standard)[weekday]);
  const minute = +d.hour*60 + +d.minute;
  if (range?.length !== 2 || minute < range[0] || minute >= range[1]) return;
  const cents = museum.admission.free_dates.includes(date) ? 0 : museum.admission.student_usd*100;
  return {id:'student', label:'CSU student admission · Viking Card', price_cents:cents};
}

function offer(data, ticket, p, at) {
  if (p.venue === 'rockhall') {
    return ticket && p.item === 'student' && museumOffer(data.museum, p.event_id, at);
  }
  let g = Object.hasOwn(data.events, p.event_id) && data.events[p.event_id];
  if (g) {
    if (at >= g.ends*1000 || (!ticket && at < g.opens*1000)) return;
  } else {
    if (!ticket || !Object.hasOwn(data.presales ?? {}, p.event_id)) return;
    g = data.presales[p.event_id];
    if (at >= g.until*1000) return;
  }
  if (g.venue !== p.venue) return;
  const team = data.teams[g.team];
  if (team?.venue !== p.venue) return;
  return team[ticket ? 'sections' : 'concessions'].find(r => r.id === p.item && (!r.eligible_game_ids || r.eligible_game_ids.includes(p.event_id)));
}

function near(pos, point, radius, at) {
  return point?.length === 3 && pos && Number.isFinite(pos.at) && at >= pos.at && at-pos.at <= 10000 &&
    Math.abs(pos.y-point[1]) <= 2 && Math.hypot(pos.x-point[0], pos.z-point[2]) <= radius;
}

export async function runLife(db, pid, action, p, position, clock, catalog) {
  const ticket = action === 'life.ticket';
  if (!ticket && action !== 'life.concession') return reject('Unknown venue action.');
  if (!p || !['venue','event_id','item','catalog','order_id'].every(k => typeof p[k] === 'string' && p[k].length > 0 && p[k].length <= 128) ||
      !/^[A-Za-z0-9_-]+$/.test(p.order_id)) return reject('Incomplete order.');
  if (Object.keys(p).some(k => !['venue','event_id','item','catalog','order_id','channel','office_id'].includes(k)))
    return reject('Unsupported order field.');
  const {channel = 'counter', office_id = ''} = p;
  if (!['counter','phone','assisted_mobile'].includes(channel) || typeof office_id !== 'string')
    return reject('Invalid sale channel.');
  const identity = [action,p.catalog,p.venue,p.event_id,p.item];
  if (channel !== 'counter' || office_id !== '') identity.push(channel,office_id);
  const request = JSON.stringify(identity);
  for (let i=0; i<5; i++) {
    const row = await db.prepare(`SELECT p.money,p.ledger,p.extra,p.ver,f.request,f.receipt FROM players p
      LEFT JOIN life_receipts f ON f.pid=p.pid AND f.order_id=? WHERE p.pid=?`).bind(p.order_id,pid).first();
    if (!row) return reject('No account.');
    if (row.receipt) return row.request === request ? {ok:true,receipt:JSON.parse(row.receipt)} : reject('Order ID already used.');
    if (p.catalog !== catalog.version) return reject('Venue catalog changed.');
    const now = clock();
    const venue = Object.hasOwn(catalog.data.venues,p.venue) && catalog.data.venues[p.venue];
    const item = venue && offer(catalog.data,ticket,p,now);
    if (!item || !Number.isSafeInteger(item.price_cents) || item.price_cents < 0) return reject('Unavailable for this event.');
    const sportsTicket = ticket && p.venue !== 'rockhall';
    if (sportsTicket && channel !== 'phone') {
      if (!officeAllows(catalog.data,p.venue,office_id,channel,p.event_id,Math.floor(now/1000)))
        return reject('Unavailable through this channel.');
      if (!near(position(),venue.box_offices[office_id].point,3,now)) return reject('Walk to the service point.');
    } else {
      if (office_id !== '' || (!sportsTicket && channel !== 'counter' && !(ticket && channel === 'phone'))) return reject('Unavailable through this channel.');
      if (channel !== 'phone' && !near(position(),ticket ? venue.kiosk : venue.concession,ticket ? 2.2 : 3,now))
        return reject('Walk to the service point.');
    }
    const extra = JSON.parse(row.extra);
    const ledger = JSON.parse(row.ledger);
    const tickets = extra.life_tickets ?? {};
    const held = tickets[p.event_id];
    if (ticket && held) return reject('You already have a ticket.');
    if (!ticket && held?.venue !== p.venue) return reject('Ticket required.');
    if (!ticket && extra.meal && Object.keys(extra.meal).length) return reject('Finish your meal first.');
    if (row.money < item.price_cents) return reject('Insufficient funds.');
    if (ticket) {
      tickets[p.event_id] = {venue:p.venue, section:item.id, label:item.label, paid_cents:item.price_cents};
      extra.life_tickets = tickets;
    } else {
      extra.meal = {venue:p.venue, name:item.label, paid_cents:item.price_cents, shape:item.shape || 'bag', serving_id:p.order_id};
    }
    const at = Math.floor(now/1000);
    const receipt = {order_id:p.order_id, action, channel, office_id, venue:p.venue, event_id:p.event_id, item:item.id, cents:item.price_cents, at};
    ledger.push([at,-item.price_cents,venue.name+' · '+item.label]);
    try {
      await db.batch([
        db.prepare('INSERT INTO life_receipts(pid,order_id,request,receipt) VALUES(?,?,?,?)')
          .bind(pid,p.order_id,request,JSON.stringify(receipt)),
        db.prepare('UPDATE players SET money=?, ledger=?, extra=?, ver=? WHERE pid=?')
          .bind(row.money-item.price_cents,JSON.stringify(ledger.slice(-50)),JSON.stringify(extra),row.ver+1,pid),
      ]);
      return {ok:true,receipt};
    } catch (e) {
      if (!/conflict|UNIQUE constraint/i.test(String(e.message)+' '+String(e.cause?.message))) throw e;
    }
  }
  return reject('busy, try again');
}
