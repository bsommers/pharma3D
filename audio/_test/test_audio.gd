extends SceneTree
## Audio gate: tools/godot.sh --headless --path . -s audio/_test/test_audio.gd
## Loads every stream in audio/manifest.json (length > 0, music length matches the loop segment), checks every sim
## event in sim/defs.gd EVENTS maps to an SFX, a music change, or is listed as intentionally silent, and drives
## AudioDirector through set_music / on_event / apply_settings. Exits 0 on pass.

const Defs = preload("res://sim/defs.gd")

var fails: Array = []


func check(ok: bool, msg: String) -> void:
	if not ok:
		fails.append(msg)
		print("  FAIL ", msg)


func _initialize() -> void:
	var early := AudioDirector.new()
	early.set_music("title")              # before entering the tree: must start on _ready, not error
	root.add_child(early)
	await process_frame                   # root enters the tree after _initialize starts
	print("inside tree: ", early.is_inside_tree())
	check(early._music_a.playing, "music set before tree starts on _ready")
	early.free()
	early = null
	_run_checks()
	for i in 5:                           # let the audio server drop the stopped playbacks before quitting
		await process_frame
	print("RESULT: ", "PASS" if fails.is_empty() else "FAIL (%d)" % fails.size())
	quit(0 if fails.is_empty() else 1)


func _run_checks() -> void:
	var dir := AudioDirector.new()
	root.add_child(dir)
	check(dir.is_inside_tree(), "director inside tree")
	var m: Dictionary = dir.manifest
	check(not m.is_empty(), "manifest loads")
	var music: Dictionary = m.get("music", {})
	var sfx: Dictionary = m.get("sfx", {})
	var n_ok := 0
	for id in music:
		var info: Dictionary = music[id]
		var s := dir.load_stream(String(info.file))
		check(s != null, "music %s loads" % id)
		if s == null:
			continue
		var L := s.get_length()
		check(L > 0.0, "music %s length > 0" % id)
		check(absf(L - float(info.length)) < 0.05, "music %s length %.3f matches manifest %.3f" % [id, L, float(info.length)])
		check(L >= 29.9 and L <= 90.0, "music %s segment %.1f s in 30..90" % [id, L])
		n_ok += 1
	for n in sfx:
		var s := dir.load_stream(String(sfx[n]))
		check(s != null and s.get_length() > 0.0, "sfx %s loads with length > 0" % n)
		if s != null:
			n_ok += 1
	print("streams ok: %d (music %d, sfx %d)" % [n_ok, music.size(), sfx.size()])

	# every level has music, plus title
	for lid in Defs.LEVEL_IDS:
		check(dir._resolve_music(String(lid)) != "", "level %s has music" % lid)
	check(dir._resolve_music("title") == "title", "title music")

	# every sim event is covered
	var events: Dictionary = m.get("events", {})
	var silent: Dictionary = m.get("silent_events", {})
	var mev: Dictionary = m.get("music_events", {})
	for ev in Defs.EVENTS:
		var covered: bool = events.has(ev) or silent.has(ev) or mev.has(ev)
		check(covered, "event %s mapped or intentionally silent" % ev)
		if events.has(ev):
			var rule = events[ev]
			var names: Array = [rule] if rule is String else rule.cases.values() + [rule.default]
			for nm in names:
				check(sfx.has(String(nm)), "event %s -> sfx %s exists" % [ev, nm])
	for ev in events:
		check(Defs.EVENTS.has(ev), "manifest event %s is a sim event" % ev)

	# payload rules (same as the original EVENT_SFX)
	check(dir.resolve_sfx("hit", {"heavy": true}) == "punchHeavy", "hit heavy")
	check(dir.resolve_sfx("hit", {"heavy": false}) == "punchLight", "hit light")
	check(dir.resolve_sfx("break", {"kind": "glass"}) == "breakGlass", "break glass")
	check(dir.resolve_sfx("break", {"kind": "box"}) == "breakCardboard", "break default")
	check(dir.resolve_sfx("assist", {"id": "super-colby"}) == "colbyWhoosh", "assist colby")
	check(dir.resolve_sfx("dialogue", {}) == "", "dialogue silent")

	# director flow
	dir.apply_settings({"mute": false, "master": 0.8, "sfx": 0.8, "music": 0.6})
	dir.set_music("title")
	check(dir.current_music == "title", "set_music title")
	check(dir._music_a.stream.loop or dir._music_b.stream.loop, "music stream loops")
	dir.on_event("level-start", {"levelId": "l03-cafe", "music": "l03-cafe"})
	check(dir.current_music == "l03-cafe", "level-start -> level music")
	dir.on_event("boss", {"id": "x"})
	check(dir.current_music == "boss", "boss music")
	dir.on_event("boss-down", {})
	check(dir.current_music == "l03-cafe", "boss-down -> level music")
	dir.on_event("win", {})
	check(dir.current_music == "ending", "win -> ending")
	dir.on_event("lose", {})
	check(dir.current_music == "", "lose -> stop")
	for ev in Defs.EVENTS:
		dir.on_event(String(ev), {"heavy": true, "kind": "wood", "id": "cujo", "levelId": "l01-pharmacy"})
	check(dir.play_sfx("chime"), "chime plays")
	check(not dir.play_sfx("chime"), "immediate repeat throttled")
	check(not dir.play_sfx("nope"), "unknown sfx ignored")
	dir.apply_settings({"mute": true})
	check(not dir.play_sfx("blip"), "muted drops sfx")
	dir.stop_all()
	dir.free()
