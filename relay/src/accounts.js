// Guest accounts (overnight build, 4 Dec 2026). No login: the server makes a player id, a secret device key
// (256 random bits; only its SHA-256 is stored) and a recovery code (100 random bits, shown once; only its SHA-256
// is stored). Recovering on another device gives that device its own new key; the old device keeps working.
// Google sign-in later: {t:'acct', google_token} is reserved (answered {t:'err', e:'not yet'}); it would map a
// verified Google subject to a pid in a new table and return {t:'acct', id, key, st} like a recovery.
import { randB32, randKey, sha256, normCode, newRecoveryCode, RECOVERY_LEN } from './util.js';
import { rowToPlayer } from './econ.js';

export async function createGuest(db, now, startMoney) {
  for (let i = 0; i < 3; i++) {
    const pid = 'g' + randB32(12), key = randKey(32), code = newRecoveryCode();
    try {
      const [, , , sel] = await db.batch([
        db.prepare('INSERT INTO players (pid, money, created, last_seen) VALUES (?, ?, ?, ?)').bind(pid, startMoney, now, now),
        db.prepare('INSERT INTO keys (key_hash, pid, created) VALUES (?, ?, ?)').bind(await sha256(key), pid, now),
        db.prepare('INSERT INTO recovery (code_hash, pid, created) VALUES (?, ?, ?)').bind(await sha256(normCode(code)), pid, now),
        db.prepare('SELECT * FROM players WHERE pid = ?').bind(pid),
      ]);
      const row = sel.results[0];
      return { pid, key, code, row, player: rowToPlayer(row) };
    } catch (e) { if (!/UNIQUE/i.test(String(e?.message))) throw e; }
  }
  throw new Error('could not create account');
}

export async function resume(db, pid, key, now) {
  if (typeof pid !== 'string' || typeof key !== 'string' || key.length < 20 || key.length > 100 || pid.length > 40) return null;
  const k = await db.prepare('SELECT pid FROM keys WHERE key_hash = ?').bind(await sha256(key)).first();
  if (!k || k.pid !== pid) return null;
  return touch(db, pid, now);
}

export async function recover(db, code, now) {
  const c = normCode(code);
  if (c.length !== RECOVERY_LEN) return null;
  const r = await db.prepare('SELECT pid FROM recovery WHERE code_hash = ?').bind(await sha256(c)).first();
  if (!r) return null;
  const key = randKey(32);
  await db.prepare('INSERT INTO keys (key_hash, pid, created) VALUES (?, ?, ?)').bind(await sha256(key), r.pid, now).run();
  const row = await touch(db, r.pid, now);
  return row && { ...row, key };
}

async function touch(db, pid, now) {
  const [, sel] = await db.batch([
    db.prepare('UPDATE players SET last_seen = ?, ver = ver + 1 WHERE pid = ?').bind(now, pid),
    db.prepare('SELECT * FROM players WHERE pid = ?').bind(pid),
  ]);
  const row = sel.results[0];
  return row ? { pid, row, player: rowToPlayer(row) } : null;
}

export async function saveProfile(db, pid, name, look) {
  await db.prepare('UPDATE players SET name = ?, look = ?, ver = ver + 1 WHERE pid = ?').bind(name, JSON.stringify(look), pid).run();
}
