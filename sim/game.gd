extends RefCounted
class_name BrawlGame
## Mams Club simulation: bit-exact GDScript port of clubpharmacy src/sim/game.js (ARCHITECTURE.md §2).
## Pure and deterministic: all state is one plain Dictionary `s` with the JS keys; RNG/rounding via js_compat.
## Usage: var g := BrawlGame.create(level, seed, {diff = "medium", unlocked_assists = ["super-colby"]})
##        g.update(BrawlGame.DT, input); g.snapshot(); g.drain_events() -> [[type, payload], ...]

const JS = preload("res://sim/js_compat.gd")
const B = preload("res://sim/brawler25d.gd")
const R = preload("res://sim/roster.gd")
const Defs = preload("res://sim/defs.gd")
const Diff = preload("res://sim/difficulty.gd")

const DT: float = 1.0 / 60.0
const VIEW_W: float = 1280.0
const BTN: Array = ["attack", "jump", "throw", "special", "assist"]
const BOSS_CAM_RANGE: float = 260.0
const BOSS_CAM_SPEED: float = 260.0

var s: Dictionary = {}
var _events: Array = []
var _env: Dictionary = {}

var t: float:
	get: return s.t
var ticks: int:
	get: return s.ticks
var score: float:
	get: return s.score
var outcome:
	get: return s.outcome
var state: Dictionary:
	get: return s


static func create(level: Dictionary, seed: int = 1, opts: Dictionary = {}) -> BrawlGame:
	var g := BrawlGame.new()
	var lv: Dictionary = level
	if opts.get("diff") != null:
		lv = Diff.apply(level, opts.get("diff"))
	var assists = opts.get("unlocked_assists")
	if assists == null:
		assists = opts.get("assists")
	g._init_state(lv, seed, assists)
	return g


func clone() -> BrawlGame:
	## Deep copy (events off), like the JS clone() used by look-ahead bots.
	var g := BrawlGame.new()
	g.s = s.duplicate(true)
	g.s.ev = []
	g._env = _env
	return g


# ---------------------------------------------------------------- helpers
static func _clamp(v: float, a: float, b: float) -> float:
	return a if v < a else (b if v > b else v)


static func _nz(d, key: String, dflt):
	if d == null:
		return dflt
	var v = d.get(key)
	return dflt if v == null else v


static func _truthy(v) -> bool:
	match typeof(v):
		TYPE_NIL:
			return false
		TYPE_BOOL:
			return v
		TYPE_INT:
			return v != 0
		TYPE_FLOAT:
			return v != 0.0 and not is_nan(v)
		TYPE_STRING, TYPE_STRING_NAME:
			return str(v) != ""
	return true


static func _free(st: String) -> bool:
	return st == "idle" or st == "walk"


static func _downish(st: String) -> bool:
	return st == "down" or st == "getup" or st == "ko"


func _nid() -> int:
	s.uid += 1
	return s.uid


func _emit(type: String, payload: Dictionary = {}) -> void:
	s.ev.append([type, payload])


# ---------------------------------------------------------------- init
func _init_state(level: Dictionary, seed: int, assists) -> void:
	var T: Dictionary = R.TUNING
	var lv: Dictionary = level.duplicate(true)
	var length: float = _nz(lv, "length", 4600.0)
	var mods: Dictionary = {"hp": float(_nz(lv, "hpScale", 1.0)), "speed": float(_nz(lv, "speedScale", 1.0)), "dmg": float(_nz(lv, "dmgScale", 1.0)),
		"every": float(_nz(lv, "cooldownScale", 1.0)), "tokens": float(_nz(lv, "maxTokens", T.tokens))}
	var start: Dictionary = _nz(lv, "playerStart", {"x": 140.0, "z": 170.0})
	var waves = lv.get("waves")
	s = {
		"seed": seed, "level": lv, "levelId": _nz(lv, "id", "level"), "length": length, "mods": mods, "t": 0.0, "ticks": 0, "score": 0.0,
		"outcome": null, "lives": R.HERO.lives, "uid": 0, "rng": B.rng_create(seed), "ev": [],
		"started": false, "ready": false, "winPending": false, "combo": 0, "comboT": 0.0, "banner": null, "fx": [],
		"buf": {"attack": 0.0, "jump": 0.0, "throw": 0.0, "special": 0.0, "assist": 0.0}, "prev": {},
		"chain": {"n": 0, "t": 0.0}, "throwCd": 0.0, "specCd": 0.0, "assists": (assists if assists != null else ["super-colby"]).duplicate(), "assistIdx": 0,
		"p": B.make_actor({"id": "ned", "x": float(start.x), "z": float(start.z), "hp": R.HERO.hp, "maxHp": R.HERO.hp, "bags": R.HERO.bags, "refillT": 0.0,
			"meter": 0.0, "boost": 0.0, "slow": 0.0, "hitDone": false, "atkN": 0, "throwDone": false, "state": "idle"}),
		"foes": [], "allies": [], "npcs": [], "projs": [], "pickups": [], "props": [], "hazards": [],
		"cam": B.camera_create(length, VIEW_W), "wd": B.wave_create((waves if waves != null else []).duplicate(true)),
		"tk": B.tokens_create(mods.tokens), "dlg": B.dlg_create(T.dialogueLine),
	}
	for pr in _nz(lv, "props", []):
		s.props.append(B.prop_create({"uid": _nid(), "kind": pr.get("kind"), "x": pr.get("x"), "z": pr.get("z"), "drop": pr.get("drop")}))
	for pk in _nz(lv, "pickups", []):
		s.pickups.append({"uid": _nid(), "kind": pk.get("kind"), "x": pk.get("x"), "z": pk.get("z"), "t": 0.0})
	for n in _nz(lv, "npcs", []):
		s.npcs.append({"uid": _nid(), "id": n.get("id"), "behavior": _nz(n, "behavior", "idle"), "x": _nz(n, "x", length * 0.5), "z": _nz(n, "z", 200.0),
			"face": -1.0, "tick": 6.0, "t": 0.0})
	s.cam.x = _clamp(float(start.x) - VIEW_W * 0.3, 0.0, s.cam.maxX)
	s.p.face = 1.0
	B.dlg_push(s.dlg, lv.get("intro"))
	_env = {"gravity": T.gravity, "zMin": T.zMin, "zMax": T.zMax, "friction": T.friction}


# ---------------------------------------------------------------- player damage / death
func _chip(dmg: float) -> void:
	var P: Dictionary = s.p
	if P.inv > 0.0 or _downish(P.state) or s.outcome != null:
		return
	P.hp = maxf(0.0, P.hp - dmg)
	P.flash = 0.1
	_emit("hurt", {"hp": P.hp})
	if P.hp <= 0.0:
		_die()


func _hurt_player(dmg: float, o: Dictionary = {}) -> bool:
	var P: Dictionary = s.p
	var T: Dictionary = R.TUNING
	if P.inv > 0.0 or _downish(P.state) or s.outcome != null:
		return false
	dmg = maxf(1.0, JS.round_js(dmg * s.mods.dmg))
	P.hp = maxf(0.0, P.hp - dmg)
	P.flash = 0.12
	s.combo = 0
	P.throwDone = true
	var knock: bool = _truthy(o.get("knock"))
	var dir: float = _nz(o, "dir", -P.face)
	_emit("hurt", {"hp": P.hp})
	_emit("hit", {"x": P.x, "z": P.z, "dmg": dmg, "target": "player", "heavy": knock})
	if P.hp <= 0.0:
		P.vx = dir * 200.0
		_die()
		return true
	if knock:
		B.set_state(P, "down", T.downTime)
		P.vy = 260.0
		P.vx = dir * 240.0
		_emit("down", {"id": "ned"})
	else:
		B.set_state(P, "hurt", T.hurtStun)
		P.vx = dir * 110.0
		P.inv = T.hurtInv
	return true


func _die() -> void:
	var P: Dictionary = s.p
	B.set_state(P, "ko", 1.4)
	P.vy = 200.0
	s.lives -= 1
	_emit("life-lost", {"lives": s.lives})
	if s.lives <= 0:
		s.outcome = {"win": false, "reason": "dead"}
		_emit("lose", {})


func _respawn() -> void:
	var P: Dictionary = s.p
	P.hp = P.maxHp
	P.x = s.cam.x + 160.0
	P.z = 170.0
	P.y = 0.0
	P.vy = 0.0
	P.vx = 0.0
	P.inv = R.TUNING.respawnInv
	P.boost = 0.0
	P.slow = 0.0
	B.set_state(P, "idle", 0.0)
	s.chain.n = 0


# ---------------------------------------------------------------- foes
func _spawn_foe(type: String, x: float, z: float, o: Dictionary = {}) -> Dictionary:
	var def: Dictionary = R.enemy_def(type)
	var hp: float = maxf(1.0, JS.round_js(def.hp * s.mods.hp))
	var uid: int = _nid()
	var face: float = _nz(o, "face", 1.0 if x < s.cam.x + VIEW_W / 2.0 else -1.0)
	var entered: bool = _truthy(o.get("entered"))
	var cd: float = B.rng_range(s.rng, 0.4, 1.4)
	var f: Dictionary = B.make_actor({
		"uid": uid, "id": type, "team": "foe", "x": x, "z": z, "face": face, "hp": hp, "maxHp": hp, "state": "idle" if entered else "enter",
		"cd": cd, "mv": null, "phaseIdx": 0, "speedMul": 1.0, "dmgMul": 1.0, "variant": def.get("variant"), "guard": float(_nz(def, "guard", 0.0)),
		"healed": false, "entered": entered, "knockImm": 0.0, "wait": 0.0, "sumT": 3.0 if def.get("summon") != null else 0.0, "atk": null,
		"moving": false, "calmT": 0.0, "boss": _truthy(def.get("boss")), "dead": false,
	})
	s.foes.append(f)
	if _truthy(def.get("boss")):
		_emit("boss", {"id": type, "name": def.name})
		s.banner = {"text": _nz(def, "taunt", def.name), "t": 2.2}
	return f


static func _hittable(f: Dictionary) -> bool:
	return not _downish(f.state) and f.state != "calm" and f.inv <= 0.0


static func _active_foe(f: Dictionary) -> bool:
	return f.state != "calm" and f.state != "ko"


func _release_tok(f: Dictionary) -> void:
	B.token_release(s.tk, f.uid)


func _add_meter(n: float) -> void:
	s.p.meter = minf(100.0, s.p.meter + n)


func _damage_foe(f: Dictionary, dmg: float, o: Dictionary = {}) -> bool:
	var T: Dictionary = R.TUNING
	if not _hittable(f) and not _truthy(o.get("force")):
		return false
	var def: Dictionary = R.enemy_def(f.id)
	var dir: float = _nz(o, "dir", B.sign(f.x - s.p.x))
	var front: bool = B.sign(s.p.x - f.x) == f.face
	var knock: bool = _truthy(o.get("knock"))
	if _truthy(def.get("parry")) and front and not knock and f.state == "idle" and B.rng_chance(s.rng, def.parry):
		f.flash = 0.08
		_emit("hit", {"x": f.x, "z": f.z, "dmg": 0.0, "target": "foe", "heavy": false})
		return true
	if f.guard > 0.0 and front:
		f.guard -= 2.0 if knock else 1.0
		f.flash = 0.06
		_emit("hit", {"x": f.x, "z": f.z, "dmg": 0.0, "target": "foe", "heavy": false})
		_add_meter(1.0)
		return true
	f.hp -= dmg
	f.flash = 0.12
	s.combo += 1
	s.comboT = T.comboReset
	if o.get("meter") != false:
		_add_meter(T.meterPerHit)
	_emit("hit", {"x": f.x, "z": f.z, "dmg": dmg, "target": "foe", "heavy": knock})
	if f.state == "attack" or f.state == "eat":
		_release_tok(f)
	if f.hp <= 0.0:
		f.hp = 0.0
		B.set_state(f, "ko", T.koTime)
		f.vx = dir * 260.0
		f.vy = 220.0
		f.atk = null
		_release_tok(f)
		s.score += JS.round_js(def.score)
		_emit("ko", {"id": f.id, "x": f.x, "z": f.z, "score": def.score})
		if _truthy(def.get("boss")):
			_emit("boss-down", {"id": f.id})
		return true
	var phases = def.get("phases")
	while phases != null and f.phaseIdx < phases.size() and f.hp / f.maxHp <= phases[f.phaseIdx].at:
		var ph: Dictionary = phases[f.phaseIdx]
		f.phaseIdx += 1
		if _truthy(ph.get("speedMul")):
			f.speedMul = ph.speedMul
		if _truthy(ph.get("dmgMul")):
			f.dmgMul = ph.dmgMul
		if ph.has("variant"):
			f.variant = ph.variant
		if _truthy(ph.get("text")):
			s.banner = {"text": ph.text, "t": 2.0}
		if ph.get("summon") != null:
			for i in int(ph.summon.count):
				var sx: float = _clamp(f.x + (160.0 if i % 2 != 0 else -160.0), s.cam.x + 80.0, s.cam.x + 1200.0)
				var sz: float = B.rng_range(s.rng, 50.0, 260.0)
				_spawn_foe(ph.summon.type, sx, sz, {"entered": true})
	var knock_ok: bool = knock and f.knockImm <= 0.0
	if knock_ok:
		B.set_state(f, "down", T.downTime)
		f.vy = 250.0
		f.vx = dir * 250.0
		f.atk = null
		f.knockImm = 3.0 if _truthy(def.get("boss")) else (1.5 if _truthy(def.get("armor")) else 0.0)
		_emit("down", {"id": f.id})
	elif not _truthy(def.get("armor")):
		B.set_state(f, "hurt", T.hurtStun)
		f.vx = dir * 90.0
		f.atk = null
		f.cd = maxf(f.cd, 0.35)
		f.mv = null
	else:
		f.vx += dir * 40.0
	return true


func _cure_foe(f: Dictionary) -> void:
	var T: Dictionary = R.TUNING
	B.set_state(f, "calm", T.calmTime)
	f.atk = null
	var sg: float = B.sign(f.x - s.p.x)
	f.face = sg if sg != 0.0 else 1.0
	_release_tok(f)
	s.score += T.cureScore
	_add_meter(T.meterPerCure)
	s.banner = {"text": "PRESCRIPTION FILLED!", "t": 1.4}
	_emit("cure", {"id": f.id, "x": f.x, "z": f.z, "score": T.cureScore})


func _start_attack(f: Dictionary, def: Dictionary, kind: String) -> void:
	var windup: float = maxf(0.3, _nz(def, "windup", 0.4))
	B.set_state(f, "attack", windup / 0.3)
	f.atk = {"kind": kind, "windup": windup, "struck": false, "charging": false, "hit": false, "lockZ": f.z}
	f.mv = null
	if kind == "charge":
		f.atk.lockZ = s.p.z


func _end_attack(f: Dictionary, def: Dictionary) -> void:
	B.set_state(f, "idle", 0.0)
	f.atk = null
	f.mv = null
	_release_tok(f)
	f.cd = float(_nz(def, "cooldown", 1.2)) * s.mods.every * B.rng_range(s.rng, 0.85, 1.25)


func _foe_strike(f: Dictionary, def: Dictionary) -> void:
	var T: Dictionary = R.TUNING
	var P: Dictionary = s.p
	var a: Dictionary = f.atk
	var dmg: float = float(_nz(def, "dmg", 6.0)) * f.dmgMul
	if a.kind == "melee":
		if B.hits_target(f, P, {"reach": def.reach, "back": 0.0, "depth": T.depthTol, "maxY": T.lowAttackY, "radius": 20.0}):
			var knock: bool = _truthy(def.get("boss")) and f.phaseIdx > 0 and B.rng_chance(s.rng, 0.25)
			_hurt_player(dmg, {"dir": f.face, "knock": knock})
	elif a.kind == "area":
		s.hazards.append(B.hazard_create({"uid": _nid(), "kind": "germ", "x": f.x + f.face * 90.0, "z": f.z, "r": 80.0, "life": 4.5}))
		_emit("throw", {"kind": "germ", "team": "foe"})
		if B.hits_target(f, P, {"reach": 90.0, "depth": 24.0, "maxY": 40.0, "radius": 20.0}):
			_hurt_player(dmg, {"dir": f.face})
	elif a.kind == "throw":
		var pj: Dictionary = _nz(def, "projectile", {"kind": "coupon", "dmg": 5.0, "speed": 380.0})
		var uid: int = _nid()
		B.proj_spawn(s.projs, uid, {"kind": pj.kind, "x": f.x + f.face * 40.0, "y": 44.0, "z": f.z, "vx": f.face * pj.speed, "face": f.face, "team": "foe",
			"dmg": float(_nz(pj, "dmg", dmg)) * f.dmgMul, "turn": pj.get("turn"), "life": _nz(pj, "life", 2.6), "slow": pj.get("slow")})
		_emit("throw", {"kind": pj.kind, "team": "foe"})
	elif a.kind == "summon":
		var sm: Dictionary = def.summon
		for i in int(sm.count):
			var sx: float = _clamp(f.x + (120.0 if i % 2 != 0 else -120.0), s.cam.x + 80.0, s.cam.x + 1200.0)
			var sz: float = _clamp(f.z + (40.0 if i % 2 != 0 else -40.0), 30.0, 270.0)
			_spawn_foe(sm.type, sx, sz, {"entered": true})
		f.sumT = _nz(sm, "every", 9.0)


func _update_attack(f: Dictionary, def: Dictionary, dt: float) -> void:
	var T: Dictionary = R.TUNING
	var a: Dictionary = f.atk
	var P: Dictionary = s.p
	if a.kind == "charge":
		f.z += _clamp(a.lockZ - f.z, -dt * 40.0, dt * 40.0) * (1.0 if f.t < a.windup * 0.5 else 0.0)
		if not a.charging and f.t >= a.windup:
			a.charging = true
			a.struck = true
			a.lockZ = f.z
			_emit("throw", {"kind": "charge", "team": "foe"})
		if a.charging:
			if f.t >= a.windup + float(_nz(def, "chargeTime", 0.9)):
				a.charging = false
			else:
				f.x += f.face * float(_nz(def, "chargeSpeed", 520.0)) * f.speedMul * dt
				if f.x < s.cam.x + 20.0 or f.x > s.cam.x + VIEW_W - 20.0:
					a.charging = false
					f.x = _clamp(f.x, s.cam.x + 20.0, s.cam.x + VIEW_W - 20.0)
				if not a.hit and B.hits_target(f, P, {"reach": 38.0, "back": 24.0, "depth": T.depthTol, "maxY": T.lowAttackY, "radius": 20.0}):
					if _hurt_player(float(_nz(def, "dmg", 10.0)) * f.dmgMul, {"dir": f.face, "knock": true}):
						a.hit = true
						a.charging = false
	elif not a.struck and f.t >= a.windup:
		a.struck = true
		_foe_strike(f, def)
	if f.t >= f.dur:
		_end_attack(f, def)


func _pick_move(f: Dictionary, def: Dictionary) -> String:
	var moves = def.get("moves")
	if moves == null:
		moves = R.STYLE_MOVES.get(def.get("style"))
	if moves == null:
		moves = ["melee"]
	var m: String = moves[B.rng_int(s.rng, moves.size())]
	if m == "summon":
		var ok: bool = false
		if f.sumT <= 0.0:
			var sm = def.get("summon")
			var st = sm.get("type") if sm != null else null
			var cnt: int = 0
			for x in s.foes:
				if x.team == "foe" and x.id == st and _active_foe(x):
					cnt += 1
			ok = float(cnt) < float(_nz(sm, "max", 3.0))
		if not ok:
			m = "melee"
			for k in moves:
				if k != "summon":
					m = k
					break
	return m


static func _move_toward(f: Dictionary, tx: float, tz: float, spd: float, dt: float) -> void:
	var dx: float = tx - f.x
	var dz: float = tz - f.z
	var mx: float = _clamp(dx, -spd * dt, spd * dt)
	var mz: float = _clamp(dz, -spd * 0.8 * dt, spd * 0.8 * dt)
	f.x += mx
	f.z += mz
	f.moving = absf(mx) + absf(mz) > 0.01


func _update_foe(f: Dictionary, dt: float, slots: Dictionary) -> void:
	var T: Dictionary = R.TUNING
	var def: Dictionary = R.enemy_def(f.id)
	var P: Dictionary = s.p
	B.step_kinematics(f, dt, _env)
	f.cd -= dt
	if f.knockImm > 0.0:
		f.knockImm -= dt
	if f.sumT > 0.0:
		f.sumT -= dt
	f.moving = false
	var is_boss: bool = _truthy(def.get("boss"))
	if is_boss and f.state != "enter" and f.state != "ko":
		f.x = _clamp(f.x, s.cam.x + 110.0, s.cam.x + VIEW_W - 110.0)
	match f.state:
		"enter":
			var dir: float = 1.0 if f.x < s.cam.x + VIEW_W / 2.0 else -1.0
			f.face = dir
			f.x += dir * def.speed * 1.5 * dt
			f.moving = true
			var em: float = 110.0 if is_boss else 60.0
			if f.x > s.cam.x + em and f.x < s.cam.x + VIEW_W - em:
				f.entered = true
				if is_boss:
					B.set_state(f, "taunt", 0.9)
					f.inv = 0.9
				else:
					B.set_state(f, "idle", 0.0)
			return
		"taunt", "hurt", "getup", "eat":
			if f.t >= f.dur:
				B.set_state(f, "idle", 0.0)
			return
		"down":
			if f.t >= f.dur and f.y <= 0.0:
				B.set_state(f, "getup", T.getupTime)
				f.inv = T.getupTime + 0.1
			return
		"ko":
			return
		"calm":
			f.x += f.face * 70.0 * dt
			f.moving = true
			return
		"attack":
			_update_attack(f, def, dt)
			return
	if f.x < s.cam.x + 30.0:
		f.x = s.cam.x + 30.0
	elif f.x > s.cam.x + VIEW_W - 30.0:
		f.x = s.cam.x + VIEW_W - 30.0
	if P.state == "ko":
		return
	var dist: float = P.x - f.x
	var adx: float = absf(dist)
	var dzv: float = absf(P.z - f.z)
	var sd: float = B.sign(dist)
	var side: float = sd if sd != 0.0 else f.face
	f.face = side
	var spd: float = def.speed * s.mods.speed * f.speedMul
	var heal = def.get("heal")
	if heal != null and not f.healed and f.hp / f.maxHp <= heal.at:
		f.healed = true
		f.hp = minf(f.maxHp, f.hp + JS.round_js(f.maxHp * heal.amount))
		B.set_state(f, "eat", 1.0)
		return
	if f.cd > 0.0:
		var sl = slots.get(f.uid)
		if sl != null:
			_move_toward(f, sl.x, sl.z, spd * 0.8, dt)
		return
	if not _truthy(f.mv):
		f.mv = _pick_move(f, def)
	if f.mv == "summon":
		_start_attack(f, def, "summon")
		return
	if not s.tk.held.has(f.uid) and not (adx < 780.0 and B.token_acquire(s.tk, f.uid)):
		var sl2 = slots.get(f.uid)
		if sl2 != null:
			_move_toward(f, sl2.x, sl2.z, spd * 0.8, dt)
		return
	f.wait += dt
	if f.wait > 2.5 and f.mv != "melee":
		f.mv = "melee"
		f.wait = 0.0
	var RR: float = _nz(def, "reach", 66.0)
	var tx: float = P.x - side * RR * 0.6
	var ready: bool = false
	if f.mv == "melee":
		ready = adx <= RR * 0.85 and dzv <= 11.0
	elif f.mv == "area":
		tx = P.x - side * 70.0
		ready = adx <= 110.0 and dzv <= 22.0
	elif f.mv == "throw":
		tx = P.x - side * 340.0
		ready = adx <= 470.0 and adx >= 90.0 and dzv <= 11.0
	elif f.mv == "charge":
		tx = P.x - side * 440.0
		ready = adx >= 220.0 and adx <= 720.0 and dzv <= 11.0
	if ready:
		f.wait = 0.0
		_start_attack(f, def, f.mv)
		return
	var goal_x: float
	if f.mv == "melee" or f.mv == "area":
		goal_x = tx
	else:
		goal_x = tx if (adx > 470.0 or adx < 220.0) else f.x
	_move_toward(f, goal_x, P.z, spd, dt)


# ---------------------------------------------------------------- player strikes
func _player_strike(box: Dictionary, dmg: float, knock: bool) -> int:
	var P: Dictionary = s.p
	var n: int = 0
	var r360: bool = _truthy(box.get("radius360"))
	var i: int = 0
	while i < s.foes.size():
		var f: Dictionary = s.foes[i]
		i += 1
		if f.team != "foe" or not _hittable(f):
			continue
		var ok: bool = B.in_radius(P, f, {"rx": box.rx, "depth": box.depth}) if r360 else B.hits_target(P, f, box)
		if ok:
			var dir: float = P.face
			if r360:
				var sg: float = B.sign(f.x - P.x)
				dir = sg if sg != 0.0 else P.face
			if _damage_foe(f, dmg, {"knock": knock, "dir": dir}):
				n += 1
	for pr in s.props:
		if pr.broken:
			continue
		var ok2: bool
		if r360:
			ok2 = B.in_radius(P, pr, {"rx": box.rx, "depth": box.depth})
		else:
			var b2: Dictionary = box.duplicate()
			b2["radius"] = 26.0
			ok2 = B.hits_target(P, pr, b2)
		if ok2:
			n += 1
			if B.prop_hit(pr, 2.0 if knock else 1.0):
				_break_prop(pr)
			else:
				_emit("hit", {"x": pr.x, "z": pr.z, "dmg": 0.0, "target": "prop", "heavy": false})
	return n


func _break_prop(pr: Dictionary) -> void:
	_emit("break", {"kind": pr.kind, "x": pr.x, "z": pr.z})
	if _truthy(pr.get("drop")):
		s.pickups.append({"uid": _nid(), "kind": pr.drop, "x": pr.x, "z": pr.z, "t": 0.0})


# ---------------------------------------------------------------- player update
func _update_player(dt: float, inp: Dictionary) -> void:
	var T: Dictionary = R.TUNING
	var H: Dictionary = R.HERO
	var P: Dictionary = s.p
	var landed: bool = B.step_kinematics(P, dt, _env)
	if P.boost > 0.0:
		P.boost -= dt
	if P.slow > 0.0:
		P.slow -= dt
	if s.throwCd > 0.0:
		s.throwCd -= dt
	if s.specCd > 0.0:
		s.specCd -= dt
	if s.chain.t > 0.0:
		s.chain.t -= dt
	if P.bags < H.refill.reserve:
		P.refillT = P.refillT + dt
		if P.refillT >= H.refill.every:
			P.refillT = 0.0
			P.bags += 1.0
			_emit("pickup", {"kind": "pills", "refill": true})
	else:
		P.refillT = 0.0
	var spd: float = H.speed * (H.coffeeBoost if P.boost > 0.0 else 1.0) * (H.flourSlow if P.slow > 0.0 else 1.0)
	var zs: float = H.zSpeed * (H.coffeeBoost if P.boost > 0.0 else 1.0) * (H.flourSlow if P.slow > 0.0 else 1.0)
	var dx: float = inp.dx
	var dz: float = inp.dz
	var len: float = JS.hyp2(dx, dz)
	if len > 1.0:
		dx /= len
		dz /= len
	var st: String = P.state
	var buf: Dictionary = s.buf
	if st == "ko":
		if P.t >= P.dur and s.outcome == null:
			_respawn()
		return
	if st == "hurt":
		if P.t >= P.dur:
			B.set_state(P, "idle", 0.0)
		return
	if st == "down":
		if P.t >= P.dur and P.y <= 0.0:
			B.set_state(P, "getup", T.getupTime)
			P.inv = T.getupInv
		return
	if st == "getup":
		if P.t >= P.dur:
			B.set_state(P, "idle", 0.0)
		return
	if st == "jump" or st == "jumpAttack":
		P.x += dx * spd * H.airMul * dt
		P.z += dz * zs * H.airMul * dt
		if st == "jump" and buf.attack > 0.0:
			buf.attack = 0.0
			P.state = "jumpAttack"
			P.t = 0.0
			P.dur = 0.5
			P.hitDone = false
		if P.state == "jumpAttack" and not P.hitDone and P.t > 0.04:
			var ja: Dictionary = H.jumpAttack
			if _player_strike(ja, ja.dmg, ja.knock) > 0:
				P.hitDone = true
		if landed:
			B.set_state(P, "idle", 0.0)
			_emit("land", {})
		return
	if st == "attack":
		var at: Dictionary = H.attacks[P.atkN - 1]
		if not P.hitDone and P.t >= at.hitAt * at.dur:
			P.hitDone = true
			if _player_strike(at, at.dmg, at.knock) == 0:
				_emit("whiff", {})
		if P.t >= at.dur:
			s.chain.n = P.atkN if P.atkN < 3 else 0
			s.chain.t = T.comboWindow
			if buf.attack > 0.0 and P.atkN < 3:
				buf.attack = 0.0
				_begin_attack(P.atkN + 1)
			else:
				B.set_state(P, "idle", 0.0)
		return
	if st == "throw":
		var th: Dictionary = H.throw
		if not P.throwDone and P.t >= th.releaseAt * th.dur:
			P.throwDone = true
			var uid: int = _nid()
			B.proj_spawn(s.projs, uid, {"kind": th.kind, "x": P.x + P.face * 34.0, "y": 58.0, "z": P.z, "vx": P.face * th.speed, "face": P.face,
				"team": "player", "dmg": th.dmg, "life": 1.1})
			_emit("throw", {"kind": th.kind, "team": "player"})
		if P.t >= th.dur:
			B.set_state(P, "idle", 0.0)
		return
	if st == "special":
		var sp: Dictionary = H.special
		if not P.hitDone and P.t >= sp.hitAt * sp.dur:
			P.hitDone = true
			_player_strike({"radius360": true, "rx": sp.rx, "depth": sp.depth}, sp.dmg, true)
		if P.t >= sp.dur:
			B.set_state(P, "idle", 0.0)
		return
	# free (idle/walk)
	if absf(dx) > 0.05:
		P.face = B.sign(dx)
	P.x += dx * spd * dt
	P.z += dz * zs * dt
	var moving: bool = absf(dx) + absf(dz) > 0.05
	if moving and st != "walk":
		B.set_state(P, "walk", 0.0)
	elif not moving and st != "idle":
		B.set_state(P, "idle", 0.0)
	if buf.special > 0.0 and s.specCd <= 0.0:
		buf.special = 0.0
		var sp2: Dictionary = H.special
		if P.hp > sp2.cost:
			P.hp -= sp2.cost
		B.set_state(P, "special", sp2.dur)
		P.hitDone = false
		P.inv = sp2.inv
		s.specCd = sp2.cooldown
		_emit("special", {})
		return
	if buf.assist > 0.0 and P.meter >= 100.0:
		buf.assist = 0.0
		_call_assist()
	if buf.throw > 0.0 and P.bags > 0.0 and s.throwCd <= 0.0:
		buf.throw = 0.0
		P.bags -= 1.0
		s.throwCd = H.throw.cooldown
		B.set_state(P, "throw", H.throw.dur)
		P.throwDone = false
		return
	if buf.jump > 0.0:
		buf.jump = 0.0
		P.vy = H.jumpV
		B.set_state(P, "jump", 0.0)
		_emit("jump", {})
		return
	if buf.attack > 0.0:
		buf.attack = 0.0
		var n: int = s.chain.n + 1 if (s.chain.t > 0.0 and s.chain.n >= 1 and s.chain.n < 3) else 1
		_begin_attack(n)


func _begin_attack(n: int) -> void:
	var P: Dictionary = s.p
	var at: Dictionary = R.HERO.attacks[n - 1]
	P.atkN = n
	B.set_state(P, "attack", at.dur)
	P.state = "attack"
	P.hitDone = false
	P.vx = P.face * at.lunge


func _call_assist() -> void:
	var P: Dictionary = s.p
	var id = s.assists[s.assistIdx % s.assists.size()]
	var def: Dictionary = Defs.ASSISTS[0]
	for a in Defs.ASSISTS:
		if a.id == id:
			def = a
			break
	var mv: Dictionary = R.ASSIST[def.move]
	s.assistIdx += 1
	P.meter = 0.0
	var al: Dictionary = {"uid": _nid(), "id": def.id, "move": def.move, "x": P.x - P.face * 60.0, "y": 70.0 if def.move == "cape-dash" else 0.0,
		"z": P.z, "face": P.face, "t": 0.0, "life": mv.life, "hit": [], "pulse": 0.0}
	if def.move == "ring-beam":
		al.x = P.x + P.face * 20.0
	s.allies.append(al)
	_emit("assist", {"id": def.id})


func _update_allies(dt: float) -> void:
	for a in s.allies:
		var mv: Dictionary = R.ASSIST[a.move]
		a.t += dt
		a.x += a.face * mv.speed * dt
		var box: Dictionary = {"reach": mv.reach, "back": 20.0, "depth": mv.depth, "radius": 22.0}
		var src: Dictionary = {"x": a.x, "z": a.z, "face": a.face}
		if a.move == "ring-beam":
			a.pulse -= dt
			if a.pulse <= 0.0:
				a.pulse = mv.pulse
				var i: int = 0
				while i < s.foes.size():
					var f: Dictionary = s.foes[i]
					i += 1
					if f.team == "foe" and _hittable(f) and (f.x - a.x) * a.face > -20.0 and (f.x - a.x) * a.face < mv.reach:
						_damage_foe(f, mv.dmg, {"knock": false, "dir": a.face, "meter": false})
		else:
			var j: int = 0
			while j < s.foes.size():
				var f2: Dictionary = s.foes[j]
				j += 1
				if f2.team == "foe" and not a.hit.has(f2.uid) and _hittable(f2) and B.hits_target(src, f2, box):
					a.hit.append(f2.uid)
					_damage_foe(f2, mv.dmg, {"knock": true, "dir": a.face, "meter": false, "force": false})
			var box2: Dictionary = box.duplicate()
			box2["radius"] = 30.0
			for pr in s.props:
				if not pr.broken and B.hits_target(src, pr, box2):
					if B.prop_hit(pr, 3.0):
						_break_prop(pr)
	s.allies = s.allies.filter(func(al): return al.t < al.life)


# ---------------------------------------------------------------- projectiles, hazards, pickups, npcs
func _update_projectiles(dt: float) -> void:
	var keep: Array = []
	for p in s.projs:
		if not B.proj_step(p, dt):
			continue
		if p.x < s.cam.x - 300.0 or p.x > s.cam.x + VIEW_W + 300.0:
			continue
		var used: bool = false
		if p.team == "player":
			var i: int = 0
			while i < s.foes.size():
				var f: Dictionary = s.foes[i]
				i += 1
				if f.team != "foe" or not _hittable(f) or not B.proj_hits(p, f, {"dx": 34.0, "dz": 20.0}):
					continue
				var def: Dictionary = R.enemy_def(f.id)
				if _truthy(def.get("curable")):
					_cure_foe(f)
				else:
					_damage_foe(f, p.dmg, {"knock": false, "dir": p.face})
				used = true
				break
		elif B.proj_hits(p, s.p, {"dx": 30.0, "dz": 18.0, "maxY": 40.0}) and s.p.inv <= 0.0 and not _downish(s.p.state):
			if _hurt_player(p.dmg, {"dir": B.sign(p.vx)}):
				if _truthy(p.get("slow")):
					s.p.slow = p.slow
				used = true
		if not used:
			keep.append(p)
	s.projs = keep


func _update_hazards(dt: float) -> void:
	var P: Dictionary = s.p
	for h in s.hazards:
		if not B.hazard_step(h, dt):
			continue
		if h.tick <= 0.0 and P.y < 30.0 and B.hazard_contains(h, P) and not _downish(P.state):
			h.tick = 0.5
			if h.kind == "germ":
				_chip(3.0)
			elif h.kind == "spill":
				_hurt_player(2.0, {"knock": true, "dir": P.face})
			elif h.kind == "flour":
				P.slow = 1.5
	s.hazards = s.hazards.filter(func(h): return h.t < h.life)


func _update_pickups(dt: float) -> void:
	var P: Dictionary = s.p
	var H: Dictionary = R.HERO
	var keep: Array = []
	for pk in s.pickups:
		pk.t += dt
		var fx_: Dictionary = R.PICKUP.get(pk.kind, {})
		var need: bool = (_truthy(fx_.get("hp")) and P.hp < P.maxHp) or (_truthy(fx_.get("bags")) and P.bags < H.maxBags) \
			or _truthy(fx_.get("boost")) or _truthy(fx_.get("meter")) or _truthy(fx_.get("score"))
		if P.state != "ko" and need and P.y < 60.0 and B.pickup_near(pk, P):
			if _truthy(fx_.get("hp")):
				P.hp = minf(P.maxHp, P.hp + fx_.hp)
			if _truthy(fx_.get("bags")):
				P.bags = minf(H.maxBags, P.bags + fx_.bags)
			if _truthy(fx_.get("boost")):
				P.boost = fx_.boost
			if _truthy(fx_.get("meter")):
				P.meter = minf(100.0, P.meter + fx_.meter)
			if _truthy(fx_.get("score")):
				s.score += fx_.score
			_emit("pickup", {"kind": pk.kind})
			continue
		keep.append(pk)
	s.pickups = keep
	for n in s.npcs:
		n.t += dt
		if n.behavior == "toss-carrots":
			n.tick -= dt
			if n.tick <= 0.0:
				n.tick = 7.0
				var carrots: int = 0
				for k in s.pickups:
					if k.kind == "carrot":
						carrots += 1
				if carrots < 2 and absf(n.x - s.cam.x - 600.0) < 900.0:
					s.pickups.append({"uid": _nid(), "kind": "carrot", "x": n.x + 90.0, "z": n.z, "t": 0.0})


# ---------------------------------------------------------------- main step
static func _read_input(input) -> Dictionary:
	if input == null:
		input = {}
	var dzv = input.get("dz")
	if dzv == null:
		dzv = input.get("dy")
	var o: Dictionary = {"dx": _num_in(input.get("dx")), "dz": _num_in(dzv)}
	for b in BTN:
		o[b] = _truthy(input.get(b))
	return o


static func _num_in(v) -> float:
	if typeof(v) != TYPE_FLOAT and typeof(v) != TYPE_INT:
		return 0.0
	var f: float = float(v)
	if is_nan(f) or is_inf(f):
		return 0.0
	return _clamp(f, -1.0, 1.0)


func update(dt: float = DT, input: Dictionary = {}) -> void:
	_step(dt, input)
	_events.append_array(s.ev)


func drain_events() -> Array:
	var out: Array = _events
	_events = []
	return out


func _step(dt: float, input) -> void:
	var T: Dictionary = R.TUNING
	s.ev = []
	if s.outcome != null:
		return
	var inp: Dictionary = _read_input(input)
	s.t += dt
	s.ticks += 1
	if not s.started:
		s.started = true
		_emit("level-start", {"levelId": s.levelId, "music": _nz(s.level, "music", s.levelId)})
	var edge: bool = false
	for b in BTN:
		if inp[b] and not s.prev.get(b, false):
			s.buf[b] = R.HERO.buffer
			edge = true
		elif s.buf[b] > 0.0:
			s.buf[b] = maxf(0.0, s.buf[b] - dt)
		s.prev[b] = inp[b]
	if s.banner != null:
		s.banner.t -= dt
		if s.banner.t <= 0.0:
			s.banner = null
	if s.dlg.lines.size() > 0:
		var ended = B.dlg_step(s.dlg, dt, edge)
		if ended != null:
			var who = s.dlg.lines[0].who if s.dlg.lines.size() > 0 else null
			if who == null:
				who = ended.who
			_emit("dialogue", {"who": who, "text": _nz(s.dlg.lines[0], "text", "") if s.dlg.lines.size() > 0 else ""})
		if s.dlg.lines.size() == 0 and s.winPending:
			_finish_win()
		if not s.ready and s.dlg.lines.size() == 0:
			s.ready = true
		return
	s.ready = true
	if s.comboT > 0.0:
		s.comboT -= dt
		if s.comboT <= 0.0:
			s.combo = 0

	# waves
	var w = B.wave_trigger(s.wd, s.cam.x)
	if w != null:
		var at: float = _nz(w, "at", s.cam.x)
		B.camera_lock(s.cam, at, at + VIEW_W)
		_emit("wave", {"index": s.wd.i})
		var dl = w.get("dialogue")
		if dl != null and dl.size() > 0:
			B.dlg_push(s.dlg, dl)
	for sp in B.wave_due(s.wd, dt):
		var left: bool = sp.side == "left"
		var sx: float = s.cam.x - 70.0 if left else s.cam.x + VIEW_W + 70.0
		var sz: float = sp.z if sp.z != null else B.rng_range(s.rng, 40.0, 270.0)
		_spawn_foe(sp.type, sx, sz, {"face": 1.0 if left else -1.0})

	_update_player(dt, inp)
	var P: Dictionary = s.p
	if P.state != "ko":
		P.x = maxf(B.camera_clamp_x(s.cam, P.x, 36.0), s.cam.x + 36.0)
		if not s.cam.locked:
			P.x = minf(P.x, s.length - 20.0)
		P.z = _clamp(P.z, T.zMin, T.zMax)
	B.camera_follow(s.cam, P.x, dt)
	_boss_camera(dt)
	B.camera_note_move(s.cam)

	# foes
	var live: Array = s.foes.filter(func(f): return f.team == "foe")
	var tok_alive: Array = []
	for f in live:
		if f.state == "attack" or f.state == "idle" or f.state == "eat":
			tok_alive.append(f.uid)
	B.token_prune(s.tk, tok_alive)
	s.tk["max"] = s.mods.tokens
	var held: Array = s.tk.held
	var slot_foes: Array = live.filter(func(f): return (f.state == "idle" and f.cd > 0.0) or (f.state == "idle" and not held.has(f.uid)))
	var slots: Dictionary = B.assign_surround(slot_foes, P, {})
	var i: int = 0
	while i < s.foes.size():
		var f: Dictionary = s.foes[i]
		i += 1
		if f.team != "foe":
			continue
		_update_foe(f, dt, slots)
		if (f.state == "ko" and f.t >= f.dur) or (f.state == "calm" and f.t >= f.dur):
			f.dead = true
	B.separate(s.foes.filter(func(f): return f.team == "foe" and (f.state == "idle" or f.state == "enter")), {"dx": 40.0, "dz": 14.0, "push": 0.6})
	s.foes = s.foes.filter(func(f): return not f.dead)
	_update_allies(dt)
	_update_projectiles(dt)
	_update_hazards(dt)
	_update_pickups(dt)
	for pr in s.props:
		if pr.flash > 0.0:
			pr.flash -= dt

	# wave clear, win
	var alive: int = 0
	for f in s.foes:
		if f.team == "foe" and _active_foe(f):
			alive += 1
	if B.wave_cleared(s.wd, alive):
		B.camera_unlock(s.cam)
		_emit("go", {})
	if not s.winPending and s.outcome == null and B.wave_all_done(s.wd) and alive == 0 and P.x > s.length - T.winMargin:
		s.winPending = true
		var outro = s.level.get("outro")
		if outro != null and outro.size() > 0:
			B.dlg_push(s.dlg, outro)
		else:
			_finish_win()
	if s.cam.go and s.wd.i >= s.wd.waves.size() and not s.cam.locked:
		s.cam.goFrom = minf(s.cam.goFrom, s.cam.x)


func _boss_camera(dt: float) -> void:
	var c: Dictionary = s.cam
	if not c.locked:
		s["bossOff"] = 0.0
		return
	var boss = null
	for f in s.foes:
		if f.boss and f.team == "foe" and f.state != "ko" and not f.dead:
			boss = f
			break
	var max_off: float = maxf(0.0, minf(BOSS_CAM_RANGE, c.maxX - c.lockLo))
	var target: float = 0.0
	if boss != null and boss.entered:
		target = _clamp((s.p.x + boss.x) / 2.0 - VIEW_W / 2.0 - c.lockLo, 0.0, max_off)
	elif boss != null:
		target = max_off
	var off: float = _nz(s, "bossOff", 0.0)
	s["bossOff"] = off + _clamp(target - off, -BOSS_CAM_SPEED * dt, BOSS_CAM_SPEED * dt)
	c.x = c.lockLo + s.bossOff
	c.lockHi = c.x + VIEW_W


func _finish_win() -> void:
	if s.outcome != null:
		return
	s.score += float(s.lives) * R.TUNING.goalBonusPerLife + JS.round_js(s.p.hp * 10.0) + maxf(0.0, JS.round_js((180.0 - s.t) * 5.0))
	s.outcome = {"win": true, "reason": "cleared"}
	_emit("win", {"score": s.score})


# ---------------------------------------------------------------- snapshot
static func _player_pose(P: Dictionary) -> Array:
	var H: Dictionary = R.HERO
	match P.state:
		"walk":
			return ["walk", fmod(P.t * 2.4, 1.0)]
		"jump":
			return ["jump", _clamp(1.0 - (P.vy + H.jumpV) / (2.0 * H.jumpV), 0.0, 1.0)]
		"jumpAttack":
			return ["jumpAttack", _clamp(P.t / 0.5, 0.0, 1.0)]
		"attack":
			return [H.attacks[P.atkN - 1].pose, B.phase01(P)]
		"hurt", "down", "getup", "ko", "special", "throw":
			return [P.state, B.phase01(P)]
	return ["idle", fmod(P.t * 0.7, 1.0)]


static func _foe_pose(f: Dictionary) -> Array:
	match f.state:
		"enter":
			return ["walk", fmod(f.t * 2.4, 1.0)]
		"taunt":
			return ["taunt", B.phase01(f)]
		"attack":
			return ["attack2" if (f.atk != null and f.atk.kind == "charge") else "attack1", B.phase01(f)]
		"hurt", "down", "getup", "ko", "calm":
			return [f.state, fmod(f.t * 1.5, 1.0) if f.state == "calm" else B.phase01(f)]
		"eat":
			return ["taunt", B.phase01(f)]
	return ["walk", fmod(f.t * 2.4, 1.0)] if f.moving else ["idle", fmod(f.t * 0.7, 1.0)]


static func _r1(v: float) -> float:
	return JS.round_js(v * 10.0) / 10.0


func snapshot() -> Dictionary:
	var H: Dictionary = R.HERO
	var P: Dictionary = s.p
	var pp: Array = _player_pose(P)
	var actors: Array = []
	for f in s.foes:
		var fp: Array = _foe_pose(f)
		var def: Dictionary = R.enemy_def(f.id)
		actors.append({"uid": f.uid, "id": f.id, "variant": f.variant, "team": "foe", "x": _r1(f.x), "y": _r1(f.y), "z": _r1(f.z), "face": f.face,
			"hp": f.hp, "maxHp": f.maxHp, "pose": fp[0], "phase": fp[1], "flash": f.flash, "boss": _truthy(def.get("boss")), "name": def.name,
			"calm": f.state == "calm", "atk": f.atk.kind if f.atk != null else null, "windup": f.state == "attack" and not f.atk.struck,
			"charging": f.atk != null and _truthy(f.atk.charging)})
	for a in s.allies:
		actors.append({"uid": a.uid, "id": a.id, "variant": null, "team": "ally", "x": _r1(a.x), "y": a.y, "z": _r1(a.z), "face": a.face, "hp": 1.0, "maxHp": 1.0,
			"pose": R.ASSIST[a.move].pose, "phase": _clamp(a.t / a.life, 0.0, 1.0), "flash": 0.0, "boss": false, "name": a.id, "calm": false})
	for n in s.npcs:
		actors.append({"uid": n.uid, "id": n.id, "variant": null, "team": "npc", "x": n.x, "y": 0.0, "z": n.z, "face": n.face, "hp": 1.0, "maxHp": 1.0,
			"pose": "idle", "phase": fmod(n.t * 0.7, 1.0), "flash": 0.0, "boss": false, "name": n.id, "calm": false})
	var boss = null
	for f in s.foes:
		if f.boss and f.state != "ko":
			boss = f
			break
	var projectiles: Array = []
	for p in s.projs:
		projectiles.append({"uid": p.uid, "kind": p.kind, "x": _r1(p.x), "y": p.y, "z": _r1(p.z), "vx": p.vx, "face": p.face, "t": p.t, "team": p.team})
	var pickups: Array = []
	for k in s.pickups:
		pickups.append({"uid": k.uid, "kind": k.kind, "x": k.x, "z": k.z, "t": k.t})
	var props: Array = []
	for p in s.props:
		props.append({"uid": p.uid, "kind": p.kind, "x": p.x, "z": p.z, "hp01": p.hp / p.maxHp, "broken": p.broken})
	var hazards: Array = []
	for h in s.hazards:
		hazards.append({"uid": h.uid, "kind": h.kind, "x": h.x, "z": h.z, "r": h.r, "t": h.t})
	var refill01: float = 0.0
	if P.bags < H.refill.reserve:
		refill01 = JS.round_js((P.refillT / H.refill.every) * 100.0) / 100.0
	return {
		"t": s.t, "ticks": s.ticks, "levelId": s.levelId, "score": s.score, "outcome": s.outcome.duplicate() if s.outcome != null else null,
		"lives": s.lives, "combo": s.combo,
		"banner": {"text": s.banner.text, "t": s.banner.t} if s.banner != null else null,
		"cam": {"x": _r1(s.cam.x), "locked": s.cam.locked, "go": s.cam.go, "lockLo": s.cam.lockLo, "lockHi": s.cam.lockHi}, "length": s.length,
		"player": {"x": _r1(P.x), "y": _r1(P.y), "z": _r1(P.z), "hp": P.hp, "maxHp": P.maxHp, "face": P.face, "state": P.state, "pose": pp[0], "phase": pp[1],
			"flash": P.flash, "inv": P.inv, "bags": P.bags, "refill01": refill01, "meter": P.meter,
			"assistId": s.assists[s.assistIdx % s.assists.size()], "id": "ned", "speedBoost": P.boost > 0.0, "vy": _r1(P.vy),
			"special": s.specCd <= 0.0, "atkN": P.atkN},
		"actors": actors,
		"projectiles": projectiles,
		"pickups": pickups,
		"props": props,
		"hazards": hazards,
		"boss": {"name": R.enemy_def(boss.id).name, "hp": boss.hp, "maxHp": boss.maxHp} if boss != null else null,
		"dialogue": B.dlg_current(s.dlg), "fx": [],
	}
