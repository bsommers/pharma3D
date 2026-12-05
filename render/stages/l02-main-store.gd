# L2 Main store: bulk-buy racking, TV wall in electronics, paper-goods towers, flatbed carts.
extends RefCounted

const C = preload("res://render/stages/_common.gd")
const ID := "l02-main-store"
const PAL := {"wall": "#6d7480", "floor": "#a9a59a", "accent": "#e8782a", "ink": "#1c2540"}


static func build(length_px: float) -> Node3D:
	var L := length_px * C.PX
	var root := C.new_root(ID, length_px, PAL)
	var b = C.Builder.new(root, ID)
	var tv := C.spans_every(L, 8.0, 22.0, 5.4)
	var paper := C.spans_every(L, 19.0, 22.0, 2.7)
	C.shell(b, L, {
		"wall": PAL.wall, "floor": PAL.floor, "accent": PAL.accent,
		"goods": ["#c8a070", "#d8b888", "#e8e0d0", "#3a6ab0", "#c83a2a", "#f0c020", "#b89060"],
		"skip": tv + paper,
		"signs": ["MAMS CLUB", "BULK BUYS", "ELECTRONICS", "PAPER GOODS", "MEMBER MARK-DOWN"], "sign_bg": "#1c2540",
	})
	for s in tv:
		_tv_wall(b, s[0], s[1])
	for s in paper:
		_paper(b, s[0], s[1])
	var x := 4.0
	while x < L:
		C.flatbed(b, x, 0.45, ["#c8a070", "#d8b888"] if int(x) % 2 == 0 else ["#e8e0d0"])
		x += 15.0
	b.finish()
	return root


static func _tv_wall(b, x0: float, x1: float) -> void:
	var cx := (x0 + x1) * 0.5
	var w := x1 - x0
	b.box(Vector3(cx, 2.2, -1.4), Vector3(w, 4.4, 0.3), "#2a2e36")
	var screens := ["#3aa0ff", "#5ad06a", "#ff7a3a", "#c050ff", "#40e0e0", "#ffd040"]
	for row in 3:
		for k in 4:
			var sx := x0 + w * (k + 0.5) / 4.0
			var sy := 0.9 + row * 1.05
			b.box(Vector3(sx, sy, -1.2), Vector3(w / 4.0 - 0.15, 0.85, 0.08), "#101216")
			b.box(Vector3(sx, sy, -1.15), Vector3(w / 4.0 - 0.27, 0.73, 0.02), b.pick(screens), Vector3.ZERO, "glow")
	# Low display table with boxed TVs.
	b.block(cx, 0.0, -0.4, Vector3(w - 0.4, 0.6, 0.7), "#d8d8d8")
	for k in 3:
		b.block(x0 + 0.9 + k * 1.8, 0.6, -0.4, Vector3(1.2, 0.75, 0.15), "#1a1c22")
	b.board("BIG SCREENS", Vector3(cx, 4.0, -1.2), 0.3, PAL.accent, "#ffffff")


static func _paper(b, x0: float, x1: float) -> void:
	var cx := (x0 + x1) * 0.5
	# Towers of shrink-wrapped paper towel packs on pallets.
	for k in 2:
		var px := x0 + 0.7 + k * 1.3
		b.block(px, 0.0, -0.8, Vector3(1.2, 0.14, 1.0), "#a07850")
		var y := 0.14
		for lvl in 5:
			for i in 3:
				for j in 2:
					b.cyl(Vector3(px - 0.4 + i * 0.4, y + 0.3, -1.05 + j * 0.45), 0.18, 0.6, "#f6f6f2")
			b.box(Vector3(px, y + 0.3, -0.55), Vector3(1.15, 0.25, 0.02), "#3a6ab0")
			y += 0.62
	b.board("PAPER GOODS", Vector3(cx, 3.6, -0.3), 0.22, "#ffffff", "#1c2540")
