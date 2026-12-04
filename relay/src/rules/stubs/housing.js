// Stub used only while relay/src/rules/housing.js does not exist yet (tools/gen.mjs picks it). Refuses every action
// except housing.tick, which changes nothing.
export function apply(world, pid, action, params, now, data) {
  if (action === 'housing.tick') return { ok: true, error: '', world, events: [] };
  return { ok: false, error: 'not available yet', world, events: [] };
}
