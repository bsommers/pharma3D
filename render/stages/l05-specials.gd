# L5 Specials: purple clearance aisle, MARK-DOWN starbursts, pool floats, garden gnomes, bargain bins.
extends RefCounted

const C = preload("res://render/stages/_common.gd")
const ID := "l05-specials"
const PAL := {"wall": "#7a2a7a", "floor": "#a79aa8", "accent": "#ffd21f", "ink": "#2a0f2a"}


static func build(length_px: float) -> Node3D:
	var L := length_px * C.PX
	var root := C.new_root(ID, length_px, PAL)
	var b = C.Builder.new(root, ID)
	var floats := C.spans_every(L, 7.0, 20.0, 5.4)
	var gnomes := C.spans_every(L, 17.0, 20.0, 2.7)
	C.shell(b, L, {
		"wall": PAL.wall, "floor": PAL.floor, "accent": PAL.accent,
		"goods": ["#ff5a8a", "#40c8f0", "#ffd21f", "#8ae04a", "#f08a2a", "#c050ff"],
		"rack": "#4a1a4a", "beam": PAL.accent, "skip": floats + gnomes,
		"signs": ["CLEARANCE", "THIS WEEK ONLY", "WHILE SUPPLIES LAST", "MARK-DOWN"], "sign_bg": "#ffd21f", "sign_fg": "#2a0f2a",
	})
	for s in floats:
		_floats(b, s[0], s[1])
	for s in gnomes:
		_gnomes(b, s[0], s[1])
	# Bargain bins along the back aisle line, with starburst price tags.
	var x := 3.0
	while x < L:
		_bin(b, x)
		x += 9.0
	b.finish()
	return root


static func _floats(b, x0: float, x1: float) -> void:
	var cx := (x0 + x1) * 0.5
	b.box(Vector3(cx, 2.0, -1.6), Vector3(x1 - x0, 4.0, 0.2), "#5a1a5a")
	# Pegboard with hanging pool rings and inflatable balls.
	var cols := ["#ff5a8a", "#40c8f0", "#ffd21f", "#8ae04a", "#f08a2a"]
	for row in 3:
		var x := x0 + 0.5
		while x < x1 - 0.4:
			b.torus(Vector3(x, 0.8 + row * 1.15, -1.3), 0.4, b.pick(cols), Vector3(PI * 0.5, 0, 0), 1.3)
			x += 0.9
	for k in 4:
		b.sphere(Vector3(x0 + 0.8 + k * 1.3, 0.35, -0.6), 0.35, b.pick(cols))
	b.board("POOL FLOATS", Vector3(cx, 4.2, -1.4), 0.28, "#40c8f0", "#ffffff")


static func _gnomes(b, x0: float, x1: float) -> void:
	var cx := (x0 + x1) * 0.5
	for tier in 3:
		var y := tier * 0.45
		var z := -1.3 + tier * 0.35
		b.block(cx, 0.0, z, Vector3(x1 - x0, y + 0.4, 0.35), "#6a3a20")
		var x := x0 + 0.35
		while x < x1 - 0.3:
			_gnome(b, Vector3(x, y + 0.4, z), b.pick(["#c8102e", "#2a6ad8", "#30a040"]))
			x += 0.5
	b.board("GNOMES", Vector3(cx, 2.6, -1.0), 0.26, "#30a040", "#ffffff")


static func _gnome(b, p: Vector3, hat) -> void:
	b.cyl(p + Vector3(0, 0.12, 0), 0.1, 0.24, "#3a6ab0")
	b.sphere(p + Vector3(0, 0.27, 0.02), 0.075, "#f0c8a0")
	b.cone(p + Vector3(0, 0.27, 0.0), 0.11, 0.18, "#f4f4f4", Vector3(0.2, 0, 0))
	b.cone(p + Vector3(0, 0.42, 0), 0.09, 0.24, hat)


static func _bin(b, x: float) -> void:
	b.block(x, 0.0, -0.05, Vector3(1.4, 0.75, 0.9), "#f4f4f4")
	b.block(x, 0.0, -0.05, Vector3(1.46, 0.12, 0.96), "#c8102e")
	for k in 9:
		b.box(Vector3(x - 0.5 + (k % 3) * 0.5, 0.8, -0.3 + (k / 3) * 0.25), Vector3(0.32, 0.18, 0.2),
			b.pick(["#ff5a8a", "#40c8f0", "#ffd21f", "#8ae04a"]), Vector3(0, b.rf(-0.6, 0.6), b.rf(-0.3, 0.3)))
	# Starburst tag on a pole.
	b.cyl(Vector3(x + 0.55, 1.1, 0.3), 0.015, 0.8, "#808488")
	for k in 3:
		b.box(Vector3(x + 0.55, 1.6, 0.3), Vector3(0.45, 0.45, 0.02), "#ffd21f", Vector3(0, 0, k * PI / 6.0))
	b.label("$1", Vector3(x + 0.55, 1.6, 0.33), 0.14, "#c8102e")
