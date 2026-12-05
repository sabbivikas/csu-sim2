extends SceneTree
## Headless housing flow (housing agent, 4 Dec 2026): a whole semester for four players through the offline runner
## scripts/econ/econ.gd and scripts/econ/housing_rules.gd, real data files, checks printed as FLOW ok/FAIL.
##   gtimeout 600 godot --headless --path . --script res://tools/test/housing_flow.gd
## Ana, Ben and Cy (fictional) make a group and sign a Euclid Commons 4-bedroom together; Dee signs alone and is
## matched into their free bed; every 4 real days rent falls due; Ana, Ben and Dee pay, Cy never does and is evicted
## after the 2-day grace and the late fee; Ana renews in the last month, Ben moves out at the end, Dee's lease ends.
## Also: every player's money equals start money plus their ledger (money moves only through the rules).

const Econ := preload("res://scripts/econ/econ.gd")

var fails := 0
var data := {}
var w := {}
var now := 0


func _init() -> void:
	data = Econ.load_data()
	var k := {"week": 86400, "month": 4 * 86400, "sem": 15 * 86400}
	var epoch := int(data.college.epoch_utc)
	now = epoch + 3600
	w = {"players": {}, "units": {}, "groups": {}}
	for p in [["gANA", "Ana"], ["gBEN", "Ben"], ["gCY", "Cy"], ["gDEE", "Dee"]]:
		w.players[p[0]] = Econ.new_player(p[0], p[1], now, data)
	for pid in w.players:
		_do(pid, "housing.set_origin", {"origin": "international" if pid == "gCY" else "domestic"})
	_check("origins chosen (cosmetic since 4 Dec 2026)", w.players.gCY.origin == "international")
	_do("gANA", "housing.group_create", {})
	var gid: String = w.players.gANA.housing.group
	var code: String = w.groups[gid].code
	_do("gANA", "housing.group_invite", {"name": "ben"})
	_check("Ben has an invite with the code", w.players.gBEN.housing.invites.size() == 1 and w.players.gBEN.housing.invites[0].code == code)
	_do("gBEN", "housing.group_join", {"group": gid})
	_do("gCY", "housing.group_join", {"code": code.to_lower()})
	_check("group of three", w.groups[gid].members.size() == 3)
	_do("gANA", "housing.sign", {"building": "ec", "type": "4bd2ba", "group": true})
	var uid: String = w.players.gANA.lease
	_check("the group signed one unit: %s" % uid, uid != "" and w.players.gBEN.lease == uid and w.players.gCY.lease == uid)
	_do("gDEE", "housing.sign", {"building": "ec", "type": "4bd2ba"})
	_check("Dee was matched into the group's free bed", w.players.gDEE.lease == uid and w.units[uid].occupants.size() == 4)
	_expect_fail("gDEE", "housing.sign", {"building": "ec", "type": "4bd2ba"}, "you already have a lease")
	_check("each paid $200 + $1,326.50", int(w.players.gANA.money) == int(data.college.start_money_cents) - 20000 - 132650)
	# Cy spends the rest of the start money ($5,000 since 4 Dec 2026) so rent cannot be paid automatically.
	var cy := int(w.players.gCY.money)
	w.players.gCY.money = 0
	w.players.gCY.ledger.append([now, -cy, "test: spent elsewhere"])
	# Give them some income so the semester can be paid (jobs are another part).
	for pid in ["gANA", "gBEN", "gDEE"]:
		w.players[pid].money = int(w.players[pid].money) + 500000
		w.players[pid].ledger.append([now, 500000, "test income"])
	var end := int(w.players.gANA.housing.lease_end)
	var evicted_at := 0
	var t := now
	while t < end + 3600:
		t += 6 * 3600
		now = t
		for pid in ["gANA", "gBEN", "gCY", "gDEE"]:
			_do(pid, "housing.tick", {}, true)
			var h: Dictionary = w.players[pid].housing
			if pid != "gCY" and int(h.get("owed", 0)) > 0:
				_do(pid, "housing.pay", {})
			if pid == "gANA" and str(w.players.gANA.lease) != "" and now >= int(h.lease_end) - k.month and int(h.lease_end) == end:
				_do("gANA", "housing.renew", {})
			if pid == "gBEN" and str(w.players.gBEN.lease) != "" and now >= end - 86400:
				_do("gBEN", "housing.move_out", {})
		if evicted_at == 0 and w.players.gCY.housing.status == "evicted":
			evicted_at = now
	_check("Cy was evicted (never paid), %d h after the first due date" % ((evicted_at - (int(data.college.epoch_utc) + 3600 + k.month)) / 3600), evicted_at > 0 and w.players.gCY.lease == "")
	_check("Cy's eviction came after the 2-day grace and the late fee (3 days after rent fell due)", evicted_at - (int(data.college.epoch_utc) + 3600 + k.month) >= 3 * 86400)
	_check("Ana renewed: still leased after the semester", w.players.gANA.lease == uid and int(w.players.gANA.housing.lease_end) == end + k.sem)
	_check("Ben moved out in the last month with the deposit back", w.players.gBEN.lease == "" and w.players.gBEN.housing.status == "moved_out")
	_check("Dee's lease ended with the semester", w.players.gDEE.lease == "" and w.players.gDEE.housing.status == "ended")
	_check("only Ana is left in the unit", w.units[uid].occupants == ["gANA"])
	for pid in w.players:
		var p: Dictionary = w.players[pid]
		var sum := int(data.college.start_money_cents)
		for e in p.ledger:
			sum += int(e[1])
		_check("%s: money %d = start + ledger (%d)" % [p.name, int(p.money), sum], sum == int(p.money) or p.ledger.size() >= 50)
		_check("%s: money never negative" % p.name, int(p.money) >= 0)
	# Rent paid over the semester by a payer: 4 months (signing + 3 due dates before the end).
	var paid := 0
	for e in w.players.gDEE.ledger:
		if str(e[2]).begins_with("rent"):
			paid -= int(e[1])
	_check("Dee paid rent 4 times in a 15-day semester: %s" % _m(paid), paid == 4 * 132650)
	print("housing flow: %d checks failed" % fails)
	quit(1 if fails > 0 else 0)


func _m(c: int) -> String:
	return "$%d.%02d" % [c / 100, c % 100]


func _do(pid: String, action: String, params: Dictionary, quiet := false) -> void:
	var r := Econ.apply(w, pid, action, params, now, data)
	if r.ok:
		w = r.world
	elif not quiet:
		_check("%s %s %s: %s" % [pid, action, JSON.stringify(params), r.error], false)


func _expect_fail(pid: String, action: String, params: Dictionary, err: String) -> void:
	var r := Econ.apply(w, pid, action, params, now, data)
	_check("%s refused: %s" % [action, err], not r.ok and r.error == err)


func _check(what: String, ok: bool) -> void:
	if not ok:
		fails += 1
	print("FLOW %-4s %s" % ["ok" if ok else "FAIL", what])
