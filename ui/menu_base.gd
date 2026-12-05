class_name MenuBase
extends CanvasLayer
## Shared menu machinery for TitleMenu and PauseMenu (port of clubpharmacy src/ui/startmenu.js):
## views rebuilt on navigation, square gold-bordered panel, keyboard/gamepad focus (ui_up/ui_down/ui_accept),
## ui_cancel goes back to the main view. Settings are persisted through UiSettings (user://settings.json).

signal settings_changed(settings: Dictionary)

const CONTROLS := [
	["Arrows / WASD", "Move (up/down = change lane)"],
	["Z / J", "Attack (3 hits = combo)"],
	["X / K", "Jump (jump + attack = flying kick)"],
	["C / L", "Throw an Rx bag (cures patients)"],
	["V / I", "Special spin (costs a little HP)"],
	["B / U", "Call your assist when the meter is full"],
	["Esc / P", "Pause / resume"],
	["Gamepad", "Stick/D-pad, A attack, B jump, X throw, Y special, RB assist, Start pause"],
]

var view := "main"
var settings: Dictionary = {}
var _root: Control
var _backdrop: ColorRect
var _panel: PanelContainer
var _box: VBoxContainer


func _init() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	settings = UiSettings.load_settings()
	_root = Control.new()
	_root.name = "MenuRoot"
	_root.theme = UiStyle.menu_theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_backdrop = ColorRect.new()
	_backdrop.color = UiStyle.MENU_BG
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_backdrop)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	_panel = PanelContainer.new()
	center.add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	_panel.add_child(_box)


func is_open() -> bool:
	return visible


## Switch view and rebuild; focuses the first primary button (or the first button).
func go(v: String) -> void:
	view = v
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_build(v)
	_focus_first.call_deferred()


func _build(_v: String) -> void:
	pass  # subclasses


func _focus_first() -> void:
	var first: Control = null
	for b in _buttons(_box):
		if b.theme_type_variation == &"PrimaryButton":
			first = b
			break
		if first == null:
			first = b
	if first != null and first.is_inside_tree() and visible:
		first.grab_focus()


func _buttons(n: Node) -> Array:
	var out := []
	for c in n.get_children():
		if c is Button or c is HSlider:
			out.append(c)
		out.append_array(_buttons(c))
	return out


func _unhandled_input(e: InputEvent) -> void:
	if not visible:
		return
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_cancel()


func _on_cancel() -> void:
	if view != "main":
		go("main")


# ---- widgets ---------------------------------------------------------------------------------------------------------------
func _btn(label: String, fn: Callable, kind := "") -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(300, 44)
	b.focus_mode = Control.FOCUS_ALL
	if kind == "primary":
		b.theme_type_variation = &"PrimaryButton"
	elif kind == "sub":
		b.theme_type_variation = &"SubButton"
	b.pressed.connect(fn)
	_box.add_child(b)
	return b


func _heading(t: String, large := false) -> Label:
	var l := Label.new()
	l.text = t
	l.theme_type_variation = &"HeaderLarge" if large else &"HeaderMedium"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(l)
	return l


func _tag(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.theme_type_variation = &"MutedLabel"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(l)
	return l


func _back() -> void:
	_btn("« Back", go.bind("main"), "sub")


func _row(label: String) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.custom_minimum_size = Vector2(460, 44)
	r.add_theme_constant_override("separation", 12)
	var l := Label.new()
	l.text = label
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(l)
	_box.add_child(r)
	return r


func _put_setting(key: String, value) -> void:
	settings[key] = value
	UiSettings.save_settings(settings)
	settings_changed.emit(settings.duplicate(true))


func _build_controls() -> void:
	_heading("Controls")
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 24)
	g.add_theme_constant_override("v_separation", 6)
	for kv in CONTROLS:
		var k := Label.new()
		k.text = kv[0]
		k.add_theme_color_override("font_color", UiStyle.MENU_ACCENT)
		var v := Label.new()
		v.text = kv[1]
		g.add_child(k)
		g.add_child(v)
	_box.add_child(g)
	_back()


func _build_options() -> void:
	_heading("Options")
	# Difficulty (choice: cycles easy -> normal -> hard)
	var r := _row("Difficulty")
	var d := Button.new()
	d.custom_minimum_size = Vector2(120, 44)
	d.text = UiSettings.DIFF_LABELS[settings.difficulty]
	d.pressed.connect(func():
		var i := UiSettings.DIFFICULTIES.find(settings.difficulty)
		_put_setting("difficulty", UiSettings.DIFFICULTIES[(i + 1) % UiSettings.DIFFICULTIES.size()])
		d.text = UiSettings.DIFF_LABELS[settings.difficulty])
	r.add_child(d)
	# Mute (toggle)
	r = _row("Mute all")
	var m := Button.new()
	m.custom_minimum_size = Vector2(120, 44)
	m.text = "ON" if settings.mute else "OFF"
	m.pressed.connect(func():
		_put_setting("mute", not settings.mute)
		m.text = "ON" if settings.mute else "OFF")
	r.add_child(m)
	# Volumes (sliders)
	for kv in [["master", "Master volume"], ["sfx", "SFX volume"], ["music", "Music volume"]]:
		r = _row(kv[1])
		var s := HSlider.new()
		s.min_value = 0
		s.max_value = 100
		s.step = 5
		s.value = roundf(float(settings[kv[0]]) * 100.0)
		s.custom_minimum_size = Vector2(160, 30)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s.focus_mode = Control.FOCUS_ALL
		var out := Label.new()
		out.custom_minimum_size = Vector2(52, 0)
		out.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		out.text = "%d%%" % int(s.value)
		var key: String = kv[0]
		s.value_changed.connect(func(v: float):
			out.text = "%d%%" % int(v)
			_put_setting(key, v / 100.0))
		r.add_child(s)
		r.add_child(out)
	_back()
