# L10 Christmas tree lot (outdoor, night): asphalt parking lot, fenced tree rows, string lights, snow, store facade.
extends RefCounted

const C = preload("res://render/stages/_common.gd")
const ID := "l10-christmas-trees"
const PAL := {"wall": "#1c2c5c", "floor": "#6a7186", "accent": "#2f9a4a", "ink": "#0c1020"}
const BULBS := ["#ff4040", "#40ff60", "#4080ff", "#ffd040", "#ff80ff"]


static func build(length_px: float) -> Node3D:
	var L := length_px * C.PX
	var root := C.new_root(ID, length_px, PAL)
	root.set_meta("outdoor", true)
	root.set_meta("sky", Color("#141e44"))
	var b = C.Builder.new(root, ID)
	var x0 := -14.0
	var x1 := L + 14.0
	var mid := (x0 + x1) * 0.5
	var span := x1 - x0
	# Asphalt, parking stripes, snow edge.
	b.box(Vector3(mid, -0.1, 4.5), Vector3(span, 0.2, 21.0), PAL.floor)
	var x := x0
	while x < x1:
		b.box(Vector3(x, 0.003, 9.5), Vector3(0.1, 0.006, 5.0), "#e8e8e0")
		x += 2.8
	b.box(Vector3(mid, 0.003, 6.6), Vector3(span, 0.006, 0.1), "#f0d030")
	b.box(Vector3(mid, 0.03, -0.3), Vector3(span, 0.06, 0.5), "#eef4ff")
	# Far store facade with a glowing sign, and the night sky.
	b.box(Vector3(mid, 4.0, -24.0), Vector3(span + 30.0, 8.0, 1.0), "#2a3050")
	b.box(Vector3(mid, 1.3, -23.4), Vector3(span + 30.0, 2.6, 0.1), "#ffe8a0", Vector3.ZERO, "glow")
	b.box(Vector3(mid, 30.0, -40.0), Vector3(span + 120.0, 60.0, 1.0), "#141e44", Vector3.ZERO, "glow")
	var sx := 8.0
	while sx < L + 8.0:
		b.box(Vector3(sx, 6.4, -23.3), Vector3(5.0, 1.2, 0.1), "#2f9a4a", Vector3.ZERO, "glow")
		b.label("MAMS CLUB", Vector3(sx, 6.4, -23.2), 0.55, "#ffffff")
		sx += 24.0
	# Stars.
	for i in 90:
		b.sphere(Vector3(b.rf(x0 - 20, x1 + 20), b.rf(9.0, 24.0), -38.0), b.rf(0.04, 0.12), "#fff8e0", "glow")
	# Chain-link fence along the back of the lane.
	b.box(Vector3(mid, 1.0, -0.8), Vector3(span, 2.0, 0.02), Color(0.7, 0.75, 0.85, 0.25), Vector3.ZERO, "glass")
	b.box(Vector3(mid, 2.0, -0.8), Vector3(span, 0.05, 0.05), "#9098a8", Vector3.ZERO, "metal")
	x = x0
	while x < x1:
		b.cyl(Vector3(x, 1.0, -0.8), 0.04, 2.0, "#9098a8", Vector3.ZERO, "metal")
		x += 2.5
	# Tree rows behind the fence (several depths), and trees leaning on the fence.
	for row in 4:
		var z := -1.8 - row * 1.6
		x = x0 + row * 0.6
		while x < x1:
			_tree(b, Vector3(x + b.rf(-0.3, 0.3), 0, z), b.rf(1.4, 2.6))
			x += b.rf(1.1, 1.7)
	x = x0
	while x < x1:
		_tree(b, Vector3(x, 0.0, -0.55), b.rf(1.2, 1.8), 0.25)
		x += b.rf(2.5, 5.0)
	# String-light poles with bulb catenaries.
	var px := x0
	var prev := Vector3.ZERO
	while px < x1 + 6.0:
		var top := Vector3(px, 3.6, -0.2)
		b.cyl(Vector3(px, 1.8, -0.2), 0.06, 3.6, "#5a4030")
		if px > x0:
			for k in 14:
				var t := (k + 0.5) / 14.0
				var p := prev.lerp(top, t)
				p.y -= sin(t * PI) * 0.8
				b.sphere(p, 0.06, BULBS[k % BULBS.size()], "glow")
		prev = top
		px += 6.0
	# Lot booth and TREES sign.
	var bx := 3.0
	while bx < L:
		b.block(bx, 0.0, -1.6, Vector3(2.0, 2.2, 1.4), "#c8102e")
		b.block(bx, 2.2, -1.6, Vector3(2.3, 0.15, 1.7), "#f4f4f4")
		b.box(Vector3(bx, 1.4, -0.89), Vector3(1.2, 0.6, 0.02), "#ffe8a0", Vector3.ZERO, "glow")
		b.board("TREES  $20", Vector3(bx, 2.9, -1.0), 0.26, "#c8102e", "#ffffff")
		bx += 20.0
	# Snow piles and falling snow.
	for i in int(span / 3.0):
		b.sphere(Vector3(b.rf(x0, x1), 0.0, b.rf(-0.6, 0.0)), b.rf(0.3, 0.6), "#f4f8ff", "flat", Vector3(1.6, 0.6, 1.0))
	for i in int(span * 4):
		b.sphere(Vector3(b.rf(x0, x1), b.rf(0.3, 7.0), b.rf(-6.0, 8.0)), 0.025, "#ffffff", "glow")
	# Light poles (foreground) instead of warehouse pillars.
	C.pillars(root, L, Color("#5a6070"))
	b.finish()
	return root


static func _tree(b, p: Vector3, h: float, lean := 0.0) -> void:
	var g := Color("#1f6a3a").lerp(Color("#2f9a4a"), b.rf(0.0, 1.0))
	b.cyl(p + Vector3(0, 0.15, 0), 0.07, 0.3, "#5a3a20")
	for k in 3:
		var hh := h * (0.5 - k * 0.1)
		b.cone(p + Vector3(0, 0.25 + h * 0.25 * k + hh * 0.5, 0), h * (0.32 - k * 0.07), hh, g, Vector3(lean, 0, 0))
	b.cone(p + Vector3(0, 0.25 + h * 0.62, 0.0), h * 0.12, h * 0.12, "#f4f8ff", Vector3(lean, 0, 0))
