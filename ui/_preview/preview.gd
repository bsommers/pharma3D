extends Node
## UI preview harness (not shipped gameplay): feeds a fake snapshot / opens a menu and saves a PNG.
## godot --path . res://ui/_preview/preview.tscn -- --mode=<hud|dialogue|clear|gameover|ending|title|levels|options|pause> --shot=<png>

var mode := "hud"
var shot := ""
var frames := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mode="):
			mode = a.substr(7)
		elif a.begins_with("--shot="):
			shot = a.substr(7)
	UiSettings.path = "user://preview_settings.json"
	var s: Dictionary = UiSettings.DEFAULTS.duplicate(true)
	s.cleared = ["l01-pharmacy", "l02-main-store", "l03-cafe"]
	s.difficulty = "hard"
	UiSettings.save_settings(s)
	_fake_world()
	match mode:
		"title", "levels", "options":
			var t := TitleMenu.new()
			add_child(t)
			t.start_level.connect(func(id): print("start_level ", id))
			if mode != "title":
				t.go(mode)
		"pause":
			var p := PauseMenu.new()
			p.pause_tree = false
			add_child(p)
			p.open()
		_:
			var h := Hud.new()
			add_child(h)
			for e in ["ko", "ko", "ko", "cure", "ko", "cure"]:
				h.on_event(e, {})
			h.update(_snap(), 1.0 / 60.0)
			if mode == "hud":
				h.show_pa("Attention shoppers: a pharmacist is vaulting the counter. Please keep the aisles clear.", false)
				for i in 30:
					h.update(_snap(), 1.0 / 60.0)


func _fake_world() -> void:
	# stand-in for the 3D view: floor + shelving bands
	var c := ColorRect.new()
	c.color = Color("#5d6b7a")
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	var f := ColorRect.new()
	f.color = Color("#a59a86")
	f.position = Vector2(0, 430)
	f.size = Vector2(1280, 290)
	c.add_child(f)
	for i in 8:
		var r := ColorRect.new()
		r.color = Color("#2a4f9a") if i % 2 == 0 else Color("#e07b24")
		r.position = Vector2(i * 170, 120)
		r.size = Vector2(150, 300)
		c.add_child(r)


func _snap() -> Dictionary:
	var s := {
		"t": 1.4, "ticks": 84, "levelId": "l03-cafe", "score": 12450, "outcome": null, "lives": 3, "combo": 4,
		"banner": null, "cam": {"x": 2400, "locked": false, "go": true}, "length": 5200,
		"player": {"x": 2700, "y": 0, "z": 150, "hp": 64, "maxHp": 100, "face": 1, "state": "idle", "pose": "idle", "phase": 0,
			"flash": 0, "inv": 0, "bags": 2, "refill01": 0.55, "meter": 100, "assistId": "super-colby", "id": "ned", "speedBoost": 0},
		"actors": [], "projectiles": [], "pickups": [], "props": [], "hazards": [],
		"boss": null, "dialogue": null, "fx": [],
	}
	match mode:
		"hud":
			s.t = 30.0
			s.boss = {"name": "Line Cutter Lou", "hp": 210, "maxHp": 400}
			s.banner = {"text": "WAVE 3", "t": 1.0}
		"dialogue":
			s.t = 1.2
			s.cam.go = false
			s.combo = 0
			s.player.meter = 45
			s.dialogue = {"who": "lady-melanie", "text": "Young man, my blood-pressure pills were due on Tuesday. I have been extremely patient. Extremely.", "t": 9.0}
		"clear":
			s.t = 214.0
			s.outcome = {"win": true, "reason": "cleared"}
		"gameover":
			s.t = 95.0
			s.outcome = {"win": false, "reason": "dead"}
			s.lives = 0
			s.player.hp = 0
		"ending":
			s.levelId = "l13-loading-docks"
			s.t = 402.0
			s.outcome = {"win": true, "reason": "cleared"}
	return s


func _process(_dt: float) -> void:
	frames += 1
	if frames == 8:
		if shot != "":
			var img := get_viewport().get_texture().get_image()
			img.save_png(shot)
			print("saved ", shot)
		get_tree().quit()
