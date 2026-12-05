extends Node
## Main loop (ARCHITECTURE §7): title -> level -> clear -> next. Fixed 60 Hz sim with an accumulator; renderer and HUD
## read one snapshot per frame. Command line (after `--`): --level=<id> --seed=N --bot --autostart --diff=easy|medium|hard
##   --shot=<png> --shot-at=<sim seconds> [--shot-every=<sec> for a numbered series] --quit-after=<sim seconds> --fast=<steps per frame cap>
const Defs := preload("res://sim/defs.gd")
const DT: float = Defs.DT
const KEYS := {
	"left": [KEY_LEFT, KEY_A], "right": [KEY_RIGHT, KEY_D], "up": [KEY_UP, KEY_W], "down": [KEY_DOWN, KEY_S],
	"attack": [KEY_Z, KEY_J], "jump": [KEY_X, KEY_K, KEY_SPACE], "throw": [KEY_C, KEY_L], "special": [KEY_V, KEY_I],
	"assist": [KEY_B, KEY_U], "pause": [KEY_ESCAPE, KEY_P], "confirm": [KEY_ENTER, KEY_KP_ENTER],
}
const PADS := {"attack": JOY_BUTTON_X, "jump": JOY_BUTTON_A, "throw": JOY_BUTTON_Y, "special": JOY_BUTTON_B,
	"assist": JOY_BUTTON_RIGHT_SHOULDER, "pause": JOY_BUTTON_START, "confirm": JOY_BUTTON_START}

var args := {}
var renderer: Renderer3D
var hud: Hud
var title: TitleMenu
var pause_menu: PauseMenu
var audio: AudioDirector
var game: BrawlGame
var bot: BrawlBot
var level: Dictionary = {}
var level_id := "l01-pharmacy"
var seed := 1
var acc := 0.0
var playing := false
var _won_recorded := false
var _shot_next := -1.0
var _shot_n := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_setup_input()
	renderer = Renderer3D.new()
	add_child(renderer)
	audio = AudioDirector.new()
	add_child(audio)
	audio.apply_settings(UiSettings.load_settings())
	hud = Hud.new()
	add_child(hud)
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	pause_menu.resumed.connect(func(): pass)
	pause_menu.restart.connect(func(): start_level(level_id))
	pause_menu.quit_to_title.connect(_to_title)
	title = TitleMenu.new()
	title.show_backdrop = false   # the live 3D title scene (Renderer3D.show_title) is the backdrop
	add_child(title)
	title.start_level.connect(start_level)
	title.quit.connect(func(): get_tree().quit())
	for m in [title, pause_menu]:
		if m.has_signal("settings_changed"):
			m.settings_changed.connect(func(st): audio.apply_settings(st))
	if args.has("shot"):
		_shot_next = float(args.get("shot-at", "3"))
	if args.has("autostart") or args.has("level"):
		start_level(args.get("level", level_id))
	else:
		_to_title()


func _setup_input() -> void:
	for action in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		for k in KEYS[action]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(action, e)
		if PADS.has(action):
			var b := InputEventJoypadButton.new()
			b.button_index = PADS[action]
			InputMap.action_add_event(action, b)
	for pair in [["left", JOY_AXIS_LEFT_X, -1.0], ["right", JOY_AXIS_LEFT_X, 1.0], ["up", JOY_AXIS_LEFT_Y, -1.0], ["down", JOY_AXIS_LEFT_Y, 1.0]]:
		var m := InputEventJoypadMotion.new()
		m.axis = pair[1]
		m.axis_value = pair[2]
		InputMap.action_add_event(pair[0], m)


func _to_title() -> void:
	playing = false
	get_tree().paused = false
	hud.visible = false
	renderer.show_title(BrawlLevels.get_level("l01-pharmacy"))
	title.show_backdrop = false
	title.refresh()
	title.open("main")
	audio.set_music("title")


func start_level(id: String) -> void:
	level_id = id
	level = BrawlLevels.get_level(id)
	if level == null or level.is_empty():
		push_error("unknown level " + id)
		return
	var settings := UiSettings.load_settings()
	seed = int(args.get("seed", str(1 + randi() % 99999)))
	var diff: String = args.get("diff", UiSettings.sim_difficulty(settings))
	var assists := []
	for a in Defs.ASSISTS:
		if a.get("unlockAfter") == null or (settings.cleared as Array).has(a.get("unlockAfter")):
			assists.append(a.id)
	game = BrawlGame.create(level, seed, {"diff": diff, "unlocked_assists": assists})
	bot = BrawlBot.create(1.0, seed) if args.has("bot") else null
	title.close()
	get_tree().paused = false
	renderer.hide_title()
	renderer.load_level(level)
	hud.visible = true
	hud.reset()
	var ids: Array = BrawlLevels.ids()
	hud.set_level(level, ids.find(id) == ids.size() - 1)
	acc = 0.0
	_won_recorded = false
	playing = true


func _input_state() -> Dictionary:
	return {
		"dx": Input.get_action_strength("right") - Input.get_action_strength("left"),
		"dz": Input.get_action_strength("down") - Input.get_action_strength("up"),
		"attack": Input.is_action_pressed("attack"), "jump": Input.is_action_pressed("jump"),
		"throw": Input.is_action_pressed("throw"), "special": Input.is_action_pressed("special"),
		"assist": Input.is_action_pressed("assist"),
	}


func _unhandled_input(e: InputEvent) -> void:
	if not playing:
		return
	if e.is_action_pressed("pause") and game.outcome == null and not get_tree().paused:
		pause_menu.open()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("confirm") or e.is_action_pressed("attack"):
		var st := hud.screen_state()
		if st == "clear":
			var ids: Array = BrawlLevels.ids()
			start_level(ids[(ids.find(level_id) + 1) % ids.size()])
		elif st == "gameover":
			start_level(level_id)
		elif st == "ending":
			_to_title()


func _process(delta: float) -> void:
	if not playing:
		renderer.title_tick(delta)
		_title_shot()
		return
	if get_tree().paused:
		return
	var max_steps := int(args.get("fast", "5"))
	acc = minf(acc + delta * (float(max_steps) if args.has("fast") else 1.0), DT * max_steps)
	var steps := 0
	while acc >= DT:
		acc -= DT
		steps += 1
		if game.outcome != null and hud.screen_state() != "playing" and not args.has("bot"):
			break
		var snap0 := game.snapshot() if bot else {}
		game.update(DT, bot.next_input(snap0) if bot else _input_state())
		for ev in game.drain_events():
			renderer.on_event(ev[0], ev[1])
			hud.on_event(ev[0], ev[1])
			audio.on_event(ev[0], ev[1])
			if ev[0] == "win" and not _won_recorded:
				_won_recorded = true
				UiSettings.mark_cleared(level_id, int(game.score))
	var snap := game.snapshot()
	var vdt := steps * DT if args.has("fast") else delta
	renderer.sync(snap, vdt)
	hud.update(snap, vdt)
	_shots_and_exit(snap)


func _shots_and_exit(snap: Dictionary) -> void:
	var t: float = float(snap.get("t", 0.0))
	if _shot_next >= 0.0 and t >= _shot_next:
		var path: String = args.shot
		if args.has("shot-every"):
			path = path.get_basename() + "-%02d.png" % _shot_n
			_shot_n += 1
			_shot_next += float(args["shot-every"])
		else:
			_shot_next = -1.0
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		img.save_png(path)
		print("shot ", path, " t=", snapshot_t(snap), " outcome=", snap.get("outcome"))
		if not args.has("shot-every") and not args.has("quit-after"):
			get_tree().quit()
	if args.has("quit-after") and (t >= float(args["quit-after"]) or (snap.get("outcome") != null and args.has("bot") and t > 1.0 and _won_or_lost_for(snap) )):
		print("quit t=", snapshot_t(snap), " outcome=", snap.get("outcome"), " score=", snap.get("score"))
		get_tree().quit()


func _won_or_lost_for(_snap: Dictionary) -> bool:
	return true


func snapshot_t(snap: Dictionary) -> String:
	return "%.1f" % float(snap.get("t", 0.0))


var _title_frames := 0


## --shot on the title screen (no --level/--autostart): save after --shot-at seconds of title time.
func _title_shot() -> void:
	if not args.has("shot") or args.has("level") or args.has("autostart"):
		return
	_title_frames += 1
	if _title_frames == int(maxf(float(args.get("shot-at", "2")), 0.2) * 60.0):
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		DirAccess.make_dir_recursive_absolute(String(args.shot).get_base_dir())
		img.save_png(args.shot)
		print("shot ", args.shot, " (title)")
		get_tree().quit()
