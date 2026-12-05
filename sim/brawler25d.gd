extends RefCounted
## brawler25d: port of clubpharmacy src/lib/brawler25d.js (generic 2.5D lane-brawler kit). Pure, deterministic.
## All state is plain Dictionaries / Arrays with the same keys as the JS objects. Numbers are float64 (ints only for uids/counters).

const JS = preload("res://sim/js_compat.gd")


static func clampf_js(v: float, a: float, b: float) -> float:
	return a if v < a else (b if v > b else v)


static func sign(v: float) -> float:
	return -1.0 if v < 0.0 else (1.0 if v > 0.0 else 0.0)


static func nz(d, key: String, dflt):
	## d[key] ?? dflt
	if d == null:
		return dflt
	var v = d.get(key)
	return dflt if v == null else v


# ---------------------------------------------------------------- RNG (mulberry32 on {s}; s kept as uint32)
static func rng_create(seed = 1) -> Dictionary:
	var s: int = int(seed) & 0xFFFFFFFF
	if s == 0:
		s = 1
	return {"s": s}


static func rng_next(r: Dictionary) -> float:
	var s: int = (int(r["s"]) + 0x6d2b79f5) & 0xFFFFFFFF
	r["s"] = s
	var t: int = JS.mul32(s ^ (s >> 15), s | 1)
	t = ((t + JS.mul32(t ^ (t >> 7), t | 61)) & 0xFFFFFFFF) ^ t
	return float((t ^ (t >> 14)) & 0xFFFFFFFF) / 4294967296.0


static func rng_range(r: Dictionary, a: float, b: float) -> float:
	return a + (b - a) * rng_next(r)


static func rng_int(r: Dictionary, n: int) -> int:
	return int(floor(rng_next(r) * float(n)))


static func rng_pick(r: Dictionary, arr: Array):
	return arr[rng_int(r, arr.size())]


static func rng_chance(r: Dictionary, p: float) -> bool:
	return rng_next(r) < p


# ---------------------------------------------------------------- actors
static func make_actor(o: Dictionary) -> Dictionary:
	var a: Dictionary = {"uid": 0, "x": 0.0, "y": 0.0, "z": 150.0, "vx": 0.0, "vy": 0.0, "vz": 0.0, "face": 1.0, "hp": 1.0, "maxHp": 1.0,
		"state": "idle", "t": 0.0, "dur": 0.0, "inv": 0.0, "flash": 0.0}
	for k in o:
		a[k] = o[k]
	return a


static func set_state(a: Dictionary, state: String, dur: float = 0.0) -> void:
	a["state"] = state
	a["t"] = 0.0
	a["dur"] = dur


static func phase01(a: Dictionary) -> float:
	return clampf_js(a.t / a.dur, 0.0, 1.0) if a.dur > 0.0 else fmod(a.t * 1.6, 1.0)


static func step_kinematics(a: Dictionary, dt: float, env: Dictionary) -> bool:
	## returns true when it landed this step ('landed' in JS)
	a.t += dt
	a.x += a.vx * dt
	a.z += a.vz * dt
	var landed: bool = false
	if a.y > 0.0 or a.vy > 0.0:
		a.vy -= float(nz(env, "gravity", 1700.0)) * dt
		a.y += a.vy * dt
		if a.y <= 0.0:
			a.y = 0.0
			a.vy = 0.0
			landed = true
	var f: float = maxf(0.0, 1.0 - float(nz(env, "friction", 8.0)) * dt)
	a.vx *= f
	if absf(a.vx) < 1.0:
		a.vx = 0.0
	a.z = clampf_js(a.z, nz(env, "zMin", 0.0), nz(env, "zMax", 300.0))
	if env.get("xMin") != null:
		a.x = maxf(env.xMin, a.x)
	if env.get("xMax") != null:
		a.x = minf(env.xMax, a.x)
	if a.inv > 0.0:
		a.inv = maxf(0.0, a.inv - dt)
	if a.flash > 0.0:
		a.flash = maxf(0.0, a.flash - dt)
	return landed


# ---------------------------------------------------------------- hit / hurt boxes
static func hits_target(src: Dictionary, tgt: Dictionary, box: Dictionary) -> bool:
	var dx: float = (tgt.x - src.x) * src.face
	var r: float = nz(box, "radius", 22.0)
	if dx > float(nz(box, "reach", 60.0)) + r or dx < -float(nz(box, "back", 0.0)) - r:
		return false
	if absf(tgt.z - src.z) > float(nz(box, "depth", 18.0)):
		return false
	if box.get("maxY") != null and tgt.y > box.maxY:
		return false
	return true


static func in_radius(src: Dictionary, tgt: Dictionary, o: Dictionary) -> bool:
	return absf(tgt.x - src.x) <= float(nz(o, "rx", 100.0)) and absf(tgt.z - src.z) <= float(nz(o, "depth", 40.0))


static func separate(actors: Array, o: Dictionary = {}) -> void:
	var dx: float = nz(o, "dx", 34.0)
	var dz: float = nz(o, "dz", 12.0)
	var push: float = nz(o, "push", 1.0)
	var n: int = actors.size()
	for i in n:
		for j in range(i + 1, n):
			var a: Dictionary = actors[i]
			var b: Dictionary = actors[j]
			var ox: float = dx - absf(a.x - b.x)
			var oz: float = dz - absf(a.z - b.z)
			if ox > 0.0 and oz > 0.0:
				if ox < oz * 3.0:
					var s: float = (-1.0 if a.x <= b.x else 1.0) * ox * 0.5 * push
					a.x += s
					b.x -= s
				else:
					var s2: float = (-1.0 if a.z <= b.z else 1.0) * oz * 0.5 * push
					a.z += s2
					b.z -= s2


# ---------------------------------------------------------------- attack tokens + surround slots
static func tokens_create(mx = 2) -> Dictionary:
	return {"max": mx, "held": []}


static func token_acquire(tk: Dictionary, uid) -> bool:
	if tk["held"].has(uid):
		return true
	if tk["held"].size() >= tk["max"]:
		return false
	tk["held"].append(uid)
	return true


static func token_release(tk: Dictionary, uid) -> void:
	var i: int = tk["held"].find(uid)
	if i >= 0:
		tk["held"].remove_at(i)


static func token_prune(tk: Dictionary, alive_uids: Array) -> void:
	tk["held"] = tk["held"].filter(func(u): return alive_uids.has(u))


static func _cmp_uid(a, b) -> float:
	return float(a.uid - b.uid)


static func assign_surround(foes: Array, c: Dictionary, o: Dictionary = {}) -> Dictionary:
	var rx: float = nz(o, "rx", 190.0)
	var dz: float = nz(o, "dz", 46.0)
	var z_min: float = nz(o, "zMin", 20.0)
	var z_max: float = nz(o, "zMax", 285.0)
	var out: Dictionary = {}
	var sides: Dictionary = {"-1": [], "1": []}
	var sorted: Array = foes.duplicate()
	JS.stable_sort(sorted, _cmp_uid)
	for f in sorted:
		var k: String
		if f.x < c.x:
			k = "-1"
		elif f.x > c.x:
			k = "1"
		else:
			k = "1" if f.uid % 2 != 0 else "-1"
		sides[k].append(f)
	var g: int = 0
	while g < 4 and absi(sides["-1"].size() - sides["1"].size()) > 2:
		var big: String = "-1" if sides["-1"].size() > sides["1"].size() else "1"
		var small: String = "-1" if big == "1" else "1"
		sides[small].append(sides[big].pop_back())
		g += 1
	for k in ["-1", "1"]:
		var cx: float = c.x
		JS.stable_sort(sides[k], func(a, b):
			var d: float = absf(a.x - cx) - absf(b.x - cx)
			return d if d != 0.0 else float(a.uid - b.uid))
		var kn: float = float(k)
		var arr: Array = sides[k]
		for i in arr.size():
			var f: Dictionary = arr[i]
			var ring: int = i >> 1
			var up: float = 1.0 if i % 2 == 0 else -1.0
			out[f.uid] = {"x": c.x + kn * (rx + float(ring) * 90.0),
				"z": clampf_js(c.z + up * (dz * float(1 + ring)) * (0.0 if i == 0 else 1.0), z_min, z_max)}
	return out


# ---------------------------------------------------------------- camera
static func camera_create(length: float = 4800.0, view_w: float = 1280.0) -> Dictionary:
	return {"x": 0.0, "minX": 0.0, "maxX": maxf(0.0, length - view_w), "viewW": view_w, "locked": false, "lockLo": 0.0, "lockHi": view_w,
		"go": false, "goFrom": 0.0, "lead": [0.3, 0.45], "length": length}


static func camera_follow(cam: Dictionary, target_x: float, dt: float) -> void:
	if cam.locked:
		cam.x = cam.lockLo
		return
	var lo: float = target_x - cam.viewW * cam.lead[1]
	var hi: float = target_x - cam.viewW * cam.lead[0]
	var x: float = cam.x
	if x < lo:
		x = lo
	elif x > hi:
		x = hi
	x = clampf_js(x, cam.minX, cam.maxX)
	var lim: float = float(nz(cam, "maxSpeed", 700.0)) * dt
	cam.x = cam.x + clampf_js(x - cam.x, -lim, lim)
	x = cam.x
	if x - 120.0 > cam.minX:
		cam.minX = x - 120.0


static func camera_lock(cam: Dictionary, lo: float, hi = null) -> void:
	cam.locked = true
	cam.lockLo = lo
	cam.lockHi = hi if hi != null else lo + cam.viewW
	cam.go = false
	cam.x = lo
	if lo - 120.0 > cam.minX:
		cam.minX = lo - 120.0


static func camera_unlock(cam: Dictionary) -> void:
	cam.locked = false
	cam.go = true
	cam.goFrom = cam.x


static func camera_note_move(cam: Dictionary) -> void:
	if cam.go and cam.x - cam.goFrom > 260.0:
		cam.go = false


static func camera_clamp_x(cam: Dictionary, x: float, margin: float = 40.0) -> float:
	var lo: float = cam.x + margin
	var hi: float = (cam.lockHi if cam.locked else cam.x + cam.viewW) - margin
	return clampf_js(x, lo, maxf(lo, hi))


# ---------------------------------------------------------------- waves
static func wave_create(waves: Array) -> Dictionary:
	return {"waves": waves, "i": 0, "active": false, "clock": 0.0, "queue": []}


static func _cmp_t(a, b) -> float:
	return a.t - b.t


static func wave_trigger(wd: Dictionary, cam_x: float):
	if wd.active or wd.i >= wd.waves.size():
		return null
	var w: Dictionary = wd.waves[wd.i]
	if cam_x < float(nz(w, "at", 0.0)):
		return null
	wd.active = true
	wd.clock = 0.0
	wd.queue = []
	var n: int = 0
	var spawns: Array = nz(w, "spawns", [])
	for sp in spawns:
		var count: int = int(maxf(1.0, JS.round_js(float(nz(sp, "count", 1.0)))))
		for k in count:
			var side
			if sp.get("side") == "both":
				side = "right" if n % 2 != 0 else "left"
			else:
				side = nz(sp, "side", "right")
			var last_type = spawns[spawns.size() - 1].get("type") if spawns.size() > 0 else null
			var bw = w.get("boss")
			var is_boss: bool = typeof(bw) == TYPE_BOOL and bw and sp.get("type") == last_type and k == count - 1
			wd.queue.append({"t": float(nz(sp, "delay", 0.0)) + float(k) * 0.55, "type": sp.get("type"), "side": side, "z": sp.get("z"), "boss": is_boss})
			n += 1
	JS.stable_sort(wd.queue, _cmp_t)
	return w


static func wave_due(wd: Dictionary, dt: float) -> Array:
	if not wd.active:
		return []
	wd.clock += dt
	var due: Array = []
	while wd.queue.size() > 0 and wd.queue[0].t <= wd.clock:
		due.append(wd.queue.pop_front())
	return due


static func wave_cleared(wd: Dictionary, alive_foes: int) -> bool:
	if not wd.active or wd.queue.size() > 0 or alive_foes > 0:
		return false
	wd.active = false
	wd.i += 1
	return true


static func wave_all_done(wd: Dictionary) -> bool:
	return not wd.active and wd.i >= wd.waves.size()


# ---------------------------------------------------------------- dialogue
static func dlg_create(per: float = 2.5) -> Dictionary:
	return {"per": per, "lines": [], "t": 0.0}


static func dlg_push(q: Dictionary, lines) -> void:
	var arr: Array = lines if lines != null else []
	for l in arr:
		q.lines.append({"who": l.get("who"), "text": l.get("text")})
	if q.lines.size() == arr.size():
		q.t = 0.0


static func dlg_step(q: Dictionary, dt: float, skip: bool):
	if q.lines.size() == 0:
		return null
	q.t += dt
	if skip or q.t >= q.per:
		q.t = 0.0
		return q.lines.pop_front()
	return null


static func dlg_current(q: Dictionary):
	if q.lines.size() == 0:
		return null
	return {"who": q.lines[0].who, "text": q.lines[0].text, "t": q.t}


# ---------------------------------------------------------------- projectiles, props, pickups, hazards
static func proj_spawn(list: Array, uid: int, o: Dictionary) -> Dictionary:
	var p: Dictionary = {"uid": uid, "kind": "bolt", "x": 0.0, "y": 40.0, "z": 150.0, "vx": 0.0, "face": 1.0, "t": 0.0, "life": 2.5, "dmg": 5.0, "team": "foe"}
	for k in o:
		p[k] = o[k]
	list.append(p)
	return p


static func proj_step(p: Dictionary, dt: float) -> bool:
	p.t += dt
	if p.get("turn") != null and not p.get("turned", false) and p.t >= p.turn:
		p["turned"] = true
		p.vx = -p.vx
	p.x += p.vx * dt
	return p.t < p.life


static func proj_hits(p: Dictionary, tgt: Dictionary, o: Dictionary = {}) -> bool:
	return absf(p.x - tgt.x) <= float(nz(o, "dx", 30.0)) and absf(p.z - tgt.z) <= float(nz(o, "dz", 18.0)) \
		and (o.get("maxY") == null or tgt.y <= o.maxY)


static func prop_create(o: Dictionary) -> Dictionary:
	var p: Dictionary = {"uid": 0, "kind": "crate", "x": 0.0, "z": 150.0, "hp": 3.0, "maxHp": 3.0, "broken": false, "flash": 0.0}
	for k in o:
		p[k] = o[k]
	return p


static func prop_hit(prop: Dictionary, n: float = 1.0) -> bool:
	if prop.broken:
		return false
	prop.hp -= n
	prop.flash = 0.1
	if prop.hp <= 0.0:
		prop.broken = true
		return true
	return false


static func pickup_near(pk: Dictionary, a: Dictionary, o: Dictionary = {}) -> bool:
	return absf(pk.x - a.x) <= float(nz(o, "dx", 44.0)) and absf(pk.z - a.z) <= float(nz(o, "dz", 30.0))


static func hazard_create(o: Dictionary) -> Dictionary:
	var h: Dictionary = {"uid": 0, "kind": "germ", "x": 0.0, "z": 150.0, "r": 70.0, "t": 0.0, "life": 4.0, "tick": 0.0}
	for k in o:
		h[k] = o[k]
	return h


static func hazard_step(h: Dictionary, dt: float) -> bool:
	h.t += dt
	h.tick = maxf(0.0, h.tick - dt)
	return h.t < h.life


static func hazard_contains(h: Dictionary, a: Dictionary) -> bool:
	return absf(a.x - h.x) <= h.r and absf(a.z - h.z) <= h.r * 0.45
