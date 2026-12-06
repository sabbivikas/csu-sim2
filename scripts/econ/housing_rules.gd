extends RefCounted
## Housing rules (overnight build, 4 Dec 2026; docs/overnight/housing.md), the GDScript twin of
## relay/src/rules/housing.js: the same actions, the same answers, the same error texts (tests/econ/housing_cases.json
## runs both). Pure: static func apply(world, pid, action, params, now, data) -> {ok, error, world, events}.
## data.housing = data/housing.json, data.college = data/college.json. Money in integer cents, time in unix seconds.
## Actions, Player.housing, unit and group rows: see the header of housing.js.

const CODE_ABC := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
const LEDGER_MAX := 50
const INVITES_MAX := 8
const INT_KEYS := ["signed", "lease_end", "next_due", "owed", "owed_since", "late_fee", "deposit", "reminded", "end_reminded"]


static func _res(ok: bool, error: String, world: Dictionary, events: Array) -> Dictionary:
	return {"ok": ok, "error": error, "world": world, "events": events}


static func clock(data: Dictionary) -> Dictionary:
	var c: Dictionary = data.get("college", {}) if data.get("college") is Dictionary else {}
	var week := int(round(float(c.get("real_days_per_college_week", 1.0)) * 86400.0))
	return {"epoch": int(c.get("epoch_utc", 1796360400)), "week": week, "sem": week * int(c.get("weeks_per_semester", 15)),
		"month": week * int(c.get("weeks_per_month", 4))}


static func _rules(data: Dictionary) -> Dictionary:
	var h = data.get("housing", {})
	return h.get("rules", {}) if h is Dictionary and h.get("rules") is Dictionary else {}


static func _rint(data: Dictionary, key: String, d: int) -> int:
	var v = _rules(data).get(key)
	return d if v == null else int(v)


static func semester_end(data: Dictionary, now: int) -> int:
	var k := clock(data)
	var real := maxi(0, now - k.epoch)
	return k.epoch + (floori(float(real) / k.sem) + 1) * k.sem


## A lease runs to the end of the semester it is signed in; signed with less than a rent month left, to the next one's.
static func lease_end(data: Dictionary, now: int) -> int:
	var k := clock(data)
	var e := semester_end(data, now)
	if e - now < k.month:
		e += k.sem
	return e


static func _list(data: Dictionary, key: String) -> Array:
	var h = data.get("housing", {})
	return h.get(key, []) if h is Dictionary and h.get(key) is Array else []


static func find_type(data: Dictionary, building: String, type: String) -> Variant:
	for t in _list(data, "types"):
		if str(t.building) == building and str(t.id) == type:
			return t
	return null


static func find_building(data: Dictionary, id: String) -> Variant:
	for b in _list(data, "buildings"):
		if str(b.id) == id:
			return b
	return null


## Unit numbers of a listing, in order: floor * 100 + first .. first + per_floor - 1.
static func unit_numbers(t: Dictionary) -> Array:
	var u: Dictionary = t.get("units", {})
	var fl: Array = u.get("floors", [1, 1])
	var first := int(u.get("first", 1))
	var per := int(u.get("per_floor", 1))
	var out := []
	for f in range(int(fl[0]), int(fl[1]) + 1):
		for i in per:
			out.append(f * 100 + first + i)
	return out


static func unit_id(t: Dictionary, num: int) -> String:
	return "%s:%s:%d" % [t.building, t.id, num]


static func _excluded(data: Dictionary, uid: String) -> bool:
	for e in _list(data, "excluded"):
		if str(e.id) == uid:
			return true
	return false


## The listing of a unit id, or null when it is not a rentable unit.
static func type_of_unit(data: Dictionary, uid: String) -> Variant:
	var parts := uid.split(":")
	if parts.size() != 3 or _excluded(data, uid):
		return null
	var t = find_type(data, parts[0], parts[1])
	if t == null or not _digits(parts[2]):
		return null
	return t if unit_numbers(t).has(parts[2].to_int()) else null


static func _digits(s: String) -> bool:
	if s.is_empty():
		return false
	for ch in s:
		if not (ch >= "0" and ch <= "9"):
			return false
	return true


static func _occupants(world: Dictionary, uid: String) -> Array:
	var u = world.units.get(uid)
	return u.occupants if u is Dictionary and u.get("occupants") is Array else []


## When an occupant has certainly left if they do nothing more: evicted grace + evict after unpaid rent falls due, or
## the lease's end. The unit row keeps it (until: {pid: unix}) because the relay ticks only players who are online: a
## player who never comes back would otherwise hold their bed for ever. sign and listings count only the occupants
## whose time has not passed (review 4 Dec 2026, docs/overnight/review-2026-12-04.md).
static func _vacate_by(h: Dictionary, data: Dictionary) -> int:
	var grace := _rint(data, "grace_s", 172800)
	var evict := _rint(data, "evict_after_late_s", 86400)
	var owed := int(h.get("owed", 0))
	return mini(int(h.get("lease_end", 0)), int(h.get("owed_since", 0) if owed > 0 else h.get("next_due", 0)) + grace + evict)


## The occupants of uid still living there at now.
static func live_occupants(world: Dictionary, uid: String, now: int) -> Array:
	var u = world.units.get(uid)
	var until: Dictionary = u.until if u is Dictionary and u.get("until") is Dictionary else {}
	return _occupants(world, uid).filter(func(q): return not until.has(q) or int(until[q]) > now)


## Every loaded player with a lease: their vacate time in their unit row.
static func _sync_until(world: Dictionary, data: Dictionary) -> void:
	for p in world.players.values():
		if not (p is Dictionary) or str(p.get("lease", "")) == "" or not (p.get("housing") is Dictionary):
			continue
		var u = world.units.get(str(p.lease))
		if not (u is Dictionary) or not (u.get("occupants") is Array) or not u.occupants.has(p.id):
			continue
		var v := _vacate_by(p.housing, data)
		if not (u.get("until") is Dictionary):
			u["until"] = {}
		if not u.until.has(p.id) or int(u.until[p.id]) != v:
			u.until[p.id] = v


## Monthly share of pid among occupants occ.
static func share_of(t: Dictionary, occ: Array, pid: String) -> int:
	var rent := int(t.rent_cents)
	if str(t.get("pricing", "bed")) != "unit":
		return rent
	# By the bed (owner, 4 Dec 2026): everyone pays the unit's rent / its beds, however many have moved in; the
	# landlord carries empty beds. The first (rent mod beds) beds in move-in order pay the odd cent.
	var n := maxi(1, int(t.get("beds", 1)))
	var i := occ.find(pid)
	return floori(float(rent) / n) + (1 if i >= 0 and i < rent % n else 0)


static func late_fee(data: Dictionary, t: Dictionary, share: int) -> int:
	var lf: Dictionary = _rules(data).get("late_fee", {}) if _rules(data).get("late_fee") is Dictionary else {}
	var b = find_building(data, str(t.building))
	if b != null and bool(b.get("campus", false)):
		return int(lf.get("campus_cents", 2500))
	return maxi(int(lf.get("off_min_cents", 2500)), floori(float(share * int(lf.get("off_pct", 5))) / 100.0))


## "$1,044.75"
static func money(c: int) -> String:
	var neg := c < 0
	if neg:
		c = -c
	var d := str(c / 100)
	var cents := str(c % 100).pad_zeros(2)
	var out := ""
	while d.length() > 3:
		out = "," + d.substr(d.length() - 3) + out
		d = d.substr(0, d.length() - 3)
	return ("-$" if neg else "$") + d + out + "." + cents


## A 6-letter group code from a string (FNV-1a, 32 bits; the same as housing.js).
static func code(s: String) -> String:
	var h := 0x811c9dc5
	for i in s.length():
		h = h ^ s.unicode_at(i)
		h = (h * 16777619) & 0xFFFFFFFF
	var out := ""
	for i in 6:
		out += CODE_ABC[h % 31]
		h = h / 31
	return out


static func unit_label(data: Dictionary, uid: String) -> String:
	var t = type_of_unit(data, uid)
	var b = find_building(data, str(t.building)) if t != null else null
	return (str(b.name) if b != null else "?") + " " + (uid.split(":")[2] if uid.split(":").size() == 3 else "?")


static func H(p: Dictionary) -> Dictionary:
	if not (p.get("housing") is Dictionary):
		p["housing"] = {}
	var h: Dictionary = p.housing
	var defs := {"status": "none", "unit": "", "building": "", "type": "", "signed": 0, "lease_end": 0, "next_due": 0,
		"owed": 0, "owed_since": 0, "late_fee": 0, "deposit": 0, "reminded": 0, "end_reminded": 0, "group": "", "invites": []}
	for k in defs:
		if h.get(k) == null:
			h[k] = [] if defs[k] is Array else defs[k]
	for k in INT_KEYS:
		h[k] = int(h[k])
	return h


static func _charge(p: Dictionary, cents: int, reason: String, now: int) -> void:
	p["money"] = int(p.get("money", 0)) - cents
	_ledger(p, -cents, reason, now)


static func _ledger(p: Dictionary, cents: int, reason: String, now: int) -> void:
	if not (p.get("ledger") is Array):
		p["ledger"] = []
	p.ledger.append([now, cents, reason])
	while p.ledger.size() > LEDGER_MAX:
		p.ledger.pop_front()


static func _ev(events: Array, to: String, text: String) -> void:
	events.append({"to": to, "kind": "housing", "text": text})


## Leave the unit (move out, lease end, eviction): out of the occupants, lease cleared.
static func _leave_unit(world: Dictionary, p: Dictionary, status: String, now: int) -> void:
	var h := H(p)
	var u = world.units.get(h.unit)
	if u is Dictionary and u.get("occupants") is Array:
		u["occupants"] = u.occupants.filter(func(x): return x != p.id)
	if u is Dictionary and u.get("until") is Dictionary:
		u.until.erase(p.id)
	h["last_unit"] = h.unit
	h["ended"] = now
	for k in ["unit", "building", "type"]:
		h[k] = ""
	for k in INT_KEYS:
		h[k] = 0
	h["status"] = status
	p["lease"] = ""


## Settle the deposit against what is owed: [refund, written off].
static func _settle(p: Dictionary, now: int) -> Array:
	var h := H(p)
	var take := mini(h.deposit, h.owed)
	var refund: int = h.deposit - take
	var off: int = h.owed - take
	if refund > 0:
		p["money"] = int(p.get("money", 0)) + refund
		_ledger(p, refund, "deposit returned", now)
	if take > 0:
		_ledger(p, 0, "deposit kept for unpaid rent " + money(take), now)
	if off > 0:
		_ledger(p, 0, "unpaid rent written off " + money(off), now)
	return [refund, off]


## Rent due, late fees, eviction and lease end for one player up to now, in time order; then the reminders.
static func _catch_up(world: Dictionary, p: Dictionary, now: int, data: Dictionary, events: Array) -> void:
	var k := clock(data)
	var grace := _rint(data, "grace_s", 172800)
	var evict := _rint(data, "evict_after_late_s", 86400)
	for guard in 200:
		var h := H(p)
		if str(p.get("lease", "")) == "":
			return
		var t = type_of_unit(data, p.lease)
		if t == null:
			return
		var cand := []
		if h.next_due < h.lease_end:
			cand.append([h.next_due, 0])
		if h.owed > 0 and h.late_fee == 0:
			cand.append([h.owed_since + grace, 1])
		if h.owed > 0 and h.late_fee > 0:
			cand.append([h.owed_since + grace + evict, 2])
		cand.append([h.lease_end, 3])
		var best = null
		for c in cand:
			if c[0] <= now and (best == null or c[0] < best[0] or (c[0] == best[0] and c[1] < best[1])):
				best = c
		if best == null:
			break
		var at: int = best[0]
		var what: int = best[1]
		var name := unit_label(data, p.lease)
		if what == 0:
			var share := share_of(t, _occupants(world, p.lease), p.id)
			var s := maxi(0, share - int(h.get("prepaid",0)))
			# Honor the already-promised due date of a legacy lease. Its next bill
			# falls on the first, with a credit for the shortened interval.
			var elapsed := posmod(at-int(k.epoch),int(k.month))
			h.prepaid = _month_credit(share,elapsed,k)
			if h.owed == 0:
				h.owed_since = at
			h.owed += s
			h.next_due += k.month - elapsed
			h.status = "late" if h.late_fee > 0 else "due"
			if int(p.get("money", 0)) >= h.owed:      # paid automatically when the money is there (review 4 Dec 2026, finding 10)
				var paid: int = h.owed
				_charge(p, paid, "rent " + name + " (paid automatically)" + (" (with late fee)" if h.late_fee > 0 else ""), at)
				h.owed = 0
				h.owed_since = 0
				h.late_fee = 0
				h.status = "leased"
				_ev(events, p.id, "Rent for %s was paid automatically: %s." % [name, money(paid)])
			else:
				_ev(events, p.id, "Rent for %s is due: %s. You have %s, not enough to pay it automatically. Pay within 2 days (grace period) to avoid a late fee of %s." % [name, money(s), money(maxi(0, int(p.get("money", 0)))), money(late_fee(data, t, s))])
		elif what == 1:
			var fee := late_fee(data, t, share_of(t, _occupants(world, p.lease), p.id))
			h.late_fee = fee
			h.owed += fee
			h.status = "late"
			_ev(events, p.id, "Rent for %s is late: a late fee of %s was added. You owe %s. Pay within a day or you will be evicted." % [name, money(fee), money(h.owed)])
		elif what == 2:
			var r := _settle(p, at)
			_leave_unit(world, p, "evicted", at)
			_ev(events, p.id, ("You were evicted from %s for unpaid rent. The deposit covered what it could" % name) + (" (%s returned)" % money(r[0]) if r[0] > 0 else "") + ("; %s was written off" % money(r[1]) if r[1] > 0 else "") + ". Find a new place in the listings.")
		else:
			var r := _settle(p, at)
			_leave_unit(world, p, "ended", at)
			_ev(events, p.id, ("Your lease at %s ended at the end of the semester. You moved out" % name) + (" and got %s of your deposit back." % money(r[0]) if r[0] > 0 else ".") + " Find your next place in the listings.")
	var h := H(p)
	if str(p.get("lease", "")) == "":
		return
	var t = type_of_unit(data, p.lease)
	if t == null:
		return
	var name := unit_label(data, p.lease)
	if h.owed == 0 and h.next_due < h.lease_end and now >= h.next_due - _rint(data, "remind_before_s", 86400) and h.reminded != h.next_due:
		h.reminded = h.next_due
		_ev(events, p.id, "Reminder: rent for %s (%s) is due in less than a day. It is paid automatically if you have the money then." % [name, money(maxi(0,share_of(t, _occupants(world, p.lease), p.id) - int(h.get("prepaid",0))))])
	if now >= h.lease_end - _rint(data, "lease_end_remind_s", 172800) and h.end_reminded != h.lease_end:
		h.end_reminded = h.lease_end
		_ev(events, p.id, "Your lease at %s ends with the semester in less than 2 days. Renew it or move out." % name)


static func _group_of(world: Dictionary, p: Dictionary) -> Variant:
	var h := H(p)
	var g = world.groups.get(h.group) if str(h.group) != "" else null
	if g is Dictionary and str(g.get("status", "")) == "open" and g.get("members") is Array and g.members.has(p.id):
		return g
	return null


static func _sign(world: Dictionary, pid: String, params: Dictionary, now: int, data: Dictionary, events: Array) -> String:
	var me: Dictionary = world.players[pid]
	var k := clock(data)
	if str(me.get("lease", "")) != "":
		return "you already have a lease"
	var t = find_type(data, str(params.get("building", "")), str(params.get("type", "")))
	if t == null:
		return "no such listing"
	var members := [pid]
	var g: Variant = null
	if params.get("group", false):
		g = _group_of(world, me)
		if g == null:
			return "you are not in a group"
		if str(g.leader) != pid:
			return "only the group leader can sign for the group"
		members = g.members.duplicate()
		for m in members:
			var q = world.players.get(m)
			if q == null:
				return "group member not found"
			if str(q.get("lease", "")) != "":
				return "%s already has a lease" % q.name
	var beds := mini(int(t.beds), _rint(data, "beds_max", 4))
	if members.size() > beds:
		return "the group is bigger than this unit"
	var uid := ""
	if str(params.get("unit", "")) != "":
		uid = str(params.unit)
		if type_of_unit(data, uid) != t:
			return "no such unit"
		if beds - live_occupants(world, uid, now).size() < members.size():
			return "not enough free beds in that unit"
	else:
		var best_n := -1
		for num in unit_numbers(t):
			var id := unit_id(t, num)
			if _excluded(data, id):
				continue
			var n := live_occupants(world, id, now).size()
			if beds - n >= members.size() and n > best_n:
				best_n = n
				uid = id
		if uid == "":
			return "no free beds in this listing"
	var after: Array = live_occupants(world, uid, now)
	after.append_array(members)
	var dep := int(t.deposit_cents)
	for m in members:
		var q: Dictionary = world.players[m]
		var cost := dep + share_of(t, after, m)
		if int(q.get("money", 0)) < cost:
			if m == pid:
				return "not enough money: %s needed (deposit %s + first month %s)" % [money(cost), money(dep), money(share_of(t, after, m))]
			return "%s does not have enough money (%s needed)" % [q.name, money(cost)]
	if not (world.units.get(uid) is Dictionary):
		world.units[uid] = {"id": uid, "building": t.building, "type": t.id, "occupants": []}
	var u: Dictionary = world.units[uid]
	if not (u.get("occupants") is Array):
		u["occupants"] = []
	# Occupants whose time has passed (never came back) give up their beds now; their own next tick ends their lease.
	var stay := live_occupants(world, uid, now)
	if stay.size() != u.occupants.size():
		if u.get("until") is Dictionary:
			for q in u.occupants:
				if not stay.has(q):
					u.until.erase(q)
		u["occupants"] = stay
	var others: Array = u.occupants.duplicate()
	for m in members:
		u.occupants.append(m)
	var end := lease_end(data, now)
	var name := unit_label(data, uid)
	for m in members:
		var q: Dictionary = world.players[m]
		var s := share_of(t, u.occupants, m)
		_charge(q, dep, "deposit " + name, now)
		_charge(q, s, "rent " + name, now)
		var h := H(q)
		var elapsed := posmod(now - int(k.epoch), int(k.month))
		h.prepaid = _month_credit(s,elapsed,k)
		h.merge({"status": "leased", "unit": uid, "building": t.building, "type": t.id, "signed": now, "lease_end": end,
			"next_due": now + k.month - elapsed, "owed": 0, "owed_since": 0, "late_fee": 0, "deposit": dep, "reminded": 0,
			"end_reminded": 0, "group": ""}, true)
		h["invites"] = []
		q["lease"] = uid
		_ev(events, m, "You signed the lease for %s: deposit %s and first month %s paid. Here are your keys." % [name, money(dep), money(s)])
	for o in others:
		_ev(events, o, "New roommate%s moved into %s." % ["s" if members.size() > 1 else "", name])
	if g != null:
		g["status"] = "closed"
	return ""


static func _group_create(world: Dictionary, pid: String, now: int, events: Array) -> String:
	var me: Dictionary = world.players[pid]
	var h := H(me)
	if str(me.get("lease", "")) != "":
		return "you already have a lease"
	if _group_of(world, me) != null:
		return "you are already in a group"
	var c := code("%s:%d" % [pid, now])
	var i := 0
	while world.groups.has("grp-" + c) and i < 50:
		i += 1
		c = code("%s:%d#%d" % [pid, now, i])
	var gid := "grp-" + c
	world.groups[gid] = {"id": gid, "code": c, "leader": pid, "members": [pid], "invites": [], "status": "open", "created": now}
	h["group"] = gid
	_ev(events, pid, "Housing group created. Code %s: friends join with it, or invite them by name." % c)
	return ""


static func _group_invite(world: Dictionary, pid: String, params: Dictionary, data: Dictionary, events: Array) -> String:
	var me: Dictionary = world.players[pid]
	var g: Variant = _group_of(world, me)
	if g == null:
		return "you are not in a group"
	if g.members.size() >= _rint(data, "beds_max", 4):
		return "the group is full"
	var target: Variant = null
	var who := str(params.get("who", "")) if params.get("who") != null else ""
	if who != "" and world.players.get(who) is Dictionary:
		target = world.players[who]
	else:
		var asked := str(params.get("name")) if params.get("name") != null else who
		var want := asked.strip_edges().to_lower()
		if want == "":
			return "whom to invite?"
		var found := []
		for q in world.players.values():
			if str(q.id) != pid and str(q.get("name", "")).to_lower() == want:
				found.append(q)
		if found.is_empty():
			return "no player called %s" % asked
		if found.size() > 1:
			return "more than one player is called %s: share the group code instead" % asked
		target = found[0]
	if str(target.id) == pid or g.members.has(target.id):
		return "already in the group"
	if not (g.get("invites") is Array):
		g["invites"] = []
	if not g.invites.has(target.id):
		g.invites.append(target.id)
	var th := H(target)
	th["invites"] = th.invites.filter(func(x): return not (x is Dictionary and x.get("group") == g.id))
	th.invites.append({"group": g.id, "code": g.code, "from": str(me.get("name", ""))})
	while th.invites.size() > INVITES_MAX:        # the newest few: create/invite/leave cannot grow a row
		th.invites.pop_front()
	_ev(events, target.id, "%s invited you to share housing. Join with code %s." % [me.get("name", ""), g.code])
	return ""


static func _group_join(world: Dictionary, pid: String, params: Dictionary, data: Dictionary, events: Array) -> String:
	var me: Dictionary = world.players[pid]
	var h := H(me)
	if str(me.get("lease", "")) != "":
		return "you already have a lease"
	var g: Variant = null
	if params.get("code") != null and str(params.code) != "":
		var c := str(params.code).strip_edges().to_upper()
		for x in world.groups.values():
			if x is Dictionary and str(x.get("code", "")) == c and str(x.get("status", "")) == "open":
				g = x
		if g == null:
			return "no open group with that code"
	else:
		g = world.groups.get(str(params.get("group", "")))
		if not (g is Dictionary) or str(g.get("status", "")) != "open":
			return "no such group"
		if not (g.get("invites") is Array) or not g.invites.has(pid):
			return "you were not invited"
	if g.members.has(pid):
		return "already in the group"
	if _group_of(world, me) != null:
		return "leave your group first"
	if g.members.size() >= _rint(data, "beds_max", 4):
		return "the group is full"
	for m in g.members:
		_ev(events, m, "%s joined your housing group." % me.get("name", ""))
	g.members.append(pid)
	if g.get("invites") is Array:
		g["invites"] = g.invites.filter(func(x): return x != pid)
	h["group"] = g.id
	h["invites"] = h.invites.filter(func(x): return not (x is Dictionary and x.get("group") == g.id))
	_ev(events, pid, "You joined a housing group (code %s). The leader signs for everyone." % g.code)
	return ""


static func _group_leave(world: Dictionary, pid: String, events: Array) -> String:
	var me: Dictionary = world.players[pid]
	var h := H(me)
	var g: Variant = _group_of(world, me)
	if g == null:
		return "you are not in a group"
	g["members"] = g.members.filter(func(x): return x != pid)
	h["group"] = ""
	if g.members.is_empty():
		g["status"] = "closed"
	else:
		if str(g.leader) == pid:
			g["leader"] = g.members[0]
		for m in g.members:
			_ev(events, m, "%s left your housing group." % me.get("name", ""))
	return ""


static func _listings(world: Dictionary, pid: String, params: Dictionary, now: int, data: Dictionary) -> String:
	var h := H(world.players[pid])
	var v := {}
	var only := str(params.get("building", "")) if params.get("building") != null else ""
	for t in _list(data, "types"):
		if only != "" and str(t.building) != only:
			continue
		var beds := mini(int(t.beds), _rint(data, "beds_max", 4))
		var free := 0
		var partial := 0
		var units := 0
		for num in unit_numbers(t):
			var id := unit_id(t, num)
			if _excluded(data, id):
				continue
			var n := live_occupants(world, id, now).size()
			units += 1
			free += maxi(0, beds - n)
			if n > 0 and n < beds:
				partial += 1
		v["%s:%s" % [t.building, t.id]] = {"free_beds": free, "partial": partial, "units": units}
	h["vacancy"] = v
	return ""


static func apply(world: Dictionary, pid: String, action: String, params: Dictionary, now: int, data: Dictionary) -> Dictionary:
	world = world.duplicate(true)            # a failed action changes nothing
	for k in ["players", "units", "groups"]:
		if not (world.get(k) is Dictionary):
			world[k] = {}
	var me = world.players.get(pid)
	if not (me is Dictionary):
		return _res(false, "no such player", world, [])
	var events := []
	H(me)
	var err := ""
	match action:
		"housing.set_origin":
			var o := str(params.get("origin", "")) if params.get("origin") != null else ""
			if str(me.get("origin", "")) != "":
				err = "origin already chosen"
			elif o != "domestic" and o != "international":
				err = "origin must be domestic or international"
			else:
				me["origin"] = o
		"housing.listings":
			err = _listings(world, pid, params, now, data)
		"housing.sign":
			_catch_up(world, me, now, data, events)
			err = _sign(world, pid, params, now, data, events)
		"housing.group_create":
			err = _group_create(world, pid, now, events)
		"housing.group_invite":
			err = _group_invite(world, pid, params, data, events)
		"housing.group_join":
			err = _group_join(world, pid, params, data, events)
		"housing.group_leave":
			err = _group_leave(world, pid, events)
		"housing.tick":
			_catch_up(world, me, now, data, events)
		"housing.pay":
			_catch_up(world, me, now, data, events)
			var h := H(me)
			if str(me.get("lease", "")) == "":
				err = "no lease"
			elif h.owed <= 0:
				err = "nothing to pay"
			elif int(me.get("money", 0)) < h.owed:
				err = "not enough money: you owe %s" % money(h.owed)
			else:
				_charge(me, h.owed, "rent " + unit_label(data, me.lease) + (" (with late fee)" if h.late_fee > 0 else ""), now)
				events.append({"to": pid, "kind": "housing", "text": "Paid %s for %s. Thank you!" % [money(h.owed), unit_label(data, me.lease)]})
				h.owed = 0
				h.owed_since = 0
				h.late_fee = 0
				h.status = "leased"
		"housing.renew":
			_catch_up(world, me, now, data, events)
			var h := H(me)
			var k := clock(data)
			if str(me.get("lease", "")) == "":
				err = "no lease"
			elif h.owed > 0:
				err = "pay what you owe first"
			elif now < h.lease_end - k.month:
				err = "you can renew in the last month of your lease"
			else:
				h.lease_end += k.sem
				h.end_reminded = 0
				events.append({"to": pid, "kind": "housing", "text": "Lease at %s renewed for another semester." % unit_label(data, me.lease)})
		"housing.move_out":
			_catch_up(world, me, now, data, events)
			var h := H(me)
			var k := clock(data)
			if str(me.get("lease", "")) == "":
				err = "no lease"
			else:
				var name := unit_label(data, me.lease)
				var notice: bool = now >= h.lease_end - k.month
				if notice and h.owed > h.deposit:
					err = "pay what you owe first (%s)" % money(h.owed)
				elif not notice and h.owed > 0:
					err = "pay what you owe first (%s)" % money(h.owed)
				elif notice:
					var r := _settle(me, now)
					_leave_unit(world, me, "moved_out", now)
					events.append({"to": pid, "kind": "housing", "text": ("You moved out of %s" % name) + (" and got %s of your deposit back." % money(r[0]) if r[0] > 0 else ".")})
				else:
					_ledger(me, 0, "deposit kept: lease broken early " + money(h.deposit), now)
					_leave_unit(world, me, "moved_out", now)
					events.append({"to": pid, "kind": "housing", "text": "You broke your lease at %s early: the deposit was kept." % name})
		_:
			err = "unknown action"
	if err != "":
		return _res(false, err, world, [])
	_sync_until(world, data)
	return _res(true, "", world, events)

static func _month_credit(share: int, elapsed: int, k: Dictionary) -> int:
	var days := floori(float(elapsed * 7) / k.week)
	return floori(float(share * days) / (7.0 * k.month / k.week))
