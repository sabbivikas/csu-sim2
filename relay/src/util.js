// Small helpers shared by the relay (overnight build, 4 Dec 2026).

import { wardrobe } from "../../data/wardrobe/relay.mjs"; // styles

// A look is only ever a few short strings and colour numbers (same rules as tools/net/relay.mjs cleanLook).
const LOOK_STR = ['body', 'top', 'hair', 'bottom', 'hat', 'shoes', 'bag', 'glasses', 'height', 'face', 'facialHair', 'lanyard'];
const LOOK_NUM = ['hairColor', 'skin', 'topColor', 'pants', 'hatColor', 'shoeColor'];
export function cleanName(s) {
  return typeof s === 'string' ? s.replace(/[^\p{L}\p{N} _.-]/gu, '').trim().slice(0, 16) : '';
}
export function cleanLook(raw) {
  const o = raw && typeof raw === 'object' ? raw : {}, out = {};
  for (const k of LOOK_STR) if (typeof o[k] === 'string' && /^[a-z]{1,10}$/.test(o[k])) out[k] = o[k];
  for (const k of LOOK_NUM) if (Number.isInteger(o[k]) && o[k] >= 0 && o[k] <= 0xffffff) out[k] = o[k];
  const styles = wardrobe(o.wardrobe); // styles
  if (styles) out.wardrobe = styles;
  if (typeof o.name === 'string') out.name = cleanName(o.name);
  return out;
}
export const CHAT_LEN = 140;
export function cleanText(t, n = CHAT_LEN) {
  return typeof t === 'string' ? t.replace(/[\u0000-\u001f\u007f]/g, ' ').trim().slice(0, n) : '';
}
export function cleanEmote(e) {
  return typeof e === 'string' ? e.toLowerCase().replace(/[^a-z0-9_]/g, '').slice(0, 16) : '';
}
export const num = (v, lo, hi) => (Number.isFinite(v) ? Math.min(hi, Math.max(lo, v)) : 0);

// Token bucket: `rate` tokens a second, at most `burst`. take() is false when empty.
export class Bucket {
  constructor(rate, burst) { this.rate = rate; this.burst = burst; this.t = burst; this.at = Date.now(); }
  take(n = 1) {
    const now = Date.now();
    this.t = Math.min(this.burst, this.t + (now - this.at) / 1000 * this.rate); this.at = now;
    if (this.t < n) return false;
    this.t -= n; return true;
  }
}
// Fixed-window counters keyed by string (per IP), forgetting old keys.
export class Windows {
  constructor(seconds, max) { this.s = seconds * 1000; this.max = max; this.m = new Map(); }
  hit(key, n = 1) {   // true if still allowed after counting
    const now = Date.now();
    let w = this.m.get(key);
    if (!w || now - w.at > this.s) { w = { at: now, n: 0 }; this.m.set(key, w); }
    w.n += n;
    if (this.m.size > 5000) for (const [k, v] of this.m) if (now - v.at > this.s) this.m.delete(k);
    return w.n <= this.max;
  }
  count(key) { const w = this.m.get(key); return w && Date.now() - w.at <= this.s ? w.n : 0; }
}

// Randomness (crypto) and hashing.
const B32 = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';   // Crockford base32: no I L O U
export function randB32(n) {
  const b = crypto.getRandomValues(new Uint8Array(n));
  let s = ''; for (let i = 0; i < n; i++) s += B32[b[i] & 31];
  return s;
}
export function randKey(bytes = 32) {
  const b = crypto.getRandomValues(new Uint8Array(bytes));
  let s = ''; for (const x of b) s += String.fromCharCode(x);
  return btoa(s).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}
export async function sha256(text) {
  const d = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(text));
  return [...new Uint8Array(d)].map((x) => x.toString(16).padStart(2, '0')).join('');
}
// A recovery code as typed: upper case, letters and digits only, O -> 0, I/L -> 1 (Crockford), no U.
export function normCode(c) {
  return typeof c === 'string' ? c.toUpperCase().replace(/[^A-Z0-9]/g, '').replace(/O/g, '0').replace(/[IL]/g, '1').slice(0, 64) : '';
}
export const RECOVERY_LEN = 20;                         // 20 x 5 bits = 100 random bits
export function newRecoveryCode() {
  const c = randB32(RECOVERY_LEN);
  return c.match(/.{5}/g).join('-');                  // shown as XXXXX-XXXXX-XXXXX-XXXXX
}
