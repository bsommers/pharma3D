# L7 Rotisserie: glowing rotisserie ovens with spinning-spit chickens, HOT & READY warmer cases.
extends RefCounted

const C = preload("res://render/stages/_common.gd")
const ID := "l07-rotisserie"
const PAL := {"wall": "#9a5a32", "floor": "#b09a7e", "accent": "#ff7a1a", "ink": "#3a1a0c"}


static func build(length_px: float) -> Node3D:
	var L := length_px * C.PX
	var root := C.new_root(ID, length_px, PAL)
	var b = C.Builder.new(root, ID)
	var ovens := C.spans_every(L, 6.0, 16.0, 8.1)
	C.shell(b, L, {
		"wall": PAL.wall, "floor": PAL.floor, "accent": PAL.accent, "floor_lines": "tile",
		"goods": ["#c8a070", "#e8d0a0", "#ff7a1a", "#f4f0e6"],
		"rack": "#3a1a0c", "beam": PAL.accent, "skip": ovens,
		"signs": ["ROTISSERIE", "HOT & READY", "DELI"], "sign_bg": "#c8102e",
	})
	for s in ovens:
		_ovens(b, s[0], s[1])
	b.finish()
	return root


static func _ovens(b, x0: float, x1: float) -> void:
	var w := x1 - x0
	var cx := (x0 + x1) * 0.5
	b.box(Vector3(cx, 2.1, -1.8), Vector3(w, 4.2, 0.2), "#e8dccc")
	# Two big stainless ovens with glowing windows and spits of chickens.
	for k in 2:
		var ox := x0 + 1.6 + k * 2.6
		b.block(ox, 0.0, -1.15, Vector3(2.2, 2.6, 1.0), "#b8bcc0", "metal")
		b.box(Vector3(ox, 1.45, -0.64), Vector3(1.8, 1.5, 0.02), "#ff9a2a", Vector3.ZERO, "glow")
		for r in 3:
			var sy := 0.95 + r * 0.48
			b.box(Vector3(ox, sy, -0.66), Vector3(1.7, 0.02, 0.02), "#606468")
			for i in 4:
				b.sphere(Vector3(ox - 0.6 + i * 0.4, sy - 0.08, -0.7), 0.13, "#a85a1a", "flat", Vector3(1.2, 0.85, 1.0))
		b.box(Vector3(ox, 2.35, -0.62), Vector3(2.2, 0.25, 0.04), "#303438")
		b.cyl(Vector3(ox, 3.3, -1.2), 0.2, 1.4, "#a0a4a8", Vector3.ZERO, "metal")
	# Heated grab-and-go case in front.
	var hx := x1 - 1.2
	b.block(hx, 0.0, -0.4, Vector3(2.0, 0.9, 0.7), "#3a1a0c")
	b.box(Vector3(hx, 1.2, -0.4), Vector3(2.0, 0.6, 0.6), Color(1.0, 0.7, 0.4, 0.25), Vector3.ZERO, "glass")
	for i in 5:
		b.block(hx - 0.8 + i * 0.4, 0.9, -0.4, Vector3(0.34, 0.06, 0.34), "#f4f0e6")
		b.sphere(Vector3(hx - 0.8 + i * 0.4, 1.02, -0.4), 0.12, "#b8642a", "flat", Vector3(1.2, 0.8, 1.0))
	b.box(Vector3(hx, 1.52, -0.4), Vector3(2.0, 0.04, 0.6), "#ff9a2a", Vector3.ZERO, "glow")
	b.board("HOT & READY", Vector3(cx, 3.05, -1.65), 0.3, "#c8102e", "#ffd040")
