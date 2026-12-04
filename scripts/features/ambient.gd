extends Node
## Ambient sound (port of the three.js game's src/ambient.js, part "ui", 3 Dec 2026). All sound is made here at run
## time (own work, no recordings, nothing downloaded): filtered noise loops and short synthesized one-shots, built a
## little each frame after Play, then played as AudioStreamWAVs (which a single-threaded web export plays as Web Audio
## samples; a generator stream would not).
##   - Traffic: a low hum that grows near the main streets (1 at the kerb of Euclid, gone by about 140 m), louder
##     when the traffic module says the streets are busy; a bus engine when a HealthLine bus is near; the bus door
##     chime and far-off horns from traffic.sim.events.
##   - Wind: follows the game's wind strength (sky.wind.z); its pitch rises with it (the old filter sweep).
##   - Birds: by day only, quieter by the road, in rain or snow, and when the trees are bare.
##   - Footsteps: one per stride while walking on the ground (longer strides when running), softer on snow.
##   - Murmur: voices through a wall near building doors (interior entrances), and a quiet murmur indoors.
## Indoors the street sounds are muffled. Volume: Settings > Sound > Ambient volume (csu.settings "ambient").
## Sound starts on unlock() (the title's Play button); without a title screen it starts when play does.
## API: unlock(), running, levels() -> Dictionary (for tests), chime(near), horn(near).

const C := preload("res://scripts/ui/common.gd")
const MapData := preload("res://scripts/ui/map_data.gd")
const RATE := 22050
const LOOP_S := 3.0
const NOISE_GAIN := 0.68          # sqrt(22050 / 48000): same loudness per band as the old 48 kHz noise
const BUDGET_US := 2500           # sound building per frame

var main: Node
var running := false
var volume := 0.6
var _jobs: Array = []             # Callables; each returns true when finished
var _loops := {}                  # name -> AudioStreamPlayer
var _gain := {}                   # name -> current linear gain
var _target := {"traffic": 0.0, "wind": 0.0, "door": 0.0, "engine": 0.0}
var _steps: Array = []            # [hard WAV, soft WAV]
var _chirps: Array = []
var _chime: AudioStreamWAV
var _horn: AudioStreamWAV
var _pool: Array = []
var _pool_i := 0
var _rng := RandomNumberGenerator.new()
var _md
var _stride := 0.0
var _bird_in := 2.0
var _last := Vector3.INF
var _slow_t := 0.0
var _traffic := 0.0
var _door_d := INF
var _doors: Array = []
var _bus := 0.0
var _birds := 0.0
var _clock := 0.0
var steps := 0
var chirps := 0
var chimes := 0
var horns := 0


func setup(m: Node) -> void:
	main = m
	_rng.seed = 2026
	var st = main.features.get("settings")
	if st:
		volume = st.value("ambient")
		st.changed.connect(func(k): if k == "ambient": volume = st.value("ambient"))
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)


func unlock() -> void:
	if running or not _jobs.is_empty():
		return
	_md = MapData.get_shared()
	for spec in [["traffic", "low", 150.0, 0.4], ["wind", "band", 520.0, 0.7], ["door", "band", 280.0, 1.4], ["engine", "low", 95.0, 1.3]]:
		_queue_loop(spec[0], spec[1], spec[2], spec[3])
	_jobs.append(func():
		_steps = [_burst(1150.0, 1.1, 0.09, 0.16), _burst(420.0, 0.6, 0.16, 0.1)]
		return true)
	for i in 6:
		_jobs.append(func():
			_chirps.append(_chirp())
			return true)
	_jobs.append(func():
		_chime = _make_chime()
		_horn = _make_horn()
		return true)
	print("ui ambient: building sounds")


func levels() -> Dictionary:
	return {"running": running, "traffic": _gain.get("traffic", 0.0), "wind": _gain.get("wind", 0.0), "door": _gain.get("door", 0.0),
		"engine": _gain.get("engine", 0.0), "birds": _birds, "steps": steps, "chirps": chirps, "chimes": chimes, "horns": horns,
		"volume": volume}


# --- per frame -------------------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	if main == null:
		return
	if not running and _jobs.is_empty() and main._playable_ms >= 0:
		var ui = main.features.get("ui")
		if ui == null or not ui.has_method("on_title") or ui.mode == "play":
			unlock()              # no title screen in this run: start with play
	if not _jobs.is_empty():
		var t0 := Time.get_ticks_usec()
		while not _jobs.is_empty() and Time.get_ticks_usec() - t0 < BUDGET_US:
			if _jobs[0].call():
				_jobs.pop_front()
		if _jobs.is_empty():
			running = true
			for n in _loops:
				_loops[n].play(_rng.randf() * LOOP_S)
			print("ui ambient: running")
		return
	if not running:
		return
	_clock += dt
	var ui = main.features.get("ui")
	var title: bool = ui != null and ui.has_method("on_title") and ui.on_title()
	var cam := get_viewport().get_camera_3d()
	var pl: CharacterBody3D = main.player
	var pos: Vector3 = cam.global_position if title and cam else pl.global_position
	var sky = main.sky
	var inside: bool = main.interiors != null and main.interiors.inside
	var wind: float = sky.wind.z if sky else 0.4
	var night: float = sky.night if sky else 0.0
	var w: Dictionary = sky.weather if sky else {}
	var rain: float = w.get("rain", 0.0)
	var snow: float = maxf(w.get("snow_cover", 0.0), w.get("snowfall", 0.0))
	var tr = main.features.get("traffic")
	var busy := 0.6
	if tr and "volume" in tr:
		busy = float(tr.volume)
	_slow_t -= dt
	if _slow_t <= 0.0:                  # the costlier lookups four times a second
		_slow_t = 0.25
		_traffic = _md.traffic_at(pos.x, pos.z) if _md else 0.0
		_door_d = _nearest_door(pos)
		_bus = _bus_near(tr, pos)
		_drain_events(tr, pos)
	var muffle := 0.15 if inside else 1.0
	_target.engine = 0.3 * _bus * muffle
	_target.traffic = _traffic * (0.25 + 0.75 * busy) * 0.5 * muffle
	_target.wind = (0.02 + 0.2 * wind * wind) * (0.1 if inside else 1.0)
	var murmur := 0.0
	if _door_d < 9.0:
		murmur = 0.11 * (1.0 - _door_d / 9.0) * (0.4 + 0.6 * busy) * (0.75 + 0.25 * sin(_clock * 2.3))
	if inside:
		murmur = maxf(murmur, 0.04 * (0.4 + 0.6 * busy))
	_target.door = murmur
	var k := 1.0 - exp(-dt / 0.4)
	for n in _loops:
		var g: float = _gain.get(n, 0.0)
		g += (float(_target[n]) - g) * k
		_gain[n] = g
		_loops[n].volume_db = linear_to_db(maxf(g * volume * NOISE_GAIN, 1e-5))
	_loops.wind.pitch_scale = clampf((380.0 + 500.0 * wind + 60.0 * sin(_clock * 0.6)) / 520.0, 0.5, 2.0)
	# Footsteps: a stride's length walked on the ground.
	var flat := Vector2(pos.x - _last.x, pos.z - _last.z).length() if _last != Vector3.INF else 0.0
	_last = pos
	if not title and pl.is_on_floor() and not pl.frozen and flat < 1.0:
		_stride += flat
		var speed := Vector2(pl.velocity.x, pl.velocity.z).length()
		var length := 1.15 if speed > 3.0 else 0.72
		if _stride >= length:
			_stride = 0.0
			_footstep(snow > 0.3, speed > 3.0)
	# Birds: daytime only, quieter by the road, in rain or snow, and when the trees are bare.
	_birds = maxf(0.0, 1.0 - night * 3.0) * (1.0 - 0.7 * _traffic) * (1.0 - minf(1.0, rain + snow)) * (1.0 if Clock.in_leaf() else 0.3)
	if inside:
		_birds = 0.0
	_bird_in -= dt
	if _bird_in <= 0.0:
		_bird_in = 0.6 + _rng.randf() * (5.0 / _birds if _birds > 0.0 else 8.0)
		if _birds > 0.05 and _rng.randf() < 0.9:
			_play(_chirps[_rng.randi() % _chirps.size()], _birds * (0.03 + _rng.randf() * 0.04) / 0.05, 0.9 + _rng.randf() * 0.25)
			chirps += 1


func _nearest_door(p: Vector3) -> float:
	if main.streamer == null:
		return INF
	if Engine.get_process_frames() % 60 < 16 or _doors.is_empty():
		_doors.clear()
		for id in main.streamer.loaded:
			if String(id).begins_with("in_"):
				for e in main.streamer.loaded[id].get_meta("entrances", []):
					if e.has("at"):
						_doors.append(Vector2(e.at.x, e.at.z))
	var best := INF
	for d in _doors:
		best = minf(best, d.distance_to(Vector2(p.x, p.z)))
	return best


func _bus_near(tr, p: Vector3) -> float:
	if tr == null or not ("sim" in tr) or tr.sim == null:
		return 0.0
	var best := 0.0
	for v in tr.sim.fleet:
		if v.bus and "x" in v and "z" in v:
			best = maxf(best, maxf(0.0, 1.0 - Vector2(v.x - p.x, v.z - p.z).length() / 45.0))
	return best


func _drain_events(tr, p: Vector3) -> void:
	if tr == null or not ("sim" in tr) or tr.sim == null:
		return
	for e in tr.sim.events:
		var d := Vector2(float(e.x) - p.x, float(e.z) - p.z).length()
		if e.type == "chime":
			chime(maxf(0.0, 1.0 - d / 70.0))
		else:
			horn(maxf(0.0, 1.0 - d / 420.0) * 0.9)
	tr.sim.events.clear()


## The HealthLine's two-tone door chime. near: 0..1, how close the bus is.
func chime(near: float) -> void:
	if running and near > 0.02:
		_play(_chime, near, 1.0)
		chimes += 1


## A car horn some way off: two reedy notes, kept quiet.
func horn(near: float) -> void:
	if running and near > 0.02:
		_play(_horn, near, 1.0)
		horns += 1


func _footstep(soft: bool, fast: bool) -> void:
	var s: AudioStreamWAV = _steps[1 if soft else 0]
	_play(s, (1.3 if fast else 1.0), 0.85 + _rng.randf() * 0.4 if not soft else 0.95 + _rng.randf() * 0.1)
	steps += 1


func _play(s: AudioStream, gain: float, pitch: float) -> void:
	if s == null:
		return
	var p: AudioStreamPlayer = _pool[_pool_i]
	_pool_i = (_pool_i + 1) % _pool.size()
	p.stream = s
	p.pitch_scale = pitch
	p.volume_db = linear_to_db(maxf(gain * volume, 1e-5))
	p.play()


# --- sound building ----------------------------------------------------------------------------------------------

## Filtered white noise that loops without a seam: the filter runs over the buffer twice and the second pass is
## kept, so its state at the end matches the start. Built 4,096 samples per call.
func _queue_loop(name: String, kind: String, freq: float, q: float) -> void:
	var n := int(RATE * LOOP_S)
	var src := PackedFloat32Array()
	src.resize(n)
	var c := _coefs(kind, freq, q)
	var out := PackedFloat32Array()
	out.resize(n)
	var st := {"i": 0, "pass": -1, "z1": 0.0, "z2": 0.0}
	_jobs.append(func():
		var end := mini(int(st.i) + 4096, n)
		if st.pass == -1:           # the noise itself, also a piece at a time
			for i in range(st.i, end):
				src[i] = _rng.randf() * 2.0 - 1.0
			st.i = end
			if end == n:
				st.i = 0
				st.pass = 0
			return false
		var z1: float = st.z1
		var z2: float = st.z2
		for i in range(st.i, end):
			var x := src[i]
			var y: float = c[0] * x + z1
			z1 = c[1] * x - c[3] * y + z2
			z2 = c[2] * x - c[4] * y
			out[i] = y
		st.z1 = z1
		st.z2 = z2
		st.i = end
		if end < n:
			return false
		if st.pass == 0:
			st.pass = 1
			st.i = 0
			return false
		var p := AudioStreamPlayer.new()
		p.stream = _wav(out, true)
		p.volume_db = -80.0
		add_child(p)
		_loops[name] = p
		return true)


## RBJ biquad coefficients, normalised: b0, b1, b2, a1, a2. kind "low" or "band" (0 dB peak, as Web Audio's).
static func _coefs(kind: String, f: float, q: float) -> Array:
	var w0 := TAU * f / RATE
	var al := sin(w0) / (2.0 * q)
	var cw := cos(w0)
	var a0 := 1.0 + al
	if kind == "low":
		return [(1.0 - cw) / 2.0 / a0, (1.0 - cw) / a0, (1.0 - cw) / 2.0 / a0, -2.0 * cw / a0, (1.0 - al) / a0]
	return [al / a0, 0.0, -al / a0, -2.0 * cw / a0, (1.0 - al) / a0]


## A footstep: a short band-passed noise burst (ambient.js footstep()).
func _burst(freq: float, q: float, decay: float, peak: float) -> AudioStreamWAV:
	var n := int(RATE * 0.2)
	var c := _coefs("band", freq, q)
	var out := PackedFloat32Array()
	out.resize(n)
	var z1 := 0.0
	var z2 := 0.0
	for i in n:
		var t := float(i) / RATE
		var x := _rng.randf() * 2.0 - 1.0
		var y: float = c[0] * x + z1
		z1 = c[1] * x - c[3] * y + z2
		z2 = c[2] * x - c[4] * y
		var env := t / 0.008 if t < 0.008 else exp(-(t - 0.008) / (decay / 6.9))
		out[i] = y * env * peak * 3.0
	return _wav(out, false)


## Birdsong: two to five quick falling notes (ambient.js chirp()).
func _chirp() -> AudioStreamWAV:
	var base := 2600.0 + _rng.randf() * 2400.0
	var notes := 2 + _rng.randi() % 4
	var starts := []
	var t := 0.0
	for i in notes:
		starts.append(t)
		t += 0.09 + _rng.randf() * 0.05
	var n := int(RATE * (t + 0.1))
	var out := PackedFloat32Array()
	out.resize(n)
	for s0 in starts:
		var f0 := base * (1.0 + _rng.randf() * 0.25)
		var f1 := base * (0.7 + _rng.randf() * 0.2)
		var ph := 0.0
		for j in int(RATE * 0.09):
			var tt := float(j) / RATE
			var f := f0 * pow(f1 / f0, minf(1.0, tt / 0.07))
			ph += TAU * f / RATE
			var env := tt / 0.012 if tt < 0.012 else exp(-(tt - 0.012) / 0.009)
			var k := int(s0 * RATE) + j
			if k < n:
				out[k] += sin(ph) * env * 0.05
	return _wav(out, false)


func _make_chime() -> AudioStreamWAV:
	var n := int(RATE * 1.0)
	var out := PackedFloat32Array()
	out.resize(n)
	for tone in [[880.0, 0.0], [659.0, 0.28]]:
		for j in int(RATE * 0.65):
			var tt := float(j) / RATE
			var env := tt / 0.02 if tt < 0.02 else exp(-(tt - 0.02) / 0.083)
			var k := int(tone[1] * RATE) + j
			if k < n:
				out[k] += sin(TAU * tone[0] * tt) * env * 0.11
	return _wav(out, false)


func _make_horn() -> AudioStreamWAV:
	var n := int(RATE * 0.45)
	var out := PackedFloat32Array()
	out.resize(n)
	var c := _coefs("low", 1100.0, 0.707)
	var z1 := 0.0
	var z2 := 0.0
	for j in n:
		var tt := float(j) / RATE
		var x := 0.0
		for hz in [415.0, 523.0]:
			x += 2.0 * fmod(tt * hz, 1.0) - 1.0
		var y: float = c[0] * x + z1
		z1 = c[1] * x - c[3] * y + z2
		z2 = c[2] * x - c[4] * y
		var env := tt / 0.03 if tt < 0.03 else (1.0 if tt < 0.3 else exp(-(tt - 0.3) / 0.026))
		out[j] = y * env * 0.035
	return _wav(out, false)


static func _wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, clampi(int(samples[i] * 32767.0), -32768, 32767))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w
