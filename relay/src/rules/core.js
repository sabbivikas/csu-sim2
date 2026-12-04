// Core actions (relay owner). Pure, like every rules module: apply(world, pid, action, params, now, data).
//   core.state   read-only: answers with the player's state (the server sends st with every res)
export function apply(world, pid, action, params, now, data) {
  if (!world.players?.[pid]) return { ok: false, error: 'no such player', world, events: [] };
  if (action === 'core.state') return { ok: true, error: '', world, events: [] };
  return { ok: false, error: 'unknown action', world, events: [] };
}
