class_name UiStyle
extends RefCounted
## Shared look for the HUD and menus (port of clubpharmacy hud.js colours and style.css --menu-* variables).
## Everything is built in code so no binary theme assets drift from the source of truth.

const NAVY := Color("#16264a")
const RED := Color("#c8102e")
const GOLD := Color("#ffd23f")
const INK := Color("#1a1a1a")
const CYAN := Color("#9fe4ff")
const PANEL_FILL := Color("#0e1730e6")
const HP_GOOD := Color("#3fb950")
const HP_MID := Color("#f2b02d")
const HP_LOW := Color("#e63946")
const BAR_BACK := Color("#2b0f14")

# menu palette (style.css)
const MENU_BG := Color(10.0 / 255.0, 8.0 / 255.0, 16.0 / 255.0, 0.5)
const MENU_PANEL := Color("#0e1730")
const MENU_ACCENT := Color("#ffd23f")
const MENU_TEXT := Color("#e8e6f0")
const MENU_MUTED := Color("#9b91ad")

const FONT_NAMES := ["Trebuchet MS", "Segoe UI", "DejaVu Sans", "Liberation Sans", "Adwaita Sans", "Noto Sans", "sans-serif"]
const MONO_NAMES := ["DejaVu Sans Mono", "Liberation Mono", "Courier New", "Adwaita Mono", "monospace"]

static var _bold: Font = null
static var _mono: Font = null
static var _menu_theme: Theme = null


## Bold sans used by the HUD (Trebuchet MS in the original).
static func bold_font() -> Font:
	if _bold == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(FONT_NAMES)
		f.font_weight = 700
		f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		_bold = f
	return _bold


## Monospace used by the menus (style.css --menu-font).
static func mono_font() -> Font:
	if _mono == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(MONO_NAMES)
		f.font_weight = 600
		_mono = f
	return _mono


static func hp_color(f: float) -> Color:
	return HP_GOOD if f > 0.5 else (HP_MID if f > 0.25 else HP_LOW)


static func box(fill: Color, border: Color, width := 1, radius := 0, pad := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad + 6
	s.content_margin_right = pad + 6
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	return s


## Theme for TitleMenu / PauseMenu: square panels, gold accent, ".mbtn" buttons, gold focus outline.
static func menu_theme() -> Theme:
	if _menu_theme != null:
		return _menu_theme
	var t := Theme.new()
	t.default_font = mono_font()
	t.default_font_size = 17
	# buttons (.mbtn)
	var normal := box(Color(0, 0, 0, 0), MENU_MUTED, 1, 0, 8)
	var hover := box(Color(1, 1, 1, 0.04), MENU_ACCENT, 1, 0, 8)
	var pressed := box(Color(1, 1, 1, 0.12), MENU_ACCENT, 1, 0, 8)
	var focus := box(Color(0, 0, 0, 0), MENU_ACCENT, 3, 0, 8)
	focus.expand_margin_left = 2
	focus.expand_margin_right = 2
	focus.expand_margin_top = 2
	focus.expand_margin_bottom = 2
	for k in ["Button"]:
		t.set_stylebox("normal", k, normal)
		t.set_stylebox("hover", k, hover)
		t.set_stylebox("pressed", k, pressed)
		t.set_stylebox("focus", k, focus)
		t.set_stylebox("disabled", k, box(Color(0, 0, 0, 0), MENU_MUTED.darkened(0.5), 1, 0, 8))
		t.set_color("font_color", k, MENU_TEXT)
		t.set_color("font_hover_color", k, Color.WHITE)
		t.set_color("font_pressed_color", k, MENU_ACCENT)
		t.set_color("font_focus_color", k, Color.WHITE)
		t.set_color("font_disabled_color", k, MENU_MUTED.darkened(0.3))
	# ".mbtn.primary": filled accent, panel-coloured text
	t.add_type("PrimaryButton")
	t.set_type_variation("PrimaryButton", "Button")
	t.set_stylebox("normal", "PrimaryButton", box(MENU_ACCENT, MENU_ACCENT, 1, 0, 8))
	t.set_stylebox("hover", "PrimaryButton", box(MENU_ACCENT.lightened(0.15), MENU_ACCENT, 1, 0, 8))
	t.set_stylebox("pressed", "PrimaryButton", box(MENU_ACCENT.darkened(0.1), MENU_ACCENT, 1, 0, 8))
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		t.set_color(c, "PrimaryButton", MENU_PANEL)
	# ".mbtn.sub": muted text
	t.add_type("SubButton")
	t.set_type_variation("SubButton", "Button")
	t.set_color("font_color", "SubButton", MENU_MUTED)
	# panel
	t.set_stylebox("panel", "PanelContainer", box(MENU_PANEL, MENU_ACCENT, 2, 0, 22))
	t.set_color("font_color", "Label", MENU_TEXT)
	# headings
	t.add_type("HeaderLarge")
	t.set_type_variation("HeaderLarge", "Label")
	t.set_color("font_color", "HeaderLarge", MENU_ACCENT)
	t.set_font_size("font_size", "HeaderLarge", 40)
	t.add_type("HeaderMedium")
	t.set_type_variation("HeaderMedium", "Label")
	t.set_color("font_color", "HeaderMedium", MENU_ACCENT)
	t.set_font_size("font_size", "HeaderMedium", 26)
	t.add_type("MutedLabel")
	t.set_type_variation("MutedLabel", "Label")
	t.set_color("font_color", "MutedLabel", MENU_MUTED)
	t.set_font_size("font_size", "MutedLabel", 14)
	# sliders
	t.set_stylebox("slider", "HSlider", box(MENU_MUTED.darkened(0.4), MENU_MUTED, 1, 0, 3))
	t.set_stylebox("grabber_area", "HSlider", box(MENU_ACCENT, MENU_ACCENT, 0, 0, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(MENU_ACCENT.lightened(0.2), MENU_ACCENT, 0, 0, 3))
	t.set_stylebox("focus", "HSlider", focus)
	_menu_theme = t
	return t
