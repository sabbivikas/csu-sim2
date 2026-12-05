extends RefCounted
## The world manifest: world/manifest.json (outdoors, written by tools/build_world.gd; interiors appended by
## tools/build_interiors.gd) plus every world/manifest_parts/<name>.json, each {"chunks": [...]} written by one
## feature's bake tool, so feature bakes never rewrite each other's lists. Read by streamer.gd and pack_chunks.gd.

static func load_all() -> Dictionary:
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/manifest.json"))
	var ids := {}
	for c in m.chunks:
		ids[c.id] = true
	for f in ResourceLoader.list_directory("res://world/manifest_parts/"):
		if not f.ends_with(".json"):
			continue
		var part = JSON.parse_string(FileAccess.get_file_as_string("res://world/manifest_parts/" + f))
		if typeof(part) != TYPE_DICTIONARY:
			push_warning("manifest part unreadable: " + f)
			continue
		for c in part.get("chunks", []):
			if not ids.has(c.id):
				ids[c.id] = true
				m.chunks.append(c)
		m.names.append_array(part.get("names", []))      # downtown: named buildings outside the campus map
	return m
