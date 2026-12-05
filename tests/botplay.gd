extends RefCounted
## Bot gate (port of clubpharmacy tools/botplay.mjs + scripts/verify.mjs): BrawlBot (skill 1) must clear every level on
## >= 80% of seeds 1..5 within 180 s of sim time (medium difficulty).

const Defs = preload("res://sim/defs.gd")

const SEEDS: Array = [1, 2, 3, 4, 5]
const MAX_T: float = 180.0


static func play(level_id: String, seed: int, skill: float = 1.0) -> Dictionary:
	var g := BrawlGame.create(BrawlLevels.get_level(level_id), seed, {"diff": "medium"})
	var bot := BrawlBot.create(skill, seed)
	var n: int = int(floor(MAX_T / Defs.DT))
	var nan: bool = false
	var i: int = 0
	while i < n and g.outcome == null:
		g.update(Defs.DT, bot.next_input(g.snapshot()))
		g.drain_events()
		var p: Dictionary = g.snapshot().player
		if is_nan(p.x) or is_inf(p.x) or is_nan(p.y) or is_inf(p.y):
			nan = true
			break
		i += 1
	var win: bool = g.outcome != null and g.outcome.win
	var reason: String = g.outcome.reason if g.outcome != null else ("nan" if nan else "timeout")
	return {"win": win, "reason": reason, "score": g.score, "t": g.t}


static func run(level_ids: Array = []) -> bool:
	var ids: Array = level_ids if not level_ids.is_empty() else Defs.LEVEL_IDS
	var bar: int = int(ceil(SEEDS.size() * 0.8))
	var all_ok: bool = true
	for id in ids:
		var wins: int = 0
		var line: String = ""
		for seed in SEEDS:
			var r: Dictionary = play(id, seed)
			if r.win:
				wins += 1
			line += " s%d=%s(%.1fs)" % [seed, "W" if r.win else r.reason, r.t]
		var ok: bool = wins >= bar
		all_ok = all_ok and ok
		print("botplay %-22s %d/%d %s%s" % [id, wins, SEEDS.size(), "ok  " if ok else "FAIL", line])
	return all_ok
