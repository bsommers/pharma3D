# L4 Tire shop: service bays with roll-up doors and lifts, tire racking, oil drums, TIRE CENTER signs.
extends RefCounted

const C = preload("res://render/stages/_common.gd")
const ID := "l04-tire-shop"
const PAL := {"wall": "#4b4f58", "floor": "#8a8a86", "accent": "#f2c200", "ink": "#16171b"}


static func build(length_px: float) -> Node3D:
	var L := length_px * C.PX
	var root := C.new_root(ID, length_px, PAL)
	var b = C.Builder.new(root, ID)
	var bays := C.spans_every(L, 5.0, 14.0, 5.4)
	var tires := C.spans_every(L, 12.0, 14.0, 5.4)
	C.shell(b, L, {
		"wall": PAL.wall, "floor": PAL.floor, "accent": PAL.accent,
		"goods": ["#2a2a30", "#3a3a44", "#c8a070", "#f2c200"],
		"rack": "#2a2e36", "beam": PAL.accent, "skip": bays + tires,
		"signs": ["TIRE CENTER", "OIL & LUBE", "FREE ROTATION"], "sign_bg": "#16171b", "sign_fg": PAL.accent,
	})
	var n := 1
	for s in bays:
		_bay(b, s[0], s[1], n)
		n += 1
	for s in tires:
		_tire_rack(b, s[0], s[1])
	b.finish()
	return root


static func _bay(b, x0: float, x1: float, n: int) -> void:
	var w := x1 - x0
	var cx := (x0 + x1) * 0.5
	# Door frame and half-open roll-up door.
	b.box(Vector3(cx, 2.3, -2.3), Vector3(w, 4.6, 0.3), "#3a3e46")
	b.box(Vector3(cx, 1.3, -2.1), Vector3(w - 0.8, 2.6, 0.05), "#7a8a9a")   # outside glimpse
	for k in 6:
		b.box(Vector3(cx, 2.75 + k * 0.25, -2.05), Vector3(w - 0.8, 0.22, 0.06), "#c8ccd0")
	for k in 9:
		b.box(Vector3(x0 + 0.4 + k * (w - 0.8) / 8.0, 0.05, -1.2), Vector3(0.15, 0.06, 1.5), "#16171b" if k % 2 == 0 else PAL.accent)
	# Two-post lift.
	for sx in [x0 + 0.9, x1 - 0.9]:
		b.block(sx, 0.0, -1.0, Vector3(0.3, 3.2, 0.3), "#c8102e")
		b.box(Vector3(sx + (0.5 if sx < cx else -0.5), 1.2, -1.0), Vector3(0.8, 0.08, 0.12), "#303438")
	b.box(Vector3(cx, 3.25, -1.0), Vector3(w - 1.6, 0.12, 0.2), "#c8102e")
	b.board("BAY %d" % n, Vector3(cx, 3.85, -2.1), 0.3, PAL.accent, "#16171b")
	# Tool chest + oil drums.
	b.block(x1 - 0.5, 0.0, -0.3, Vector3(0.6, 1.0, 0.45), "#c8102e")
	for k in 4:
		b.box(Vector3(x1 - 0.5, 0.2 + k * 0.22, -0.07), Vector3(0.55, 0.02, 0.02), "#808488")
	for k in 2:
		b.cyl(Vector3(x0 + 0.4 + k * 0.62, 0.45, -0.35), 0.29, 0.9, "#2a6ad8" if k == 0 else "#30a040")


static func _tire_rack(b, x0: float, x1: float) -> void:
	var cx := (x0 + x1) * 0.5
	var w := x1 - x0
	for ux in [x0, cx, x1]:
		for uz in [-0.35, -1.45]:
			b.box(Vector3(ux, 2.4, uz), Vector3(0.09, 4.8, 0.09), "#2a2e36")
	for y in [0.2, 1.4, 2.6, 3.8]:
		b.box(Vector3(cx, y, -0.35), Vector3(w, 0.1, 0.07), PAL.accent)
		b.box(Vector3(cx, y, -1.45), Vector3(w, 0.1, 0.07), PAL.accent)
		# Tires stand upright facing the camera.
		var x := x0 + 0.35
		while x < x1 - 0.3:
			b.torus(Vector3(x, y + 0.42, -0.9), 0.38, "#1c1c22", Vector3(PI * 0.5, 0, 0), 0.9)
			x += 0.34
	b.board("ALL-SEASON", Vector3(cx, 4.6, -0.35), 0.22, "#16171b", PAL.accent)
	# A floor stack of tires in front.
	for k in 4:
		b.torus(Vector3(x1 - 0.6, 0.11 + k * 0.2, -0.05), 0.36, "#1c1c22")
