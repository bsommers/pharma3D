# L1 The Pharmacy Counter: teal pharmacy, PICK UP / DROP OFF windows, Rx bins, flu-shot corner.
extends RefCounted

const C = preload("res://render/stages/_common.gd")
const ID := "l01-pharmacy"
const PAL := {"wall": "#cfe6e2", "floor": "#bfc6c4", "accent": "#1f9d8b", "ink": "#103a36"}


static func build(length_px: float) -> Node3D:
	var L := length_px * C.PX
	var root := C.new_root(ID, length_px, PAL)
	var b = C.Builder.new(root, ID)
	var spans := C.spans_every(L, 5.0, 17.0, 7.0)
	C.shell(b, L, {
		"wall": PAL.wall, "floor": PAL.floor, "accent": PAL.accent, "floor_lines": "tile",
		"goods": ["#f4f4f4", "#e8f4f2", "#7fd0c4", "#f0a0b0", "#ffd86a", "#b8d8f0"],
		"rack": "#1f6d64", "beam": "#f0a030", "skip": spans,
		"signs": ["COUGH & COLD", "FLU SHOTS", "VITAMINS", "FIRST AID"], "sign_bg": PAL.accent,
	})
	var i := 0
	for s in spans:
		_counter(b, s[0], s[1], i)
		i += 1
	b.finish()
	return root


static func _counter(b, x0: float, x1: float, i: int) -> void:
	var w := x1 - x0
	var cx := (x0 + x1) * 0.5
	# Back shelving wall full of white Rx bins.
	b.box(Vector3(cx, 1.6, -1.7), Vector3(w, 3.2, 0.4), "#e8f2f0")
	for row in 6:
		var y := 0.35 + row * 0.42
		b.box(Vector3(cx, y - 0.04, -1.45), Vector3(w - 0.2, 0.03, 0.3), "#9ab8b4")
		var x := x0 + 0.3
		while x < x1 - 0.3:
			b.block(x, y - 0.02, -1.45, Vector3(0.3, 0.22, 0.26), b.pick(["#ffffff", "#ffffff", "#7fd0c4", "#f4e070", "#f0a0b0"]))
			x += 0.36
	# Hanging Rx bags behind the counter.
	var bx := x0 + 0.6
	while bx < x1 - 0.5:
		b.box(Vector3(bx, 1.55, -0.95), Vector3(0.22, 0.3, 0.1), "#f6f6f6")
		b.box(Vector3(bx, 1.66, -0.89), Vector3(0.22, 0.07, 0.02), "#c8102e")
		bx += 0.45
	b.box(Vector3(cx, 1.78, -0.95), Vector3(w - 0.6, 0.02, 0.02), "#888")
	# Counter, countertop, kick plate.
	b.block(cx, 0.0, -0.25, Vector3(w, 1.05, 0.6), PAL.accent)
	b.block(cx, 0.0, 0.03, Vector3(w, 0.12, 0.05), "#0f5a52")
	b.block(cx, 1.05, -0.25, Vector3(w + 0.1, 0.06, 0.72), "#f2f4f2")
	# Glass partitions + register screens.
	for k in 3:
		var px := x0 + 0.3 + k * (w - 0.6) * 0.5
		b.box(Vector3(px, 1.55, -0.3), Vector3(0.05, 0.95, 0.5), "#e8e8e8")
	for k in 2:
		var mx := x0 + w * (0.25 + 0.5 * k)
		b.box(Vector3(mx, 1.75, -0.32), Vector3(w * 0.45, 0.9, 0.02), Color(0.75, 0.92, 0.95, 0.25), Vector3.ZERO, "glass")
		b.block(mx + 0.4, 1.11, -0.35, Vector3(0.36, 0.26, 0.05), "#202428")
		b.box(Vector3(mx + 0.4, 1.25, -0.32), Vector3(0.3, 0.18, 0.01), "#7fe8ff", Vector3.ZERO, "glow")
	# Header soffit with window signs.
	b.box(Vector3(cx, 2.55, -0.35), Vector3(w, 0.55, 0.5), "#f4f8f6")
	b.box(Vector3(cx, 2.27, -0.1), Vector3(w, 0.05, 0.02), PAL.accent)
	b.board("PICK UP", Vector3(x0 + w * 0.25, 2.55, -0.05), 0.2, "#1f9d8b", "#ffffff", 0.0, false)
	b.board("DROP OFF", Vector3(x0 + w * 0.75, 2.55, -0.05), 0.2, "#1f9d8b", "#ffffff", 0.0, false)
	b.board("Mams Pharmacy", Vector3(cx, 3.45, -0.5), 0.34, "#ffffff", PAL.ink, w * 0.7)
	b.box(Vector3(cx + w * 0.36 + 0.2, 3.45, -0.48), Vector3(0.5, 0.5, 0.06), "#c8102e")
	b.label("Rx", Vector3(cx + w * 0.36 + 0.2, 3.45, -0.44), 0.26, "#ffffff")
	# Queue stanchions in front of the counter, plus a flu-shot chair every other counter.
	C.stanchions(b, x0 + 0.5, x0 + 2.6, 0.55, PAL.accent)
	if i % 2 == 0:
		b.block(x1 - 0.9, 0.0, 0.55, Vector3(0.6, 0.45, 0.55), "#3a6a8a")
		b.block(x1 - 0.9, 0.45, 0.3, Vector3(0.6, 0.6, 0.1), "#3a6a8a")
		b.cyl(Vector3(x1 - 0.4, 0.6, 0.5), 0.03, 1.2, "#c0c4c8")
		b.board("FLU SHOTS", Vector3(x1 - 0.4, 1.35, 0.5), 0.12, "#ffffff", "#c8102e")
