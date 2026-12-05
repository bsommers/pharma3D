extends RefCounted
class_name BrawlBot
## Mams Club bot: bit-exact port of clubpharmacy src/sim/autopilot.js. Reads snapshot() only.
## var bot := BrawlBot.create(1, seed); input = bot.next_input(game.snapshot())

const JS = preload("res://sim/js_compat.gd")
const R = preload("res://sim/roster.gd")

var skill: float = 1.0
var _s: int = 1
var _tog: bool = false
var _dodge_until: float = 0.0
var _dodge_dir: float = 1.0


static func create(p_skill: float = 1.0, seed: int = 1) -> BrawlBot:
	var b := BrawlBot.new()
	b.skill = p_skill
	var s0: int = JS.to_i32(seed)
	b._s = s0 if s0 != 0 else 1
	return b


func _rand() -> float:
	_s = JS.to_i32(JS.imul(_s, 1664525) + 1013904223)
	return float(_s & 0xFFFFFFFF) / 4294967296.0


static func _sgn(v: float) -> float:
	return -1.0 if v < 0.0 else (1.0 if v > 0.0 else 0.0)


static func _msign(v: float) -> float:
	return JS.sgn(v)


static func _clamp1(v: float) -> float:
	return maxf(-1.0, minf(1.0, v))


static func _reach(id) -> float:
	var d = R.enemies().get(id)
	return d.reach if d != null else 70.0


static func _curable(id) -> bool:
	var d = R.enemies().get(id)
	return d != null and d.get("curable", false) == true


func next_input(sn: Dictionary) -> Dictionary:
	var P: Dictionary = sn.player
	_tog = not _tog
	var out: Dictionary = {"dx": 0.0, "dz": 0.0, "attack": false, "jump": false, "throw": false, "special": false, "assist": false}
	if sn.dialogue != null:
		out.attack = _tog
		return out
	if P.state == "ko":
		return out
	var foes: Array = sn.actors.filter(func(a): return a.team == "foe" and not a.calm and a.pose != "ko")
	var standing: Array = foes.filter(func(f): return f.pose != "down" and f.pose != "getup")
	if skill <= 0.0:
		_walk_right(out, P)
		var any_close: bool = false
		for f in standing:
			if absf(f.x - P.x) < 90.0:
				any_close = true
				break
		out.attack = _tog and any_close
		return out
	var px: float = P.x
	var pz: float = P.z
	var dist := func(f) -> float: return absf(f.x - px) + absf(f.z - pz) * 1.5
	JS.stable_sort(foes, func(a, b): return dist.call(a) - dist.call(b))
	var strong: bool = skill >= 1.5

	# ---- dodge: charges, projectiles
	var threat = null
	for f in standing:
		if not f.windup and not f.charging:
			continue
		var dxf: float = (P.x - f.x) * f.face
		var dzz: float = absf(P.z - f.z)
		if f.atk == "charge" and dxf > -40.0 and dxf < 760.0 and dzz < 34.0:
			threat = {"z": f.z, "kind": "charge"}
			break
	for p in sn.projectiles:
		if p.team != "foe":
			continue
		var sv: float = p.vx if p.vx != 0.0 else p.face
		var dxp: float = (P.x - p.x) * _msign(sv)
		if dxp > 0.0 and dxp < 280.0 and absf(P.z - p.z) < 26.0 and P.y < 30.0:
			if threat == null:
				threat = {"z": p.z, "kind": "proj", "dx": dxp}
	if threat != null and skill >= 1.0:
		if threat.kind == "proj" and threat.dx < 130.0 and P.y <= 0.0 and P.state != "attack":
			out.jump = _tog
		if P.z > threat.z:
			_dodge_dir = 1.0
		elif P.z < threat.z:
			_dodge_dir = -1.0
		else:
			_dodge_dir = -1.0 if P.z > 150.0 else 1.0
		if P.z + _dodge_dir * 40.0 > 285.0 or P.z + _dodge_dir * 40.0 < 15.0:
			_dodge_dir = -_dodge_dir
		_dodge_until = sn.t + 0.35
	if sn.t < _dodge_until and P.state != "attack" and threat != null:
		out.dz = _dodge_dir
		if standing.size() > 0:
			out.dx = 0.06 * _sgn(standing[0].x - P.x)
		return out

	# ---- melee windups close to me on my lane: sidestep (jump if cornered)
	if strong:
		for f in standing:
			if f.windup and f.atk == "melee" and absf(f.x - P.x) < _reach(f.id) + 25.0 and absf(f.z - P.z) < 16.0 and P.state != "attack" and f.phase > 0.12:
				out.jump = _tog and P.y <= 0.0 and _rand() < 0.5
				break

	# ---- pickups
	var pk = null
	var pd: float = 1e9
	for k in sn.pickups:
		var want: bool = (["chicken", "sample", "carrot"].has(k.kind) and P.hp < P.maxHp * (0.75 if strong else 0.55)) or (k.kind == "pills" and P.bags < 3.0) \
			or k.kind == "cape" or k.kind == "coffee" or k.kind == "cash"
		var d: float = absf(k.x - P.x) + absf(k.z - P.z)
		if want and d < (260.0 if k.kind == "cash" else 520.0) and d < pd and k.x > sn.cam.x - 10.0 and k.x < sn.cam.x + 1280.0:
			pk = k
			pd = d

	var near = standing[0] if standing.size() > 0 else (foes[0] if foes.size() > 0 else null)
	# ---- special when surrounded
	var close: Array = standing.filter(func(f): return absf(f.x - px) < 130.0 and absf(f.z - pz) < 45.0)
	if strong and P.special and close.size() >= 3 and P.hp > 30.0 and P.state != "special":
		out.special = true
		return out
	if strong and P.special and close.size() >= 2 and P.hp > 55.0 and close.any(func(f): return f.boss):
		out.special = true
		return out
	# ---- assist
	if strong and P.meter >= 100.0 and standing.size() >= 2 and P.state != "attack":
		out.assist = true
	if strong and P.meter >= 100.0 and standing.any(func(f): return f.boss):
		out.assist = true

	if near == null:
		if pk != null:
			out.dx = _sgn(pk.x - P.x) * minf(1.0, absf(pk.x - P.x) / 20.0)
			out.dz = _clamp1((pk.z - P.z) / 12.0)
			return out
		if sn.cam.locked:
			out.dx = 0.0
			out.dz = _sgn(150.0 - P.z) * 0.5 if absf(P.z - 150.0) > 30.0 else 0.0
			return out
		_walk_right(out, P)
		return out
	if pk != null and dist.call(near) > 160.0:
		out.dx = _sgn(pk.x - P.x) * minf(1.0, absf(pk.x - P.x) / 20.0)
		out.dz = _clamp1((pk.z - P.z) / 12.0)
		return out

	# ---- choose a target: curable first when I have bags, else the nearest
	var tgt: Dictionary = near
	var cur: Array = standing.filter(func(f): return _curable(f.id) and f.pose != "hurt")
	if P.bags > 0.0 and cur.size() > 0:
		tgt = cur[0]
	var dx: float = tgt.x - P.x
	var dz: float = tgt.z - P.z
	var adx: float = absf(dx)
	var adz: float = absf(dz)
	var curable: bool = _curable(tgt.id) and P.bags > 0.0
	var reach: float = 78.0

	if curable and adx < 520.0 and adx > 60.0:
		out.dz = _clamp1(dz / 10.0) if adz > 7.0 else 0.0
		out.dx = 0.06 * _sgn(dx) + (_sgn(dx) * 0.8 if adx > 360.0 else 0.0)
		if adz <= 9.0 and P.face == _sgn(dx) and P.state != "attack":
			out.throw = _tog
		return out
	out.dz = _clamp1(dz / 10.0) if adz > 6.0 else 0.0
	var tr = R.enemies().get(tgt.id)
	var want_d: float = reach * 0.8 if (tgt.boss or (tr != null and tr.reach > 90.0)) else reach * 0.62
	if adx > want_d + 6.0:
		out.dx = _sgn(dx)
	elif adx < want_d - 30.0 and adx < 40.0:
		out.dx = -_sgn(dx) * 0.4
	else:
		out.dx = 0.06 * _sgn(dx)
	if P.state == "attack":
		out.dx = 0.06 * _sgn(dx)
	if adx <= reach + 8.0 and adz <= 14.0:
		out.attack = _tog or P.state == "attack"
	return out


func _walk_right(out: Dictionary, P: Dictionary) -> void:
	out.dx = 1.0
	out.dz = _msign(150.0 - P.z) * 0.6 if absf(P.z - 150.0) > 20.0 else 0.0
