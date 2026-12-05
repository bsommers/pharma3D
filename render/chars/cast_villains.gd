extends RefCounted
## Villain builders (clubpharmacy ARCHITECTURE §5; palettes from src/art/chars/villains/*.js).
## build(r, id, variant) fills a fresh cast_index.gd CastRig and returns true, or false for an id it does not own.

const IDS := ["pete", "fox", "waste-beast", "toilet-hat", "fencing-ferret", "ferret-captain", "parkway-raccoon", "big-ringtail", "rat-grunt"]

const PETE := {fur = "#3a342f", fur2 = "#4a423b", ear = "#a86a68", ear_in = "#c98a88", eyes = "#e0262e", teeth = "#f1ead8",
	armour = "#6b6e6a", armour2 = "#3b3d3a", tail = "#e8a0a0", yellow = "#f2c21b"}
const RG := {fur = "#6e625a", ear = "#a86a68", ear_in = "#d89a98", armour = "#8d9096", dark = "#3b3d3a"}
const FE := {fur = "#c4a574", dark = "#4a3a2a", white = "#f2f2f2", steel = "#b8bcc4", navy = "#20315d", gold = "#e4c04a"}
const RC := {fur = "#8e8e94", dark = "#2e2e34", light = "#e6e6ea", hood = "#6b3fa0"}
const TH := {suit = "#5f7a4a", skin = "#d9a77c", porc = "#f4f6f6"}
const FX := {fur = "#e8772e", cream = "#f6e6c8", sock = "#3a2a22", tip = "#ffffff"}
const WB := {fur = "#c9953f", mane = "#7a4a1e", goat = "#d8d0c0", horn = "#e8dcb8", snake = "#5fa84a", slime = "#8fd14f"}


static func build(r, id: String, variant: String) -> bool:
	match id:
		"pete": _pete(r, variant == "forklift")
		"rat-grunt": _rat_grunt(r)
		"fox": _fox(r)
		"waste-beast": _waste_beast(r)
		"toilet-hat": _toilet_hat(r)
		"fencing-ferret": _fencing_ferret(r)
		"ferret-captain": _ferret_captain(r)
		"parkway-raccoon": _raccoon(r, false)
		"big-ringtail": _raccoon(r, true)
		_: return false
	return true


## Rat snout, buck teeth, big round ears (Pete, Rat Grunt).
static func _rat_head(r, fur, ear, ear_in, teeth, ear_k := 0.62) -> void:
	var hr: float = r.hr
	var hc: Vector3 = r.hc
	r.part("head", ToonRig.cone(hr * 0.5, hr * 1.0), fur, hc + Vector3(0, -hr * 0.2, hr * 0.95), Vector3(90, 0, 0))
	r.part("head", ToonRig.sphere(hr * 0.14), "#d86a7a", hc + Vector3(0, -hr * 0.2, hr * 1.45))
	r.part("head", ToonRig.box(Vector3(hr * 0.28, hr * 0.3, hr * 0.08)), teeth, hc + Vector3(0, -hr * 0.55, hr * 1.05), Vector3(-10, 0, 0), 0.006)
	for sx in [-1.0, 1.0]:
		r.part("head", ToonRig.cyl(hr * ear_k, hr * ear_k, hr * 0.08), ear, hc + Vector3(sx * hr * 0.7, hr * 0.95, -hr * 0.2), Vector3(0, sx * 25, 90 - sx * 20))
		r.part("head", ToonRig.cyl(hr * ear_k * 0.7, hr * ear_k * 0.7, hr * 0.04), ear_in, hc + Vector3(sx * hr * 0.76, hr * 0.95, -hr * 0.17),
			Vector3(0, sx * 25, 90 - sx * 20), 0.0)


static func _pete(r, forklift: bool) -> void:
	var P := PETE
	r.human({h = 1.9, w = 0.85, arm = 1.1, hip = 0.47, skin = P.fur, shirt = P.fur2, sleeve = "long", pants = P.fur2, shoe = "#2a2420",
		hand = "#c98a88", hair = "none", ears = false, nose = false, eyeW = P.eyes, eye = "#ffd040", brows = "#1a1a1a", browTilt = -20.0})
	r.hunch = 0.32
	_rat_head(r, P.fur, P.ear, P.ear_in, P.teeth, 0.8)
	var ch: float = r.dims.chest_h
	var tr: float = r.tr
	# scrap chest armour + one spiky shoulder pad
	r.part("chest", ToonRig.box(Vector3(tr * 2.2, ch * 0.62, tr * 1.9)), P.armour, Vector3(0, ch * 0.12, 0.0), Vector3(0, 0, 4))
	r.part("chest", ToonRig.box(Vector3(tr * 2.3, ch * 0.12, tr * 2.0)), P.armour2, Vector3(0, -ch * 0.08, 0.0), Vector3(0, 0, -6))
	r.part("shoulder_r", ToonRig.sphere(tr * 0.7, Vector3(1, 0.7, 1)), P.armour, Vector3(0, 0.02, 0))
	r.part("shoulder_r", ToonRig.cone(tr * 0.25, tr * 0.6), P.armour2, Vector3(-tr * 0.2, tr * 0.5, 0), Vector3(0, 0, 25))
	r.chain("tail", "pelvis", Vector3(0, 0, -tr * 0.8), Vector3(2.0, 0, 0), 6, 0.16, 0.035, [P.tail], 0.3, 0.5, 0.85, Vector3(-0.2, 0, 0))
	if forklift:
		_forklift(r, P)


## Pete's small forklift (variant 'forklift'): grounded on the rig root, Pete seated on it facing the forks.
static func _forklift(r, P: Dictionary) -> void:
	r.seated = true
	r.seat_h = 0.78
	var y: String = P.yellow
	var dk := "#2a2a2a"
	r.part("root", ToonRig.box(Vector3(0.95, 0.45, 1.25)), y, Vector3(0, 0.45, -0.1))
	r.part("root", ToonRig.box(Vector3(0.95, 0.55, 0.32)), "#3b3d3a", Vector3(0, 0.55, -0.82))
	r.part("root", ToonRig.box(Vector3(0.5, 0.1, 0.42)), dk, Vector3(0, 0.72, -0.12))
	r.part("root", ToonRig.box(Vector3(0.5, 0.5, 0.08)), dk, Vector3(0, 0.98, -0.36), Vector3(-8, 0, 0))
	for wz in [0.35, -0.6]:
		for sx in [-1.0, 1.0]:
			r.part("root", ToonRig.cyl(0.22, 0.22, 0.16), dk, Vector3(sx * 0.5, 0.22, wz), Vector3(0, 0, 90))
	for sx in [-1.0, 1.0]:
		r.part("root", ToonRig.box(Vector3(0.05, 1.45, 0.05)), dk, Vector3(sx * 0.43, 1.38, -0.62))
		r.part("root", ToonRig.box(Vector3(0.08, 2.0, 0.1)), "#5a5a5a", Vector3(sx * 0.28, 1.0, 0.62))
		r.part("root", ToonRig.box(Vector3(0.1, 0.05, 0.85)), "#5a5a5a", Vector3(sx * 0.2, 0.08, 1.05))
	r.part("root", ToonRig.box(Vector3(0.95, 0.05, 1.0)), y, Vector3(0, 2.12, -0.1), Vector3(-4, 0, 0))
	r.part("root", ToonRig.box(Vector3(0.62, 0.5, 0.06)), "#5a5a5a", Vector3(0, 0.38, 0.68))
	r.part("root", ToonRig.torus(0.1, 0.14), dk, Vector3(0, 1.05, 0.38), Vector3(-50, 0, 0))


static func _rat_grunt(r) -> void:
	r.human({h = 1.1, w = 0.95, hip = 0.42, skin = RG.fur, shirt = RG.fur, pants = RG.dark, shoe = "#3a2a22", hand = "#d9a0a0",
		hair = "none", ears = false, nose = false, eyeW = "#ffffff", eye = "#c02020", brows = "#2a2020"})
	r.hunch = 0.22
	_rat_head(r, RG.fur, RG.ear, RG.ear_in, "#f1ead8", 0.55)
	var hr: float = r.hr
	var tr: float = r.tr
	var ch: float = r.dims.chest_h
	r.part("chest", ToonRig.box(Vector3(tr * 2.2, ch * 0.7, tr * 1.9)), RG.armour, Vector3(0, ch * 0.08, 0))
	r.part("chest", ToonRig.box(Vector3(tr * 0.5, ch * 0.5, 0.03)), RG.dark, Vector3(tr * 0.3, ch * 0.1, tr * 0.96), Vector3(0, 0, 12), 0.0)
	# cooking-pot helmet
	r.part("head", ToonRig.sphere(hr * 1.05, Vector3(1, 0.6, 1)), RG.armour, r.hc + Vector3(0, hr * 0.45, -hr * 0.05))
	r.part("head", ToonRig.box(Vector3(hr * 0.6, hr * 0.12, hr * 0.12)), RG.dark, r.hc + Vector3(hr * 1.1, hr * 0.5, 0))
	# pipe club
	r.part("hand_r", ToonRig.cyl(0.03, 0.03, 0.5), "#7a7f86", Vector3(0, -0.02, 0.18), Vector3(75, 0, 0))
	r.chain("tail", "pelvis", Vector3(0, 0, -tr * 0.8), Vector3(2.1, 0, 0), 4, 0.11, 0.025, ["#e8a0a0"], 0.35, 0.8, 0.85, Vector3(-0.2, 0, 0))


static func _fox(r) -> void:
	var F := FX
	r.quad_body({h = 1.3, len = 1.05, leg_h = 0.42, br = 0.21, lr = 0.05, body = F.fur, leg = F.fur, paw = F.sock})
	r.part("torso", ToonRig.sphere(0.17, Vector3(1, 1, 1.2)), F.cream, Vector3(0, -0.04, 0.38))
	r.part("qhead", ToonRig.capsule(0.09, 0.36), F.fur, Vector3(0, 0.12, 0.03), Vector3(25, 0, 0))
	r.part("qhead", ToonRig.sphere(0.15, Vector3(1.1, 0.95, 1.0)), F.fur, Vector3(0, 0.3, 0.1))
	r.part("qhead", ToonRig.cone(0.1, 0.26), F.fur, Vector3(0, 0.26, 0.3), Vector3(90, 0, 0))
	r.part("qhead", ToonRig.sphere(0.035), "#111111", Vector3(0, 0.26, 0.43))
	r.add_joint("jaw", "qhead", Vector3(0, 0.22, 0.2))
	r.part("jaw", ToonRig.cone(0.06, 0.2), F.cream, Vector3(0, -0.01, 0.1), Vector3(90, 0, 0))
	for sx in [-1.0, 1.0]:
		r.part("qhead", ToonRig.cone(0.08, 0.2), F.fur, Vector3(sx * 0.09, 0.47, 0.05), Vector3(-10, 0, -sx * 15))
		r.part("qhead", ToonRig.cone(0.045, 0.12), F.sock, Vector3(sx * 0.095, 0.5, 0.075), Vector3(-10, 0, -sx * 15), 0.0)
		r.part("qhead", ToonRig.sphere(0.04), "#ffe680", Vector3(sx * 0.08, 0.34, 0.22), Vector3.ZERO, 0.005)
		r.part("qhead", ToonRig.sphere(0.02), "#111111", Vector3(sx * 0.085, 0.34, 0.255), Vector3.ZERO, 0.0)
		r.part("qhead", ToonRig.sphere(0.07, Vector3(1, 0.7, 1)), F.cream, Vector3(sx * 0.1, 0.24, 0.16))
		r.part("qhead", ToonRig.box(Vector3(0.08, 0.02, 0.03)), "#3a1a0a", Vector3(sx * 0.08, 0.39, 0.23), Vector3(0, 0, sx * 22), 0.0)
	# big bushy tail with a white tip
	r.chain("tail", "torso", Vector3(0, 0.1, -0.55), Vector3(2.2, 0, 0), 4, 0.16, 0.08, [F.fur, F.fur, F.fur, F.tip], 0.3, 0.7, 1.12,
		Vector3(-0.22, 0, 0))
	r.add_bag("jaw", Vector3(0, 0.0, 0.14), Vector3.ZERO, 0.7)


static func _waste_beast(r) -> void:
	var W := WB
	r.quad_body({h = 2.35, len = 1.6, leg_h = 0.62, br = 0.42, lr = 0.13, body = W.fur, leg = W.fur, paw = W.mane})
	# lion head + mane
	r.part("qhead", ToonRig.sphere(0.5, Vector3(1.0, 1.0, 0.8)), W.mane, Vector3(0, 0.45, -0.02))
	for a in [-60.0, 0.0, 60.0]:
		var v := Vector3(sin(deg_to_rad(a)) * 0.45, 0.45 + cos(deg_to_rad(a)) * 0.45, -0.1)
		r.part("qhead", ToonRig.cone(0.16, 0.3), W.mane, v, Vector3(0, 0, -a))
	r.part("qhead", ToonRig.sphere(0.3), W.fur, Vector3(0, 0.45, 0.22))
	r.part("qhead", ToonRig.sphere(0.17, Vector3(1.2, 0.8, 1)), "#e8c890", Vector3(0, 0.36, 0.45))
	r.part("qhead", ToonRig.sphere(0.07), "#3a2418", Vector3(0, 0.43, 0.6))
	r.add_joint("jaw", "qhead", Vector3(0, 0.28, 0.35))
	r.part("jaw", ToonRig.box(Vector3(0.24, 0.07, 0.22)), "#e8c890", Vector3(0, -0.02, 0.08))
	for sx in [-1.0, 1.0]:
		r.part("qhead", ToonRig.sphere(0.075), "#ffffff", Vector3(sx * 0.13, 0.56, 0.44), Vector3.ZERO, 0.008)
		r.part("qhead", ToonRig.sphere(0.04), "#1a1a1a", Vector3(sx * 0.14, 0.55, 0.51), Vector3.ZERO, 0.0)
		# goat head on each shoulder
		var g := "goat_" + ("r" if sx < 0 else "l")
		r.add_joint(g, "torso", Vector3(sx * 0.36, 0.3, 0.5))
		r.j[g].rotation = Vector3(0, 0, -sx * 0.35)
		r.part(g, ToonRig.capsule(0.1, 0.5), "#b8ae9c", Vector3(0, 0.22, 0))
		r.part(g, ToonRig.capsule(0.15, 0.5), "#b8ae9c", Vector3(0, 0.5, 0.15), Vector3(65, 0, 0))
		r.part(g, ToonRig.cone(0.06, 0.36), "#5a4a3a", Vector3(sx * 0.06, 0.72, -0.06), Vector3(-50, 0, -sx * 12))
		r.part(g, ToonRig.sphere(0.055), "#ffe060", Vector3(sx * 0.12, 0.58, 0.2), Vector3.ZERO, 0.006)
		r.waves.append([g, r.j[g].rotation, Vector3(0.15, 0, 0.1), 0.9 + 0.2 * sx, 0.3 * sx])
		# snake tails
		var sn := "snake" + ("r" if sx < 0 else "l")
		r.chain(sn, "torso", Vector3(sx * 0.15, 0.2, -0.85), Vector3(2.3, 0, sx * 0.3), 3, 0.28, 0.07, [W.snake], 0.35, 0.9 + 0.15 * sx, 0.9,
			Vector3(-0.35, 0, 0))
		r.part(sn + "2", ToonRig.sphere(0.1, Vector3(1, 0.8, 1.3)), W.snake, Vector3(0, -0.3, 0.04))
		r.part(sn + "2", ToonRig.sphere(0.03), W.slime, Vector3(sx * 0.06, -0.3, 0.1), Vector3.ZERO, 0.0)
	r.add_bag("jaw", Vector3(0, 0.0, 0.2), Vector3.ZERO, 1.2)


static func _toilet_hat(r) -> void:
	var T := TH
	r.human({h = 1.55, w = 1.05, skin = T.skin, shirt = T.suit, sleeve = "long", pants = "#4d633c", shoe = "#3a2a22", hair = "short",
		hairC = "#3a2a1a", brows = "#3a2a1a", browTilt = -12.0, stache = "#3a2a1a"})
	var hr: float = r.hr
	var hc: Vector3 = r.hc
	var ch: float = r.dims.chest_h
	r.part("chest", ToonRig.box(Vector3(r.tr * 0.5, ch * 0.7, 0.03)), "#f4f4f0", Vector3(0, ch * 0.12, r.tr * 0.8))
	r.part("chest", ToonRig.box(Vector3(0.05, ch * 0.5, 0.035)), "#c0392b", Vector3(0, ch * 0.1, r.tr * 0.8 + 0.01))
	# porcelain toilet worn as a hat: bowl, seat, tank, lid, flush lever
	r.part("head", ToonRig.cyl(hr * 0.95, hr * 0.6, hr * 0.75), T.porc, hc + Vector3(0, hr * 1.05, hr * 0.1))
	r.part("head", ToonRig.torus(hr * 0.62, hr * 1.0), "#e8e8e0", hc + Vector3(0, hr * 1.45, hr * 0.1))
	r.part("head", ToonRig.box(Vector3(hr * 1.5, hr * 1.1, hr * 0.55)), T.porc, hc + Vector3(0, hr * 1.85, -hr * 0.75))
	r.part("head", ToonRig.box(Vector3(hr * 1.6, hr * 0.12, hr * 0.65)), "#e8e8e0", hc + Vector3(0, hr * 2.45, -hr * 0.75))
	r.part("head", ToonRig.box(Vector3(hr * 0.35, hr * 0.08, hr * 0.08)), "#b8bcc4", hc + Vector3(-hr * 0.55, hr * 2.15, -hr * 0.45))
	# plunger
	r.part("hand_r", ToonRig.cyl(0.02, 0.02, 0.75), "#a8783a", Vector3(0, -0.02, 0.22), Vector3(80, 0, 0))
	r.part("hand_r", ToonRig.cyl(0.04, 0.1, 0.1), "#c0262e", Vector3(0, 0.05, 0.6), Vector3(80, 0, 0))


## Ferret / raccoon face: snout, dark eye-mask band, small round ears.
static func _mustelid_head(r, fur, mask, light, ear_k := 0.28) -> void:
	var hr: float = r.hr
	var hc: Vector3 = r.hc
	r.part("head", ToonRig.box(Vector3(hr * 1.75, hr * 0.38, hr * 0.7)), mask, hc + Vector3(0, hr * 0.12, hr * 0.42), Vector3(0, 0, 0), 0.0)
	r.part("head", ToonRig.cone(hr * 0.42, hr * 0.7), light, hc + Vector3(0, -hr * 0.25, hr * 0.95), Vector3(90, 0, 0))
	r.part("head", ToonRig.sphere(hr * 0.13), "#1a1a1a", hc + Vector3(0, -hr * 0.25, hr * 1.3))
	for sx in [-1.0, 1.0]:
		r.part("head", ToonRig.sphere(hr * ear_k, Vector3(1, 1, 0.5)), fur, hc + Vector3(sx * hr * 0.72, hr * 0.8, -hr * 0.1))


static func _fencing_ferret(r) -> void:
	var F := FE
	r.human({h = 1.4, w = 0.82, hip = 0.45, skin = F.fur, shirt = F.white, sleeve = "long", pants = "#ececec", shoe = "#5a4636", hand = F.dark,
		hair = "none", ears = false, nose = false})
	var hr: float = r.hr
	var hc: Vector3 = r.hc
	# fencing mask covering the face + bib
	r.part("head", ToonRig.sphere(hr * 0.9, Vector3(1, 1.05, 0.95)), "#2a2a2e", hc + Vector3(0, 0, hr * 0.32))
	for i in 3:
		r.part("head", ToonRig.torus(hr * 0.8 - i * 0.002, hr * 0.84), "#5a5a60", hc + Vector3(0, (i - 1) * hr * 0.35, hr * 0.32), Vector3.ZERO, 0.0)
	r.part("head", ToonRig.box(Vector3(hr * 1.3, hr * 0.5, hr * 0.2)), F.white, hc + Vector3(0, -hr * 0.95, hr * 0.55))
	for sx in [-1.0, 1.0]:
		r.part("head", ToonRig.sphere(hr * 0.25, Vector3(1, 1, 0.5)), F.fur, hc + Vector3(sx * hr * 0.7, hr * 0.78, -hr * 0.25))
	r.part("chest", ToonRig.box(Vector3(r.tr * 0.9, r.tr * 0.9, 0.03)), "#c0392b", Vector3(r.tr * 0.3, r.dims.chest_h * 0.15, r.tr * 0.8), Vector3(0, 0, 0), 0.0)
	# foil: grip, bell guard, long blade
	r.part("hand_r", ToonRig.cyl(0.07, 0.0, 0.06), F.steel, Vector3(0, -0.02, 0.06), Vector3(90, 0, 0))
	r.part("hand_r", ToonRig.cyl(0.006, 0.01, 0.9), F.steel, Vector3(0, -0.02, 0.52), Vector3(90, 0, 0), 0.006)
	r.chain("tail", "pelvis", Vector3(0, 0, -r.tr * 0.8), Vector3(2.1, 0, 0), 3, 0.12, 0.04, [F.fur, F.dark], 0.3, 0.8, 0.9, Vector3(-0.2, 0, 0))


static func _ferret_captain(r) -> void:
	var F := FE
	r.human({h = 2.1, w = 1.05, skin = F.fur, shirt = F.navy, sleeve = "long", pants = F.navy, shoe = "#1a1a1a", hand = F.fur,
		hair = "none", ears = false, nose = false, brows = F.dark, browTilt = -15.0})
	_mustelid_head(r, F.fur, F.dark, F.white)
	r.cap(F.navy, "#111111")
	var hr: float = r.hr
	var tr: float = r.tr
	var ch: float = r.dims.chest_h
	r.part("head", ToonRig.sphere(hr * 0.16), F.gold, r.hc + Vector3(0, hr * 0.75, hr * 0.85), Vector3.ZERO, 0.0)
	for sx in [-1.0, 1.0]:
		r.part("chest", ToonRig.box(Vector3(tr * 0.7, 0.03, tr * 0.8)), F.gold, Vector3(sx * tr * 1.0, ch * 0.48, 0))
	r.part("chest", ToonRig.box(Vector3(0.03, ch * 0.7, 0.02)), F.gold, Vector3(0, ch * 0.05, tr * 0.83), Vector3.ZERO, 0.0)
	r.part("pelvis", ToonRig.torus(tr * 0.9, tr * 1.05), F.white, Vector3(0, 0.06, 0))
	# sabre
	r.part("hand_r", ToonRig.torus(0.035, 0.06), F.gold, Vector3(0, -0.02, 0.06), Vector3(90, 0, 0))
	r.part("hand_r", ToonRig.box(Vector3(0.015, 0.05, 0.95)), F.steel, Vector3(0, -0.02, 0.55), Vector3(-4, 0, 0))
	r.chain("tail", "pelvis", Vector3(0, 0, -tr * 0.8), Vector3(2.1, 0, 0), 3, 0.17, 0.055, [F.fur, F.dark], 0.3, 0.6, 0.9, Vector3(-0.2, 0, 0))


static func _raccoon(r, big: bool) -> void:
	var R := RC
	if big:
		r.human({h = 2.35, w = 1.55, arm = 1.05, belly = 0.6, skin = R.fur, shirt = "#6c6a72", pants = "#3b3a42", shoe = "#232323",
			hand = "#4a4850", hair = "none", ears = false, nose = false, brows = R.dark, browTilt = -18.0})
	else:
		r.human({h = 1.5, w = 1.0, skin = R.fur, shirt = R.hood, sleeve = "long", pants = "#3a3a44", shoe = "#e8e8e8", hand = R.dark,
			hair = "none", ears = false, nose = false, brows = R.dark})
		r.hunch = 0.12
	_mustelid_head(r, R.fur, R.dark, R.light, 0.32)
	var hr: float = r.hr
	var tr: float = r.tr
	var ch: float = r.dims.chest_h
	if big:
		# gold chain + medallion
		r.part("chest", ToonRig.torus(tr * 0.55, tr * 0.68), "#e8c030", Vector3(0, ch * 0.32, tr * 0.25), Vector3(-35, 0, 0))
		r.part("chest", ToonRig.cyl(tr * 0.2, tr * 0.2, 0.03), "#e8c030", Vector3(0, ch * 0.1, r.front_z + 0.01), Vector3(80, 0, 0))
		r.part("hand_r", ToonRig.torus(r.arm_r * 1.2, r.arm_r * 1.6), "#e8c030", Vector3(0, 0.03, 0), Vector3.ZERO, 0.0)
		r.part("head", ToonRig.box(Vector3(hr * 1.4, hr * 0.28, hr * 0.12)), "#111111", r.hc + Vector3(0, hr * 0.14, hr * 0.95))
	else:
		# hood (down, bunched at the neck) + drawstrings, traffic cone in the back hand
		r.part("chest", ToonRig.sphere(tr * 0.8, Vector3(1.3, 0.6, 1)), R.hood, Vector3(0, ch * 0.5, -tr * 0.5))
		r.part("chest", ToonRig.box(Vector3(tr * 1.2, ch * 0.25, 0.03)), "#5a3290", Vector3(0, -ch * 0.2, tr * 0.8), Vector3.ZERO, 0.0)
		r.part("hand_l", ToonRig.cone(0.09, 0.32), "#f07020", Vector3(0, -0.05, 0.08), Vector3(160, 0, 0))
		r.part("hand_l", ToonRig.cyl(0.055, 0.065, 0.05), "#ffffff", Vector3(0, -0.08, 0.07), Vector3(160, 0, 0), 0.0)
	r.chain("tail", "pelvis", Vector3(0, 0, -tr * 0.8), Vector3(2.15, 0, 0), 4, 0.12 * (1.5 if big else 1.0), 0.06 * (1.5 if big else 1.0),
		[R.fur, R.dark], 0.25, 0.7, 1.0, Vector3(-0.15, 0, 0))
