# L6 Customer service: long service desk with RETURNS / MEMBERSHIP / COMPLAINTS windows, NOW SERVING display, queues.
extends RefCounted

const C = preload("res://render/stages/_common.gd")
const ID := "l06-customer-service"
const PAL := {"wall": "#d8cfba", "floor": "#b7b0a2", "accent": "#2f5fa8", "ink": "#1d2a44"}


static func build(length_px: float) -> Node3D:
	var L := length_px * C.PX
	var root := C.new_root(ID, length_px, PAL)
	var b = C.Builder.new(root, ID)
	var desks := C.spans_every(L, 5.0, 19.0, 10.8)
	C.shell(b, L, {
		"wall": PAL.wall, "floor": PAL.floor, "accent": PAL.accent, "floor_lines": "tile",
		"goods": ["#c8a070", "#d8b888", "#e8e0d0", "#2f5fa8", "#b89060"],
		"rack": "#1d2a44", "beam": "#e8782a", "skip": desks,
		"signs": ["RETURNS", "MEMBERSHIP", "GIFT CARDS"], "sign_bg": PAL.accent,
	})
	var n := 0
	for s in desks:
		_desk(b, s[0], s[1], n)
		n += 1
	b.finish()
	return root


static func _desk(b, x0: float, x1: float, n: int) -> void:
	var w := x1 - x0
	var cx := (x0 + x1) * 0.5
	b.box(Vector3(cx, 2.1, -1.7), Vector3(w, 4.2, 0.2), "#ece4d0")
	b.box(Vector3(cx, 0.5, -1.58), Vector3(w, 1.0, 0.04), PAL.accent)
	# Desk run.
	b.block(cx, 0.0, -0.35, Vector3(w, 1.1, 0.65), "#f4f0e6")
	b.block(cx, 0.0, -0.02, Vector3(w, 1.1, 0.02), PAL.accent)
	b.block(cx, 1.1, -0.35, Vector3(w + 0.1, 0.06, 0.75), "#5a5048")
	var titles := ["RETURNS", "MEMBERSHIP", "COMPLAINTS"]
	for k in 3:
		var wx := x0 + w * (k + 0.5) / 3.0
		b.block(wx, 1.16, -0.45, Vector3(0.45, 0.32, 0.06), "#202428")
		b.box(Vector3(wx, 1.33, -0.41), Vector3(0.38, 0.24, 0.01), "#9ad8ff", Vector3.ZERO, "glow")
		b.block(wx + 0.5, 1.16, -0.4, Vector3(0.3, 0.1, 0.25), "#303438")
		b.board(titles[k], Vector3(wx, 2.45, -0.55), 0.2, PAL.accent, "#ffffff", w / 3.0 - 0.3)
		C.stanchions(b, wx - 1.2, wx + 1.2, 0.6, PAL.accent)
		b.cyl(Vector3(wx, 2.95, -0.55), 0.012, 0.8, "#444a50")
	# NOW SERVING display.
	b.box(Vector3(cx, 3.6, -1.55), Vector3(2.4, 0.6, 0.1), "#101216")
	b.label("NOW SERVING %d" % (17 + n * 6), Vector3(cx, 3.6, -1.49), 0.2, "#ff4a2a")
	# Return carts piled with goods beside the desk.
	C.flatbed(b, x1 + 0.9, -0.6, ["#c8a070", "#e8e0d0", "#2f5fa8"])
