# Shared stage helpers (ARCHITECTURE §6).
# World: X = x*0.01, Y = y*0.01, Z = z*0.02 metres. Playable floor Z 0..6, back racking/walls Z < 0,
# camera near Z 15 / Y 2.2 looking -Z, foreground pillars Z 6.5..8.
# Builder batches every primitive into one MultiMeshInstance3D per (shape, material kind) with per-instance
# colours, so a whole stage is a few dozen draw calls. Pure geometry: no lights, no environment, no scripts.
extends RefCounted

const PX := 0.01
const ZS := 0.02
const BAY := 2.7          # racking bay width (m)
const RACK_FRONT := -0.3  # front face of the back racking (m)
const RACK_DEPTH := 1.2
const BEAMS := [0.12, 1.5, 2.9, 4.3, 5.7]
const PILLAR_Z := 7.2

static var _mats := {}
static var _meshes := {}


static func col(v) -> Color:
	if v is Color:
		return v
	return Color(String(v))


## Toon-ish flat material. kind: flat | ceil (flat, casts no shadow) | glow (unshaded) | glass (alpha) | metal.
static func material(kind := "flat", vertex := true, c := Color.WHITE) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [kind, vertex, c.to_html()]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if vertex:
		m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.metallic_specular = 0.15
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	match kind:
		"glow":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		"glass":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.metallic_specular = 0.6
			m.roughness = 0.2
			m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
		"metal":
			m.roughness = 0.45
			m.metallic_specular = 0.6
			m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	_mats[key] = m
	return m


## Unit-sized primitive meshes (scaled per instance).
static func unit_mesh(shape: String) -> Mesh:
	if _meshes.has(shape):
		return _meshes[shape]
	var m: Mesh
	match shape:
		"box":
			m = BoxMesh.new()
		"cyl":
			var c := CylinderMesh.new()
			c.top_radius = 0.5
			c.bottom_radius = 0.5
			c.height = 1.0
			c.radial_segments = 14
			c.rings = 1
			m = c
		"cone":
			var k := CylinderMesh.new()
			k.top_radius = 0.0
			k.bottom_radius = 0.5
			k.height = 1.0
			k.radial_segments = 12
			k.rings = 1
			m = k
		"hex":
			var hx := CylinderMesh.new()
			hx.top_radius = 0.5
			hx.bottom_radius = 0.5
			hx.height = 1.0
			hx.radial_segments = 6
			hx.rings = 1
			m = hx
		"sphere":
			var s := SphereMesh.new()
			s.radius = 0.5
			s.height = 1.0
			s.radial_segments = 12
			s.rings = 6
			m = s
		"torus":
			var t := TorusMesh.new()
			t.inner_radius = 0.55
			t.outer_radius = 1.0
			t.rings = 16
			t.ring_segments = 8
			m = t
		_:
			push_error("unit_mesh: unknown shape " + shape)
			m = BoxMesh.new()
	_meshes[shape] = m
	return m


static func xform(pos: Vector3, scale: Vector3, rot := Vector3.ZERO) -> Transform3D:
	var b := Basis.from_euler(rot) * Basis.from_scale(scale)
	return Transform3D(b, pos)


## Batched primitive builder. Add parts, then finish() once.
class Builder:
	extends RefCounted
	var root: Node3D
	var batches := {}   # "shape|kind" -> [transforms, colors]
	var rng := RandomNumberGenerator.new()
	var shadows := true

	func _init(r: Node3D, seed_text := "stage") -> void:
		root = r
		rng.seed = hash(seed_text)

	func add(shape: String, t: Transform3D, color, kind := "flat") -> void:
		var key := shape + "|" + kind
		if not batches.has(key):
			batches[key] = [[], []]
		batches[key][0].append(t)
		# Pre-linearise: instance colours bypass vertex_color_is_srgb on some renderers (washed-out look).
		var c := _col(color)
		var lin := c.srgb_to_linear()
		lin.a = c.a
		batches[key][1].append(lin)

	func _col(v) -> Color:
		if v is Color:
			return v
		return Color(String(v))

	## Box centred at pos.
	func box(pos: Vector3, size: Vector3, color, rot := Vector3.ZERO, kind := "flat") -> void:
		add("box", Transform3D(Basis.from_euler(rot) * Basis.from_scale(size), pos), color, kind)

	## Box resting on the floor-level y0 with its base centre at (x, y0, z).
	func block(x: float, y0: float, z: float, size: Vector3, color, kind := "flat") -> void:
		box(Vector3(x, y0 + size.y * 0.5, z), size, color, Vector3.ZERO, kind)

	## Vertical cylinder centred at pos (rot tilts it).
	func cyl(pos: Vector3, radius: float, height: float, color, rot := Vector3.ZERO, kind := "flat") -> void:
		add("cyl", Transform3D(Basis.from_euler(rot) * Basis.from_scale(Vector3(radius * 2, height, radius * 2)), pos), color, kind)

	func cone(pos: Vector3, radius: float, height: float, color, rot := Vector3.ZERO, kind := "flat") -> void:
		add("cone", Transform3D(Basis.from_euler(rot) * Basis.from_scale(Vector3(radius * 2, height, radius * 2)), pos), color, kind)

	func sphere(pos: Vector3, radius: float, color, kind := "flat", squash := Vector3.ONE) -> void:
		add("sphere", Transform3D(Basis.from_scale(squash * radius * 2), pos), color, kind)

	## Torus (ring in the XZ plane before rot); outer radius r, tube about 0.22 r.
	func torus(pos: Vector3, r: float, color, rot := Vector3.ZERO, thick := 1.0) -> void:
		add("torus", Transform3D(Basis.from_euler(rot) * Basis.from_scale(Vector3(r, r * thick, r)), pos), color, "flat")

	## Text facing +Z (toward the camera). h = cap height in metres.
	func label(text: String, pos: Vector3, h: float, color := Color.WHITE, outline := Color(0, 0, 0, 0)) -> Label3D:
		var l := Label3D.new()
		l.text = text
		l.font_size = 64
		l.pixel_size = h / 64.0 * 1.35
		l.modulate = _col(color)
		l.outline_size = 10 if outline.a > 0.0 else 0
		l.outline_modulate = outline
		l.shaded = false
		l.double_sided = false
		l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		l.position = pos
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(l)
		return l

	## Sign board (box) with text; centre at pos; width auto-fits the text unless w > 0.
	func board(text: String, pos: Vector3, h: float, bg, fg := Color.WHITE, w := 0.0, glow := false) -> void:
		var tw := text.length() * h * 0.78 + h * 1.2
		var bw := maxf(w, tw)
		box(pos, Vector3(bw, h * 1.9, 0.08), bg, Vector3.ZERO, "glow" if glow else "flat")
		label(text, pos + Vector3(0, 0, 0.05), h, fg)

	## Hanging sign: board at pos with two thin rods up to y_top.
	func hang_sign(text: String, pos: Vector3, h: float, bg, fg := Color.WHITE, y_top := 7.0) -> void:
		var bw := text.length() * h * 0.78 + h * 1.2
		board(text, pos, h, bg, fg)
		var rod_h := y_top - pos.y
		for s in [-1.0, 1.0]:
			cyl(Vector3(pos.x + s * bw * 0.4, pos.y + rod_h * 0.5, pos.z), 0.012, rod_h, "#444a50")

	func pick(arr: Array):
		return arr[rng.randi() % arr.size()]

	func rf(a: float, b: float) -> float:
		return rng.randf_range(a, b)

	## Build the MultiMeshInstance3Ds. Returns the number of batches (draw calls before shadows).
	func finish() -> int:
		var n := 0
		for key in batches:
			var parts: PackedStringArray = String(key).split("|")
			var xs: Array = batches[key][0]
			var cs: Array = batches[key][1]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = load("res://render/stages/_common.gd").unit_mesh(parts[0])
			mm.instance_count = xs.size()
			for i in xs.size():
				mm.set_instance_transform(i, xs[i])
				mm.set_instance_color(i, cs[i])
			var mi := MultiMeshInstance3D.new()
			mi.name = "MM_" + parts[0] + "_" + parts[1]
			mi.multimesh = mm
			mi.material_override = load("res://render/stages/_common.gd").material(parts[1])
			if parts[1] in ["glow", "glass", "ceil"] or not shadows:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)
			n += 1
		batches.clear()
		return n


static func new_root(level_id: String, length_px: float, palette: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Stage_" + level_id.replace("-", "_")
	root.set_meta("level_id", level_id)
	root.set_meta("length_m", length_px * PX)
	root.set_meta("palette", palette)
	root.set_meta("outdoor", false)
	return root


## Range check against skip spans [[x0, x1], ...] in metres.
static func in_spans(x0: float, x1: float, spans: Array) -> bool:
	for s in spans:
		if x1 > s[0] and x0 < s[1]:
			return true
	return false


## Repeating feature spans: a block of `width` metres every `every` metres starting at `start`.
static func spans_every(L: float, start: float, every: float, width: float) -> Array:
	var out := []
	var x := start
	while x < L + 4.0:
		out.append([x, x + width])
		x += every
	return out


## Warehouse shell. cfg keys (all optional):
##  wall, floor, accent, ink: palette colours; goods: Array of carton colours; rack/beam: steel colours
##  racking: bool (default true); skip: Array of [x0, x1] metre spans without racking
##  signs: Array of department sign texts (hung over the racking); sign_bg, sign_fg
##  lights: bool fluorescent strips; floor_lines: "tile" | "concrete" | "none"; pillars: bool; pillar_color
##  wall_z: back wall Z (default -2.6)
static func shell(b: Builder, L: float, cfg: Dictionary) -> void:
	var wall := col(cfg.get("wall", "#8a9098"))
	var floor_c := col(cfg.get("floor", "#a8a49a"))
	var accent := col(cfg.get("accent", "#e8782a"))
	var x0 := -14.0
	var x1 := L + 14.0
	var mid := (x0 + x1) * 0.5
	var span := x1 - x0
	# Floor slab, top at Y = 0.
	b.box(Vector3(mid, -0.1, 4.5), Vector3(span, 0.2, 21.0), floor_c)
	var lines := String(cfg.get("floor_lines", "concrete"))
	var dark := floor_c.darkened(0.12)
	if lines == "tile":
		var x := x0
		while x <= x1:
			b.box(Vector3(x, 0.002, 4.5), Vector3(0.03, 0.004, 21.0), dark)
			x += 1.0
		for zt in range(-1, 15):
			b.box(Vector3(mid, 0.002, zt), Vector3(span, 0.004, 0.03), dark)
	elif lines == "concrete":
		var x := x0
		while x <= x1:
			b.box(Vector3(x, 0.002, 4.5), Vector3(0.025, 0.004, 21.0), dark)
			x += 4.0
		for zt in [3.0, 9.0]:
			b.box(Vector3(mid, 0.002, zt), Vector3(span, 0.004, 0.025), dark)
	# Safety lines at the back aisle edge and the front edge of the lane.
	if cfg.get("safety_lines", true):
		b.box(Vector3(mid, 0.004, 0.15), Vector3(span, 0.006, 0.1), "#e8c21a")
		b.box(Vector3(mid, 0.004, 6.35), Vector3(span, 0.006, 0.1), "#e8c21a")
	# Back wall.
	var wall_z := float(cfg.get("wall_z", -2.6))
	b.box(Vector3(mid, 5.0, wall_z - 0.1), Vector3(span, 10.0, 0.2), wall)
	b.box(Vector3(mid, 0.35, wall_z + 0.02), Vector3(span, 0.7, 0.06), wall.darkened(0.3))
	b.box(Vector3(mid, 6.6, wall_z + 0.02), Vector3(span, 0.5, 0.06), accent)
	if cfg.get("racking", true):
		racking(b, x0, x1, cfg)
	if cfg.get("lights", true):
		var x := x0 + 1.0
		while x < x1:
			for zl in [1.5, 4.5]:
				b.box(Vector3(x, 6.95, zl), Vector3(1.3, 0.08, 0.3), "#d0d4d8", Vector3.ZERO, "ceil")
				b.box(Vector3(x, 6.89, zl), Vector3(1.2, 0.04, 0.2), "#f4fbff", Vector3.ZERO, "glow")
			x += 3.6
		# Trusses (seen during dolly/boss shots).
		x = x0
		while x < x1:
			b.box(Vector3(x, 7.6, 3.0), Vector3(0.12, 0.5, 12.0), "#5a6068", Vector3.ZERO, "ceil")
			x += 7.2
		b.box(Vector3(mid, 7.9, 0.0), Vector3(span, 0.12, 0.12), "#5a6068", Vector3.ZERO, "ceil")
		b.box(Vector3(mid, 7.9, 6.0), Vector3(span, 0.12, 0.12), "#5a6068", Vector3.ZERO, "ceil")
	var signs: Array = cfg.get("signs", [])
	if signs.size() > 0:
		var sbg = cfg.get("sign_bg", accent)
		var sfg = cfg.get("sign_fg", "#ffffff")
		var i := 0
		var x := 6.0
		while x < L + 4.0:
			b.hang_sign(String(signs[i % signs.size()]), Vector3(x, 4.05, 0.25), 0.32, sbg, sfg, 7.0)
			i += 1
			x += 13.0
	if cfg.get("pillars", true):
		pillars(b.root, L, col(cfg.get("pillar_color", "#7c838c")))


## Steel pallet racking along the back, with cartons on each beam level.
static func racking(b: Builder, x0: float, x1: float, cfg: Dictionary) -> void:
	var skip: Array = cfg.get("skip", [])
	var up := col(cfg.get("rack", "#2c5aa0"))
	var beam := col(cfg.get("beam", "#e8742a"))
	var goods: Array = cfg.get("goods", ["#c8a070", "#b89060", "#d8b888", "#e8e0d0", "#a87850"])
	var zf := RACK_FRONT
	var zb := RACK_FRONT - RACK_DEPTH
	var zc := (zf + zb) * 0.5
	var x := x0
	while x < x1:
		var xe := x + BAY
		if in_spans(x, xe, skip):
			x = xe
			continue
		for ux in [x, xe]:
			for uz in [zf, zb]:
				b.box(Vector3(ux, 3.6, uz), Vector3(0.09, 7.2, 0.09), up)
		for by in BEAMS:
			b.box(Vector3(x + BAY * 0.5, by, zf), Vector3(BAY, 0.12, 0.07), beam)
			b.box(Vector3(x + BAY * 0.5, by, zb), Vector3(BAY, 0.12, 0.07), beam)
		for li in BEAMS.size() - 1:
			var y0: float = BEAMS[li] + 0.06
			var room: float = BEAMS[li + 1] - y0 - 0.15
			# pallet
			b.block(x + BAY * 0.5, y0, zc, Vector3(BAY - 0.25, 0.12, RACK_DEPTH - 0.1), "#a07850")
			var cx := x + 0.18
			while cx < xe - 0.4:
				var w := b.rf(0.45, 0.9)
				if cx + w > xe - 0.15:
					break
				if b.rng.randf() < 0.12:
					cx += w
					continue
				var h := b.rf(0.35, room)
				b.block(cx + w * 0.5, y0 + 0.12, zc, Vector3(w - 0.04, h, RACK_DEPTH - 0.2), b.pick(goods))
				cx += w
		x = xe


## Foreground pillars (Z 6.5..8). One Node3D per pillar in group "stage_foreground", own materials so the
## renderer can fade them (see index.gd update_foreground).
static func pillars(root: Node3D, L: float, color: Color) -> void:
	var fg := Node3D.new()
	fg.name = "Foreground"
	root.add_child(fg)
	var x := 3.0
	while x < L + 10.0:
		var p := Node3D.new()
		p.name = "Pillar"
		p.position = Vector3(x, 0, PILLAR_Z)
		p.add_to_group("stage_foreground")
		var col_mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.45, 9.0, 0.45)
		col_mi.mesh = bm
		col_mi.position.y = 4.5
		col_mi.material_override = _fade_mat(color)
		p.add_child(col_mi)
		var guard := MeshInstance3D.new()
		var gm := CylinderMesh.new()
		gm.top_radius = 0.38
		gm.bottom_radius = 0.38
		gm.height = 1.1
		gm.radial_segments = 12
		guard.mesh = gm
		guard.position.y = 0.55
		guard.material_override = _fade_mat(Color("#f2c21a"))
		p.add_child(guard)
		fg.add_child(p)
		x += 11.0


static func _fade_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.metallic_specular = 0.15
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	return m


## Simple chain of stanchion posts with a belt, from x0 to x1 at depth z.
static func stanchions(b: Builder, x0: float, x1: float, z: float, belt := "#c8102e") -> void:
	var n := int(max(1.0, round((x1 - x0) / 1.2)))
	for i in n + 1:
		var x := x0 + (x1 - x0) * float(i) / float(n)
		b.cyl(Vector3(x, 0.02, z), 0.16, 0.04, "#30343a")
		b.cyl(Vector3(x, 0.47, z), 0.03, 0.9, "#c0c4c8", Vector3.ZERO, "metal")
	b.box(Vector3((x0 + x1) * 0.5, 0.82, z), Vector3(x1 - x0, 0.05, 0.015), belt)


## Flat cart (platform truck) for dressing.
static func flatbed(b: Builder, x: float, z: float, load_colors: Array) -> void:
	b.block(x, 0.12, z, Vector3(1.3, 0.06, 0.7), "#4a5058")
	for sx in [-0.55, 0.55]:
		for sz in [-0.28, 0.28]:
			b.cyl(Vector3(x + sx, 0.07, z + sz), 0.07, 0.05, "#202020", Vector3(PI * 0.5, 0, 0))
	b.box(Vector3(x - 0.63, 0.65, z), Vector3(0.04, 1.0, 0.7), "#4a5058")
	var y := 0.18
	for c in load_colors:
		b.block(x + 0.05, y, z, Vector3(1.1, 0.3, 0.6), c)
		y += 0.31
