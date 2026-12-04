// A tiny test client for the relay (Node 22+ global WebSocket). Collects every message; wait(pred) resolves with
// the first message (from now on, or already received if `past`) that matches.
export class Client {
  constructor(url, label = '') { this.url = url; this.label = label; this.msgs = []; this.waiters = []; this.closed = false; }
  open() {
    return new Promise((res, rej) => {
      const ws = this.ws = new WebSocket(this.url);
      ws.onopen = () => res(this);
      ws.onerror = (e) => rej(new Error('ws error ' + this.label));
      ws.onclose = () => { this.closed = true; };
      ws.onmessage = (e) => {
        let m; try { m = JSON.parse(e.data); } catch { return; }
        m._at = Date.now(); m._len = e.data.length;
        this.msgs.push(m);
        for (const w of [...this.waiters]) if (w.pred(m)) { this.waiters.splice(this.waiters.indexOf(w), 1); clearTimeout(w.timer); w.res(m); }
      };
    });
  }
  send(m) { this.ws.send(typeof m === 'string' ? m : JSON.stringify(m)); }
  wait(pred, ms = 4000, past = false) {
    if (typeof pred === 'string') { const t = pred; pred = (m) => m.t === t; }
    if (past) { const m = this.msgs.find(pred); if (m) return Promise.resolve(m); }
    return new Promise((res, rej) => {
      const w = { pred, res, timer: setTimeout(() => { this.waiters.splice(this.waiters.indexOf(w), 1); rej(new Error(`timeout waiting (${this.label}) for ${pred}`)); }, ms) };
      this.waiters.push(w);
    });
  }
  since(t0, pred) { return this.msgs.filter((m) => m._at >= t0 && pred(m)); }
  close() { try { this.ws.close(); } catch { } }
}
export const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
// Old game's look format (tools/net/bots.mjs).
export const LOOK = { body: 'm', top: 'hoodie', hair: 'short', bottom: 'trousers', hat: 'none', shoes: 'sneakers', bag: 'backpack',
  glasses: 'none', face: 'oval', facialHair: 'none', height: 'medium', lanyard: 'no', hairColor: 0x241c18, skin: 0xc99a76,
  topColor: 0x006747, pants: 0x2c3646, hatColor: 0x1e2024, shoeColor: 0xe9e6de };
