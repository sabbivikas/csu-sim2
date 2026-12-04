class_name Prof
## Per-frame script timing (--prof / ?prof): Prof.add("name", usec) from _process code; main prints the averages.
static var on := false
static var acc := {}


static func add(key: String, usec: int) -> void:
	if on:
		acc[key] = acc.get(key, 0) + usec


static func report(frames: int) -> String:
	var parts := []
	for k in acc:
		parts.append("%s %.2f ms" % [k, acc[k] / 1000.0 / frames])
	acc.clear()
	return ", ".join(parts)
