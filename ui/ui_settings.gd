class_name UiSettings
extends RefCounted
## Persisted player settings and progress: user://settings.json
## { difficulty: "easy"|"normal"|"hard", mute, master, sfx, music, cleared: [level ids], best: {level id: score} }

const PATH := "user://settings.json"
const DIFFICULTIES := ["easy", "normal", "hard"]
const DIFF_LABELS := {"easy": "Easy", "normal": "Normal", "hard": "Hard"}
const DEFAULTS := {"difficulty": "normal", "mute": false, "master": 0.8, "sfx": 0.8, "music": 0.6, "cleared": [], "best": {}}
const LevelsData := preload("res://sim/levels.gd")

static var path := PATH  # tests and previews may point this elsewhere


static func load_settings() -> Dictionary:
	var s: Dictionary = DEFAULTS.duplicate(true)
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			var d = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				for k in d:
					s[k] = d[k]
	# sanitise
	if not DIFFICULTIES.has(s.difficulty):
		s.difficulty = "normal"
	if not (s.cleared is Array):
		s.cleared = []
	if not (s.best is Dictionary):
		s.best = {}
	for k in ["master", "sfx", "music"]:
		s[k] = clampf(float(s[k]) if (s[k] is float or s[k] is int) else float(DEFAULTS[k]), 0.0, 1.0)
	s.mute = bool(s.mute)
	return s


static func save_settings(s: Dictionary) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("UiSettings: cannot write %s" % path)
		return false
	f.store_string(JSON.stringify(s, "  "))
	return true


## Difficulty name the sim understands (sim/difficulty.gd uses easy/medium/hard/insane).
static func sim_difficulty(s: Dictionary) -> String:
	var d := String(s.get("difficulty", "normal"))
	return "medium" if d == "normal" else d


## Record a cleared level (and best score); saves immediately. Returns the updated settings.
static func mark_cleared(level_id: String, score := -1) -> Dictionary:
	var s := load_settings()
	if not s.cleared.has(level_id):
		s.cleared.append(level_id)
	if score >= 0 and score > int(s.best.get(level_id, -1)):
		s.best[level_id] = score
	save_settings(s)
	return s


## Level metadata for menus, in play order: [{id, order, title, subtitle}].
static func level_list() -> Array:
	var out := []
	for lv in LevelsData.all():
		out.append({"id": String(lv.get("id", "")), "order": int(lv.get("order", out.size() + 1)),
			"title": String(lv.get("title", lv.get("id", ""))), "subtitle": String(lv.get("subtitle", ""))})
	return out


## First level not yet cleared (in order); the last level when all are cleared.
static func next_uncleared(s: Dictionary, levels: Array = []) -> String:
	if levels.is_empty():
		levels = level_list()
	for lv in levels:
		if not s.get("cleared", []).has(lv.id):
			return lv.id
	return levels[-1].id if not levels.is_empty() else ""
