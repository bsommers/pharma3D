# L9 Product demos: pop-up demo booths with banners, AS SEEN ON TV! screens, sample tables with tablecloths.
extends RefCounted

const C = preload("res://render/stages/_common.gd")
const ID := "l09-product-demos"
const PAL := {"wall": "#dfe4ee", "floor": "#b8bcc6", "accent": "#2f7fd8", "ink": "#1a1c2a"}

const BOOTHS := [
	["AS SEEN ON TV!", "#c8102e", "#ffd21f"],
	["AMAZING!", "#2f7fd8", "#ffffff"],
	["FREE SAMPLES", "#30a040", "#ffffff"],
	["DEMO TODAY", "#f08a2a", "#ffffff"],
]


static func build(length_px: float) -> Node3D:
	var L := length_px * C.PX
	var root := C.new_root(ID, length_px, PAL)
	var b = C.Builder.new(root, ID)
	var booths := C.spans_every(L, 4.0, 13.5, 8.1)
	C.shell(b, L, {
		"wall": PAL.wall, "floor": PAL.floor, "accent": PAL.accent,
		"goods": ["#2f7fd8", "#e8e0d0", "#c8102e", "#ffd21f", "#c8a070"],
		"rack": "#1a1c2a", "beam": "#ffd21f", "skip": booths,
		"signs": ["PRODUCT DEMOS"], "sign_bg": PAL.accent,
	})
	var i := 0
	for s in booths:
		_booth(b, s[0], s[1], BOOTHS[i % BOOTHS.size()])
		i += 1
	b.finish()
	return root


static func _booth(b, x0: float, x1: float, spec: Array) -> void:
	var w := x1 - x0
	var cx := (x0 + x1) * 0.5
	var bg = spec[1]
	# Curved pop-up backdrop (segmented) and header.
	for k in 7:
		var a := (k - 3) * 0.16
		b.box(Vector3(cx + (k - 3) * 0.78, 1.6, -1.4 - absf(k - 3) * 0.08), Vector3(0.8, 3.2, 0.06), bg, Vector3(0, -a, 0))
	b.box(Vector3(cx, 3.35, -1.35), Vector3(5.8, 0.4, 0.1), "#1a1c2a")
	b.label(String(spec[0]), Vector3(cx, 3.35, -1.28), 0.22, spec[2])
	# Big demo screen.
	b.box(Vector3(cx, 2.0, -1.2), Vector3(1.8, 1.05, 0.08), "#101216")
	b.box(Vector3(cx, 2.0, -1.15), Vector3(1.66, 0.92, 0.02), b.pick(["#40c8f0", "#ffd040", "#ff6a9a"]), Vector3.ZERO, "glow")
	b.label("WOW!", Vector3(cx, 2.0, -1.13), 0.22, "#1a1c2a")
	# Demo table with tablecloth and samples / blenders.
	b.block(cx, 0.0, -0.45, Vector3(2.4, 0.85, 0.8), "#f4f4f4")
	b.block(cx, 0.0, -0.04, Vector3(2.4, 0.6, 0.02), bg)
	for k in 6:
		b.cyl(Vector3(cx - 0.9 + k * 0.36, 0.9, -0.3), 0.04, 0.08, "#ffffff")
	b.cyl(Vector3(cx + 0.7, 1.05, -0.6), 0.1, 0.35, Color(0.8, 0.95, 1.0, 0.5), Vector3.ZERO, "glass")
	b.block(cx + 0.7, 0.85, -0.6, Vector3(0.24, 0.12, 0.24), "#303438")
	b.block(cx - 0.6, 0.85, -0.6, Vector3(0.5, 0.06, 0.35), "#404448", "metal")
	# Vertical roll-up banners either side.
	for sx in [x0 + 0.4, x1 - 0.4]:
		b.block(sx, 0.0, -0.2, Vector3(0.7, 0.08, 0.25), "#c0c4c8")
		b.box(Vector3(sx, 1.1, -0.2), Vector3(0.65, 2.0, 0.02), bg)
		b.box(Vector3(sx, 1.65, -0.18), Vector3(0.5, 0.5, 0.01), spec[2])
		b.box(Vector3(sx, 0.8, -0.18), Vector3(0.5, 0.06, 0.01), "#ffffff")
		b.box(Vector3(sx, 0.65, -0.18), Vector3(0.4, 0.06, 0.01), "#ffffff")
