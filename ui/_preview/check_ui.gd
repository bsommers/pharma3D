extends SceneTree
## Headless logic checks for ui/ (run: godot --headless --path . -s res://ui/_preview/check_ui.gd). Exit code = failures.

var fails := 0


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
		print("FAIL ", what)


func _initialize() -> void:
	UiSettings.path = "user://check_ui_settings.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(UiSettings.path))
	var lv := UiSettings.level_list()
	ok(lv.size() == 13, "13 levels (got %d)" % lv.size())
	ok(lv[0].id == "l01-pharmacy" and lv[12].id == "l13-loading-docks", "level order")
	var s := UiSettings.load_settings()
	ok(s.difficulty == "normal" and s.cleared.is_empty(), "defaults")
	ok(UiSettings.next_uncleared(s, lv) == "l01-pharmacy", "continue -> l01 on fresh save")
	UiSettings.mark_cleared("l01-pharmacy", 900)
	UiSettings.mark_cleared("l02-main-store", 1200)
	s = UiSettings.load_settings()
	ok(s.cleared.size() == 2 and int(s.best["l02-main-store"]) == 1200, "cleared persisted")
	ok(UiSettings.next_uncleared(s, lv) == "l03-cafe", "continue -> l03")
	s.difficulty = "bogus"
	UiSettings.save_settings(s)
	ok(UiSettings.load_settings().difficulty == "normal", "bad difficulty sanitised")
	ok(UiSettings.sim_difficulty({"difficulty": "normal"}) == "medium", "normal maps to sim medium")
	# title menu
	var t := TitleMenu.new()
	root.add_child(t)
	var got := []
	t.start_level.connect(func(id): got.append(id))
	ok(t.continue_level() == "l03-cafe", "menu continue")
	t.go("levels")
	var btns := t._buttons(t._box)
	ok(btns.size() == 15, "levels view: continue + 13 tiles + back (got %d)" % btns.size())
	btns[0].pressed.emit()
	btns[13].pressed.emit()
	ok(got == ["l03-cafe", "l13-loading-docks"], "start_level emitted (%s)" % [got])
	t.go("options")
	var diff: Button = t._buttons(t._box)[0]
	diff.pressed.emit()
	ok(UiSettings.load_settings().difficulty == "hard", "difficulty cycles normal->hard and saves")
	# pause menu
	var p := PauseMenu.new()
	p.pause_tree = false
	root.add_child(p)
	var r := []
	p.resumed.connect(func(): r.append("resume"))
	p.restart.connect(func(): r.append("restart"))
	p.open()
	ok(p.visible, "pause opens")
	p._on_cancel()
	ok(not p.visible and r == ["resume"], "esc resumes")
	# hud helpers
	ok(Hud.format_score(12450) == "0012450", "format_score")
	ok(Hud.format_time(214) == "3:34", "format_time")
	ok(Hud.wrap_text("aa bb cc", 5) == ["aa bb", "cc"], "wrap_text")
	var h := Hud.new()
	root.add_child(h)
	h.on_event("ko", {})
	h.on_event("cure", {})
	h.update({"levelId": "l13-loading-docks", "outcome": {"win": true}, "t": 1.0}, 0.016)
	ok(h.screen_state() == "ending", "last level win -> ending")
	h.update({"levelId": "l03-cafe", "outcome": {"win": false}, "t": 1.0}, 0.016)
	ok(h.screen_state() == "gameover" and h.kos == 1 and h.cures == 1, "gameover + stats")
	h.reset()
	ok(h.kos == 0, "reset")
	print("check_ui: %d failure(s)" % fails)
	quit(fails)
