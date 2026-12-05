extends RefCounted
## Procedural toon cast registry (ARCHITECTURE §5). Every non-Ned character id from clubpharmacy CHAR_IDS (plus a procedural
## 'ned' fallback) is assembled at runtime on a CastRig (a ToonRig subclass, below).
##   var rig := CastIndex.build("pete")                     # const CastIndex := preload("res://render/chars/cast_index.gd")
##   var rig := CastIndex.build_variant("pete", "forklift")
##   rig.apply_pose(pose, phase, t); rig.set_flash(v)
## Unknown ids get a neutral grey placeholder rig: never null, never an error.
## Builders live in cast_heroes.gd / cast_villains.gd / cast_shoppers.gd: each has `const IDS` and
## `static func build(r, id, variant) -> bool` that fills a fresh CastRig through its helpers (human(), quad_body(), chain()...).

const Heroes := preload("res://render/chars/cast_heroes.gd")
const Villains := preload("res://render/chars/cast_villains.gd")
const Shoppers := preload("res://render/chars/cast_shoppers.gd")


static func ids() -> PackedStringArray:
	var out := PackedStringArray()
	for a in [Heroes.IDS, Villains.IDS, Shoppers.IDS]:
		for id in a:
			out.append(id)
	return out


static func build(id: String) -> Node3D:
	return build_variant(id, "")


static func build_variant(id: String, variant: String) -> Node3D:
	var r := CastRig.new()
	r.char_id = id
	r.variant = variant
	r.name = id if id != "" else "unknown"
	var ok := false
	if id in Heroes.IDS:
		ok = Heroes.build(r, id, variant)
	elif id in Villains.IDS:
		ok = Villains.build(r, id, variant)
	elif id in Shoppers.IDS:
		ok = Shoppers.build(r, id, variant)
	if not ok or r.j.is_empty():
		r.free()
		r = CastRig.new()
		r.char_id = id
		r.name = "placeholder"
		r.human({h = 1.65, skin = "#c8c8c8", shirt = "#9a9aa4", pants = "#6a6a74", shoe = "#4a4a50", hair = "none"})
	r.finish()
	return r


## ToonRig with cast helpers: humanoid assembly, quadruped gait, calm bag, hunch, seated mode and swaying chains.
class CastRig extends ToonRig:
	var char_id := ""
	var variant := ""
	var hunch := 0.0                ## constant forward lean of the spine (rad)
	var seated := false             ## pelvis pinned at seat_h, legs folded (Pete on his forklift)
	var seat_h := 0.0
	var hr := 0.1                   ## head radius (humans)
	var hc := Vector3.ZERO          ## head centre in head-joint space
	var tr := 0.1                   ## torso radius
	var arm_r := 0.04
	var leg_r := 0.05
	var front_z := 0.1               ## chest front (incl. belly) for the calm bag
	var bag: Node3D                 ## white prescription bag, visible only in the calm pose
	var waves: Array = []           ## [joint, base_rot, amp_vec, hz, phase] swaying chains (tails, scarves, receipts)
	var wave_k := 1.0
	var q := {}                     ## quadruped params

	func setup(o := {}) -> ToonRig:
		super.setup(o)
		j["root"] = self
		return self

	# ---------------------------------------------------------------- humanoid

	## Humanoid body + face from a spec dictionary (keys optional):
	## h, w (girth), arm (arm length k), hip (hip height / h), torso (chest k), skin, shirt, pants, shoe, hand, sleeve ("long"),
	## shorts, belly, hair (short|slick|bun|tuft|curly|wild|bald|cowlick|none), hairC, sides (bald side tufts), eye (pupil colour),
	## eyeW (eye white colour), eyeK (eye size k), ears (false), nose (colour or false), glasses, shades, stache, beard, brows (colour), gown, coat.
	func human(s: Dictionary) -> void:
		var h: float = s.get("h", 1.65)
		var w: float = s.get("w", 1.0)
		var ak: float = s.get("arm", 1.0)
		leg_r = h * 0.034 * sqrt(w) * float(s.get("leg", 1.0))
		arm_r = h * 0.027 * sqrt(w) * float(s.get("armr", 1.0))
		tr = h * 0.08 * w
		var hip_h: float = h * float(s.get("hip", 0.47))
		var chest_h: float = h * 0.29 * float(s.get("torso", 1.0))
		var neck_h := h * 0.03
		var top := hip_h + 0.02 + chest_h + neck_h
		hr = maxf((h - top) / 1.92, h * 0.06)
		var legs := hip_h - leg_r * 0.85
		setup({height = h, hip_h = hip_h, chest_h = chest_h, neck_h = neck_h, shoulder_w = tr + arm_r * 0.5, hip_w = tr * 0.5,
			upper_arm = h * 0.165 * ak, forearm = h * 0.15 * ak, thigh = legs * 0.52, shin = legs * 0.48})
		hc = Vector3(0, hr * 0.92, 0)
		var d := dims
		var skin = s.get("skin", "#e0b48c")
		var shirt = s.get("shirt", "#5a7ab0")
		var pants = s.get("pants", "#3a3f55")
		var torso_c = s.get("coat", shirt)
		# torso, pelvis, belly, neck
		var tm := part("chest", capsule(tr, d.chest_h * 1.12), torso_c, Vector3(0, d.chest_h * 0.02, 0))
		tm.scale = Vector3(1, 1, 0.82)
		part("pelvis", sphere(tr * 0.96, Vector3(1, 0.75, 0.85)), pants, Vector3(0, 0.02, 0))
		var belly: float = s.get("belly", 0.0)
		front_z = tr * 0.82 if belly <= 0.0 else tr * (1.05 + 0.45 * belly)
		if belly > 0.0:
			part("chest", sphere(tr * (0.75 + 0.25 * belly)), torso_c, Vector3(0, -d.chest_h * 0.22, tr * (0.3 + 0.2 * belly)))
		part("neck", cyl(arm_r * 1.1, arm_r * 1.2, neck_h * 2.2), skin, Vector3(0, neck_h * 0.4, 0))
		if s.has("gown"):
			part("pelvis", cyl(tr * 0.95, tr * 1.3, d.chest_h * 0.85), s.gown, Vector3(0, -d.chest_h * 0.25, 0))
		if s.has("coat"):
			part("pelvis", cyl(tr * 1.0, tr * 1.28, hip_h * 0.5), s.coat, Vector3(0, -hip_h * 0.2, 0))
		# arms
		var fore = shirt if s.get("sleeve", "") == "long" else skin
		var hand = s.get("hand", skin)
		var upper = s.get("coat", shirt)
		if s.has("coat"):
			fore = s.coat
		for side in ["r", "l"]:
			part("shoulder_" + side, capsule(arm_r, d.upper_arm + arm_r), upper, Vector3(0, -d.upper_arm * 0.5, 0))
			part("elbow_" + side, capsule(arm_r * 0.9, d.forearm + arm_r), fore, Vector3(0, -d.forearm * 0.5, 0))
			part("hand_" + side, sphere(arm_r * 1.35), hand, Vector3(0, -0.015, 0))
			part("hip_" + side, capsule(leg_r, d.thigh + leg_r), pants, Vector3(0, -d.thigh * 0.5, 0))
			part("knee_" + side, capsule(leg_r * 0.88, d.shin + leg_r), skin if s.get("shorts", false) else pants,
				Vector3(0, -d.shin * 0.5, 0))
			part("foot_" + side, box(Vector3(leg_r * 1.9, leg_r * 1.1, leg_r * 3.4)), s.get("shoe", "#3a2a22"),
				Vector3(0, -leg_r * 0.3, leg_r * 0.9))
		# head + face
		part("head", sphere(hr, s.get("headsq", Vector3.ONE)), skin, hc)
		face(s)
		hair(String(s.get("hair", "short")), s.get("hairC", "#5a3b22"), s.get("sides", false))

	func face(s: Dictionary) -> void:
		var skin = s.get("skin", "#e0b48c")
		var dark := "#1a1a1a"
		if s.get("shades", false):
			part("head", box(Vector3(hr * 1.25, hr * 0.28, hr * 0.12)), dark, hc + Vector3(0, hr * 0.14, hr * 0.95))
			for sx in [-1.0, 1.0]:
				part("head", box(Vector3(hr * 0.06, hr * 0.06, hr * 0.9)), dark, hc + Vector3(sx * hr * 0.9, hr * 0.16, hr * 0.42))
		else:
			for sx in [-1.0, 1.0]:
				var ek: float = s.get("eyeK", 1.0)
				part("head", sphere(hr * 0.21 * ek), s.get("eyeW", "#ffffff"), hc + Vector3(sx * hr * 0.35, hr * 0.12, hr * (0.82 + 0.1 * (ek - 1.0))), Vector3.ZERO, 0.006)
				part("head", sphere(hr * 0.1), s.get("eye", dark), hc + Vector3(sx * hr * 0.37, hr * 0.1, hr * (1.0 + 0.2 * (ek - 1.0))), Vector3.ZERO, 0.0)
		if s.has("brows"):
			for sx in [-1.0, 1.0]:
				part("head", box(Vector3(hr * 0.34, hr * 0.08, hr * 0.1)), s.brows, hc + Vector3(sx * hr * 0.35, hr * 0.38, hr * 0.9),
					Vector3(0, 0, sx * float(s.get("browTilt", 14.0))), 0.0)
		var nose = s.get("nose", skin)
		if nose is String or nose is Color:
			part("head", sphere(hr * 0.17), nose, hc + Vector3(0, -hr * 0.06, hr * 1.02))
		if s.get("ears", true):
			for sx in [-1.0, 1.0]:
				part("head", sphere(hr * 0.17, Vector3(0.6, 1, 1)), skin, hc + Vector3(sx * hr * 0.98, 0, -hr * 0.05))
		if s.has("stache"):
			part("head", box(Vector3(hr * 0.8, hr * 0.17, hr * 0.24)), s.stache, hc + Vector3(0, -hr * 0.3, hr * 0.92), Vector3(8, 0, 0))
		if s.has("beard"):
			part("head", sphere(hr * 0.78, Vector3(1, 0.75, 0.9)), s.beard, hc + Vector3(0, -hr * 0.45, hr * 0.32))
		if s.get("glasses", false):
			glasses(String(s.get("glassC", dark)))

	func glasses(c: String, k := 1.0) -> void:
		for sx in [-1.0, 1.0]:
			part("head", torus(hr * 0.17 * k, hr * 0.25 * k), c, hc + Vector3(sx * hr * 0.36, hr * 0.12, hr * 1.0), Vector3(90, 0, 0), 0.0)
			part("head", box(Vector3(hr * 0.06, hr * 0.06, hr * 0.85)), c, hc + Vector3(sx * hr * 0.88, hr * 0.14, hr * 0.5), Vector3.ZERO, 0.0)

	func hair(style: String, c, sides := false) -> void:
		match style:
			"none", "bald":
				pass
			"curly":
				for p in [Vector3(0, 0.75, 0), Vector3(0.55, 0.5, 0.1), Vector3(-0.55, 0.5, 0.1), Vector3(0.42, 0.4, -0.5),
						Vector3(-0.42, 0.4, -0.5)]:
					part("head", sphere(hr * 0.52), c, hc + p * hr)
			"wild":
				part("head", sphere(hr * 1.3, Vector3(1.1, 0.8, 1.0)), c, hc + Vector3(0, hr * 0.4, -hr * 0.3))
				for a in [-50.0, 0.0, 50.0]:
					part("head", cone(hr * 0.3, hr * 0.7), c, hc + Vector3(sin(deg_to_rad(a)) * hr * 1.1, hr * 1.1, -hr * 0.4), Vector3(-30, 0, -a))
			_:
				part("head", sphere(hr * 1.07, Vector3(1, 0.6, 1.02)), c, hc + Vector3(0, hr * 0.45, -hr * 0.06))
				part("head", sphere(hr * 0.99, Vector3(1, 0.9, 0.85)), c, hc + Vector3(0, hr * 0.12, -hr * 0.22))
				match style:
					"bun":
						part("head", sphere(hr * 0.42), c, hc + Vector3(0, hr * 0.8, -hr * 0.55))
					"tuft":
						part("head", cone(hr * 0.25, hr * 0.55), c, hc + Vector3(0, hr * 1.05, 0.1 * hr), Vector3(15, 0, 0))
					"cowlick":
						part("head", cone(hr * 0.16, hr * 0.45), c, hc + Vector3(0, hr * 1.02, -hr * 0.2), Vector3(-35, 0, 0))
					"slick":
						part("head", sphere(hr * 0.5, Vector3(1.4, 0.6, 1.2)), c, hc + Vector3(0, hr * 0.85, hr * 0.25))
		if sides:
			for sx in [-1.0, 1.0]:
				part("head", sphere(hr * 0.35), c, hc + Vector3(sx * hr * 0.85, hr * 0.05, -hr * 0.3))

	## Cap with a forward brim.
	func cap(c, brim = null) -> void:
		part("head", sphere(hr * 1.06, Vector3(1, 0.62, 1.02)), c, hc + Vector3(0, hr * 0.5, -hr * 0.02))
		part("head", box(Vector3(hr * 1.1, hr * 0.08, hr * 0.8)), c if brim == null else brim, hc + Vector3(0, hr * 0.5, hr * 1.0))

	## Swaying chain of capsules (tails, scarves, receipts) hanging along -Y from `pos` on `parent`, first joint rotated by rot.
	func chain(nm: String, parent: String, pos: Vector3, rot: Vector3, n: int, seg: float, rad: float, colors: Array,
			amp := 0.25, hz := 0.8, taper := 0.88, curl := Vector3.ZERO, axis := Vector3(1, 0, 0)) -> void:
		var prev := parent
		var r := rad
		for i in n:
			var jn := "%s%d" % [nm, i]
			add_joint(jn, prev, pos if i == 0 else Vector3(0, -seg, 0))
			j[jn].rotation = rot if i == 0 else curl
			part(jn, capsule(r, seg + r * 1.5), colors[i % colors.size()], Vector3(0, -seg * 0.5, 0))
			waves.append([jn, j[jn].rotation, axis * amp * (0.6 + 0.4 * float(i) / maxf(1.0, n - 1.0)), hz, float(i) * 0.12])
			prev = jn
			r *= taper

	# ---------------------------------------------------------------- quadruped

	## Quadruped torso + 4 legs. s: h (head-top height), len (body length), leg_h (ground to belly), br (body radius),
	## lr (leg radius), body/leg/paw colours. Adds joints torso, leg_fr/fl/br/bl, qhead (neck base at the front-top of the torso).
	func quad_body(s: Dictionary) -> void:
		quadruped = true
		var h: float = s.h
		var L: float = s.len
		var leg_h: float = s.leg_h
		var br: float = s.br
		var lr: float = s.get("lr", br * 0.28)
		setup({height = h})
		var ty := leg_h + br * 0.75
		add_joint("torso", "body", Vector3(0, ty, 0))
		part("torso", capsule(br, L), s.body, Vector3.ZERO, Vector3(90, 0, 0))
		var reach := ty - br * 0.35
		for lg in [["fr", L * 0.3, -1.0], ["fl", L * 0.3, 1.0], ["br", -L * 0.3, -1.0], ["bl", -L * 0.3, 1.0]]:
			var jn: String = "leg_" + lg[0]
			add_joint(jn, "torso", Vector3(lg[2] * br * 0.55, -br * 0.35, lg[1]))
			var front: bool = lg[0].begins_with("f")
			part(jn, capsule(lr * (1.15 if not front else 1.0), reach - lr), s.get("leg", s.body), Vector3(0, -(reach - lr) * 0.5, 0))
			part(jn, sphere(lr * 1.25, Vector3(1, 0.7, 1.4)), s.get("paw", s.get("leg", s.body)), Vector3(0, -reach + lr * 0.85, lr * 0.4))
		add_joint("qhead", "torso", Vector3(0, br * 0.55, L * 0.5 + br * 0.4))
		q = {h = h, len = L, br = br, ty = ty}

	func _quad_pose(pn: String, ph: float, t: float) -> void:
		var p := BipedPose.pose(pn, ph, t)
		apply_body(p)
		var lie: float = p.lie
		var br: float = q.br
		var L: float = q.len
		j.body.rotation = Vector3(0, p.spin, lie * PI * 0.5)
		j.body.position = Vector3(0, p.bob * 0.01 + lie * br * 1.1, 0)
		var legs := [0.0, 0.0, 0.0, 0.0]   # fr fl br bl, world swing (+ forward)
		var pitch := 0.0
		var tz := 0.0
		var ty := 0.0
		var hp := 0.0
		var jaw := 0.08
		wave_k = 1.0
		var k := 0.0
		if pn in ["attack1", "attack2", "attack3", "throw"]:
			var win := 0.35 if pn == "attack3" else 0.3
			k = -BipedPose.ease01(ph / win) * 0.5 if ph < win else (1.0 if ph < 0.6 else 1.0 - BipedPose.ease01((ph - 0.6) / 0.4))
		match pn:
			"walk", "enter":
				var w := BipedPose.osc(t, 2.0)
				legs = [0.5 * w, -0.5 * w, -0.5 * w, 0.5 * w]
				ty = absf(BipedPose.osc(t, 4.0)) * 0.03
				hp = 0.05 * BipedPose.osc(t, 4.0)
				wave_k = 1.6
			"attack1", "attack2":
				tz = 0.22 * L * k
				hp = 0.35 * k
				jaw = 0.1 + 0.7 * maxf(0.0, k)
				legs = [0.6 * k, 0.4 * k, -0.4 * k, -0.2 * k]
			"attack3":
				pitch = -0.75 * maxf(0.0, k) + 0.15 * maxf(0.0, -k)
				ty = 0.25 * L * maxf(0.0, k) * 0.6
				legs = [1.1 * maxf(0.0, k), 0.8 * maxf(0.0, k), 0.0, 0.0]
				jaw = 0.1 + 0.8 * maxf(0.0, k)
			"throw":
				hp = -0.8 * k
				jaw = 0.5 * maxf(0.0, -k)
			"jump":
				legs = [0.9, 0.7, -0.9, -0.7]
				pitch = -0.12
			"jumpAttack":
				legs = [1.3, 1.1, -1.1, -0.9]
				pitch = 0.12
				hp = 0.3
				jaw = 0.8
			"hurt":
				var kk := 1.0 - ph
				tz = -0.12 * L * kk
				pitch = -0.2 * kk
				hp = -0.5 * kk
				jaw = 0.5 * kk
			"down", "ko":
				legs = [0.5, 0.2, -0.3, -0.6]
				hp = -0.2
				jaw = 0.35
				wave_k = 0.0
			"getup":
				legs = [0.5 * (1.0 - ph), 0.2, -0.3 * (1.0 - ph), -0.6 * (1.0 - ph)]
			"special":
				jaw = 0.8
				legs = [0.7, -0.7, 0.7, -0.7]
				wave_k = 2.5
			"taunt", "calm":
				pitch = -0.45
				ty = -0.13 * L
				legs = [0.0, 0.0, 1.3, 1.3]
				hp = -0.25 + (0.0 if pn == "calm" else 0.15 * BipedPose.osc(t, 2.0))
				jaw = 0.1 if pn == "calm" else 0.1 + 0.5 * absf(BipedPose.osc(t, 2.0))
				wave_k = 2.8
			_:
				ty = 0.008 * BipedPose.osc(t, 0.6)
				hp = 0.05 * BipedPose.osc(t, 0.6)
		j.torso.position = Vector3(0, float(q.ty) + ty, tz)
		j.torso.rotation = Vector3(pitch, 0, 0)
		var names := ["leg_fr", "leg_fl", "leg_br", "leg_bl"]
		for i in 4:
			j[names[i]].rotation = Vector3(-float(legs[i]) - pitch, 0, 0)
		j.qhead.rotation = Vector3(hp - pitch * 0.6, 0, 0)
		if j.has("jaw"):
			j.jaw.rotation = Vector3(jaw, 0, 0)

	# ---------------------------------------------------------------- posing

	func apply_pose(pose_name: String, phase: float, t: float) -> void:
		if j.is_empty():
			return
		if quadruped:
			_quad_pose(pose_name, phase, t)
		else:
			super.apply_pose(pose_name, phase, t)
			wave_k = 2.0 if pose_name in ["walk", "special", "attack3", "hurt"] else 1.0
			if pose_name == "calm":   # wrap both arms round the bag at chest height
				for side in ["r", "l"]:
					j["shoulder_" + side].rotation = Vector3(-0.45, 0, -0.25 if side == "r" else 0.25)
					j["elbow_" + side].rotation = Vector3(-1.55, 0, 0)
			if hunch != 0.0:
				j.spine.rotation.x += hunch
			if seated:
				var lie: float = j.body.rotation.x
				j.body.rotation = Vector3(0, j.body.rotation.y, 0)
				j.body.position = Vector3.ZERO
				j.pelvis.position.y = seat_h
				j.spine.rotation.x += lie * 0.6   # slump back when knocked down
				for side in ["r", "l"]:
					j["hip_" + side].rotation = Vector3(-1.45, 0, 0)
					j["knee_" + side].rotation = Vector3(1.45, 0, 0)
		for wv in waves:
			var n: Node3D = j[wv[0]]
			n.rotation = wv[1] + wv[2] * sin((t * wv[3] + wv[4]) * TAU) * wave_k
		if bag != null:
			bag.visible = pose_name == "calm"

	## White prescription bag (Rx label). Default: hugged on hand_r (frame undone for the calm arm angles).
	## Quadrupeds carry it in the mouth (qhead / jaw).
	func add_bag(joint := "", pos := Vector3.ZERO, rot := Vector3.ZERO, size := 1.0) -> void:
		var hgt: float = dims.get("height", 1.65)
		var s := clampf(hgt / 1.65, 0.6, 1.4) * size
		var hug := joint == ""
		if hug:
			joint = "hand_r"
		bag = add_joint("rxbag", joint, pos)
		bag.rotation_degrees = rot
		part("rxbag", box(Vector3(0.2, 0.24, 0.1) * s), "#fbfbf8", Vector3(0, 0.03 * s, 0))
		part("rxbag", box(Vector3(0.12, 0.07, 0.02) * s), "#2a9d8f", Vector3(0, 0.05 * s, 0.05 * s), Vector3.ZERO, 0.0)
		if hug:
			# Solve the bag's hand-local transform so that, in the calm pose, it sits upright against the chest front.
			apply_pose("calm", 0.5, 0.0)
			var want := _rig_xform(j.chest) * Transform3D(Basis(), Vector3(0, -0.03 * s, front_z + 0.05 * s))
			bag.transform = _rig_xform(j.hand_r).affine_inverse() * want
		bag.visible = false

	func _rig_xform(n: Node3D) -> Transform3D:
		var x := Transform3D()
		while n != null and n != self:
			x = n.transform * x
			n = n.get_parent() as Node3D
		return x

	## Called once after the builder ran.
	func finish() -> void:
		if bag == null and not j.is_empty():
			if quadruped:
				add_bag("qhead", Vector3(0, -q.br * 0.4, q.br * 1.3), Vector3.ZERO, 0.8)
			else:
				add_bag()
		apply_pose("idle", 0.0, 0.0)
