extends RefCounted
## Hero builders (clubpharmacy ARCHITECTURE §5 looks; palettes from src/art/chars/heroes/*.js).
## build(r, id, variant) fills a fresh cast_index.gd CastRig and returns true, or false for an id it does not own.

const IDS := ["ned", "super-colby", "cujo", "kujo", "tripper-dipper", "lady-melanie", "sam-wilner", "dumb-bunny"]

const NED := {coat = "#f4f4f0", shirt = "#2a9d8f", tie = "#7a1f2b", hair = "#5a3b22", skin = "#e9b48a", pants = "#1f2a44"}
const COLBY := {fur = "#e8963c", stripe = "#c76a1f", cream = "#fbe5c8", shirt = "#3f77bd", shield = "#e0392b", emblem = "#f4d12e",
	cape = "#f26a10", eye = "#8fc04a"}
const CUJO := {fur = "#c89a63", dark = "#8a6238", muzzle = "#3b2a1c", belly = "#e6c796", cape = "#d8312b", cape_in = "#8f1d1a",
	collar = "#6b4326", eye = "#2a1a10", spikes = false}
const KUJO := {fur = "#6a4a30", dark = "#2b1d14", muzzle = "#1c1410", belly = "#8a6a4c", cape = "#1c1c22", cape_in = "#b3202a",
	collar = "#2a2a2e", eye = "#ff3030", spikes = true}
const TRIPPER := {fur = "#8a5a33", stripe = "#4d2f18", cream = "#e8d3b0", suit = "#2f9d5a", black = "#1d2a22", glove = "#ffffff",
	ring = "#9dffcf", eye = "#e0c14a"}
const MELANIE := {hair = "#c9cdd2", skin = "#efc3a0", cardi = "#4a7fc4", blouse = "#fbeee6", pants = "#c8b48a", shoe = "#8a6a4a", cup = "#f5f1e8"}
const SAM := {jacket = "#4b4a3c", scarf = "#9aa0a6", jeans = "#3f5f8f", skin = "#d9a07a", hair = "#2d2018", boot = "#3a2a20", badge = "#e4c04a"}
const BUNNY := {body = "#f4e7c8", shade = "#dcc9a0", ear = "#f2a3b6", paint = "#c2283a", nose = "#e0607a"}


static func build(r, id: String, variant: String) -> bool:
	match id:
		"ned": _ned(r)
		"super-colby": _colby(r)
		"cujo": _dog(r, CUJO)
		"kujo": _dog(r, KUJO)
		"tripper-dipper": _tripper(r, variant == "hypnotised")
		"lady-melanie": _melanie(r)
		"sam-wilner": _sam(r)
		"dumb-bunny": _bunny(r)
		_: return false
	return true


## Procedural fallback for Ned (the real one is his GLB).
static func _ned(r) -> void:
	var P := NED
	r.human({h = 1.72, skin = P.skin, shirt = P.shirt, coat = P.coat, pants = P.pants, shoe = "#ffffff", hair = "cowlick", hairC = P.hair,
		glasses = true, stache = P.hair, brows = P.hair, browTilt = 6.0})
	var f: float = r.tr * 0.8
	var ch: float = r.dims.chest_h
	r.part("chest", ToonRig.box(Vector3(r.tr * 0.55, ch * 0.75, 0.03)), P.shirt, Vector3(0, ch * 0.12, f))
	r.part("chest", ToonRig.box(Vector3(0.05, ch * 0.55, 0.035)), P.tie, Vector3(0, ch * 0.12, f + 0.01))
	r.part("chest", ToonRig.box(Vector3(0.07, 0.035, 0.02)), "#ffffff", Vector3(r.tr * 0.5, ch * 0.25, f + 0.01), Vector3.ZERO, 0.006)
	# pill-bottle bandolier across the coat
	r.part("chest", ToonRig.box(Vector3(r.tr * 2.3, 0.05, r.tr * 1.75)), "#7a4a24", Vector3(0, ch * 0.05, 0), Vector3(0, 0, 38))
	for i in 2:
		r.part("chest", ToonRig.cyl(0.025, 0.025, 0.07), "#e8892c", Vector3(-r.tr * 0.3 + i * r.tr * 0.6, -ch * 0.06 + i * ch * 0.24, f + 0.02),
			Vector3(0, 0, 38))


static func _cat_head(r, fur, stripe, cream, inner := "#f2a3b6") -> void:
	var hr: float = r.hr
	var hc: Vector3 = r.hc
	for sx in [-1.0, 1.0]:
		r.part("head", ToonRig.cone(hr * 0.34, hr * 0.6), fur, hc + Vector3(sx * hr * 0.55, hr * 0.85, -hr * 0.05), Vector3(0, 0, -sx * 22))
		r.part("head", ToonRig.cone(hr * 0.18, hr * 0.36), inner, hc + Vector3(sx * hr * 0.55, hr * 0.85, hr * 0.12), Vector3(0, 0, -sx * 22), 0.0)
	r.part("head", ToonRig.sphere(hr * 0.45, Vector3(1.2, 0.75, 0.8)), cream, hc + Vector3(0, -hr * 0.32, hr * 0.72))
	for i in 2:
		r.part("head", ToonRig.box(Vector3(hr * 0.1, hr * 0.05, hr * 0.5)), stripe, hc + Vector3((i - 0.5) * hr * 0.3, hr * 0.9, -hr * 0.05),
			Vector3(-30, 0, 0), 0.0)


static func _colby(r) -> void:
	var C := COLBY
	r.human({h = 1.2, w = 1.3, belly = 1.0, hip = 0.4, arm = 0.9, skin = C.fur, shirt = C.shirt, sleeve = "long", pants = C.fur,
		shoe = C.cream, hand = C.cream, hair = "none", ears = false, nose = "#e8707a", eye = "#2a4a10", eyeW = C.eye})
	_cat_head(r, C.fur, C.stripe, C.cream)
	var f: float = r.tr * 0.8
	var ch: float = r.dims.chest_h
	# original shield emblem: red disc with a yellow "C"
	var ez: float = r.front_z - r.tr * 0.12
	r.part("chest", ToonRig.cyl(r.tr * 0.5, r.tr * 0.5, 0.03), C.shield, Vector3(0, -ch * 0.02, ez), Vector3(80, 0, 0))
	r.part("chest", ToonRig.torus(r.tr * 0.2, r.tr * 0.32), C.emblem, Vector3(0, -ch * 0.02, ez + 0.02), Vector3(80, 0, 0), 0.0)
	r.part("chest", ToonRig.box(Vector3(r.tr * 0.25, r.tr * 0.22, 0.03)), C.shield, Vector3(-r.tr * 0.22, -ch * 0.02, ez + 0.035), Vector3(-10, 0, 0), 0.0)
	# cape
	r.part("chest", ToonRig.box(Vector3(r.tr * 2.1, ch * 1.25, 0.025)), C.cape, Vector3(0, -ch * 0.18, -r.tr * 0.84), Vector3(-4, 0, 0))
	r.chain("tail", "pelvis", Vector3(0, 0, -r.tr * 0.8), Vector3(2.2, 0, 0), 4, 0.09, 0.035, [C.fur, C.stripe], 0.3, 0.7, 0.95, Vector3(-0.25, 0, 0))


static func _dog(r, D: Dictionary) -> void:
	r.quad_body({h = 0.98, len = 0.85, leg_h = 0.3, br = 0.21, lr = 0.06, body = D.fur, leg = D.fur, paw = D.dark})
	r.part("torso", ToonRig.sphere(0.19, Vector3(1, 0.7, 1.9)), D.belly, Vector3(0, -0.08, 0.05))
	# neck + boxy mastiff head
	r.part("qhead", ToonRig.capsule(0.12, 0.3), D.fur, Vector3(0, 0.08, 0.04), Vector3(30, 0, 0))
	r.part("qhead", ToonRig.sphere(0.165, Vector3(1.0, 0.88, 1.0)), D.fur, Vector3(0, 0.25, 0.12))
	r.part("qhead", ToonRig.capsule(0.08, 0.24), D.muzzle, Vector3(0, 0.2, 0.3), Vector3(90, 0, 0))
	r.part("qhead", ToonRig.sphere(0.04), "#111111", Vector3(0, 0.26, 0.41))
	r.add_joint("jaw", "qhead", Vector3(0, 0.14, 0.24))
	r.part("jaw", ToonRig.capsule(0.05, 0.2), D.muzzle, Vector3(0, -0.02, 0.07), Vector3(90, 0, 0))
	r.part("jaw", ToonRig.box(Vector3(0.1, 0.02, 0.08)), "#e8607a", Vector3(0, 0.01, 0.07), Vector3.ZERO, 0.0)
	for sx in [-1.0, 1.0]:
		r.part("qhead", ToonRig.box(Vector3(0.05, 0.17, 0.12)), D.dark, Vector3(sx * 0.17, 0.24, 0.08), Vector3(0, 0, sx * 18))
		r.part("qhead", ToonRig.sphere(0.04), "#ffffff", Vector3(sx * 0.09, 0.31, 0.27), Vector3.ZERO, 0.005)
		r.part("qhead", ToonRig.sphere(0.022), D.eye, Vector3(sx * 0.095, 0.31, 0.305), Vector3.ZERO, 0.0)
		r.part("qhead", ToonRig.sphere(0.06, Vector3(0.8, 1, 1)), D.muzzle, Vector3(sx * 0.08, 0.15, 0.3))
		r.part("qhead", ToonRig.box(Vector3(0.09, 0.025, 0.03)), D.dark, Vector3(sx * 0.09, 0.37, 0.27), Vector3(0, 0, sx * (25 if D.spikes else -8)), 0.0)
	r.part("qhead", ToonRig.torus(0.11, 0.15), D.collar, Vector3(0, 0.06, 0.02), Vector3(30, 0, 0))
	if D.spikes:
		for a in [-60.0, -20.0, 20.0, 60.0]:
			var v := Vector3(sin(deg_to_rad(a)) * 0.15, 0.06, 0.02 + cos(deg_to_rad(a)) * 0.15)
			r.part("qhead", ToonRig.cone(0.025, 0.07), "#c8c8d0", v, Vector3(90, a, 0))
	# cape over the back
	r.part("torso", ToonRig.box(Vector3(0.4, 0.025, 0.62)), D.cape, Vector3(0, 0.22, -0.06))
	for sx in [-1.0, 1.0]:
		r.part("torso", ToonRig.box(Vector3(0.025, 0.2, 0.6)), D.cape_in if sx > 0 else D.cape, Vector3(sx * 0.21, 0.12, -0.08), Vector3(0, 0, sx * 8))
	r.chain("tail", "torso", Vector3(0, 0.12, -0.48), Vector3(2.4, 0, 0), 3, 0.09, 0.035, [D.fur], 0.35, 1.2, 0.85, Vector3(-0.2, 0, 0),
		Vector3(0, 0, 1))
	r.add_bag("jaw", Vector3(0, 0.02, 0.14), Vector3.ZERO, 0.7)


static func _tripper(r, hypno: bool) -> void:
	var T := TRIPPER
	r.human({h = 1.38, w = 0.95, hip = 0.44, skin = T.fur, shirt = T.suit, sleeve = "long", pants = T.black, shoe = T.black, hand = T.glove,
		hair = "none", ears = false, nose = "#3a2418", eye = "#6a1a8a" if hypno else "#1a1a1a", eyeW = "#ffffff" if hypno else T.eye, eyeK = 1.4 if hypno else 1.0})
	_cat_head(r, T.fur, T.stripe, T.cream)
	var hr: float = r.hr
	var hc: Vector3 = r.hc
	# green domino mask band (eyes poke through)
	r.part("head", ToonRig.box(Vector3(hr * 1.55, hr * 0.36, hr * 0.5)), T.suit, hc + Vector3(0, hr * 0.13, hr * 0.62))
	if hypno:
		for sx in [-1.0, 1.0]:
			for k in [[0.1, 0.14], [0.2, 0.24]]:
				r.part("head", ToonRig.torus(hr * k[0], hr * k[1]), "#6a1a8a", hc + Vector3(sx * hr * 0.36, hr * 0.12, hr * (1.0 + k[0])),
					Vector3(90, 0, sx * 35), 0.0)
	var f: float = r.tr * 0.8
	var ch: float = r.dims.chest_h
	r.part("chest", ToonRig.torus(r.tr * 0.22, r.tr * 0.36), T.ring, Vector3(0, ch * 0.15, f + 0.02), Vector3(90, 0, 0), 0.0)
	r.part("chest", ToonRig.cyl(r.tr * 0.2, r.tr * 0.2, 0.02), T.black, Vector3(0, ch * 0.15, f + 0.01), Vector3(90, 0, 0), 0.0)
	r.part("pelvis", ToonRig.torus(r.tr * 0.85, r.tr * 1.02), T.black, Vector3(0, 0.06, 0))
	r.part("chest", ToonRig.box(Vector3(r.tr * 2.0, ch * 1.2, 0.02)), T.black, Vector3(0, -ch * 0.15, -r.tr * 0.88), Vector3(-6, 0, 0))
	r.chain("tail", "pelvis", Vector3(0, 0, -r.tr * 0.8), Vector3(2.3, 0, 0), 4, 0.1, 0.03, [T.fur, T.stripe], 0.3, 0.6, 0.95, Vector3(-0.3, 0, 0))


static func _melanie(r) -> void:
	var M := MELANIE
	r.human({h = 1.5, w = 1.05, skin = M.skin, shirt = M.cardi, sleeve = "long", pants = M.pants, shoe = M.shoe, hair = "curly",
		hairC = M.hair, glasses = true, glassC = "#6a3a5a", belly = 0.3})
	var f: float = r.tr * 0.8
	var ch: float = r.dims.chest_h
	var hr: float = r.hr
	# floral blouse showing between the cardigan fronts
	r.part("chest", ToonRig.box(Vector3(r.tr * 0.6, ch * 0.75, 0.03)), M.blouse, Vector3(0, ch * 0.1, f))
	for p in [Vector3(-0.3, 0.3, 0), Vector3(0.2, -0.1, 0)]:
		r.part("chest", ToonRig.sphere(r.tr * 0.09), "#e0607a", Vector3(p.x * r.tr, ch * (0.1 + p.y * 0.8), f + 0.02), Vector3.ZERO, 0.0)
	# the paper cup perched on her curls
	r.part("head", ToonRig.cyl(hr * 0.3, hr * 0.22, hr * 0.5), M.cup, r.hc + Vector3(0, hr * 1.45, 0))
	r.part("head", ToonRig.torus(hr * 0.24, hr * 0.32), "#c8a070", r.hc + Vector3(0, hr * 1.66, 0), Vector3.ZERO, 0.0)
	# handbag on the back arm
	r.part("elbow_l", ToonRig.box(Vector3(0.08, 0.16, 0.22)), "#8a3a4a", Vector3(0.03, -r.dims.forearm * 0.6, 0.02))
	r.part("elbow_l", ToonRig.torus(0.05, 0.065), "#5a2a32", Vector3(0.0, -r.dims.forearm * 0.35, 0.02), Vector3(0, 0, 90))


static func _sam(r) -> void:
	var S := SAM
	r.human({h = 1.72, w = 1.05, skin = S.skin, shirt = S.jacket, coat = S.jacket, sleeve = "long", pants = S.jeans, shoe = S.boot,
		hair = "short", hairC = S.hair, beard = "#a8785a", brows = S.hair, browTilt = 8.0})
	var f: float = r.tr * 0.8
	var ch: float = r.dims.chest_h
	r.part("chest", ToonRig.cyl(0.035, 0.035, 0.02), S.badge, Vector3(r.tr * 0.45, ch * 0.18, f + 0.01), Vector3(90, 0, 0))
	r.part("chest", ToonRig.torus(r.tr * 0.55, r.tr * 0.85), S.scarf, Vector3(0, ch * 0.5, 0.0), Vector3(10, 0, 0))
	r.chain("scarf", "chest", Vector3(-r.tr * 0.3, ch * 0.45, f + 0.02), Vector3(-0.15, 0, 0), 2, ch * 0.28, 0.035, [S.scarf], 0.1, 0.7, 1.0)
	# flashlight in the back hand
	r.part("hand_l", ToonRig.cyl(0.025, 0.03, 0.2), "#2a2a2a", Vector3(0, -0.03, 0.06), Vector3(90, 0, 0))
	r.part("hand_l", ToonRig.cyl(0.04, 0.04, 0.02), "#fff3a0", Vector3(0, -0.03, 0.17), Vector3(90, 0, 0), 0.0)


static func _bunny(r) -> void:
	var B := BUNNY
	r.human({h = 0.92, w = 1.35, belly = 1.0, hip = 0.4, skin = B.body, shirt = B.body, pants = B.body, shoe = B.shade, hand = B.body,
		hair = "none", ears = false, nose = B.nose, eye = "#ffffff"})
	var hr: float = r.hr
	var hc: Vector3 = r.hc
	# slightly cross-eyed painted pupils
	for sx in [-1.0, 1.0]:
		r.part("head", ToonRig.sphere(hr * 0.1), "#1a1a1a", hc + Vector3(sx * hr * 0.26, hr * 0.08, hr * 1.0), Vector3.ZERO, 0.0)
		r.part("head", ToonRig.capsule(hr * 0.2, hr * 1.9), B.body, hc + Vector3(sx * hr * 0.42, hr * 1.65, -hr * 0.1), Vector3(-8, 0, -sx * 10))
		r.part("head", ToonRig.box(Vector3(hr * 0.2, hr * 1.3, hr * 0.05)), B.ear, hc + Vector3(sx * hr * 0.45, hr * 1.65, hr * 0.08), Vector3(-8, 0, -sx * 10), 0.0)
		r.part("head", ToonRig.sphere(hr * 0.15), "#f08a9a", hc + Vector3(sx * hr * 0.55, -hr * 0.25, hr * 0.78), Vector3.ZERO, 0.0)
	r.part("head", ToonRig.box(Vector3(hr * 0.6, hr * 0.1, hr * 0.12)), B.paint, hc + Vector3(0, -hr * 0.42, hr * 0.9), Vector3(0, 0, 0), 0.0)
	r.part("pelvis", ToonRig.sphere(r.tr * 0.35), "#ffffff", Vector3(0, 0.02, -r.tr * 0.9))
	# big carrot
	r.part("hand_r", ToonRig.cone(0.045, 0.3), "#f08a1c", Vector3(0, -0.03, 0.12), Vector3(90, 0, 0))
	r.part("hand_r", ToonRig.cone(0.04, 0.1), "#3a9a3a", Vector3(0, -0.03, -0.06), Vector3(-90, 0, 0))
