// Relationships and mail belong to authenticated economy accounts. Only the
// owner receives their inbox. Account-version checks commit both ends together.
import { museumOffer } from '../life.mjs';
import { make } from './college.js';
import { ORDER, WEEK } from './school.js';
import beats from '../../../data/story/beats.json' with { type: 'json' };
const ids = new Set(beats.map((b) => b.id));
const init = (p) => (p.social ??= { friends: {}, requests: {}, blocked: [], mail: [], made: 0 });
export function needs(world, pid, action, params) {
  if (action === 'social.visit') return { players: Object.keys(world.players[pid].social?.friends ?? {}) };
  return { players: typeof params.to === 'string' ? [params.to] : [] };
}
const filter = /\b(fuck\w*|shit\w*|bitch\w*|asshole\w*|cunt\w*|nigg\w*|fagg\w*)\b/giu;
export function apply(world, pid, action, q, now, data) {
  const me = world.players[pid],
    s = init(me);
  const fail = (error) => ({ ok: false, error, world });
  const ok = { ok: true, world, events: [] };
  if (action === 'social.seen') {
    if (!ids.has(q.id)) return fail('Unknown story beat');
    me.story ??= [];
    if (!me.story.includes(q.id)) {
      me.story.push(q.id);
      (s.story_dates ??= {})[q.id] = now;
    }
    return ok;
  }
  if (action === 'social.ranking') {
    s.hidden = q.hidden === true;
    return ok;
  }
  if (action === 'social.visit') {
    const pass = me.life_tickets?.[q.event];
    if (!pass || !validVisit(pass, q.event, data, pid))
      return fail('Scan your ticket or take your assigned seat first');
    s.visit = { event: q.event, section: pass.section };
    for (const friend of Object.keys(s.friends)) {
      const peer = world.players[friend];
      if (peer && pairVisit(me, peer, data)) {
        for (const to of [pid, friend])
          ok.events.push({ to, kind: 'social', text: 'Campus memory saved: a ticketed outing together.' });
      }
    }
    return ok;
  }
  if (action === 'social.group_message') {
    const group = world.units[me.lease];
    const peers = (group?.occupants ?? [])
      .filter((id) => Object.hasOwn(s.friends, id))
      .map((id) => world.players[id])
      .filter((p) => p?.social?.friends?.[pid] && !p.social.blocked.includes(pid));
    if (!peers.length) return fail('Share a lease with an accepted friend first');
    return message([[s, pid, true], ...peers.map((p) => [p.social, pid, false])], me.lease);
  }
  const matches = Object.values(world.players).filter(
    (p) =>
      p.name &&
      p.name.toLowerCase() ===
        String(q.name ?? '')
          .trim()
          .toLowerCase(),
  );
  const peer =
    (Object.hasOwn(world.players, q.to) ? world.players[q.to] : null) ??
    (matches.length === 1 ? matches[0] : null);
  if (!peer || peer === me) return fail('Choose another player. For duplicate names use the nearby list.');
  const id = peer.id,
    other = init(peer);
  if (action === 'social.unblock') {
    s.blocked = s.blocked.filter((x) => x !== id);
    delete s.block_names?.[id];
    return ok;
  }
  if (action === 'social.block') {
    (s.block_names ??= {})[id] = peer.name;
    if (!s.blocked.includes(id)) s.blocked.push(id);
    delete s.friends[id];
    delete other.friends[pid];
    delete s.requests[id];
    delete other.requests[pid];
    s.mail = s.mail.filter((m) => m.peer !== id);
    return ok;
  }
  if (s.blocked.includes(id) || other.blocked.includes(pid)) return fail('Player unavailable');
  if (action === 'social.request') {
    if (Object.hasOwn(s.friends, id) || Object.hasOwn(other.requests, pid))
      return fail('Already friends or requested');
    if (now - (s.requestAt ?? 0) < 3 || Object.keys(other.requests).length >= 32)
      return fail('Try again later');
    other.requests[pid] = me.name;
    s.requestAt = now;
    return ok;
  }
  if (action === 'social.decline') {
    delete s.requests[id];
    return ok;
  }
  if (action === 'social.accept') {
    if (!Object.hasOwn(s.requests, id)) return fail('No pending request');
    if ([s, other].some((x) => Object.keys(x.friends).length >= 48)) return fail('Friends list full');
    delete s.requests[id];
    delete other.requests[pid];
    s.friends[id] = peer.name;
    other.friends[pid] = me.name;
    s.made++;
    other.made++;
    return ok;
  }
  if (!Object.hasOwn(s.friends, id)) return fail('Friends only');
  if (action === 'social.message')
    return message(
      [
        [s, id, true],
        [other, pid, false],
      ],
      '',
    );
  function message(recipients, group) {
    if (now - (s.sent ?? 0) < 2) return fail('Give it a second');
    const text = String(q.text ?? '')
      .normalize('NFKC')
      .replace(/[\p{C}]/gu, '')
      .trim()
      .slice(0, 140)
      .replace(filter, '•••');
    if (!text) return fail('Write a message first');
    s.sent = now;
    for (const [box, from, out] of recipients) {
      box.mail.push({ peer: from, text, out, at: now, ...(group ? { group } : {}) });
      box.mail = box.mail.slice(-80);
    }
    return ok;
  }
  const pos = data.positions?.[pid],
    near = data.positions?.[id];
  if (!pos || !near || Math.hypot(pos.x - near.x, pos.y - near.y, pos.z - near.z) > 10)
    return fail('Meet your friend in the same place');
  if (action === 'social.study') {
    const c = make(data.college).at(now);
    const desk = data.jobs.jobs.find((j) => j.id === 'lib_desk').at;
    if (Math.hypot(pos.x - desk[0], pos.z - desk[2]) > 50) return fail('Meet at Michael Schwartz Library');
    const exam = ORDER.find((e) => WEEK[e] >= c.week);
    const course = me.school?.items?.find(
      (it) => !it.kind && it.code === q.code && peer.school?.items?.some((x) => x.code === it.code),
    );
    if (
      !course ||
      !exam ||
      [me, peer].some(
        (p) =>
          p.school.sem !== c.semester ||
          p.school.open?.code === course.code ||
          p.school.rec?.[course.code]?.ex?.[exam] != null,
      )
    )
      return fail('Choose a shared current course before opening the exam');
    if (
      [me, peer].every(
        (p) => p.school.study?.[course.code]?.[0] === c.semester && p.school.study[course.code][1] === exam,
      )
    )
      return fail('Already prepared for this exam');
    for (const p of [me, peer]) {
      p.school.study ??= {};
      p.school.study[course.code] = [c.semester, exam];
    }
    ok.events.push(
      ...[pid, id].map((to) => ({
        to,
        kind: 'school',
        text: 'Study session done. +3 points on your next ' + course.code + ' exam.',
      })),
    );
    return ok;
  }
  if (action === 'social.outing') {
    if (!pairVisit(me, peer, data))
      return fail('Check in at the same seats or scan both Rock Hall tickets today');
    return ok;
  }
  return fail('Unknown action');
}

function validVisit(pass, event, data, id) {
  const pos = data.positions?.[id],
    venue = data.venues?.[pass.venue];
  if (!pos || !venue || Math.hypot(pos.x - venue.entrance[0], pos.z - venue.entrance[1]) > 270) return false;
  if (pass.venue === 'rockhall')
    return pos.y >= 120 && !!museumOffer(data.life.museum, event, data.visitTime);
  const game = data.life.events[event];
  return (
    game?.venue === pass.venue &&
    game.opens * 1000 <= data.visitTime &&
    data.visitTime < game.ends * 1000 &&
    pos.y >= 2
  );
}
function pairVisit(me, peer, data) {
  const a = me.social.visit,
    b = peer.social?.visit;
  if (!a || a.event !== b?.event || a.section !== b.section) return false;
  if (
    ![me, peer].every(
      (p) => p.life_tickets?.[a.event] && validVisit(p.life_tickets[a.event], a.event, data, p.id),
    )
  )
    return false;
  const x = data.positions[me.id],
    y = data.positions[peer.id];
  if (Math.hypot(x.x - y.x, x.y - y.y, x.z - y.z) > 10) return false;
  if ([me, peer].every((p) => p.social.outings?.includes(a.event))) return false;
  for (const p of [me, peer]) {
    const outings = (p.social.outings ??= []);
    if (!outings.includes(a.event)) outings.push(a.event);
  }
  return true;
}
