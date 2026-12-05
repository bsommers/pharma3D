extends RefCounted
## Shopper / patient / boss builders (clubpharmacy ARCHITECTURE §5; specs from src/art/chars/shoppers/{regulars,bosses}.js).
## build(r, id, variant) fills a fresh cast_index.gd CastRig and returns true, or false for an id it does not own.

const IDS := ["cart-rammer", "sample-hog", "coupon-clipper", "bulk-buyer", "impatient-patient", "coughing-patient", "crutch-swinger",
	"lug-nut-larry", "flour-flinger", "wreath-hurler", "break-bob", "demo-dan", "pallet-jockey",
	"line-cutter-lou", "combo-king", "sample-hog-supreme", "return-ranter", "cake-colossus", "lunch-thief"]

## Body specs for CastRig.human(): heights are the 2D px values x 0.01 m.
const SPECS := {
	"cart-rammer": {h = 1.68, skin = "#e0ac82", hairC = "#3a2a1a", shirt = "#2f6fb5", pants = "#6a7a50", stache = "#3a2a1a", brows = "#3a2a1a"},
	"sample-hog": {h = 1.5, w = 1.45, belly = 1.0, skin = "#f0c8a0", hairC = "#7a4a22", shirt = "#f2c230", pants = "#5a4a7a", cheeks = true,
		brows = "#7a4a22"},
	"coupon-clipper": {h = 1.48, w = 0.95, skin = "#f1cfae", hair = "bun", hairC = "#c9c9cf", shirt = "#8a4fa8", pants = "#3f6d6a",
		glasses = true, shoe = "#6a4a3a", brows = "#9a9aa0", browTilt = -8.0},
	"bulk-buyer": {h = 1.76, w = 1.4, belly = 1.0, skin = "#b9825c", hair = "bald", sides = true, hairC = "#2a1a10", shirt = "#3aa07a",
		pants = "#3a3f55", stache = "#2a1a10", brows = "#2a1a10"},
	"impatient-patient": {h = 1.68, w = 0.85, skin = "#e9c3a0", hair = "tuft", hairC = "#6a4a2a", shirt = "#9bc9e6", gown = "#9bc9e6",
		pants = "#e8e8f0", shoe = "#d8cfc0", brows = "#6a4a2a", browTilt = 22.0},
	"coughing-patient": {h = 1.6, w = 1.05, skin = "#eac7a4", hair = "curly", hairC = "#8a8a90", shirt = "#7a62b8", sleeve = "long",
		pants = "#5a5470", shoe = "#aa9988", nose = "#e04a4a"},
	"crutch-swinger": {h = 1.65, skin = "#d9a47a", hairC = "#222222", shirt = "#e8e2d0", gown = "#e8e2d0", pants = "#4a5a78",
		brows = "#222222"},
	"lug-nut-larry": {h = 1.7, w = 1.15, skin = "#e0b48c", hairC = "#3a2a1a", shirt = "#3a6ea5", pants = "#3a6ea5", shoe = "#5a4a3a",
		beard = "#4a3626", sleeve = "long", brows = "#4a3626"},
	"flour-flinger": {h = 1.6, w = 1.15, skin = "#f0cba8", hairC = "#6a4a2a", shirt = "#fafafa", pants = "#3a3a3a", stache = "#c8a070",
		cheeks = true, brows = "#6a4a2a"},
	"wreath-hurler": {h = 1.62, w = 1.1, skin = "#e4b48e", hairC = "#7a3a1a", shirt = "#c0392b", pants = "#33406b", sleeve = "long",
		beard = "#7a3a1a", brows = "#7a3a1a"},
	"break-bob": {h = 1.64, w = 1.1, belly = 1.0, skin = "#d8a880", hairC = "#2a2a2a", shirt = "#d94040", pants = "#b8a880", shoe = "#444444",
		stache = "#2a2a2a", brows = "#2a2a2a", browTilt = -6.0},
	"demo-dan": {h = 1.66, skin = "#e8b890", hair = "slick", hairC = "#222222", shirt = "#fafafa", pants = "#2b2b3a", shoe = "#222222",
		stache = "#222222", brows = "#222222", browTilt = -8.0},
	"pallet-jockey": {h = 1.72, w = 1.2, skin = "#c99870", hairC = "#222222", shirt = "#f08a1c", pants = "#333344", shoe = "#6a5a3a",
		stache = "#222222", brows = "#222222"},
	"line-cutter-lou": {h = 2.0, w = 1.1, arm = 1.1, skin = "#e8b48a", hair = "slick", hairC = "#16120e", shirt = "#e8b422", pants = "#e8b422",
		shoe = "#222222", sleeve = "long", shades = true, stache = "#16120e"},
	"combo-king": {h = 2.25, w = 1.6, belly = 1.0, skin = "#f0b890", hair = "short", hairC = "#7a3a1a", shirt = "#b8232f", pants = "#7a1a24",
		shoe = "#e8c030", sleeve = "long", beard = "#7a3a1a", cheeks = true, brows = "#7a3a1a"},
	"sample-hog-supreme": {h = 2.5, w = 1.95, belly = 1.5, torso = 1.05, arm = 0.95, skin = "#f0c4a0", hairC = "#6a3a1a", shirt = "#f4f4f0",
		pants = "#4a4466", shoe = "#222222", cheeks = true, brows = "#6a3a1a"},
	"return-ranter": {h = 1.96, w = 0.9, arm = 1.1, skin = "#ea8a70", hair = "wild", hairC = "#c8451c", shirt = "#7a5fb8", pants = "#3a3a4a",
		shoe = "#444444", sleeve = "long", glasses = true, brows = "#c8451c", browTilt = 24.0},
	"cake-colossus": {h = 2.6, w = 1.9, belly = 0.5, torso = 1.1, skin = "#f8dcae", hair = "bald", shirt = "#f48fb1", pants = "#8a5a3a",
		shoe = "#6a3a22", cheeks = true, hand = "#fff4f8"},
	"lunch-thief": {h = 1.9, skin = "#e2b48c", hairC = "#1a1a1a", shirt = "#4a8a4a", pants = "#2a2a3a", shoe = "#222222", brows = "#1a1a1a",
		browTilt = -10.0},
}


static func build(r, id: String, _variant: String) -> bool:
	if not SPECS.has(id):
		return false
	var s: Dictionary = SPECS[id]
	r.human(s)
	var hr: float = r.hr
	var hc: Vector3 = r.hc
	if s.get("cheeks", false):
		for sx in [-1.0, 1.0]:
			r.part("head", ToonRig.sphere(hr * 0.16), "#f08a8a", hc + Vector3(sx * hr * 0.58, -hr * 0.22, hr * 0.72), Vector3.ZERO, 0.0)
	match id:
		"cart-rammer":
			r.cap("#dd3333")
			_cart(r)
		"sample-hog":
			_tray(r, 0.22, 3)
		"coupon-clipper":
			_coupon_fan(r)
		"bulk-buyer":
			var tr: float = r.tr
			r.part("chest", ToonRig.box(Vector3(0.42, 0.32, 0.5)), "#c8a070", Vector3(tr * 0.9, r.dims.chest_h * 0.62 + 0.14, -0.05), Vector3(0, 0, -12))
			r.part("chest", ToonRig.box(Vector3(0.43, 0.1, 0.51)), "#3a6ea5", Vector3(tr * 0.9, r.dims.chest_h * 0.62 + 0.14, -0.05), Vector3(0, 0, -12), 0.0)
		"impatient-patient":
			r.part("hand_r", ToonRig.box(Vector3(0.01, 0.15, 0.11)), "#ffffff", Vector3(0, -0.08, 0.02), Vector3(0, 0, 0), 0.006)
			r.part("elbow_l", ToonRig.torus(r.arm_r * 0.9, r.arm_r * 1.3), "#2a2a2a", Vector3(0, -r.dims.forearm * 0.85, 0), Vector3.ZERO, 0.0)
		"coughing-patient":
			r.part("chest", ToonRig.torus(r.tr * 0.5, r.tr * 0.85), "#e8c040", Vector3(0, r.dims.chest_h * 0.5, 0), Vector3(10, 0, 0))
			r.part("hand_l", ToonRig.box(Vector3(0.13, 0.1, 0.18)), "#7ab8e0", Vector3(0, -0.07, 0.02))
			r.part("hand_l", ToonRig.sphere(0.05, Vector3(1, 1.3, 1)), "#ffffff", Vector3(0, -0.0, 0.02), Vector3.ZERO, 0.006)
		"crutch-swinger":
			_crutch(r)
		"lug-nut-larry":
			r.cap("#c9302c")
			r.part("hand_r", ToonRig.box(Vector3(0.03, 0.03, 0.42)), "#8a8f96", Vector3(0, -0.03, 0.1))
			r.part("hand_r", ToonRig.box(Vector3(0.03, 0.42, 0.03)), "#8a8f96", Vector3(0, -0.03, 0.1))
		"flour-flinger":
			r.part("head", ToonRig.cyl(hr * 0.75, hr * 0.65, hr * 0.8), "#ffffff", hc + Vector3(0, hr * 1.1, -hr * 0.05))
			r.part("head", ToonRig.sphere(hr * 0.85, Vector3(1, 0.6, 1)), "#ffffff", hc + Vector3(0, hr * 1.6, -hr * 0.05))
			r.part("hand_l", ToonRig.sphere(0.15, Vector3(1, 1.35, 0.8)), "#e8dcc0", Vector3(0, -0.2, 0.02))
			r.part("hand_l", ToonRig.box(Vector3(0.1, 0.08, 0.002)), "#3a6ea5", Vector3(0, -0.2, 0.12), Vector3.ZERO, 0.0)
		"wreath-hurler":
			r.part("head", ToonRig.sphere(hr * 1.06, Vector3(1, 0.7, 1.02)), "#2f8f46", hc + Vector3(0, hr * 0.42, -hr * 0.04))
			r.part("head", ToonRig.sphere(hr * 0.25), "#ffffff", hc + Vector3(0, hr * 1.15, -hr * 0.1))
			r.part("hand_r", ToonRig.torus(0.1, 0.2), "#2f7a3a", Vector3(0, -0.17, 0.02), Vector3(0, 0, 90))
			r.part("hand_r", ToonRig.box(Vector3(0.05, 0.08, 0.12)), "#d02020", Vector3(0, -0.02, 0.02))
		"break-bob":
			r.part("hand_l", ToonRig.box(Vector3(0.12, 0.16, 0.26)), "#c0392b", Vector3(0, -0.12, 0.02))
			r.part("hand_l", ToonRig.box(Vector3(0.125, 0.05, 0.265)), "#c8ccd4", Vector3(0, -0.06, 0.02), Vector3.ZERO, 0.0)
		"demo-dan":
			r.part("head", ToonRig.box(Vector3(hr * 0.5, hr * 0.12, hr * 0.12)), "#ffffff", hc + Vector3(0, -hr * 0.48, hr * 0.92), Vector3.ZERO, 0.0)
			r.part("head", ToonRig.torus(hr * 1.02, hr * 1.1), "#2a2a2a", hc + Vector3(0, hr * 0.15, 0), Vector3(0, 0, 90), 0.0)
			r.part("head", ToonRig.box(Vector3(hr * 0.06, hr * 0.06, hr * 0.8)), "#2a2a2a", hc + Vector3(-hr * 0.9, -hr * 0.2, hr * 0.5),
				Vector3(-20, 0, 0), 0.0)
			r.part("hand_r", ToonRig.box(Vector3(0.14, 0.09, 0.14)), "#2a2a2a", Vector3(0, -0.03, 0.12))
			r.part("hand_r", ToonRig.cyl(0.075, 0.06, 0.24), "#bfe6f0", Vector3(0, 0.12, 0.12))
			r.part("hand_r", ToonRig.cyl(0.078, 0.078, 0.03), "#2a2a2a", Vector3(0, 0.25, 0.12), Vector3.ZERO, 0.0)
		"pallet-jockey":
			r.part("head", ToonRig.sphere(hr * 1.1, Vector3(1, 0.68, 1.05)), "#f2c21b", hc + Vector3(0, hr * 0.45, 0))
			r.part("head", ToonRig.cyl(hr * 1.3, hr * 1.3, hr * 0.08), "#f2c21b", hc + Vector3(0, hr * 0.35, hr * 0.05))
			r.part("chest", ToonRig.box(Vector3(r.tr * 2.05, r.dims.chest_h * 0.12, r.tr * 1.7)), "#e8f040", Vector3(0, r.dims.chest_h * 0.05, 0), Vector3.ZERO, 0.0)
			_pallet_jack(r)
		"line-cutter-lou":
			r.part("chest", ToonRig.box(Vector3(0.06, r.dims.chest_h * 0.55, 0.035)), "#16120e", Vector3(0, r.dims.chest_h * 0.12, r.tr * 0.82))
			_stanchion(r)
		"combo-king":
			_hotdog_crown(r)
			r.part("hand_r", ToonRig.cyl(0.025, 0.025, 0.8), "#e8c030", Vector3(0, -0.02, 0.1), Vector3(70, 0, 0))
			r.part("hand_r", ToonRig.cyl(0.12, 0.09, 0.24), "#d02a2a", Vector3(0, 0.15, 0.48), Vector3(-20, 0, 0))
			r.part("hand_r", ToonRig.cyl(0.125, 0.125, 0.03), "#ffffff", Vector3(0, 0.27, 0.52), Vector3(-20, 0, 0), 0.0)
			r.part("hand_r", ToonRig.cyl(0.015, 0.015, 0.25), "#f4f4f0", Vector3(0.03, 0.38, 0.5), Vector3(-30, 0, 10), 0.0)
		"sample-hog-supreme":
			r.part("head", ToonRig.cyl(hr * 0.8, hr * 0.7, hr * 0.9), "#ffffff", hc + Vector3(0, hr * 1.15, -hr * 0.05))
			r.part("head", ToonRig.sphere(hr * 0.95, Vector3(1, 0.6, 1)), "#ffffff", hc + Vector3(0, hr * 1.7, -hr * 0.05))
			r.part("chest", ToonRig.box(Vector3(r.tr * 1.2, r.dims.chest_h * 0.9, 0.03)), "#e86a9a", Vector3(0, -r.dims.chest_h * 0.15, r.front_z - 0.02), Vector3(-15, 0, 0))
			_tray(r, 0.42, 3)
		"return-ranter":
			r.chain("receipt", "hand_r", Vector3(0, -0.03, 0.03), Vector3(1.9, 0, 0), 6, 0.16, 0.025, ["#fbfbf4"], 0.5, 1.1, 1.0,
				Vector3(-0.3, 0, 0))
		"cake-colossus":
			_cake(r)
		"lunch-thief":
			r.part("head", ToonRig.box(Vector3(hr * 1.85, hr * 0.38, hr * 0.7)), "#111111", hc + Vector3(0, hr * 0.12, hr * 0.45), Vector3.ZERO, 0.0)
			r.cap("#4a8a4a", "#2a5a2a")
			r.part("chest", ToonRig.box(Vector3(0.08, 0.04, 0.02)), "#ffffff", Vector3(r.tr * 0.45, r.dims.chest_h * 0.25, r.tr * 0.82), Vector3.ZERO, 0.006)
			for hand in ["hand_r", "hand_l"]:
				r.part(hand, ToonRig.box(Vector3(0.14, 0.22, 0.1)), "#b88a58", Vector3(0, -0.15, 0.02))
				r.part(hand, ToonRig.box(Vector3(0.145, 0.05, 0.105)), "#8a6238", Vector3(0, -0.03, 0.02), Vector3.ZERO, 0.0)
			r.part("pelvis", ToonRig.box(Vector3(0.12, 0.18, 0.1)), "#b88a58", Vector3(-r.tr * 1.05, -0.05, 0.03), Vector3(0, 0, 8))
	return true


## Shopping cart on the rig root, in front of the shopper.
static func _cart(r) -> void:
	var z: float = r.tr + 0.42
	var c := "#c8ccd4"
	r.part("root", ToonRig.box(Vector3(0.5, 0.36, 0.62)), c, Vector3(0, 0.78, z))
	r.part("root", ToonRig.box(Vector3(0.44, 0.03, 0.56)), "#9aa0a8", Vector3(0, 0.62, z), Vector3.ZERO, 0.0)
	r.part("root", ToonRig.cyl(0.02, 0.02, 0.56), "#d02a2a", Vector3(0, 0.98, z - 0.36), Vector3(0, 0, 90))
	for sx in [-1.0, 1.0]:
		r.part("root", ToonRig.box(Vector3(0.025, 0.62, 0.025)), "#9aa0a8", Vector3(sx * 0.22, 0.31, z - 0.28), Vector3.ZERO, 0.0)
		r.part("root", ToonRig.box(Vector3(0.025, 0.62, 0.025)), "#9aa0a8", Vector3(sx * 0.2, 0.31, z + 0.26), Vector3.ZERO, 0.0)
		r.part("root", ToonRig.box(Vector3(0.06, 0.07, 0.62)), "#222222", Vector3(sx * 0.21, 0.035, z))
	r.part("root", ToonRig.box(Vector3(0.18, 0.14, 0.2)), "#f2c230", Vector3(0.06, 1.0, z + 0.08), Vector3(0, 20, 0))


## Sample tray held level in the back hand, with sample cups and toothpicks.
static func _tray(r, rad: float, cups: int) -> void:
	r.part("hand_l", ToonRig.cyl(rad, rad, 0.025), "#c8ccd4", Vector3(0, -0.04, rad * 0.5))
	for i in cups:
		var a := TAU * float(i) / float(cups)
		var p := Vector3(cos(a) * rad * 0.55, -0.0, rad * 0.5 + sin(a) * rad * 0.55)
		r.part("hand_l", ToonRig.cyl(rad * 0.18, rad * 0.13, rad * 0.25), "#ffffff", p, Vector3.ZERO, 0.006)
		r.part("hand_l", ToonRig.sphere(rad * 0.12), "#e87a3a" if i % 2 == 0 else "#d8b030", p + Vector3(0, rad * 0.15, 0), Vector3.ZERO, 0.0)


static func _coupon_fan(r) -> void:
	var cols := ["#f6e58a", "#a8e0a0", "#f0a8b8", "#a8c8f0", "#f6e58a"]
	for i in 5:
		var a := deg_to_rad(-30.0 + i * 22.0)
		var d := Vector3(0, -cos(a), sin(a))
		r.part("hand_r", ToonRig.box(Vector3(0.012, 0.17, 0.08)), cols[i], d * 0.1 + Vector3(0, 0, 0.03), Vector3(rad_to_deg(-a), 0, 0), 0.006)


static func _crutch(r) -> void:
	var d: Dictionary = r.dims
	var L: float = d.hip_h + d.chest_h * 0.9
	r.part("shoulder_r", ToonRig.cyl(0.018, 0.018, L), "#b8bcc4", Vector3(-0.05, -L * 0.5 - 0.04, 0.06))
	r.part("shoulder_r", ToonRig.box(Vector3(0.06, 0.04, 0.16)), "#3a3a3a", Vector3(-0.05, -0.03, 0.06))
	r.part("shoulder_r", ToonRig.box(Vector3(0.12, 0.03, 0.03)), "#3a3a3a", Vector3(-0.02, -d.upper_arm - d.forearm * 0.8, 0.06))
	r.part("shoulder_r", ToonRig.sphere(0.03), "#3a3a3a", Vector3(-0.05, -L - 0.03, 0.06))
	# white leg cast
	r.part("knee_l", ToonRig.capsule(r.leg_r * 1.35, d.shin * 0.9), "#fbfbf8", Vector3(0, -d.shin * 0.5, 0))


static func _pallet_jack(r) -> void:
	var z: float = r.tr + 0.25
	r.part("root", ToonRig.box(Vector3(0.75, 0.12, 0.85)), "#b88a58", Vector3(0, 0.12, z + 0.6))
	r.part("root", ToonRig.box(Vector3(0.75, 0.03, 0.85)), "#d0a070", Vector3(0, 0.2, z + 0.6), Vector3.ZERO, 0.0)
	r.part("root", ToonRig.box(Vector3(0.45, 0.25, 0.18)), "#d02a2a", Vector3(0, 0.15, z + 0.1))
	r.part("root", ToonRig.cyl(0.025, 0.025, 0.9), "#d02a2a", Vector3(0, 0.62, z - 0.02), Vector3(-18, 0, 0))
	r.part("root", ToonRig.cyl(0.025, 0.025, 0.32), "#222222", Vector3(0, 1.05, z - 0.16), Vector3(0, 0, 90))
	r.part("root", ToonRig.cyl(0.07, 0.07, 0.1), "#222222", Vector3(0, 0.07, z + 0.1), Vector3(0, 0, 90))
	r.part("root", ToonRig.box(Vector3(0.6, 0.3, 0.6)), "#c8a070", Vector3(0, 0.37, z + 0.6))


## Line-Cutter Lou's queue stanchion: chrome post, weighted base, red rope.
static func _stanchion(r) -> void:
	r.part("hand_r", ToonRig.cyl(0.03, 0.03, 1.0), "#d8dce4", Vector3(0, -0.02, 0.38), Vector3(75, 0, 0))
	r.part("hand_r", ToonRig.cyl(0.17, 0.17, 0.04), "#9aa0a8", Vector3(0, 0.22, 0.86), Vector3(75, 0, 0))
	r.part("hand_r", ToonRig.sphere(0.05), "#d8dce4", Vector3(0, -0.05, -0.12))
	r.chain("rope", "hand_r", Vector3(0, -0.05, -0.12), Vector3(0.3, 0, 0), 3, 0.15, 0.025, ["#c0262e"], 0.2, 0.9, 1.0, Vector3(0.3, 0, 0))


static func _hotdog_crown(r) -> void:
	var hr: float = r.hr
	var hc: Vector3 = r.hc
	r.part("head", ToonRig.cyl(hr * 0.8, hr * 0.85, hr * 0.4), "#e8c030", hc + Vector3(0, hr * 0.85, 0))
	for a in [-50.0, 50.0]:
		var v := Vector3(sin(deg_to_rad(a)) * hr * 0.7, hr * 1.15, cos(deg_to_rad(a)) * hr * 0.7)
		r.part("head", ToonRig.cone(hr * 0.15, hr * 0.35), "#e8c030", hc + v)
	r.part("head", ToonRig.capsule(hr * 0.3, hr * 1.7), "#e0a860", hc + Vector3(0, hr * 1.25, 0), Vector3(90, 0, 0))
	r.part("head", ToonRig.capsule(hr * 0.18, hr * 2.1), "#b8432a", hc + Vector3(0, hr * 1.45, 0), Vector3(90, 0, 0))


## Cake Colossus: three frosted sheet-cake tiers stacked round the body, cherry + candle on the head.
static func _cake(r) -> void:
	var tr: float = r.tr
	var ch: float = r.dims.chest_h
	var hr: float = r.hr
	var tiers := [["pelvis", tr * 1.55, ch * 0.4, Vector3(0, -ch * 0.05, 0), "#f48fb1"],
		["chest", tr * 1.35, ch * 0.38, Vector3(0, -ch * 0.2, 0), "#fbd0e0"],
		["chest", tr * 1.12, ch * 0.34, Vector3(0, ch * 0.18, 0), "#f48fb1"]]
	for t in tiers:
		r.part(t[0], ToonRig.box(Vector3(t[1] * 2.0, t[2], t[1] * 1.7)), t[4], t[3])
		r.part(t[0], ToonRig.box(Vector3(t[1] * 2.05, t[2] * 0.18, t[1] * 1.75)), "#ffffff", t[3] + Vector3(0, t[2] * 0.5, 0))
	r.part("head", ToonRig.sphere(hr * 0.22), "#d0102a", r.hc + Vector3(0, hr * 1.1, 0))
	r.part("head", ToonRig.cyl(hr * 0.06, hr * 0.06, hr * 0.5), "#7ab8f0", r.hc + Vector3(hr * 0.4, hr * 1.1, -hr * 0.2), Vector3(0, 0, -15))
	r.part("head", ToonRig.sphere(hr * 0.09, Vector3(1, 1.6, 1)), "#ffb020", r.hc + Vector3(hr * 0.47, hr * 1.42, -hr * 0.2), Vector3.ZERO, 0.0)
