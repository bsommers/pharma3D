extends SceneTree
## Renders a lineup of poses for a rig builder to PNG.
## usage: xvfb-run -a tools/godot.sh --rendering-driver opengl3 --path . -s tools/probe/rig_preview.gd -- --out=out/rig.png [--builder=res://render/chars/cast_index.gd --id=<char id>] [--poses=idle,walk,...]
var _frames := 0
var _out := "out/rig_preview.png"

func _initialize():
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_out = args.get("out", _out)
	var poses: PackedStringArray = args.get("poses", "idle,walk,attack1,attack3,jump,hurt,down,special,throw,calm").split(",")
	root.size = Vector2i(1600, 500)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#d8dde6")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.55, 0.6)
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	world.add_child(sun)
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(40, 10)
	floor.mesh = pm
	world.add_child(floor)
	for i in poses.size():
		var r: Node3D
		if args.has("ned"):
			r = NedView.new()
		elif args.has("builder"):
			r = load(args.builder).build(args.get("id", "ned"))
		else:
			r = _mannequin()
		r.position = Vector3((i - (poses.size() - 1) * 0.5) * 1.5, 0, 0)
		r.rotation_degrees.y = 90   # face +X like a sim actor with face=+1
		world.add_child(r)
		r.set_meta("pose", poses[i])
		var l := Label3D.new(); l.text = poses[i]; l.position = r.position + Vector3(0, -0.15, 0.6); l.font_size = 48; l.modulate = Color.BLACK
		world.add_child(l)
	var cam := Camera3D.new()
	cam.fov = 30
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.4, 14), Vector3(0, 0.9, 0))
	cam.make_current()

func _mannequin() -> Node3D:
	var r := ToonRig.new().setup({height = 1.7})
	r.part("chest", ToonRig.capsule(0.17, 0.5), "#f4f4f0", Vector3(0, 0.0, 0))
	r.part("pelvis", ToonRig.capsule(0.15, 0.3), "#1f2a44")
	r.part("head", ToonRig.sphere(0.13), "#e9b48a", Vector3(0, 0.12, 0))
	r.limbs("#f4f4f0", "#1f2a44", 0.045, 0.065, "#e9b48a", "#ffffff")
	return r

func _process(_d):
	_frames += 1
	for r in root.get_child(0).get_children():
		if r.has_meta("pose") and r.has_method("apply_pose"):
			r.apply_pose(r.get_meta("pose"), 0.45, 0.3)
	if _frames == 30:
		var img := root.get_texture().get_image()
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://").path_join(_out.get_base_dir()))
		img.save_png(ProjectSettings.globalize_path("res://").path_join(_out))
		print("saved ", _out)
		quit()
	return false
