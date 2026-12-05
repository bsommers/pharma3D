# L12 Bathrooms: tiled walls, stall rows with doors, sink counters with mirrors, hand dryers, wet-floor signs.
extends RefCounted

const C = preload("res://render/stages/_common.gd")
const ID := "l12-bathrooms"
const PAL := {"wall": "#e4eef0", "floor": "#b8cdd2", "accent": "#4a8fa6", "ink": "#18242a"}


static func build(length_px: float) -> Node3D:
	var L := length_px * C.PX
	var root := C.new_root(ID, length_px, PAL)
	var b = C.Builder.new(root, ID)
	C.shell(b, L, {
		"wall": PAL.wall, "floor": PAL.floor, "accent": PAL.accent, "floor_lines": "tile",
		"racking": false, "wall_z": -1.4, "pillar_color": "#9aaab0", "safety_lines": false,
	})
	var x0 := -14.0
	var x1 := L + 14.0
	var mid := (x0 + x1) * 0.5
	# Wall tile grid (grout lines) and a blue tile band.
	for row in 12:
		b.box(Vector3(mid, 0.3 * row + 0.3, -1.38), Vector3(x1 - x0, 0.015, 0.01), "#c4d2d6")
	var x := x0
	while x < x1:
		b.box(Vector3(x, 1.8, -1.38), Vector3(0.015, 3.6, 0.01), "#c4d2d6")
		x += 0.3
	b.box(Vector3(mid, 1.2, -1.37), Vector3(x1 - x0, 0.3, 0.01), PAL.accent)
	x = -12.0
	var seg := 0
	while x < L + 12.0:
		if seg % 2 == 0:
			_stalls(b, x, x + 7.0)
		else:
			_sinks(b, x, x + 7.0)
		x += 7.0
		seg += 1
	var sx := 5.0
	while sx < L:
		b.board("RESTROOMS", Vector3(sx, 3.55, -1.3), 0.28, PAL.accent, "#ffffff")
		_wet_floor(b, sx + 3.0, 0.5)
		sx += 14.0
	b.finish()
	return root


static func _stalls(b, x0: float, x1: float) -> void:
	var n := 5
	var w := (x1 - x0) / n
	for k in n + 1:
		b.block(x0 + k * w, 0.15, -0.75, Vector3(0.04, 1.8, 1.2), "#5a8a9a")
	for k in n:
		var cx := x0 + (k + 0.5) * w
		var open := k == 2
		b.box(Vector3(cx - (0.3 if open else 0.0), 1.05, -0.15 + (0.3 if open else 0.0)), Vector3(w - 0.08, 1.8, 0.04), "#6a9aaa", Vector3(0, 1.1 if open else 0.0, 0))
		b.box(Vector3(cx + w * 0.35, 1.1, -0.12), Vector3(0.05, 0.06, 0.03), "#c0c4c8", Vector3.ZERO, "metal")
		# Toilet glimpse (visible behind the open door).
		b.block(cx, 0.0, -1.0, Vector3(0.38, 0.42, 0.5), "#f8fafa")
		b.block(cx, 0.42, -1.2, Vector3(0.42, 0.4, 0.18), "#f8fafa")
	b.box(Vector3((x0 + x1) * 0.5, 1.98, -0.15), Vector3(x1 - x0, 0.05, 0.05), "#c0c4c8", Vector3.ZERO, "metal")


static func _sinks(b, x0: float, x1: float) -> void:
	var cx := (x0 + x1) * 0.5
	b.block(cx, 0.0, -1.0, Vector3(x1 - x0 - 1.0, 0.85, 0.65), "#d8d0c0")
	b.block(cx, 0.85, -1.0, Vector3(x1 - x0 - 0.9, 0.05, 0.7), "#5a6a70")
	for k in 4:
		var sx := x0 + 1.2 + k * 1.5
		b.cyl(Vector3(sx, 0.86, -0.95), 0.2, 0.04, "#f8fafa")
		b.cyl(Vector3(sx, 1.0, -1.2), 0.02, 0.25, "#c0c4c8", Vector3.ZERO, "metal")
		b.box(Vector3(sx, 1.08, -1.13), Vector3(0.03, 0.03, 0.15), "#c0c4c8", Vector3.ZERO, "metal")
	b.box(Vector3(cx, 1.75, -1.34), Vector3(x1 - x0 - 1.2, 1.0, 0.02), "#a8c8d4", Vector3.ZERO, "metal")
	b.box(Vector3(cx, 1.75, -1.33), Vector3(x1 - x0 - 1.0, 1.1, 0.01), "#c0c4c8")
	# Hand dryer.
	b.box(Vector3(x1 - 0.25, 1.3, -1.25), Vector3(0.3, 0.35, 0.22), "#f4f4f4")


static func _wet_floor(b, x: float, z: float) -> void:
	b.box(Vector3(x, 0.3, z - 0.1), Vector3(0.32, 0.62, 0.02), "#ffd21f", Vector3(-0.25, 0, 0))
	b.box(Vector3(x, 0.3, z + 0.1), Vector3(0.32, 0.62, 0.02), "#ffd21f", Vector3(0.25, 0, 0))
	b.label("CAUTION", Vector3(x, 0.42, z + 0.19), 0.035, "#18242a").rotation.x = -0.25
	b.label("WET", Vector3(x, 0.3, z + 0.19), 0.05, "#18242a").rotation.x = -0.25
