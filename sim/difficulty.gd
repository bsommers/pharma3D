extends RefCounted
## Difficulty = pure transform of a level Dictionary: port of clubpharmacy src/levels/difficulty.js
## (+ levels/examples/micromaze-transforms.js). Medium is the identity; unknown tiers fall back to medium.

const JS = preload("res://sim/js_compat.gd")

const DIFFICULTIES: Array = ["easy", "medium", "hard", "insane"]
const MODS: Dictionary = {
	"easy": {"hp": 0.7, "speed": 0.85, "count": 0.75, "every": 1.2, "regHp": 1.5, "ammo": 1.5, "drop": 0.15},
	"medium": {"hp": 1.0, "speed": 1.0, "count": 1.0, "every": 1.0, "regHp": 1.0, "ammo": 1.0, "drop": 0.0},
	"hard": {"hp": 1.3, "speed": 1.15, "count": 1.3, "every": 0.85, "regHp": 0.85, "ammo": 0.8, "drop": -0.05},
	"insane": {"hp": 1.7, "speed": 1.35, "count": 1.8, "every": 0.7, "regHp": 0.7, "ammo": 0.6, "drop": -0.1},
}
const SCORE_MULT: Dictionary = {"easy": 0.5, "medium": 1.0, "hard": 1.5, "insane": 2.0}
const _DMG: Dictionary = {"easy": 0.8, "medium": 1.0, "hard": 1.15, "insane": 1.3}


static func normalize(d) -> String:
	return d if d is String and DIFFICULTIES.has(d) else "medium"


static func _num(v) -> bool:
	return typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT


static func _r1(n: float) -> float:
	return maxf(1.0, JS.round_js(n))


static func is_micro_maze(l) -> bool:
	return l is Dictionary and l.get("tiles") is Array and l.get("waves") is Array and l.get("registers") is Array


static func _micro_maze(out: Dictionary, m: Dictionary) -> void:
	for reg in out.registers:
		reg["hp"] = _r1(float(reg.hp) * m.regHp)
	var sa = out.get("startAmmo")
	if sa is Dictionary:
		for k in sa.keys():
			sa[k] = _r1(float(sa[k]) * m.ammo)
	if _num(out.get("dropChance")):
		out["dropChance"] = minf(1.0, maxf(0.0, float(out.dropChance) + m.drop))
	for w in out.waves:
		for g in w.groups:
			if g.get("kind") == "mouse":
				g["count"] = _r1(float(g.count) * m.count)
			if _num(g.get("hp")):
				g["hp"] = _r1(float(g.hp) * m.hp)
			if _num(g.get("speed")):
				g["speed"] = JS.round_js(float(g.speed) * m.speed * 10.0) / 10.0
			if _num(g.get("every")) and g.every > 0:
				g["every"] = JS.round_js(float(g.every) * m.every * 1000.0) / 1000.0


static func apply(level: Dictionary, difficulty) -> Dictionary:
	var d: String = normalize(difficulty)
	var m: Dictionary = MODS[d]
	var out: Dictionary = level.duplicate(true)
	if d == "medium":
		return out
	var waves = out.get("waves")
	var brawler: bool = false
	if waves is Array:
		for w in waves:
			if w is Dictionary and w.get("spawns") is Array:
				brawler = true
				break
	if is_micro_maze(out):
		_micro_maze(out, m)
	elif brawler:
		for w in waves:
			var sps = w.get("spawns") if w is Dictionary else null
			if sps == null:
				continue
			for sp in sps:
				if sp is Dictionary and _num(sp.get("count")) and sp["count"] > 1:
					sp["count"] = _r1(float(sp["count"]) * m.count)
		out["hpScale"] = m.hp
		out["speedScale"] = m.speed
		out["cooldownScale"] = m.every
		out["dmgScale"] = _DMG[d]
		out["maxTokens"] = 3.0 if d == "hard" or d == "insane" else 2.0
	elif out.get("entities") is Array:
		for e in out.entities:
			if not (e is Dictionary):
				continue
			if _num(e.get("hp")):
				e["hp"] = _r1(float(e.hp) * m.hp)
			if _num(e.get("speed")):
				e["speed"] = JS.round_js(float(e.speed) * m.speed * 10.0) / 10.0
			if _num(e.get("count")):
				e["count"] = _r1(float(e.count) * m.count)
	out["difficulty"] = d
	return out
