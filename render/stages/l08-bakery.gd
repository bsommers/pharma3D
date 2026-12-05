# L8 Bakery: rack ovens, refrigerated sheet-cake cases, flour-sack pallets, FRESH BAKED signs.
extends RefCounted

const C = preload("res://render/stages/_common.gd")
const ID := "l08-bakery"
const PAL := {"wall": "#e8d4aa", "floor": "#c9a27a", "accent": "#c8102e", "ink": "#8c4a38"}


static func build(length_px: float) -> Node3D:
	var L := length_px * C.PX
	var root := C.new_root(ID, length_px, PAL)
	var b = C.Builder.new(root, ID)
	var ovens := C.spans_every(L, 5.0, 18.0, 5.4)
	var cakes := C.spans_every(L, 12.0, 18.0, 5.4)
	C.shell(b, L, {
		"wall": PAL.wall, "floor": PAL.floor, "accent": PAL.accent, "floor_lines": "tile",
		"goods": ["#f4ecd8", "#e8d0a0", "#d89a50", "#c8102e", "#f4b6c8"],
		"rack": "#8c4a38", "beam": "#f0c020", "skip": ovens + cakes,
		"signs": ["BAKERY", "FRESH BAKED", "CAKES & PIES"], "sign_bg": PAL.accent,
	})
	for s in ovens:
		_ovens(b, s[0], s[1])
	for s in cakes:
		_cakes(b, s[0], s[1])
	b.finish()
	return root


static func _ovens(b, x0: float, x1: float) -> void:
	var cx := (x0 + x1) * 0.5
	b.box(Vector3(cx, 2.1, -1.9), Vector3(x1 - x0, 4.2, 0.2), "#f4ead6")
	for k in 2:
		var ox := x0 + 1.35 + k * 2.7
		b.block(ox, 0.0, -1.2, Vector3(2.2, 3.0, 1.1), "#c0c4c8", "metal")
		b.box(Vector3(ox - 0.3, 1.5, -0.64), Vector3(1.1, 1.8, 0.02), "#ffb04a", Vector3.ZERO, "glow")
		for r in 5:
			b.box(Vector3(ox - 0.3, 0.8 + r * 0.35, -0.66), Vector3(1.0, 0.04, 0.02), "#7a4a20")
		b.block(ox + 0.65, 0.6, -0.64, Vector3(0.35, 1.0, 0.04), "#303438")
		b.box(Vector3(ox + 0.65, 1.3, -0.61), Vector3(0.25, 0.12, 0.01), "#40ff60", Vector3.ZERO, "glow")
	# Flour sacks on a pallet.
	var fx := x1 + 0.0
	b.block(cx, 0.0, -0.3, Vector3(1.3, 0.14, 0.9), "#a07850")
	for lvl in 4:
		for i in 2:
			b.box(Vector3(cx - 0.3 + i * 0.6, 0.27 + lvl * 0.25, -0.3), Vector3(0.55, 0.24, 0.8), "#f4ecd8")
			b.box(Vector3(cx - 0.3 + i * 0.6, 0.27 + lvl * 0.25, 0.11), Vector3(0.4, 0.1, 0.01), PAL.accent)
	b.label("FLOUR", Vector3(cx, 1.4, 0.12), 0.1, PAL.accent)
	b.board("BAKERY", Vector3(cx, 3.7, -1.75), 0.38, PAL.accent, "#ffffff")


static func _cakes(b, x0: float, x1: float) -> void:
	var w := x1 - x0
	var cx := (x0 + x1) * 0.5
	b.box(Vector3(cx, 2.0, -1.6), Vector3(w, 4.0, 0.2), "#f8ecd8")
	# Refrigerated display case, two tiers of sheet cakes.
	b.block(cx, 0.0, -0.6, Vector3(w - 0.3, 0.8, 1.0), "#f4f4f4")
	b.block(cx, 0.0, -0.09, Vector3(w - 0.3, 0.15, 0.02), PAL.accent)
	b.box(Vector3(cx, 1.35, -0.6), Vector3(w - 0.3, 1.1, 1.0), Color(0.8, 0.95, 1.0, 0.18), Vector3.ZERO, "glass")
	b.box(Vector3(cx, 1.92, -0.6), Vector3(w - 0.3, 0.06, 1.0), "#e0f4ff", Vector3.ZERO, "glow")
	var tops := ["#f4b6c8", "#ffffff", "#8a4a20", "#a8d8ff", "#fff0a0"]
	for tier in 2:
		var y := 0.82 + tier * 0.5
		b.box(Vector3(cx, y - 0.02, -0.6), Vector3(w - 0.4, 0.02, 0.9), "#d8dce0")
		var x := x0 + 0.6
		while x < x1 - 0.5:
			b.block(x, y, -0.65 + tier * 0.1, Vector3(0.7, 0.16, 0.5), "#fff8f0")
			b.block(x, y + 0.16, -0.65 + tier * 0.1, Vector3(0.66, 0.02, 0.46), b.pick(tops))
			b.sphere(Vector3(x - 0.15, y + 0.2, -0.6 + tier * 0.1), 0.04, "#c8102e")
			b.sphere(Vector3(x + 0.15, y + 0.2, -0.7 + tier * 0.1), 0.04, "#30a040")
			x += 0.85
	# Cake stand on top.
	b.cyl(Vector3(cx, 2.1, -0.7), 0.05, 0.3, "#f4f4f4")
	b.cyl(Vector3(cx, 2.38, -0.7), 0.3, 0.25, "#f4b6c8")
	b.cyl(Vector3(cx, 2.58, -0.7), 0.2, 0.18, "#ffffff")
	b.board("FRESH BAKED", Vector3(cx, 3.5, -1.45), 0.26, "#ffffff", PAL.accent)
