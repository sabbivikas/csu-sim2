extends RefCounted

# Offline profiles retain guide texts in the same save as their lease and grades.
static func apply(world: Dictionary, pid: String, action: String, params: Dictionary, now: int, _data: Dictionary) -> Dictionary:
	if action != "social.seen":
		return {"ok":false,"error":"Join a multiplayer relay to use friends and rankings."}
	var p: Dictionary = world.players[pid]
	if not p.has("story"): p.story = []
	if not params.id in p.story:
		p.story.append(params.id)
		if not p.has("social"): p.social = {}
		if not p.social.has("story_dates"): p.social.story_dates = {}
		p.social.story_dates[params.id] = now
	return {"ok":true,"world":world}
