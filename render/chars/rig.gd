class_name ToonRig
extends Node3D
## Procedural toon character: a small joint hierarchy posed from BipedPose, with primitive mesh parts hung on joints.
## The model faces +Z in its own space (actor_view yaws it to face +/-X). Feet on y = 0. Units: metres.
##
## Builder usage (render/chars/cast_*.gd):
##   var r := ToonRig.new()
##   r.setup({height = 1.65, shoulder_w = 0.2, hip_w = 0.1})          # proportions (all optional)
##   r.part("chest", ToonRig.capsule(0.17, 0.5), "#2a9d8f")            # mesh on a joint, offset/rotation optional
##   r.part("head", ToonRig.sphere(0.13), "#e9b48a", Vector3(0, 0.12, 0))
##   r.apply_pose("attack1", 0.4, t)                                    # every frame (actor_view does this)
## Joints: body (lie/spin/bob carrier) > pelvis > spine > chest > neck > head;
##   chest > shoulder_r > elbow_r > hand_r, shoulder_l > elbow_l > hand_l; pelvis > hip_r > knee_r > foot_r, hip_l > knee_l > foot_l.
## Each limb joint hangs its child straight down (-Y) at rest. "front" limbs (arm_f/leg_f) are the right side (x < 0).
## Quadrupeds may ignore the limb joints and override apply_pose (call super for lie/spin/bob) or set `quadruped = true`.

const OUTLINE_SHADER := preload("res://render/shaders/outline.gdshader")
const TOON_SHADER := preload("res://render/shaders/toon.gdshader")
static var _mats := {}
static var _flash_mat: StandardMaterial3D

var j := {}                 ## joint name -> Node3D
var dims := {}              ## resolved proportions
var meshes: Array[MeshInstance3D] = []
var quadruped := false
var outline := 0.012
var _flash := 0.0


static func mat(color, outline_w := 0.012) -> ShaderMaterial:
	var c: Color = color if color is Color else Color(String(color))
	var key := "%s|%.4f" % [c.to_html(), outline_w]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = TOON_SHADER
	m.set_shader_parameter("albedo", c)
	if outline_w > 0.0:
		var o := ShaderMaterial.new()
		o.shader = OUTLINE_SHADER
		o.set_shader_parameter("width", outline_w)
		m.next_pass = o
	_mats[key] = m
	return m


static func capsule(radius: float, height: float) -> Mesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = maxf(height, radius * 2.0)
	m.radial_segments = 16
	m.rings = 6
	return m


static func sphere(radius: float, squash := Vector3.ONE) -> Mesh:
	var m := SphereMesh.new()
	m.radius = radius * squash.x
	m.height = radius * 2.0 * squash.y
	m.radial_segments = 18
	m.rings = 10
	return m


static func box(size: Vector3) -> Mesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func cyl(r_top: float, r_bottom: float, height: float, sides := 16) -> Mesh:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bottom
	m.height = height
	m.radial_segments = sides
	m.rings = 1
	return m


static func cone(radius: float, height: float) -> Mesh:
	return cyl(0.0, radius, height)


static func torus(inner: float, outer: float) -> Mesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	return m


func setup(o := {}) -> ToonRig:
	var h: float = o.get("height", 1.7)
	dims = {
		"height": h,
		"hip_h": o.get("hip_h", h * 0.5),
		"chest_h": o.get("chest_h", h * 0.24),           # pelvis -> shoulder line
		"neck_h": o.get("neck_h", h * 0.06),
		"shoulder_w": o.get("shoulder_w", h * 0.12),
		"hip_w": o.get("hip_w", h * 0.06),
		"upper_arm": o.get("upper_arm", h * 0.17),
		"forearm": o.get("forearm", h * 0.16),
		"thigh": o.get("thigh", h * 0.25),
		"shin": o.get("shin", h * 0.23),
	}
	outline = o.get("outline", 0.012)
	var d := dims
	j.body = _joint("body", self, Vector3.ZERO)
	j.pelvis = _joint("pelvis", j.body, Vector3(0, d.hip_h, 0))
	j.spine = _joint("spine", j.pelvis, Vector3(0, 0.02, 0))
	j.chest = _joint("chest", j.spine, Vector3(0, d.chest_h * 0.5, 0))
	j.neck = _joint("neck", j.chest, Vector3(0, d.chest_h * 0.5, 0))
	j.head = _joint("head", j.neck, Vector3(0, d.neck_h, 0))
	for s in [["r", -1.0], ["l", 1.0]]:
		var side: String = s[0]
		var sx: float = s[1]
		j["shoulder_" + side] = _joint("shoulder_" + side, j.chest, Vector3(sx * d.shoulder_w, d.chest_h * 0.45, 0))
		j["elbow_" + side] = _joint("elbow_" + side, j["shoulder_" + side], Vector3(0, -d.upper_arm, 0))
		j["hand_" + side] = _joint("hand_" + side, j["elbow_" + side], Vector3(0, -d.forearm, 0))
		j["hip_" + side] = _joint("hip_" + side, j.pelvis, Vector3(sx * d.hip_w, 0, 0))
		j["knee_" + side] = _joint("knee_" + side, j["hip_" + side], Vector3(0, -d.thigh, 0))
		j["foot_" + side] = _joint("foot_" + side, j["knee_" + side], Vector3(0, -d.shin, 0))
	return self


func _joint(n: String, parent: Node3D, pos: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = n
	node.position = pos
	parent.add_child(node)
	return node


## Add a named joint of your own (tails, ears, capes, props held in hands...).
func add_joint(n: String, parent_joint: String, pos: Vector3) -> Node3D:
	j[n] = _joint(n, j[parent_joint], pos)
	return j[n]


## Hang a mesh on a joint. color: Color or "#rrggbb". Returns the MeshInstance3D.
func part(joint: String, mesh: Mesh, color, offset := Vector3.ZERO, rot_deg := Vector3.ZERO, outline_w := -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(color, outline if outline_w < 0.0 else outline_w)
	mi.position = offset
	mi.rotation_degrees = rot_deg
	j[joint].add_child(mi)
	meshes.append(mi)
	return mi


## Standard limb meshes along the hanging segments (call after setup); radii in metres.
func limbs(arm_color, leg_color, arm_r := 0.045, leg_r := 0.06, hand_color = null, foot_color = null) -> void:
	var d := dims
	for side in ["r", "l"]:
		part("shoulder_" + side, capsule(arm_r, d.upper_arm + arm_r), arm_color, Vector3(0, -d.upper_arm * 0.5, 0))
		part("elbow_" + side, capsule(arm_r * 0.9, d.forearm + arm_r), arm_color, Vector3(0, -d.forearm * 0.5, 0))
		part("hip_" + side, capsule(leg_r, d.thigh + leg_r), leg_color, Vector3(0, -d.thigh * 0.5, 0))
		part("knee_" + side, capsule(leg_r * 0.85, d.shin + leg_r), leg_color, Vector3(0, -d.shin * 0.5, 0))
		if hand_color != null:
			part("hand_" + side, sphere(arm_r * 1.25), hand_color, Vector3(0, -0.02, 0))
		if foot_color != null:
			part("foot_" + side, box(Vector3(leg_r * 1.8, leg_r * 1.1, leg_r * 3.2)), foot_color, Vector3(0, -leg_r * 0.2, leg_r * 0.8))


## Pose every joint from BipedPose. Subclasses/quadrupeds can override and call apply_body().
func apply_pose(pose_name: String, phase: float, t: float) -> void:
	var p := BipedPose.pose(pose_name, phase, t)
	apply_body(p)
	if quadruped or j.is_empty():
		return
	j.spine.rotation = Vector3(p.lean, 0, 0)
	j.head.rotation = Vector3(p.head, 0, 0)
	_limb("shoulder_r", "elbow_r", p.arm_f, true)
	_limb("shoulder_l", "elbow_l", p.arm_b, true)
	_limb("hip_r", "knee_r", p.leg_f, false)
	_limb("hip_l", "knee_l", p.leg_b, false)


## lie / spin / bob on the body carrier (shared by bipeds and quadrupeds).
func apply_body(p: Dictionary) -> void:
	if j.is_empty():
		return
	var body: Node3D = j.body
	var lie: float = p.lie
	body.rotation = Vector3(-lie * PI * 0.5, p.spin, 0)
	body.position = Vector3(0, p.bob * 0.01 + lie * 0.12, 0)


func _limb(root: String, mid: String, ang: Array, is_arm: bool) -> void:
	# Hanging limb: rotating about +X by -a swings it forward (+Z). Elbows bend forward, knees bend backward.
	j[root].rotation = Vector3(-float(ang[0]), 0, 0)
	var bend := absf(float(ang[1]))
	j[mid].rotation = Vector3(-bend if is_arm else bend, 0, 0)


## Hit flash on/off: a shared white overlay material (no per-instance shader uniforms: the GL Compatibility
## renderer caps those at 4096 values, which a crowd of rigs exceeds).
func set_flash(v: float) -> void:
	var on := v > 0.0
	if on == (_flash > 0.0):
		return
	_flash = v
	if _flash_mat == null:
		_flash_mat = StandardMaterial3D.new()
		_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flash_mat.albedo_color = Color(1, 1, 1, 0.8)
	for mi in meshes:
		if is_instance_valid(mi):
			mi.material_overlay = _flash_mat if on else null
