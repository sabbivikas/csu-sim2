extends RefCounted
## Lake Erie's outline and the things that stand in it, shared by the lake bake (tools/downtown/build_lake.gd) and
## the tile bake (tools/downtown/build_downtown.gd: where a tile's ground stops).
##
##   lake(world)      the lake as one polygon, world metres (x east, z south): the detailed shoreline from
##                    OpenStreetMap (data/downtown/world.json "coast": relation 4039900, harbour basins and quays
##                    included, x -8964 to 2258), joined east of that to the coarse shore the campus build already
##                    used (data/setting.json "shore", to x 7768), closed along z = FAR in the north.
##   decks(world)     what stands in or over the water with a deck to walk on: [{ring, rock, span, float}]
##                      piers and quays mapped as areas, breakwater rock ("rock"), named port docks mapped as lines;
##                      "float": the marina's and the Coast Guard station's floating docks (piers mapped as lines
##                      with no "Dock ..." name), which ride DOCK_ABOVE over the water, not at street level;
##                      "span": footbridges that cross the water (a slab, not a wall down into the water).
##   gangways(world)  the ramps from the quay down to the floating docks: [{top, foot, w}] (top on the quay's edge
##                    at street level, foot on the dock).
##
## Labels: the outline is verified as mapped. WATER_Y is from a source: the harbour promenade, the East 9th Street
## pier and the Mather's dock stand 1.9 to 2.0 m above the lake (USGS lidar 176.15 to 176.18 m; October 2026 mean
## lake level 174.23 m; research/downtown-2026-12-05-lake.md). The floating docks' height is judged from photos.
## Where the gangways are is approximate: one wherever a floating dock's end meets the quay or a fixed pier.

const FAR := -14000.0
const WATER_Y := -1.9
const DOCK_ABOVE := 0.45
const DOCK_Y := WATER_Y + DOCK_ABOVE
const GANGWAY := 9.0             # metres a gangway takes to come down (a slope of about 1 in 6)


static func lake(world: Dictionary) -> PackedVector2Array:
	var coast := Geo.ring2d(world.coast[0])              # east end first
	var s: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/setting.json"))
	var east := PackedVector2Array()                     # the coarse shore east of the detailed one, far end first
	for i in range(s.shore.size() - 2, -1, -2):
		var p := Geo.to_world(s.shore[i], s.shore[i + 1], Geo.Unit.M)
		if p.x < coast[0].x + 60.0:
			break
		east.append(Vector2(p.x, p.z))
	var poly := PackedVector2Array()
	poly.append(Vector2(east[0].x if not east.is_empty() else coast[0].x, FAR))
	poly.append_array(east)
	poly.append_array(coast)
	poly.append(Vector2(coast[coast.size() - 1].x, FAR))
	return poly


## Whether a pier mapped as a line is a floating dock.
static func floats(r: Dictionary) -> bool:
	return r.has("pier") and r.pier == "pier" and not String(r.get("n", "")).begins_with("Dock")


static func decks(world: Dictionary) -> Array:
	var out := []
	for a in world.areas:
		if a.k == "pier" or a.k == "rock":
			var ring := Geo.ring2d(a.r)
			if ring.size() >= 3:
				out.append({"ring": ring, "rock": a.k == "rock", "span": false, "float": false})
	var fixed: Array = out.duplicate()
	var water := lake(world)
	for r in world.roads:
		var pts := Geo.ring2d(r.p)
		var span := false
		if not r.has("pier"):
			if not r.has("br"):
				continue
			for i in pts.size() - 1:          # a bridge: only one that crosses the lake
				var m: Vector2 = (pts[i] + pts[i + 1]) * 0.5
				if Geometry2D.is_point_in_polygon(m, water) and not fixed.any(func(d): return Geometry2D.is_point_in_polygon(m, d.ring)):
					span = true
					break
			if not span:
				continue
		var w: float = float(r.w)              # as the tile bake draws it (build_downtown.gd _add_dt_road)
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			if a.distance_to(b) < 0.05:
				continue
			var d := (b - a).normalized()
			var n := Vector2(-d.y, d.x) * (w * 0.5)
			var e := d * (w * 0.5)
			out.append({"ring": PackedVector2Array([a - e - n, b + e - n, b + e + n, a - e + n]), "rock": (not span) and r.pier != "pier",
				"span": span, "float": (not span) and floats(r)})
	return out


static func gangways(world: Dictionary) -> Array:
	var water := lake(world)
	var edges: Array = []              # where the land ends: the shore and the fixed piers
	for i in water.size():
		edges.append([water[i], water[(i + 1) % water.size()]])
	var fixed: Array = []
	for d in decks(world):             # every deck that stands at street level, mapped as an area or as a line
		if not d.float:
			fixed.append(d.ring)
	for a in world.areas:
		if a.k == "pier":
			var ring := Geo.ring2d(a.r)
			for i in ring.size():
				edges.append([ring[i], ring[(i + 1) % ring.size()]])
	var houses: Array = []             # no ramp out of a building
	for b in world.buildings:
		if b.r is Array:
			houses.append(Geo.ring2d(b.r))
	var out := []
	for r in world.roads:
		if not floats(r):
			continue
		var pts := Geo.ring2d(r.p)
		if pts.size() < 2:
			continue
		for end in [[pts[0], pts[1]], [pts[pts.size() - 1], pts[pts.size() - 2]]]:
			var e: Vector2 = end[0]
			var best := INF
			var at := e
			for ed in edges:
				var c := Geometry2D.get_closest_point_to_segment(e, ed[0], ed[1])
				if c.distance_to(e) < best:
					best = c.distance_to(e)
					at = c
			if best > 7.0:
				continue
			var toward: Vector2 = end[1]
			if e.distance_to(toward) < 3.0 and pts.size() > 2:      # a stub at the quay: aim along the dock proper
				toward = pts[2] if end[0] == pts[0] else pts[pts.size() - 3]
			var along: Vector2 = (toward - at).normalized()
			# a ramp only where it leaves solid ground and comes down over open water (not along a quay's edge,
			# not across a fixed pier)
			if _wet(at - along * 1.5, water, fixed) or not _wet(at + along * (GANGWAY * 0.5), water, fixed) \
					or not _wet(at + along * GANGWAY, water, fixed):
				continue
			var indoors := false
			for h in houses:
				for q in [at - along * 1.5, at, at + along * 1.5]:
					if Geometry2D.is_point_in_polygon(q, h):
						indoors = true
			if indoors:
				continue
			out.append({"top": at, "foot": at + along * GANGWAY, "w": 1.8})
	return out


## Whether a point is over open water: in the lake and not on a fixed pier.
static func _wet(p: Vector2, water: PackedVector2Array, fixed: Array) -> bool:
	if not Geometry2D.is_point_in_polygon(p, water):
		return false
	for ring in fixed:
		if Geometry2D.is_point_in_polygon(p, ring):
			return false
	return true
