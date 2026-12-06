import locations from '../../data/photobooths.json' with { type: 'json' };
import { cleanText } from './util.js';

const poses = new Set(['still', 'wave', 'dance1', 'dance2', 'dance3', 'yawn', 'jump', 'heart', 'silly']);
const range = (c, site) => c.foodPosition && Math.hypot(
  c.foodPosition.x - site.at[0], c.foodPosition.y - site.at[1], c.foodPosition.z - site.at[2]) <= 3.2;

// Each socket opts in at the cabinet. Only these sockets get a session's looks and exposures.
// No pixels, captions or group membership are written to the relay's storage.
export class PhotoBooths {
  constructor(send, connections) {
    this.rooms = new Map();
    this.send = send;
    this.connections = connections;
  }
  tell(c, event, fields = {}) { this.send(c, {t: 'booth', event, ...fields}); }
  cast(room, event, fields) {
    for (const c of room.people.keys()) this.tell(c, event, {session: room.id, ...fields});
  }
  roster(room) {
    return Array.from(room.people, ([c, pose]) => ({id:c.cid, look:c.look, pose}));
  }
  close(room) {
    clearTimeout(room.timer);
    this.rooms.delete(room.site);
    for (const c of room.people.keys()) c.booth = null;
  }
  moved(c) {
    const room = c.booth;
    if (room && !range(c, locations[room.site])) {
      this.tell(c, 'closed', {session:room.id});
      this.leave(c);
    }
  }
  leave(c) {
    const room = c.booth;
    if (!room) return;
    room.people.delete(c);
    c.booth = null;
    if (!room.people.size) this.close(room);
    else if (room.phase === 'lobby') this.lobby(room);
  }
  lobby(room) {
    this.cast(room, 'lobby', {site:room.site, people:this.roster(room)});
  }
  handle(c, m) {
    const error = message => this.tell(c, 'error', {message});
    if (m.op === 'leave') return this.leave(c);
    if (!c.joined || !c.pid || c.hopping || c.cover !== 2) return error('Connect to the campus relay first.');
    let room = c.booth;
    if (m.op === 'join') {
      if (!Object.hasOwn(locations, m.site) || !range(c, locations[m.site])) return error('Step inside the booth.');
      if (room) return;
      room = this.rooms.get(m.site);
      if (!room) {
        room = {site:m.site, id:crypto.randomUUID(), phase:'lobby', people:new Map()};
        this.rooms.set(m.site, room);
        room.timer = setTimeout(() => {
          this.cast(room, 'closed', {});
          this.close(room);
        }, 180000);
      }
      if (room.phase !== 'lobby' || room.people.size >= 4) return error('This booth is busy.');
      room.people.set(c, 'still');
      c.booth = room;
      return this.lobby(room);
    }
    if (!room || m.session !== room.id) return;
    if (m.op === 'invite' && room.phase === 'lobby' && c.chat.take()) {
      for (const other of this.connections.values()) {
        if (other === c || other.booth || !other.joined || other.cover !== 2 || !other.st) continue;
        const [x,y,z] = locations[room.site].at;
        if (Math.hypot(other.st[1]-x,other.st[2]-y,other.st[3]-z) < 12)
          this.tell(other, 'invite', {site:room.site});
      }
      return;
    }
    if (m.op === 'pose' && poses.has(m.pose) && c.emote.take()) {
      room.people.set(c, m.pose);
      return this.cast(room, 'pose', {id:c.cid, pose:m.pose});
    }
    if (m.op !== 'start' || room.phase !== 'lobby' || room.people.keys().next().value !== c) return;
    if (!Number.isInteger(m.style) || m.style < 0 || m.style > 5 || !['strip','square'].includes(m.layout)) return error('Choose a print style.');
    for (const p of room.people.keys()) {
      if (!range(p, locations[room.site])) return error('Everyone must be inside the booth.');
    }
    clearTimeout(room.timer);
    room.phase = 'shooting';
    const date = new Intl.DateTimeFormat('en-CA', {timeZone:'America/New_York', year:'numeric',month:'2-digit',day:'2-digit'}).format(new Date());
    this.cast(room, 'start', {style:m.style, layout:m.layout, caption:cleanText(String(m.caption ?? '')).slice(0,40), date});
    let index = 0;
    const expose = () => {
      this.cast(room, 'shot', {index, people:this.roster(room)});
      if (++index === 4) this.close(room);
      else room.timer = setTimeout(expose, 3200);
    };
    room.timer = setTimeout(expose, 3200);
  }
}
