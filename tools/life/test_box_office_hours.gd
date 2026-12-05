extends SceneTree
## Boundary checks use published home fixtures and Cleveland local time.
const Shelf := preload("res://scripts/life/commerce/catalog.gd")
var errors := 0
var checks := 0

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",label)

func sale(at: String, venue: String, office: String, channel: String, event: String, allowed: bool) -> void:
	Clock.set_local(at)
	verify(Shelf.office_allows(venue,office,channel,event,int(Clock.unix())) == allowed,at+" "+venue+" "+event)

func _init() -> void:
	run.call_deferred()

func run() -> void:
	Shelf.load_catalog()
	var cavs := "cavaliers-0022601207"
	var hockey := "monsters-76453"
	sale("2026-12-06T15:59","rocket","ticket_lab","counter",cavs,false)
	sale("2026-12-06T16:00","rocket","ticket_lab","counter",cavs,true)
	sale("2026-12-06T16:00","rocket","ticket_lab","counter",hockey,false)
	sale("2026-12-11T10:59","rocket","ticket_lab","counter",hockey,false)
	sale("2026-12-11T11:00","rocket","ticket_lab","counter",hockey,true)
	sale("2026-12-11T17:00","rocket","ticket_lab","counter",hockey,false)
	sale("2026-12-11T17:30","rocket","ticket_lab","counter",hockey,true)
	sale("2026-12-11T20:50","rocket","ticket_lab","counter",hockey,false)
	var night := ""
	for id: String in Shelf.catalog.events:
		var game: Dictionary = Shelf.catalog.events[id]
		if game.team=="cavaliers" and game.date=="2026-12-12":
			night = id
			Clock.set_local("2026-12-12T19:00")
			verify(int(game.opens)==int(Clock.unix()),"60-minute basketball doors after hockey")
	sale("2026-12-12T12:00","rocket","ticket_lab","counter",night,true)
	sale("2026-12-12T18:29","rocket","ticket_lab","counter",night,false)
	sale("2026-12-12T18:30","rocket","ticket_lab","counter",night,true)
	var browns := "browns-bengals-at-browns-2026-reg-13"
	sale("2026-12-05T12:00","browns","south","counter",browns,false)
	sale("2026-12-06T11:00","browns","south","counter",browns,true)
	sale("2026-10-03T13:00","guardians","left_field","counter","guardians-849829",false)
	sale("2026-10-03T13:00","guardians","left_field","assisted_mobile","guardians-849829",true)
	sale("2026-12-05T12:00","guardians","left_field","assisted_mobile","guardians-853879",false)
	print("BOX OFFICE HOURS: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
