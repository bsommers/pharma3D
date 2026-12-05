class_name NedView
extends Node3D
## Ned: the user's rigged GLB (assets/chars/ned/ned_animated.glb) with the Walking/Running clips for locomotion and
## NedPoseModifier for every other sim pose. Same interface as ToonRig: apply_pose(pose, phase, t), set_flash(v).
## Faces +Z in its own space; actor_view yaws it. Feet at y = 0.

const GLB_PATH := "res://assets/chars/ned/ned_animated.glb"
const OUTLINE_SHADER := preload("res://render/shaders/outline.gdshader")

var pivot: Node3D            ## carries lie / spin / bob
var model: Node3D
var skel: Skeleton3D
var anim: AnimationPlayer
var mod: NedPoseModifier
var meshes: Array[MeshInstance3D] = []
var running := false         ## set by actor_view (speed boost) to use the Running clip
var celebrate := false       ## stage clear: play the dance
var _w := 1.0                ## modifier influence, smoothed
var _flash_mat: StandardMaterial3D
var _clip := ""


static func available() -> bool:
	return ResourceLoader.exists(GLB_PATH)


func _init() -> void:
	pivot = Node3D.new()
	pivot.name = "pivot"
	add_child(pivot)
	model = (load(GLB_PATH) as PackedScene).instantiate()
	pivot.add_child(model)
	for s in model.find_children("*", "Skeleton3D", true, false):
		skel = s
	anim = model.find_child("AnimationPlayer", true, false)
	for m in model.find_children("*", "MeshInstance3D", true, false):
		meshes.append(m)
		_toonify(m)
	if skel:
		mod = NedPoseModifier.new()
		mod.name = "NedPoses"
		skel.add_child(mod)
	_flash_mat = StandardMaterial3D.new()
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_mat.albedo_color = Color(1, 1, 1, 0)
	for m in meshes:
		m.material_overlay = _flash_mat
	for clip in ["Walking", "Running"]:
		if anim and anim.has_animation(clip):
			anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_play("Walking")


## Toon look for the GLB: toon diffuse ramp + the shared inverted-hull outline.
func _toonify(m: MeshInstance3D) -> void:
	for i in m.mesh.get_surface_count():
		var src := m.get_active_material(i)
		if src is StandardMaterial3D:
			var sm: StandardMaterial3D = src.duplicate()
			sm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			sm.specular_mode = BaseMaterial3D.SPECULAR_TOON
			sm.roughness = 1.0
			sm.metallic = 0.0
			var o := ShaderMaterial.new()
			o.shader = OUTLINE_SHADER
			o.set_shader_parameter("width", 0.012)
			sm.next_pass = o
			m.set_surface_override_material(i, sm)


func _play(clip: String) -> void:
	if anim == null or clip == _clip or not anim.has_animation(clip):
		return
	_clip = clip
	anim.play(clip, 0.15)


func apply_pose(pose_name: String, phase: float, t: float, dt := 1.0 / 60.0) -> void:
	var p := BipedPose.pose(pose_name, phase, t)
	var locomotion := pose_name == "walk" and not celebrate
	if celebrate:
		_play("All_Night_Dance")
	elif locomotion:
		_play("Running" if running else "Walking")
	if anim:
		anim.speed_scale = 1.0 if (locomotion or celebrate) else 0.0
	var target := 0.0 if (locomotion or celebrate) else 1.0
	_w = move_toward(_w, target, dt * 8.0)
	if mod:
		mod.pose = p
		mod.influence = _w
		mod.active = _w > 0.001
	# Whole-body moves (same as ToonRig.apply_body). The GLB keeps its own hip bob during clips.
	var lie: float = p.lie
	pivot.rotation = Vector3(-lie * PI * 0.5, p.spin, 0)
	pivot.position = Vector3(0, (p.bob * 0.01 + lie * 0.12) * _w, 0)


func set_flash(v: float) -> void:
	_flash_mat.albedo_color.a = clampf(v, 0.0, 1.0) * 0.85
