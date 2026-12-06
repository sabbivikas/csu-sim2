extends RefCounted
## Registered with the existing offline runner in purchases.setup(). The runner owns saving and signals.
const Shelf = preload("res://scripts/life/commerce/catalog.gd")
static var position: Callable

static func apply(world: Dictionary, pid: String, action: String, p: Dictionary, now: int, _data: Dictionary) -> Dictionary:
	var player: Dictionary = world.players.get(pid, {})
	var err := "No account."
	if not player.is_empty():
		err = purchase(player, action, p, now)
	return {"ok": err == "", "error": err, "world": world, "events": []}

static func at_counter(venue: String, ticket: bool, office: String, player: Vector3) -> bool:
	if ticket and venue != "rockhall":
		return Shelf.near_office(venue, office, player)
	return Shelf.near(venue, ticket, player)

static func channel_allows(venue: String, ticket: bool, channel: String, office: String, event: String, now: int) -> bool:
	if ticket and venue=="rockhall" and channel=="phone": return office.is_empty()
	if not ticket or venue == "rockhall":
		return channel == "counter" and office.is_empty()
	if channel == "phone":
		return office.is_empty()
	return Shelf.office_allows(venue, office, channel, event, now)

static func purchase(player: Dictionary, action: String, p: Dictionary, now: int) -> String:
	if action not in ["life.ticket", "life.concession"]:
		return "Unknown venue action."
	for key in ["catalog", "order_id", "venue", "event_id", "item"]:
		if not p.get(key) is String or p[key] == "":
			return "Incomplete order."
	for key in p:
		if key not in ["catalog", "order_id", "venue", "event_id", "item", "channel", "office_id"]:
			return "Unsupported order field."
	var request := [action, p.catalog, p.venue, p.event_id, p.item]
	var channel = p.get("channel", "counter")
	var office = p.get("office_id", "")
	if channel not in ["counter", "phone", "assisted_mobile"] or not office is String:
		return "Invalid sale channel."
	# Preserve receipt identities for pre-channel purchases.
	if channel != "counter" or office != "":
		request.append_array([channel, office])
	var receipts: Dictionary = player.get("life_orders", {})
	if receipts.has(p.order_id):
		return "" if receipts[p.order_id] == request else "Order ID already used."
	if p.catalog != Shelf.version() or p.catalog == "":
		return "Venue catalog changed."
	var ticket := action == "life.ticket"
	var offer := Shelf.offer(p.venue, p.event_id, p.item, ticket, now)
	if offer.is_empty():
		return "Unavailable for this event."
	if not channel_allows(p.venue, ticket, channel, office, p.event_id, now):
		return "Unavailable through this channel."
	if channel != "phone" and (not position.is_valid() or not at_counter(p.venue, ticket, office, position.call())):
		return "Walk to the service point."
	var tickets: Dictionary = player.get("life_tickets", {})
	var existing: Dictionary = tickets.get(p.event_id, {})
	if ticket and not existing.is_empty():
		return "You already have a ticket."
	if not ticket:
		if existing.get("venue") != p.venue:
			return "Ticket required."
		if not player.get("meal", {}).is_empty():
			return "Finish your meal first."
	var cents := int(offer.price_cents)
	if cents > int(player.money):
		return "Insufficient funds."
	if ticket:
		tickets[p.event_id] = {"venue": p.venue, "section": p.item, "label": offer.label, "paid_cents": cents}
		player.life_tickets = tickets
	else:
		player.meal = {"venue": p.venue, "name": offer.label, "paid_cents": cents, "shape": offer.get("shape", "bag"), "serving_id": p.order_id}
	receipts[p.order_id] = request
	player.life_orders = receipts
	player.money -= cents
	player.ledger.append([now, -cents, "%s · %s" % [Shelf.title(p.venue), offer.label]])
	player.ledger = player.ledger.slice(-50)
	return ""
