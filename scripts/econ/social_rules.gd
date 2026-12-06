extends RefCounted

# Offline profiles retain guide texts in the same save as their lease and grades.
static func apply(world: Dictionary, pid: String, action: String, params: Dictionary, _now: int, _data: Dictionary) -> Dictionary:
	if action != "social.seen":
		return {"ok":false,"error":"Join a multiplayer relay to use friends and rankings."}
	var p: Dictionary = world.players[pid]
	if not p.has("story"): p.story = []
	if not params.id in p.story: p.story.append(params.id)
	return {"ok":true,"world":world}
