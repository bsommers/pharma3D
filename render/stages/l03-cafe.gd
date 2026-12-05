# L3 Cafe: DOG HOUSE hot-dog counter with a striped awning, soda fountain, menu boards, cafe tables.
extends RefCounted

const C = preload("res://render/stages/_common.gd")
const ID := "l03-cafe"
const PAL := {"wall": "#f1d9a8", "floor": "#c9b48a", "accent": "#d6362b", "ink": "#4a1410"}


static func build(length_px: float) -> Node3D:
	var L := length_px * C.PX
	var root := C.new_root(ID, length_px, PAL)
	var b = C.Builder.new(root, ID)
	var spans := C.spans_every(L, 6.0, 18.0, 8.1)
	C.shell(b, L, {
		"wall": PAL.wall, "floor": PAL.floor, "accent": PAL.accent, "floor_lines": "tile",
		"goods": ["#e8d0a0", "#d6362b", "#f4f0e6", "#f0c020", "#8a5a30"],
		"rack": "#7a3a20", "beam": "#d6362b", "skip": spans,
		"signs": ["CAFE", "SODA REFILLS", "HOT DOGS"], "sign_bg": PAL.accent,
	})
	for s in spans:
		_cafe(b, s[0], s[1])
	b.finish()
	return root


static func _cafe(b, x0: float, x1: float) -> void:
	var w := x1 - x0
	var cx := (x0 + x1) * 0.5
	# Kitchen back wall with tiles and menu boards.
	b.box(Vector3(cx, 2.0, -1.6), Vector3(w, 4.0, 0.2), "#f8f0e0")
	for k in 3:
		var mx := x0 + w * (k + 0.5) / 3.0
		b.box(Vector3(mx, 2.6, -1.45), Vector3(w / 3.0 - 0.3, 1.0, 0.06), "#20242a")
		b.box(Vector3(mx, 2.6, -1.41), Vector3(w / 3.0 - 0.45, 0.85, 0.02), "#30343c", Vector3.ZERO, "glow")
		for r in 3:
			b.box(Vector3(mx - 0.2, 2.85 - r * 0.25, -1.39), Vector3(w / 3.0 - 1.2, 0.06, 0.01), "#f4f0e6", Vector3.ZERO, "glow")
			b.box(Vector3(mx + w / 6.0 - 0.45, 2.85 - r * 0.25, -1.39), Vector3(0.25, 0.08, 0.01), "#ffd040", Vector3.ZERO, "glow")
	b.label("MENU", Vector3(x0 + w * 0.5, 3.35, -1.38), 0.16, "#ffd040")
	# Counter.
	b.block(cx, 0.0, -0.4, Vector3(w, 1.0, 0.7), PAL.accent)
	b.block(cx, 1.0, -0.4, Vector3(w + 0.1, 0.06, 0.8), "#c0c4c8", "metal")
	for k in int(w / 0.6):
		b.box(Vector3(x0 + 0.3 + k * 0.6, 0.5, -0.04), Vector3(0.28, 0.9, 0.02), "#f4f0e6")
	# Hot-dog roller + dogs.
	b.block(x0 + 1.6, 1.06, -0.45, Vector3(1.2, 0.18, 0.5), "#c0c4c8", "metal")
	for i in 6:
		b.cyl(Vector3(x0 + 1.15 + i * 0.18, 1.29, -0.45), 0.035, 0.42, "#b0482a", Vector3(PI * 0.5, 0, 0))
	# Soda fountain.
	var fx := x1 - 1.6
	b.block(fx, 1.06, -0.55, Vector3(1.4, 0.75, 0.45), "#d8dce0", "metal")
	for i in 5:
		var nx := fx - 0.5 + i * 0.25
		b.box(Vector3(nx, 1.6, -0.31), Vector3(0.2, 0.22, 0.02), b.pick(["#d6362b", "#2a6ad8", "#f0c020", "#30a040", "#f4f0e6"]), Vector3.ZERO, "glow")
		b.cyl(Vector3(nx, 1.38, -0.36), 0.025, 0.1, "#404448")
	b.cyl(Vector3(fx - 0.9, 1.2, -0.3), 0.06, 0.18, "#d6362b")
	# Striped awning + DOG HOUSE board.
	var stripes := int(w / 0.45)
	for k in stripes:
		var sx := x0 + (k + 0.5) * w / stripes
		b.box(Vector3(sx, 2.35, -0.1), Vector3(w / stripes, 0.06, 0.9), PAL.accent if k % 2 == 0 else "#f8f4ea", Vector3(-0.35, 0, 0))
	for sx2 in [x0 + 0.1, x1 - 0.1]:
		b.cyl(Vector3(sx2, 1.25, 0.25), 0.04, 2.5, "#c0c4c8")
	b.board("DOG HOUSE", Vector3(cx, 3.1, -0.4), 0.34, "#ffd040", PAL.ink)
	# Cafe tables with umbrellas just in front of the back aisle line.
	for tx in [x0 - 1.2, x1 + 1.2]:
		b.cyl(Vector3(tx, 0.38, -0.6), 0.05, 0.76, "#404448")
		b.cyl(Vector3(tx, 0.77, -0.6), 0.4, 0.04, "#f4f0e6")
		b.cyl(Vector3(tx, 1.4, -0.6), 0.02, 1.3, "#808488")
		b.cone(Vector3(tx, 2.1, -0.6), 0.85, 0.4, PAL.accent)
		for sx3 in [-0.6, 0.6]:
			b.block(tx + sx3, 0.0, -0.6, Vector3(0.35, 0.45, 0.35), "#d6362b")
