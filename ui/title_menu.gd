class_name TitleMenu
extends MenuBase
## Title screen and level select (port of clubpharmacy startmenu.js, title view).
## Views: main, levels, controls, options, confirm-quit.
## Emits start_level(level_id) for Continue / Play / a level tile, and quit for Exit Game.
## Progress: call UiSettings.mark_cleared(id, score) when a level is won (or TitleMenu.mark_cleared), then refresh().

signal start_level(level_id: String)
signal quit

const TITLE := "MAMS CLUB 3D"
const TAGLINE := "NED THE PHARMACIST"
const BLURB := "The medicine shipment is missing. Thirteen departments stand between Ned and Lady Melanie's pills."

var levels: Array = []
var show_backdrop := true  ## false when a live 3D title scene runs behind the menu


func _init() -> void:
	super._init()
	name = "TitleMenu"
	levels = UiSettings.level_list()


func _ready() -> void:
	_apply_backdrop()
	go("main")


## Reload settings (e.g. after a level was cleared) and rebuild the current view.
func refresh() -> void:
	settings = UiSettings.load_settings()
	go(view)


func open(v := "main") -> void:
	visible = true
	refresh()
	if v != view:
		go(v)


func close() -> void:
	visible = false


static func mark_cleared(level_id: String, score := -1) -> void:
	UiSettings.mark_cleared(level_id, score)


func continue_level() -> String:
	return UiSettings.next_uncleared(settings, levels)


func cleared_count() -> int:
	var n := 0
	for lv in levels:
		if settings.cleared.has(lv.id):
			n += 1
	return n


func _apply_backdrop() -> void:
	if show_backdrop:
		var g := Gradient.new()
		g.set_color(0, Color("#1d2d57"))
		g.set_color(1, Color("#070a14"))
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.35)
		tex.fill_to = Vector2(1.1, 1.1)
		var tr := TextureRect.new()
		tr.name = "Backdrop"
		tr.texture = tex
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(tr)
		_root.move_child(tr, 0)
		var deco := TitleDeco.new()
		deco.set_anchors_preset(Control.PRESET_FULL_RECT)
		deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(deco)
		_root.move_child(deco, 1)


func _build(v: String) -> void:
	match v:
		"main":
			_build_main()
		"levels":
			_build_levels()
		"controls":
			_build_controls()
		"options":
			_build_options()
		"confirm-quit":
			_heading("Exit the game?")
			_tag("Your cleared departments are saved.")
			_btn("Exit Game", func(): quit.emit(), "primary")
			_btn("Cancel", go.bind("main"))


func _build_main() -> void:
	_heading(TITLE, true)
	var sub := Label.new()
	sub.text = TAGLINE
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", Color.WHITE)
	sub.add_theme_font_size_override("font_size", 20)
	_box.add_child(sub)
	var bar := ColorRect.new()
	bar.color = UiStyle.RED
	bar.custom_minimum_size = Vector2(0, 4)
	_box.add_child(bar)
	var blurb := _tag(BLURB)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.custom_minimum_size = Vector2(380, 0)
	var n := cleared_count()
	var nxt := continue_level()
	if n > 0:
		_btn("Continue: %s" % _short(nxt), func(): start_level.emit(nxt), "primary")
		_btn("New Game", func(): start_level.emit(levels[0].id))
	else:
		_btn("Play", func(): start_level.emit(levels[0].id), "primary")
	_btn("Levels", go.bind("levels"))
	_btn("Controls", go.bind("controls"))
	_btn("Options", go.bind("options"))
	_btn("Exit Game", go.bind("confirm-quit"), "sub")
	_tag("%d / %d departments cleared  ·  %s" % [n, levels.size(), UiSettings.DIFF_LABELS[settings.difficulty]])


func _short(id: String) -> String:
	for lv in levels:
		if lv.id == id:
			return "%02d %s" % [lv.order, lv.title]
	return id


func _build_levels() -> void:
	_heading("Choose a department")
	var nxt := continue_level()
	var all_clear := cleared_count() == levels.size() and not levels.is_empty()
	_btn(("Replay finale: %s" if all_clear else "Continue: %s") % _short(nxt), func(): start_level.emit(nxt), "primary")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	for lv in levels:
		grid.add_child(_level_tile(lv, lv.id == nxt))
	_box.add_child(grid)
	_back()


func _level_tile(lv: Dictionary, is_next: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(330, 52)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func(): start_level.emit(lv.id))
	if is_next:
		b.add_theme_stylebox_override("normal", UiStyle.box(Color(1, 0.82, 0.25, 0.10), UiStyle.MENU_ACCENT, 1, 0, 6))
	var cleared: bool = settings.cleared.has(lv.id)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 10)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 10)
	var num := Label.new()
	num.text = "%02d" % lv.order
	num.add_theme_font_size_override("font_size", 22)
	num.add_theme_color_override("font_color", UiStyle.MENU_ACCENT if (cleared or is_next) else UiStyle.MENU_MUTED)
	num.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(num)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", -2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var t := Label.new()
	t.text = lv.title
	t.add_theme_font_size_override("font_size", 16)
	t.clip_text = true
	var s := Label.new()
	s.text = _strip_level_prefix(lv.subtitle)
	s.add_theme_font_size_override("font_size", 12)
	s.add_theme_color_override("font_color", UiStyle.MENU_MUTED)
	s.clip_text = true
	v.add_child(t)
	v.add_child(s)
	h.add_child(v)
	var tag := Label.new()
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tag.add_theme_font_size_override("font_size", 11)
	if cleared:
		tag.text = "CLEARED"
		tag.add_theme_color_override("font_color", UiStyle.HP_GOOD)
	elif is_next:
		tag.text = "NEXT"
		tag.add_theme_color_override("font_color", UiStyle.MENU_ACCENT)
	h.add_child(tag)
	for c in [v, t, s, num, tag]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(h)
	b.add_child(m)
	return b


static func _strip_level_prefix(s: String) -> String:
	var i := s.find(": ")
	return s.substr(i + 2) if s.begins_with("Level ") and i > 0 else s


func _on_cancel() -> void:
	if view != "main":
		go("main")  # title screen: Esc on main does nothing (as in the original)


## Store-at-night silhouette behind the title: back racking, hanging department signs, a red MAMS CLUB stripe.
class TitleDeco extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var shelf := Color(0.08, 0.11, 0.2, 0.9)
		var edge := Color(0.95, 0.55, 0.1, 0.55)
		for i in range(0, 12):
			var x := i * 118.0 - 20.0
			draw_rect(Rect2(x, h * 0.28, 104, h * 0.5), shelf)
			for j in range(4):
				draw_rect(Rect2(x, h * 0.28 + j * h * 0.125, 104, 5), edge)
			draw_rect(Rect2(x, h * 0.28, 6, h * 0.5), Color(0.2, 0.35, 0.7, 0.6))
		for i in range(0, 7):
			var x := 60.0 + i * 200.0
			draw_rect(Rect2(x + 30, 0, 2, h * 0.12), Color(0.5, 0.5, 0.6, 0.6))
			draw_rect(Rect2(x, h * 0.12, 120, 34), Color(0.1, 0.35, 0.75, 0.75))
			draw_rect(Rect2(x, h * 0.12, 120, 34), Color(1, 1, 1, 0.3), false, 2.0)
		for i in range(0, 6):
			draw_rect(Rect2(40 + i * 230, h * 0.05, 150, 6), Color(0.95, 0.97, 1.0, 0.55))
		draw_rect(Rect2(0, h * 0.78, w, h * 0.22), Color(0.05, 0.06, 0.1, 0.95))
		draw_rect(Rect2(0, h * 0.78, w, 8), UiStyle.RED)
