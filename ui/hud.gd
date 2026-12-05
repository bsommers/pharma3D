class_name Hud
extends CanvasLayer
## In-game HUD (ARCHITECTURE §7; port of clubpharmacy src/ui/hud.js). Reads ONLY sim snapshots (clubpharmacy ARCH §4.5,
## camelCase Dictionary) and bus events. Draws on a 1280x720 design canvas (the project stretches canvas_items).
##
## Main loop contract:
##   hud.update(sim.snapshot(), dt)       every rendered frame
##   hud.on_event(type, payload)          for each [type, payload] from sim.drain_events()
##   hud.reset()                          on level (re)start
## Optional: set_level(meta, is_last) (otherwise looked up from snap.levelId), show_pa(text, pete).
## The HUD never reads input: on outcome, main shows/handles ENTER (next / continue) and ESC (menu) itself;
## `screen_state()` tells which overlay is up: "playing" | "clear" | "gameover" | "ending".

const W := 1280.0
const H := 720.0
const BOSS_PLATE := Rect2(504, 8, 500, 72)

const ENDING := {
	"title": "THE SHIPMENT IS BACK!",
	"lines": ["Lady Melanie finally gets her blood-pressure pills.",
		"She is extremely polite about the wait, which is somehow worse.",
		"Mams Club is safe, thanks to Ned the Pharmacist."],
	"signoff": "Ned the Pharmacist will return, after a short consultation.",
}
const TIPS := [
	"Patients are not enemies. Throw an Rx bag (RX) to cure them for big points.",
	"Out of Rx bags? The pharmacy refills one every 5 seconds until you hold 3.",
	"Three quick attacks make a combo. The third hit knocks shoppers down.",
	"Surrounded? SPECIAL spins and clears the crowd, at a small cost to your health.",
	"Change lanes (up/down) to dodge a charging cart. Charges only go straight.",
	"Rotisserie chicken heals. Free samples heal a little. Both are allowed on shift.",
	"Break carts, crates and displays for pickups. The store has insurance.",
	"ALLY calls in a friend once your assist meter is full. Super Colby never says no.",
	"Bosses wind up before a charge. That is your cue to change lanes.",
	"Jump, then attack, for a flying kick.",
	"Coughing patients spread germs. Cure them from a distance with a thrown Rx bag.",
	"The GO arrow means the aisle is clear. Keep moving right.",
	"A bag thrown at someone who cannot be cured still does damage. Save bags for patients.",
	"Coffee makes Ned faster for a few seconds. Cash is just points. Pills refill your Rx bags.",
	"Line cutters hate it when you take your time. Take your time.",
]
const GAMEOVER_QUIPS := [
	"Ned has taken a short, unscheduled break.",
	"Please hold. Your pharmacist is important to us.",
	"The line has grown. The line always grows.",
	"Even pharmacists need a lie-down sometimes.",
	"Pete is laughing over the PA. Do not let him have the last word.",
]

var kos := 0
var cures := 0

var _snap: Dictionary = {}
var _meta: Dictionary = {}
var _is_last := false
var _last_combo := 0
var _combo_t := 9.0
var _pa := {}  # {text, pete, slide, t}
var _canvas: Control
var _names: Dictionary = {}
static var _levels_cache: Array = []


func _init() -> void:
	layer = 10
	_canvas = Control.new()
	_canvas.name = "HudCanvas"
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_on_draw)
	add_child(_canvas)
	_load_names()


# ---- public API ---------------------------------------------------------------------------------------------------------
func update(snap: Dictionary, dt: float) -> void:
	_snap = snap
	dt = minf(0.1, dt)
	var lid := String(snap.get("levelId", ""))
	if lid != "" and String(_meta.get("id", "")) != lid:
		_lookup_meta(lid)
	var c := int(snap.get("combo", 0))
	if c != _last_combo:
		_last_combo = c
		_combo_t = 0.0
	else:
		_combo_t += dt
	if not _pa.is_empty():
		_pa.t += dt
		_pa.slide = clampf(_pa.t / 0.4, 0.0, 1.0) if _pa.t < 6.0 else clampf(1.0 - (_pa.t - 6.0) / 0.4, 0.0, 1.0)
		if _pa.t > 6.4:
			_pa = {}
	_canvas.queue_redraw()


func on_event(type: String, _payload: Dictionary = {}) -> void:
	if type == "ko":
		kos += 1
	elif type == "cure":
		cures += 1


func reset() -> void:
	kos = 0
	cures = 0
	_last_combo = 0
	_combo_t = 9.0
	_pa = {}
	_snap = {}
	_canvas.queue_redraw()


func set_level(meta: Dictionary, is_last := false) -> void:
	_meta = meta
	_is_last = is_last


## Slim PA announcement banner (slides down, holds ~6 s). `pete` = Pete grabbed the mic (orange).
func show_pa(text: String, pete := false, title := "DING-DONG  - STORE ANNOUNCEMENT") -> void:
	_pa = {"text": text, "pete": pete, "title": title, "slide": 0.0, "t": 0.0}


func screen_state() -> String:
	var o = _snap.get("outcome")
	if not (o is Dictionary):
		return "playing"
	if o.get("win", false):
		return "ending" if _is_last else "clear"
	return "gameover"


# ---- pure helpers (static, testable) -------------------------------------------------------------------------------------
static func format_score(n) -> String:
	return str(maxi(0, int(floorf(float(n) if (n is float or n is int) else 0.0)))).pad_zeros(7)


static func format_time(s) -> String:
	var t := maxi(0, int(floorf(float(s) if (s is float or s is int) else 0.0)))
	return "%d:%02d" % [t / 60, t % 60]


static func reveal_text(text: String, t: float) -> String:
	return text.substr(0, maxi(0, int(floorf(t * 42.0))))


static func title_card_alpha(t: float) -> float:
	if not (t >= 0.0) or t > 3.2:
		return 0.0
	return t / 0.4 if t < 0.4 else (1.0 if t < 2.5 else maxf(0.0, (3.2 - t) / 0.7))


static func go_pulse(t: float) -> float:
	return 0.55 + 0.45 * sin(t * 8.0)


static func combo_scale(combo: int, since: float) -> float:
	return 1.0 + maxf(0.0, 0.5 - since * 2.0) * (1.0 if combo >= 2 else 0.0)


static func hp_fraction(hp, max_hp) -> float:
	return clampf(float(hp) / float(max_hp), 0.0, 1.0) if float(max_hp) > 0.0 else 0.0


static func wrap_text(text: String, max_chars := 52) -> Array:
	var lines := []
	var cur := ""
	for w in text.split(" ", false):
		if cur != "" and (cur + " " + w).length() > max_chars:
			lines.append(cur)
			cur = w
		else:
			cur = w if cur == "" else cur + " " + w
	if cur != "":
		lines.append(cur)
	return lines


static func pick(list: Array, n: int):
	return list[((n % list.size()) + list.size()) % list.size()]


# ---- lookups -------------------------------------------------------------------------------------------------------------
func _load_names() -> void:
	var f := FileAccess.open("res://data/lore.json", FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if d is Dictionary and d.get("characters") is Array:
		for c in d.characters:
			if c is Dictionary:
				_names[String(c.get("id", ""))] = String(c.get("name", ""))


func _lookup_meta(lid: String) -> void:
	if _levels_cache.is_empty():
		_levels_cache = UiSettings.level_list()
	for i in _levels_cache.size():
		if _levels_cache[i].id == lid:
			set_level(_levels_cache[i], i == _levels_cache.size() - 1)
			return
	set_level({"id": lid, "title": lid}, false)


func _char_name(id: String) -> String:
	var n: String = _names.get(id, "")
	return n if n != "" else id.replace("-", " ")


# ---- drawing helpers -------------------------------------------------------------------------------------------------------
func _text(s: String, x: float, y: float, size: float, col := Color.WHITE, align := "left", outline := 5.0) -> void:
	var f := UiStyle.bold_font()
	var fs := int(roundf(size))
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var px := x - (w * 0.5 if align == "center" else (w if align == "right" else 0.0))
	if outline > 0.0:
		_canvas.draw_string_outline(f, Vector2(px, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(outline), UiStyle.INK)
	_canvas.draw_string(f, Vector2(px, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _panel(x: float, y: float, w: float, h: float, r := 10, fill := UiStyle.PANEL_FILL, stroke := UiStyle.GOLD) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = stroke
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(r)
	sb.anti_aliasing = true
	_canvas.draw_style_box(sb, Rect2(x, y, w, h))


func _bar(x: float, y: float, w: float, h: float, f: float, col: Color, back := UiStyle.BAR_BACK) -> void:
	f = clampf(f, 0.0, 1.0)
	_canvas.draw_rect(Rect2(x, y, w, h), back)
	_canvas.draw_rect(Rect2(x, y, w * f, h), col)
	_canvas.draw_rect(Rect2(x, y, w * f, h * 0.35), Color(1, 1, 1, 0.25))
	_canvas.draw_rect(Rect2(x, y, w, h), UiStyle.INK, false, 3.0)


# ---- sections ----------------------------------------------------------------------------------------------------------------
func _on_draw() -> void:
	if _snap.is_empty():
		return
	var st := screen_state()
	if st == "ending":
		_draw_ending()
		return
	_draw_top()
	_draw_right()
	_draw_boss()
	_draw_go()
	_draw_title_card()
	_draw_banner()
	_draw_pa()
	var d = _snap.get("dialogue")
	if d is Dictionary:
		_draw_dialogue(d)
	var order := int(_meta.get("order", 0))
	if st == "clear":
		_overlay("STAGE CLEAR!", UiStyle.GOLD, [["TIME", format_time(_snap.get("t", 0))], ["KOs", str(kos)], ["CURES", str(cures)],
			["SCORE", format_score(_snap.get("score", 0))]], "ENTER: next department", ["TIP: " + pick(TIPS, order + kos)])
	elif st == "gameover":
		_overlay("GAME OVER", Color("#ff6b6b"), [["TIME", format_time(_snap.get("t", 0))], ["SCORE", format_score(_snap.get("score", 0))]],
			"ENTER: continue    ESC: menu", [pick(GAMEOVER_QUIPS, int(_snap.get("score", 0))), "TIP: " + pick(TIPS, kos + 3)])


func _draw_top() -> void:
	var p: Dictionary = _snap.get("player", {}) if _snap.get("player") is Dictionary else {}
	_panel(12, 10, 470, 128)
	UiPortrait.draw(_canvas, String(p.get("id", "ned")), Rect2(22, 20, 88, 88))
	var f := hp_fraction(p.get("hp", 0), p.get("maxHp", 0))
	_text("NED", 124, 40, 22, UiStyle.GOLD)
	for i in maxi(0, int(_snap.get("lives", 0))):
		var c := Vector2(196 + i * 26, 31)
		_canvas.draw_circle(c, 9, UiStyle.RED)
		_canvas.draw_arc(c, 9, 0, TAU, 20, UiStyle.INK, 3.0, true)
	_bar(124, 48, 340, 24, f, UiStyle.hp_color(f))
	_text("%d / %d" % [maxi(0, ceili(float(p.get("hp", 0)))), int(p.get("maxHp", 0))], 294, 67, 16, Color.WHITE, "center", 4)
	# prescription bags
	_text("RX", 124, 100, 18, UiStyle.CYAN, "left", 4)
	var bags := int(p.get("bags", 0))
	for i in mini(9, bags):
		var bx := 160.0 + i * 18
		_canvas.draw_rect(Rect2(bx, 84, 13, 18), Color("#f4f4f0"))
		_canvas.draw_rect(Rect2(bx, 84, 13, 5), UiStyle.RED)
		_canvas.draw_rect(Rect2(bx, 84, 13, 18), UiStyle.INK, false, 2.0)
	var refill := float(p.get("refill01", 0.0))
	if refill > 0.0 and bags < 9:
		var bx := 160.0 + bags * 18
		var fh := roundf(18.0 * refill)
		_canvas.draw_rect(Rect2(bx, 84 + 18 - fh, 13, fh), Color("#f4f4f088"))
		_canvas.draw_rect(Rect2(bx, 84, 13, 18), UiStyle.CYAN, false, 2.0)
	# assist meter with the ally's face
	var m := clampf(float(p.get("meter", 0)), 0.0, 100.0)
	var full := m >= 100.0
	var aid = p.get("assistId")
	if aid is String and aid != "":
		UiPortrait.draw(_canvas, aid, Rect2(124, 108, 24, 24), UiStyle.GOLD if full else Color("#7788aa"))
	_bar(154, 114, 310, 14, m / 100.0, UiStyle.GOLD if full else Color("#4cc9f0"), Color("#10203a"))
	if full:
		_text("ASSIST READY!  (B)", 309, 126, 13, UiStyle.INK, "center", 0)


func _draw_right() -> void:
	_panel(W - 262, 10, 250, 58)
	_text("SCORE", W - 250, 32, 16, UiStyle.CYAN, "left", 3)
	_text(format_score(_snap.get("score", 0)), W - 24, 56, 34, Color.WHITE, "right")
	var c := int(_snap.get("combo", 0))
	if c >= 2:
		var k := combo_scale(c, _combo_t)
		_canvas.draw_set_transform(Vector2(W - 24, 106), 0.0, Vector2(k, k))
		_text("%d HIT COMBO!" % c, 0, 0, 28, Color("#ff6b6b") if c >= 6 else UiStyle.GOLD, "right")
		_canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_boss() -> void:
	var b = _snap.get("boss")
	if not (b is Dictionary):
		return
	var px := BOSS_PLATE.position.x
	var pw := BOSS_PLATE.size.x
	_panel(px, BOSS_PLATE.position.y, pw, BOSS_PLATE.size.y, 10, Color("#0a0f1ef2"), Color("#e63946"))
	var nm := String(b.get("name", "BOSS")).to_upper()
	_text(nm, px + pw / 2, 42, 26, Color("#ffb0b0"), "center", 6)
	_bar(px + 18, 56, pw - 36, 16, hp_fraction(b.get("hp", 0), b.get("maxHp", 0)), Color("#e63946"))


func _draw_go() -> void:
	var cam = _snap.get("cam")
	if not (cam is Dictionary) or not cam.get("go", false):
		return
	var t := float(_snap.get("t", 0))
	var a := go_pulse(t)
	var x := W - 150 + sin(t * 8.0) * 10.0
	var pts := PackedVector2Array([Vector2(-70, -26), Vector2(10, -26), Vector2(10, -52), Vector2(68, 0), Vector2(10, 52), Vector2(10, 26), Vector2(-70, 26)])
	for i in pts.size():
		pts[i] += Vector2(x, 300)
	var gold := UiStyle.GOLD
	gold.a = a
	var ink := UiStyle.INK
	ink.a = a
	var closed := pts.duplicate()
	closed.append(pts[0])
	_canvas.draw_polyline(closed, ink, 6.0, true)
	_canvas.draw_colored_polygon(pts, gold)
	_text("GO", x - 24, 312, 34, UiStyle.INK, "center", 0)


func _draw_dialogue(d: Dictionary) -> void:
	var y := H - 170
	var h := 150.0
	_panel(80, y, W - 160, h, 14, Color("#0e1730f2"))
	var who := String(d.get("who", ""))
	UiPortrait.draw(_canvas, who, Rect2(98, y + 16, 118, 118))
	_text(_char_name(who).to_upper(), 238, y + 38, 24, UiStyle.GOLD)
	var lines := wrap_text(reveal_text(String(d.get("text", "")), float(d.get("t", 9.0))), 58)
	for i in mini(3, lines.size()):
		_text(lines[i], 238, y + 74 + i * 32, 25, Color.WHITE, "left", 0)
	_text("any button >", W - 100, y + h - 12, 14, Color("#9fb0d8"), "right", 0)


func _draw_title_card() -> void:
	var a := title_card_alpha(float(_snap.get("t", 0)))
	if a <= 0.0 or _meta.is_empty():
		return
	_canvas.draw_rect(Rect2(0, 230, W, 150), Color(0, 0, 0, 0.67 * a))
	var red := UiStyle.RED
	red.a = a
	_canvas.draw_rect(Rect2(0, 230, W, 6), red)
	_canvas.draw_rect(Rect2(0, 374, W, 6), red)
	_text_a(("DEPARTMENT %s" % str(_meta.get("order", ""))).strip_edges(), W / 2, 275, 24, UiStyle.CYAN, 4, a)
	_text_a(String(_meta.get("title", _meta.get("id", ""))).to_upper(), W / 2, 330, 56, Color.WHITE, 8, a)
	var sub := String(_meta.get("subtitle", ""))
	if sub != "":
		_text_a(sub, W / 2, 362, 22, UiStyle.GOLD, 4, a)


## Centred text with an alpha applied to both fill and outline.
func _text_a(s: String, x: float, y: float, size: float, col: Color, outline: float, a: float) -> void:
	var f := UiStyle.bold_font()
	var fs := int(roundf(size))
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var ink := UiStyle.INK
	ink.a = a
	col.a = a
	if outline > 0.0:
		_canvas.draw_string_outline(f, Vector2(x - w * 0.5, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(outline), ink)
	_canvas.draw_string(f, Vector2(x - w * 0.5, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _draw_banner() -> void:
	var b = _snap.get("banner")
	if not (b is Dictionary) or String(b.get("text", "")) == "":
		return
	var a := minf(1.0, float(b.get("t", 1.0)) * 3.0)
	_text_a(String(b.text), W / 2, 210, 54, UiStyle.GOLD, 8, a)


func _draw_pa() -> void:
	if _pa.is_empty():
		return
	var rest := BOSS_PLATE.end.y + 8 if _snap.get("boss") is Dictionary else 62.0
	var x := 492.0
	var w := 520.0
	var k := 1.0 - pow(1.0 - float(_pa.slide), 3.0)
	var lines := wrap_text(String(_pa.text), 44)
	if lines.size() > 2:
		lines = lines.slice(0, 2)
		var l: String = lines[1]
		var sp := l.rfind(" ")
		lines[1] = (l.substr(0, sp) if sp > 0 else l) + "..."
	var h := 34.0 + lines.size() * 26
	var y := -h - 8 + (rest + h + 8) * k
	var pete: bool = _pa.pete
	var accent := Color("#ff8a5c") if pete else UiStyle.CYAN
	_panel(x, y, w, h, 10, Color("#0e1730ee"), accent)
	_text("DING-DONG  - PETE HAS THE MIC" if pete else String(_pa.title), x + 16, y + 24, 16, accent, "left", 3)
	for i in lines.size():
		_text(lines[i], x + 16, y + 52 + i * 26, 20, Color("#ff8a5c") if pete else Color.WHITE, "left", 0)


func _overlay(title: String, color: Color, rows: Array, prompt: String, notes: Array) -> void:
	_canvas.draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, 0.73))
	_panel(340, 140, 600, 440, 18, Color("#0e1730f5"), color)
	_text(title, W / 2, 215, 52, color, "center", 8)
	for i in rows.size():
		_text(rows[i][0], 420, 290 + i * 50, 28, UiStyle.CYAN, "left", 4)
		_text(rows[i][1], 860, 290 + i * 50, 30, Color.WHITE, "right", 4)
	var wrapped := []
	for n in notes:
		wrapped.append_array(wrap_text(String(n), 54))
	for i in mini(3, wrapped.size()):
		_text(wrapped[i], W / 2, 474 + i * 25, 19, Color("#cfd8f0"), "center", 3)
	_text(prompt, W / 2, 550, 22, UiStyle.GOLD, "center", 4)


func _draw_ending() -> void:
	_canvas.draw_rect(Rect2(0, 0, W, H), Color("#0a0f22f2"))
	UiPortrait.draw(_canvas, "ned", Rect2(400, 90, 150, 150))
	UiPortrait.draw(_canvas, "lady-melanie", Rect2(730, 90, 150, 150))
	_text(ENDING.title, W / 2, 290, 52, UiStyle.GOLD, "center", 8)
	for i in ENDING.lines.size():
		_text(ENDING.lines[i], W / 2, 332 + i * 34, 25, Color.WHITE, "center", 4)
	_text(ENDING.signoff, W / 2, 625, 20, UiStyle.CYAN, "center", 4)
	var rows := [["TIME", format_time(_snap.get("t", 0))], ["KOs", str(kos)], ["CURES", str(cures)], ["FINAL SCORE", format_score(_snap.get("score", 0))]]
	for i in rows.size():
		_text(rows[i][0], 460, 460 + i * 40, 26, UiStyle.CYAN, "left", 4)
		_text(rows[i][1], 820, 460 + i * 40, 28, Color.WHITE, "right", 4)
	_text("ENTER: back to the title", W / 2, 660, 24, UiStyle.GOLD, "center", 4)
