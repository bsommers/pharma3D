class_name UiPortrait
extends RefCounted
## Head-and-shoulders portrait badges drawn with CanvasItem primitives (the 2D original cropped the character art;
## the 3D port has no 2D art, so each cast member gets a small toon bust in its signature colours).

const SKIN := Color("#f1c7a1")
# id -> [kind, skin/fur, hair/accent, top]
const LOOKS := {
	"ned": ["human", SKIN, Color("#6b4423"), Color("#f4f4f0")],
	"super-colby": ["cat", Color("#f08a24"), Color("#c8102e"), Color("#c8102e")],
	"cujo": ["dog", Color("#a0703c"), Color("#2a5bd7"), Color("#2a5bd7")],
	"kujo": ["dog", Color("#5a4632"), Color("#222222"), Color("#3a3a3a")],
	"fox": ["fox", Color("#e0642a"), Color("#fff3e0"), Color("#7a3b14")],
	"lady-melanie": ["human", Color("#f3d2b8"), Color("#d8d8e0"), Color("#9b59b6")],
	"sam-wilner": ["human", Color("#d9a47e"), Color("#3a2a1a"), Color("#8a7a5a")],
	"dumb-bunny": ["bunny", Color("#f2f2f2"), Color("#f7a8c0"), Color("#f7a8c0")],
	"pete": ["human", Color("#e8b48c"), Color("#1d1d1d"), Color("#2e7d32")],
	"tripper-dipper": ["human", Color("#e0b090"), Color("#ffb000"), Color("#d81b60")],
	"waste-beast": ["blob", Color("#6d8b3a"), Color("#3d4f1c"), Color("#4a5a2a")],
	"toilet-hat": ["human", SKIN, Color("#ffffff"), Color("#5d6d7e")],
	"fencing-ferret": ["rodent", Color("#c9b08a"), Color("#ffffff"), Color("#eeeeee")],
	"ferret-captain": ["rodent", Color("#b0905e"), Color("#1f3a93"), Color("#1f3a93")],
	"parkway-raccoon": ["raccoon", Color("#8a8a8a"), Color("#2b2b2b"), Color("#5a5a5a")],
	"big-ringtail": ["raccoon", Color("#7a7a7a"), Color("#222222"), Color("#444444")],
	"rat-grunt": ["rodent", Color("#7d6e63"), Color("#f7a8c0"), Color("#4e4e4e")],
}


static func _hash_color(id: String, s := 0.55, v := 0.75) -> Color:
	return Color.from_hsv(float(absi(hash(id)) % 360) / 360.0, s, v)


static func look(id: String) -> Array:
	if LOOKS.has(id):
		return LOOKS[id]
	return ["human", SKIN, _hash_color(id + "h", 0.5, 0.35), _hash_color(id)]


## Draw the bust of `id` into `r` on canvas item `ci`, with a 3 px border.
static func draw(ci: CanvasItem, id: String, r: Rect2, border: Color = UiStyle.GOLD) -> void:
	var lk := look(id)
	var kind: String = lk[0]
	var fur: Color = lk[1]
	var acc: Color = lk[2]
	var top: Color = lk[3]
	# vertical gradient #41578f -> #16264a
	var c0 := Color("#41578f")
	var c1 := UiStyle.NAVY
	ci.draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]),
		PackedColorArray([c0, c0, c1, c1]))
	var s := r.size.x
	var cx := r.position.x + s * 0.5
	var by := r.end.y
	var ink := UiStyle.INK
	var lw := maxf(1.0, s / 40.0)
	# shoulders (clipped to the frame by drawing a half-ellipse polygon that ends at the bottom edge)
	var sh := PackedVector2Array()
	var sw := s * 0.42
	var shh := s * 0.32
	for i in range(0, 17):
		var a := PI + PI * float(i) / 16.0
		sh.append(Vector2(cx + cos(a) * sw, by + sin(a) * shh))
	_poly(ci, sh, top, ink, lw)
	if id == "ned":  # white coat lapels + red tie
		ci.draw_polygon(PackedVector2Array([Vector2(cx - s * 0.08, by - shh + s * 0.04), Vector2(cx + s * 0.08, by - shh + s * 0.04), Vector2(cx, by)]),
			PackedColorArray([Color("#9fd0e8")]))
		ci.draw_polygon(PackedVector2Array([Vector2(cx - s * 0.03, by - shh + s * 0.06), Vector2(cx + s * 0.03, by - shh + s * 0.06), Vector2(cx, by - s * 0.04)]),
			PackedColorArray([UiStyle.RED]))
	elif id == "super-colby":  # cape collar
		ci.draw_rect(Rect2(cx - sw * 0.8, by - shh * 0.75, sw * 1.6, s * 0.06), UiStyle.GOLD)
	var hc := Vector2(cx, r.position.y + s * 0.44)
	var hr := s * (0.22 if kind == "human" else 0.24)
	# ears behind the head
	match kind:
		"cat", "fox":
			for sx in [-1.0, 1.0]:
				_poly(ci, PackedVector2Array([hc + Vector2(sx * hr * 0.95, -hr * 0.2), hc + Vector2(sx * hr * 0.75, -hr * 1.45), hc + Vector2(sx * hr * 0.15, -hr * 0.85)]), fur, ink, lw)
		"dog":
			for sx in [-1.0, 1.0]:
				_ellipse(ci, hc + Vector2(sx * hr * 0.95, hr * 0.05), Vector2(hr * 0.32, hr * 0.6), fur.darkened(0.3), ink, lw)
		"bunny":
			for sx in [-1.0, 1.0]:
				_ellipse(ci, hc + Vector2(sx * hr * 0.4, -hr * 1.35), Vector2(hr * 0.24, hr * 0.75), fur, ink, lw)
				_ellipse(ci, hc + Vector2(sx * hr * 0.4, -hr * 1.35), Vector2(hr * 0.1, hr * 0.5), acc, Color(0, 0, 0, 0), 0)
		"rodent", "raccoon":
			for sx in [-1.0, 1.0]:
				_ellipse(ci, hc + Vector2(sx * hr * 0.8, -hr * 0.8), Vector2(hr * 0.35, hr * 0.35), fur.darkened(0.15), ink, lw)
	# head
	if kind == "blob":
		_ellipse(ci, hc + Vector2(0, hr * 0.2), Vector2(hr * 1.3, hr * 1.1), fur, ink, lw)
	else:
		_ellipse(ci, hc, Vector2(hr, hr * 1.05), fur, ink, lw)
	# hair / masks / muzzles
	match kind:
		"human":
			var hair := PackedVector2Array()
			for i in range(0, 13):
				var a := PI + PI * float(i) / 12.0
				hair.append(hc + Vector2(cos(a) * hr * 1.04, sin(a) * hr * 1.02 - hr * 0.08))
			ci.draw_colored_polygon(hair, acc)
			if id == "toilet-hat":
				ci.draw_rect(Rect2(hc.x - hr * 0.9, hc.y - hr * 1.5, hr * 1.8, hr * 0.6), Color.WHITE)
			if id == "pete":  # ball cap brim
				ci.draw_rect(Rect2(hc.x - hr * 0.2, hc.y - hr * 0.62, hr * 1.4, hr * 0.18), acc)
		"raccoon":
			ci.draw_rect(Rect2(hc.x - hr * 0.85, hc.y - hr * 0.25, hr * 1.7, hr * 0.35), acc)
		"dog", "fox", "rodent", "cat":
			_ellipse(ci, hc + Vector2(0, hr * 0.45), Vector2(hr * 0.5, hr * 0.36), fur.lightened(0.35), Color(0, 0, 0, 0), 0)
			ci.draw_circle(hc + Vector2(0, hr * 0.28), hr * 0.12, ink)
	# eyes
	var ey := hc.y - hr * 0.02
	for sx in [-1.0, 1.0]:
		ci.draw_circle(Vector2(hc.x + sx * hr * 0.38, ey), hr * 0.16, Color.WHITE)
		ci.draw_circle(Vector2(hc.x + sx * hr * 0.38 + hr * 0.04, ey), hr * 0.08, ink)
	if id == "ned":  # glasses
		for sx in [-1.0, 1.0]:
			ci.draw_arc(Vector2(hc.x + sx * hr * 0.38, ey), hr * 0.24, 0, TAU, 16, ink, lw)
		ci.draw_line(Vector2(hc.x - hr * 0.14, ey), Vector2(hc.x + hr * 0.14, ey), ink, lw)
	if kind == "human" or kind == "blob":
		ci.draw_arc(hc + Vector2(0, hr * 0.35), hr * 0.3, 0.3, PI - 0.3, 10, ink, lw)
	ci.draw_rect(r, border, false, 3.0)


static func _ellipse(ci: CanvasItem, c: Vector2, rad: Vector2, fill: Color, line: Color, lw: float) -> void:
	var p := PackedVector2Array()
	for i in range(24):
		var a := TAU * float(i) / 24.0
		p.append(c + Vector2(cos(a) * rad.x, sin(a) * rad.y))
	_poly(ci, p, fill, line, lw)


static func _poly(ci: CanvasItem, p: PackedVector2Array, fill: Color, line: Color, lw: float) -> void:
	ci.draw_colored_polygon(p, fill)
	if lw > 0 and line.a > 0:
		var closed := p.duplicate()
		closed.append(p[0])
		ci.draw_polyline(closed, line, lw, true)
