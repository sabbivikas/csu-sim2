// Stub used only while relay/src/rules/school.js does not exist yet (tools/gen.mjs picks it). Refuses every action
// except school.tick, which changes nothing.
export function apply(world, pid, action, params, now, data) {
  if (action === 'school.tick') return { ok: true, error: '', world, events: [] };
  return { ok: false, error: 'not available yet', world, events: [] };
}
