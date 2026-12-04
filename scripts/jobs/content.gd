extends RefCounted
## Rounds for the shift tasks (scripts/jobs/task.gd). make_round(kind, job_id, rng) -> {prompt, options: [String],
## mode: "one" (click the right one) | "seq" (click answer in order) | "set" (click all of answer, then final),
## answer: [option index], final: index or -1}.
## Food and drink items are generic dishes for the game, not the restaurants' real menus (none were checked).
## The info-desk answers are real CSU places from research/jobs-2026-12-04.md and data/hours.json. People's
## names are invented.

const SERVE := ["Pasta with marinara", "Grilled chicken", "Garden salad", "Cheese pizza slice", "Veggie stir-fry", "Tomato soup", "Rice and beans", "Fruit cup"]
const MENUS := {
	"cfa": ["Chicken sandwich", "Chicken nuggets", "Waffle fries", "Lemonade", "Grilled wrap", "Side salad"],
	"bombay": ["Samosa chaat", "Pani puri", "Chana masala", "Mango lassi", "Masala chai", "Vegetable samosa"],
	"yum": ["Jerk chicken bowl", "Jollof rice", "Fried plantains", "Curry chicken", "Ginger beer", "Rice and peas"],
	"sittoos": ["Chicken shawarma wrap", "Falafel plate", "Hummus", "Fattoush salad", "Lentil soup", "Rice pilaf"],
	"dunkin": ["Glazed donut", "Iced coffee", "Hot coffee", "Bagel with cream cheese", "Egg sandwich", "Hash browns"],
}
const DEFAULT_MENU := ["Burger", "Fries", "Soda", "Salad", "Soup", "Sandwich"]
const BREAD := ["Italian bread", "Wheat bread"]
const FILLING := ["Turkey", "Ham", "Veggie patty", "Tuna"]
const TOPPING := ["Lettuce", "Tomato", "Onion", "Peppers", "Cheese"]
const PIZZA := ["Pepperoni", "Sausage", "Mushrooms", "Onions", "Green peppers", "Olives", "Extra cheese"]
const DRINKS := ["Latte", "Cappuccino", "Americano", "Hot chocolate", "Chai latte", "Espresso"]
const SIZES := ["Small", "Medium", "Large"]
const DINER := ["Pancakes", "Omelette", "Burger", "Club sandwich", "Soup of the day", "Coffee"]
## Info desk: question -> answer (sources: research/jobs-2026-12-04.md S8-S15, S20; data/hours.json).
const INFO := [
	["Where do I get a Viking Card?", "Berkman Hall 112"],
	["Where is Parking Services?", "Berkman Hall 115"],
	["Where is the tutoring center?", "Berkman Hall 233"],
	["Where is the library?", "Rhodes Tower"],
	["Where do campus tours start?", "Euclid Commons 100"],
	["Where is the dining hall?", "Student Center, floor 2"],
	["Where is the campus store?", "Student Center"],
	["Where is the Rec Center?", "Recreation Center, Chester Ave"],
]
const SHELVES := ["A-H", "J-N", "P-PZ", "Q-Z"]
const LC := ["B", "BF", "D", "E", "F", "HB", "HF", "J", "K", "KF", "L", "LB", "M", "ML", "N", "P", "PN", "PR", "PS", "Q", "QA", "QD", "R", "RT", "S", "T", "TK", "Z"]
const FIRST := ["Avery", "Jordan", "Priya", "Marcus", "Lena", "Diego", "Hana", "Omar", "Tess", "Ravi", "Noor", "Caleb"]
const LAST := ["Okafor", "Lindqvist", "Moreno", "Tanaka", "Haddad", "Novak", "Brennan", "Iyer", "Duval", "Kowalski"]
const LOOKS := ["short dark hair, glasses", "long red hair", "shaved head, beard", "curly black hair", "blond ponytail",
	"grey hoodie, braids", "headscarf, round glasses", "buzz cut, freckles", "wavy brown hair, earrings", "dreadlocks, cap"]
const MONTHS := ["01", "02", "03", "04", "05", "06", "07", "08", "09", "10", "11", "12"]


static func _pick(rng: RandomNumberGenerator, a: Array):
	return a[rng.randi_range(0, a.size() - 1)]


## n distinct options including `right`, shuffled; returns [options, index of right].
static func _opts(rng: RandomNumberGenerator, pool: Array, right, n: int) -> Array:
	var o := [right]
	var guard := 0
	while o.size() < mini(n, pool.size()) and guard < 100:
		var x = _pick(rng, pool)
		if not o.has(x):
			o.append(x)
		guard += 1
	for i in range(o.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = o[i]
		o[i] = o[j]
		o[j] = t
	return [o, o.find(right)]


static func make_round(kind: String, job_id: String, rng: RandomNumberGenerator) -> Dictionary:
	match kind:
		"serve":
			var d = _pick(rng, SERVE)
			var r := _opts(rng, SERVE, d, 6)
			return {"prompt": "A student asks for: %s" % d, "options": r[0], "mode": "one", "answer": [r[1]], "final": -1}
		"orders":
			var menu: Array = MENUS.get(job_id, DEFAULT_MENU)
			var d = _pick(rng, menu)
			return {"prompt": "Customer: \"%s, please.\"" % d, "options": menu.duplicate(), "mode": "one", "answer": [menu.find(d)], "final": -1}
		"tables":
			var d = _pick(rng, DINER)
			return {"prompt": "Table %d orders: %s" % [rng.randi_range(1, 12), d], "options": DINER.duplicate(), "mode": "one", "answer": [DINER.find(d)], "final": -1}
		"sandwich":
			var opts := BREAD + FILLING + TOPPING
			var b = _pick(rng, BREAD)
			var f = _pick(rng, FILLING)
			var t = _pick(rng, TOPPING)
			return {"prompt": "Ticket: %s · %s · %s (in that order)" % [b, f, t], "options": opts, "mode": "seq", "answer": [opts.find(b), opts.find(f), opts.find(t)], "final": -1}
		"pizza":
			var opts := PIZZA.duplicate()
			opts.append("Into the oven")
			var want := []
			var n := rng.randi_range(1, 3)
			while want.size() < n:
				var x := rng.randi_range(0, PIZZA.size() - 1)
				if not want.has(x):
					want.append(x)
			var names := []
			for i in want:
				names.append(PIZZA[i])
			return {"prompt": "Ticket: large pizza with %s" % ", ".join(names), "options": opts, "mode": "set", "answer": want, "final": opts.size() - 1}
		"coffee":
			var opts := DRINKS + SIZES
			var d = _pick(rng, DRINKS)
			var z = _pick(rng, SIZES)
			return {"prompt": "Order: %s %s (drink, then size)" % [z, d], "options": opts, "mode": "seq", "answer": [opts.find(d), opts.find(z)], "final": -1}
		"info":
			var q: Array = _pick(rng, INFO)
			var pool := []
			for x in INFO:
				pool.append(x[1])
			var r := _opts(rng, pool, q[1], 4)
			return {"prompt": "Visitor: \"%s\"" % q[0], "options": r[0], "mode": "one", "answer": [r[1]], "final": -1}
		"shelve":
			var cls: String = _pick(rng, LC)
			var shelf := 0
			if cls[0] >= "J" and cls[0] <= "N":
				shelf = 1
			elif cls[0] == "P":
				shelf = 2
			elif cls[0] >= "Q":
				shelf = 3
			return {"prompt": "Call number: %s%d .%s%d" % [cls, rng.randi_range(1, 999), String.chr(65 + rng.randi_range(0, 25)), rng.randi_range(10, 99)],
				"options": SHELVES.map(func(s): return "Shelf " + s), "mode": "one", "answer": [shelf], "final": -1}
		"swipe", "scan":
			var today := Time.get_date_dict_from_system()
			var y := rng.randi_range(int(today.year) - 1, int(today.year) + 1)
			var m := rng.randi_range(1, 12)
			var valid := y * 12 + m >= int(today.year) * 12 + int(today.month)
			var what := "Viking Card %d, valid through %s/%d" % [rng.randi_range(2000000, 2999999), MONTHS[m - 1], y] if kind == "swipe" \
				else "Parking permit %s-%d, valid through %s/%d" % [_pick(rng, ["C", "R", "F"]), rng.randi_range(1000, 9999), MONTHS[m - 1], y]
			var opts: Array = ["Let in", "Turn away"] if kind == "swipe" else ["Valid", "Not valid"]
			return {"prompt": what, "options": opts, "mode": "one", "answer": [0 if valid else 1], "final": -1}
		"idcheck":
			var people := []
			while people.size() < 3:
				var who := [_pick(rng, FIRST) + " " + _pick(rng, LAST), _pick(rng, LOOKS)]
				var dup := false
				for p in people:
					if p[0] == who[0] or p[1] == who[1]:
						dup = true
				if not dup:
					people.append(who)
			var k := rng.randi_range(0, 2)
			return {"prompt": "Card photo: %s. Whose card is it? (%s)" % [people[k][1], "; ".join(people.map(func(p): return p[0] + ": " + p[1]))],
				"options": people.map(func(p): return p[0]), "mode": "one", "answer": [k], "final": -1}
		"tutor":
			var a := rng.randi_range(2, 9)
			var x := rng.randi_range(1, 12)
			var b := rng.randi_range(1, 20)
			var pool := [x, x + 1, x - 1, x + 2, x * 2, b]
			var r := _opts(rng, pool.map(func(v): return str(v)), str(x), 4)
			return {"prompt": "Student's problem: solve %dx + %d = %d" % [a, b, a * x + b], "options": r[0], "mode": "one", "answer": [r[1]], "final": -1}
	return {"prompt": "Help the customer", "options": ["Help"], "mode": "one", "answer": [0], "final": -1}
