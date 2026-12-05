class_name NedPoseModifier
extends SkeletonModifier3D
## Procedural pose overlay for Ned's Mixamo rig (assets/chars/ned/ned_animated.glb). Runs after the AnimationPlayer,
## so `influence` blends between the clip (walk/run, influence 0) and the BipedPose angles (everything else, influence 1).
## Works in skeleton space by aiming each limb bone at a target direction (shortest arc), so it needs no knowledge of
## the Mixamo bones' local axes. Model faces +Z, up +Y, its right side is -X.

var pose_name := "idle"
var phase := 0.0
var t := 0.0
var pose := {}

const P := "mixamorig_"
var _ids := {}
var _ready_ids := false


func _resolve(sk: Skeleton3D) -> void:
	for n in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "HeadTop_End",
			"RightArm", "RightForeArm", "RightHand", "LeftArm", "LeftForeArm", "LeftHand",
			"RightUpLeg", "RightLeg", "RightFoot", "LeftUpLeg", "LeftLeg", "LeftFoot", "RightToeBase", "LeftToeBase"]:
		_ids[n] = sk.find_bone(P + n)
	_ready_ids = true


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if not _ready_ids:
		_resolve(sk)
	if _ids.values().has(-1):
		return
	var p: Dictionary = pose if not pose.is_empty() else BipedPose.pose(pose_name, phase, t)
	var lean: float = p.lean
	# Torso: spine chain points up, tipped forward by lean; head adds its own nod.
	_aim(sk, "Spine", "Spine2", Vector3(0, cos(lean * 0.5), sin(lean * 0.5)))
	_aim(sk, "Spine2", "Neck", Vector3(0, cos(lean), sin(lean)))
	var hd: float = lean + float(p.head)
	_aim(sk, "Head", "HeadTop_End", Vector3(0, cos(hd), sin(hd)))
	# Arms: "front" = right arm (the punching arm). Elbows bend forward.
	_limb(sk, "RightArm", "RightForeArm", "RightHand", p.arm_f, -1.0, 0.16, true)
	_limb(sk, "LeftArm", "LeftForeArm", "LeftHand", p.arm_b, 1.0, 0.16, true)
	# Legs: knees bend backward.
	_limb(sk, "RightUpLeg", "RightLeg", "RightFoot", p.leg_f, -1.0, 0.04, false)
	_limb(sk, "LeftUpLeg", "LeftLeg", "LeftFoot", p.leg_b, 1.0, 0.04, false)


func _limb(sk: Skeleton3D, a: String, b: String, c: String, ang: Array, side: float, splay: float, is_arm: bool) -> void:
	var s: float = ang[0]
	var bend := absf(float(ang[1]))
	var e: float = s + bend if is_arm else s - bend
	_aim(sk, a, b, Vector3(side * splay, -cos(s), sin(s)))
	_aim(sk, b, c, Vector3(side * splay * 0.5, -cos(e), sin(e)))


## Rotate bone `from` so the segment from -> to points along `dir` (skeleton space).
func _aim(sk: Skeleton3D, from: String, to: String, dir: Vector3) -> void:
	var bi: int = _ids[from]
	var ci: int = _ids[to]
	var g := _global(sk, bi)
	var gc := _global(sk, ci)
	var cur := gc.origin - g.origin
	if cur.length_squared() < 1e-10:
		return
	var want := dir.normalized()
	var q := Quaternion(cur.normalized(), want)
	var new_basis := Basis(q) * g.basis
	var parent := sk.get_bone_parent(bi)
	var pb := _global(sk, parent).basis if parent >= 0 else Basis.IDENTITY
	sk.set_bone_pose_rotation(bi, (pb.inverse() * new_basis).get_rotation_quaternion())


## Global (skeleton-space) pose computed from the current local poses, so edits earlier in this pass are seen.
func _global(sk: Skeleton3D, bi: int) -> Transform3D:
	var tr := sk.get_bone_pose(bi)
	var p := sk.get_bone_parent(bi)
	while p >= 0:
		tr = sk.get_bone_pose(p) * tr
		p = sk.get_bone_parent(p)
	return tr
