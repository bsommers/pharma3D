# L13 Loading docks: dock doors with trailers, bumpers and levelers, pallet stacks, forklift lane, and Pete's
# hijacked MAMS RX EXPRESS truck at the end of the lane.
extends RefCounted

const C = preload("res://render/stages/_common.gd")
const ID := "l13-loading-docks"
const PAL := {"wall": "#9aa0ac", "floor": "#7c808a", "accent": "#d8b020", "ink": "#16181e"}


static func build(length_px: float) -> Node3D:
	var L := length_px * C.PX
	var root := C.new_root(ID, length_px, PAL)
	var b = C.Builder.new(root, ID)
	var docks := C.spans_every(L, 3.0, 9.0, 5.4)
	C.shell(b, L, {
		"wall": PAL.wall, "floor": PAL.floor, "accent": PAL.accent,
		"goods": ["#c8a070", "#d8b888", "#b89060", "#e8e0d0", "#3a6ab0"],
		"rack": "#2c5aa0", "beam": "#e8742a", "skip": docks,
		"signs": ["RECEIVING", "SHIPPING", "DOCK AREA"], "sign_bg": "#16181e", "sign_fg": PAL.accent,
	})
	var n := 1
	for s in docks:
		if s[1] < L - 4.0:
			_dock(b, s[0], s[1], n)
		n += 1
	# Forklift lane: chevrons along the front of the lane.
	var x := -12.0
	while x < L + 12.0:
		b.box(Vector3(x, 0.004, 5.8), Vector3(0.6, 0.006, 0.12), PAL.accent, Vector3(0, 0.6, 0))
		b.box(Vector3(x + 0.0, 0.004, 5.4), Vector3(0.6, 0.006, 0.12), PAL.accent, Vector3(0, -0.6, 0))
		x += 1.6
	_truck(b, L)
	b.finish()
	return root


static func _dock(b, x0: float, x1: float, n: int) -> void:
	var cx := (x0 + x1) * 0.5
	var w := x1 - x0
	# Dock door opening with a trailer backed in, roll-up door partly open.
	b.box(Vector3(cx, 2.6, -2.45), Vector3(w, 5.2, 0.3), "#7a808c")
	b.box(Vector3(cx, 1.6, -2.25), Vector3(3.0, 3.0, 0.05), "#20242c")
	b.box(Vector3(cx, 1.4, -2.2), Vector3(2.5, 2.4, 0.05), "#e8eaee")          # trailer back
	b.box(Vector3(cx, 0.4, -2.18), Vector3(2.4, 0.8, 0.02), "#c8ccd2")
	for k in 4:
		b.box(Vector3(cx, 2.65 + k * 0.12, -2.15), Vector3(3.1, 0.1, 0.06), "#c8ccd2")
	# Yellow/black bumpers and leveler plate.
	for sx in [-1.65, 1.65]:
		b.block(cx + sx, 0.0, -2.05, Vector3(0.3, 0.5, 0.3), "#16181e")
		for k in 6:
			b.box(Vector3(cx + sx, 2.0 + k * 0.4, -2.2), Vector3(0.25, 0.2, 0.04), PAL.accent if k % 2 == 0 else "#16181e")
	b.block(cx, 0.0, -1.5, Vector3(3.0, 0.04, 1.2), "#8a8e96", "metal")
	b.board("DOCK %d" % n, Vector3(cx, 3.6, -2.25), 0.28, PAL.accent, "#16181e")
	b.box(Vector3(cx + 1.9, 3.0, -2.25), Vector3(0.18, 0.18, 0.04), "#40ff60" if n % 2 == 0 else "#ff4040", Vector3.ZERO, "glow")
	# Pallet stacks staged in front.
	for k in 2:
		var px := x0 + 0.8 + k * (w - 1.6)
		b.block(px, 0.0, -0.6, Vector3(1.1, 0.14, 1.0), "#a07850")
		var h: float = b.rf(0.6, 1.5)
		b.block(px, 0.14, -0.6, Vector3(1.0, h, 0.9), b.pick(["#c8a070", "#d8b888", "#3a6ab0"]))
		b.box(Vector3(px, 0.14 + h * 0.5, -0.6), Vector3(1.04, h, 0.94), Color(0.9, 0.95, 1.0, 0.25), Vector3.ZERO, "glass")


## Pete's hijacked truck at the lane end: box truck parked across the back, cab toward +X.
static func _truck(b, L: float) -> void:
	var tx := L - 3.5
	var z := -1.4
	b.block(tx, 0.55, z, Vector3(5.2, 2.6, 2.3), "#f4f4f4")                    # box
	b.box(Vector3(tx, 1.9, z + 1.16), Vector3(5.0, 0.7, 0.02), "#c8102e")
	b.label("MAMS RX EXPRESS", Vector3(tx, 1.9, z + 1.18), 0.28, "#ffffff")
	b.box(Vector3(tx - 1.8, 1.2, z + 1.16), Vector3(0.6, 0.6, 0.02), "#2a6ad8")
	b.label("Rx", Vector3(tx - 1.8, 1.2, z + 1.18), 0.25, "#ffffff")
	b.block(tx + 3.4, 0.55, z, Vector3(1.6, 1.9, 2.2), "#c8102e")              # cab
	b.box(Vector3(tx + 3.6, 2.05, z + 1.11), Vector3(1.0, 0.6, 0.02), "#a8d8f0", Vector3.ZERO, "metal")
	b.box(Vector3(tx + 4.21, 1.95, z), Vector3(0.02, 0.6, 1.8), "#a8d8f0", Vector3.ZERO, "metal")
	b.block(tx + 4.25, 0.55, z, Vector3(0.1, 0.5, 2.2), "#c0c4c8", "metal")
	b.box(Vector3(tx + 4.3, 0.95, z + 0.85), Vector3(0.04, 0.2, 0.3), "#fff8c0", Vector3.ZERO, "glow")
	b.box(Vector3(tx + 4.3, 0.95, z - 0.85), Vector3(0.04, 0.2, 0.3), "#fff8c0", Vector3.ZERO, "glow")
	b.block(tx + 0.5, 0.3, z, Vector3(8.0, 0.3, 1.8), "#30343a")
	for wx in [tx - 1.8, tx + 0.2, tx + 3.4]:
		for wz in [z + 1.0, z - 1.0]:
			b.cyl(Vector3(wx, 0.42, wz), 0.42, 0.3, "#1c1c22", Vector3(PI * 0.5, 0, 0))
			b.cyl(Vector3(wx, 0.42, wz + (0.16 if wz > z else -0.16)), 0.2, 0.02, "#a0a4a8", Vector3(PI * 0.5, 0, 0), "metal")
