class_name ActorView
extends Node3D
## One sim actor (player, foe, ally, npc): a character model (NedView or a cast ToonRig) plus a blob shadow.
## sync(a, t, dt) reads one snapshot entry: x y z face pose phase flash calm id variant boss.
const CAST_INDEX := "res://render/chars/cast_index.gd"
static var _cast: Script = null
static var _blob_mat: StandardMaterial3D

var char_id := ""
var variant = null
var model: Node3D
var _yaw := PI * 0.5
var _blob: MeshInstance3D
var _last_x := 0.0
var _speed := 0.0


static func build_model(id: String, v) -> Node3D:
	if id == "ned" and NedView.available():
		return NedView.new()
	if _cast == null and ResourceLoader.exists(CAST_INDEX):
		_cast = load(CAST_INDEX)
	if _cast:
		var m: Node3D = _cast.build_variant(id, v) if v != null and _cast.has_method("build_variant") else _cast.build(id)
		if m:
			return m
	return _placeholder(id)


static func _placeholder(id: String) -> Node3D:
	var r := ToonRig.new().setup({height = 1.65})
	var c := Color.from_hsv(float(hash(id) % 360) / 360.0, 0.5, 0.85)
	r.part("chest", ToonRig.capsule(0.17, 0.5), c)
	r.part("pelvis", ToonRig.capsule(0.15, 0.3), c.darkened(0.3))
	r.part("head", ToonRig.sphere(0.13), "#e9b48a", Vector3(0, 0.12, 0))
	r.limbs(c, c.darkened(0.3), 0.045, 0.065, "#e9b48a", "#333333")
	return r


func setup(id: String, v = null) -> ActorView:
	char_id = id
	variant = v
	model = build_model(id, v)
	add_child(model)
	if _blob_mat == null:
		_blob_mat = StandardMaterial3D.new()
		_blob_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_blob_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_blob_mat.albedo_color = Color(0, 0, 0, 0.35)
	_blob = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.32
	cm.bottom_radius = 0.32
	cm.height = 0.002
	cm.radial_segments = 20
	_blob.mesh = cm
	_blob.material_override = _blob_mat
	_blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_blob)
	return self


func sync(a: Dictionary, t: float, dt: float) -> void:
	var p := WorldMap.of(a)
	var ground := Vector3(p.x, 0.0, p.z)
	if dt > 0.0:
		_speed = lerpf(_speed, absf(p.x - _last_x) / dt, 0.2)
	_last_x = p.x
	position = ground
	model.position.y = p.y
	_blob.position = Vector3(0, 0.01, 0)
	_blob.scale = Vector3.ONE * clampf(1.0 - p.y * 0.4, 0.4, 1.0)
	var face: float = float(a.get("face", 1))
	var want := PI * 0.5 if face >= 0.0 else -PI * 0.5
	_yaw = lerp_angle(_yaw, want, 1.0 - exp(-dt * 18.0))
	model.rotation.y = _yaw
	var pose: String = String(a.get("pose", "idle"))
	if a.get("calm", false) and pose != "walk":
		pose = "calm"
	if model is NedView:
		(model as NedView).running = bool(a.get("speedBoost", false))
	if model.has_method("apply_pose"):
		if model is NedView:
			model.apply_pose(pose, float(a.get("phase", 0.0)), t, dt)
		else:
			model.apply_pose(pose, float(a.get("phase", 0.0)), t)
	if model.has_method("set_flash"):
		model.set_flash(1.0 if float(a.get("flash", 0.0)) > 0.0 else 0.0)
