# L11 Break rooms: back-of-house wall with lockers, vending machines (SNAX), break tables, TEAMWORK posters.
extends RefCounted

const C = preload("res://render/stages/_common.gd")
const ID := "l11-breakrooms"
const PAL := {"wall": "#cfd8c4", "floor": "#a8a28c", "accent": "#b41e2c", "ink": "#1e2420"}


static func build(length_px: float) -> Node3D:
	var L := length_px * C.PX
	var root := C.new_root(ID, length_px, PAL)
	var b = C.Builder.new(root, ID)
	C.shell(b, L, {
		"wall": PAL.wall, "floor": PAL.floor, "accent": PAL.accent, "floor_lines": "tile",
		"racking": false, "wall_z": -1.2, "pillar_color": "#8a9080",
	})
	var x := -12.0
	var seg := 0
	while x < L + 12.0:
		match seg % 3:
			0: _lockers(b, x, x + 6.0)
			1: _vending(b, x, x + 6.0)
			2: _tables(b, x, x + 6.0)
		x += 6.0
		seg += 1
	# Room signs and posters along the wall.
	var sx := 4.0
	var i := 0
	while sx < L:
		var t: String = ["BREAK ROOM", "TEAMWORK", "SAFETY FIRST"][i % 3]
		b.board(t, Vector3(sx, 3.3, -1.1), 0.26, PAL.accent if i % 3 == 0 else "#2a6ad8", "#ffffff")
		sx += 11.0
		i += 1
	b.finish()
	return root


static func _lockers(b, x0: float, x1: float) -> void:
	var x := x0 + 0.3
	while x < x1 - 0.3:
		b.block(x + 0.22, 0.0, -0.95, Vector3(0.42, 2.0, 0.45), "#5a7a6a")
		b.box(Vector3(x + 0.22, 1.0, -0.72), Vector3(0.38, 1.9, 0.01), "#6a8c7a")
		for k in 3:
			b.box(Vector3(x + 0.22, 1.7 + k * 0.06, -0.715), Vector3(0.22, 0.025, 0.01), "#2a3a32")
		b.box(Vector3(x + 0.36, 1.05, -0.71), Vector3(0.03, 0.15, 0.02), "#c0c4c8", Vector3.ZERO, "metal")
		x += 0.44
	# Bench.
	b.block((x0 + x1) * 0.5, 0.0, -0.3, Vector3(x1 - x0 - 1.0, 0.45, 0.35), "#a07850")


static func _vending(b, x0: float, x1: float) -> void:
	var cols := ["#b41e2c", "#2a6ad8", "#30a040"]
	for k in 3:
		var vx := x0 + 1.0 + k * 1.3
		b.block(vx, 0.0, -0.75, Vector3(1.0, 1.9, 0.8), cols[k])
		b.box(Vector3(vx - 0.12, 1.15, -0.34), Vector3(0.62, 1.2, 0.02), "#e8f8ff", Vector3.ZERO, "glow")
		for r in 4:
			for c in 3:
				b.box(Vector3(vx - 0.32 + c * 0.2, 0.7 + r * 0.28, -0.33), Vector3(0.14, 0.18, 0.01),
					b.pick(["#ffd040", "#ff6a3a", "#8a4a20", "#40c8f0", "#f4f4f4"]))
		b.box(Vector3(vx + 0.36, 1.2, -0.34), Vector3(0.16, 0.4, 0.02), "#202428")
		b.box(Vector3(vx - 0.12, 0.3, -0.34), Vector3(0.6, 0.18, 0.02), "#101216")
	b.board("SNAX", Vector3(x0 + 2.3, 2.35, -1.0), 0.24, "#ffd040", "#b41e2c")
	# Microwave counter.
	b.block(x1 - 0.7, 0.0, -0.85, Vector3(1.0, 0.9, 0.55), "#d8d0c0")
	b.block(x1 - 0.7, 0.9, -0.85, Vector3(0.55, 0.32, 0.4), "#f4f4f4")
	b.box(Vector3(x1 - 0.78, 1.06, -0.64), Vector3(0.3, 0.2, 0.01), "#202428")


static func _tables(b, x0: float, x1: float) -> void:
	for k in 2:
		var tx := x0 + 1.5 + k * 3.0
		b.block(tx, 0.72, -0.4, Vector3(1.6, 0.05, 0.7), "#e8e4dc")
		for sx in [-0.7, 0.7]:
			b.block(tx + sx, 0.0, -0.4, Vector3(0.05, 0.72, 0.6), "#404448")
		for sx in [-0.45, 0.45]:
			b.block(tx + sx, 0.0, -0.95, Vector3(0.42, 0.45, 0.4), "#2a6ad8")
			b.block(tx + sx, 0.45, -1.1, Vector3(0.42, 0.45, 0.06), "#2a6ad8")
		b.cyl(Vector3(tx - 0.3, 0.8, -0.4), 0.04, 0.1, "#f4f4f4")
	# Bulletin board and clock.
	b.box(Vector3(x0 + 3.0, 1.9, -1.08), Vector3(1.6, 0.9, 0.04), "#b08a5a")
	for k in 5:
		b.box(Vector3(x0 + 2.5 + (k % 3) * 0.45, 1.75 + (k / 3) * 0.35, -1.05), Vector3(0.3, 0.25, 0.01), b.pick(["#f4f4f4", "#ffd040", "#f4b6c8", "#a8d8ff"]), Vector3(0, 0, b.rf(-0.15, 0.15)))
	b.cyl(Vector3(x0 + 4.6, 2.6, -1.07), 0.2, 0.04, "#f4f4f4", Vector3(PI * 0.5, 0, 0))
