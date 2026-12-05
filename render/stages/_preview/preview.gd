# Stage preview: renders stages to PNG with a game-like camera, prints draw calls.
# usage: godot --path . --resolution 1280x720 -s render/stages/_preview/preview.gd -- [--out=DIR] [--only=l01-pharmacy,...] [--at=0.3] [--props]
extends SceneTree

var queue: Array = []
var out_dir := "res://render/stages/_preview/out"
var at := 0.25
var cur: Node3D
var cam: Camera3D
var frames := 0
var job: Dictionary


func _initialize() -> void:
	var only := []
	var props := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--only="):
			only = a.substr(7).split(",")
		elif a.begins_with("--at="):
			at = float(a.substr(5))
		elif a == "--props":
			props = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var levels := DirAccess.get_files_at("res://data/levels")
	for f in levels:
		if not f.ends_with(".json"):
			continue
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/" + f))
		if only.size() > 0 and not only.has(d.id):
			continue
		queue.append({"id": d.id, "length": float(d.length)})
	if props:
		queue.append({"id": "_props", "length": 0.0})
	var env := WorldEnvironment.new()
	env.name = "Env"
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.45
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 0.45
	sun.shadow_enabled = true
	root.add_child(sun)
	cam = Camera3D.new()
	cam.fov = 38.0
	root.add_child(cam)
	cam.current = true
	_next()


func _next() -> void:
	if cur:
		cur.queue_free()
		cur = null
	if queue.is_empty():
		quit(0)
		return
	job = queue.pop_front()
	frames = 0
	var env: WorldEnvironment = root.get_node("Env")
	if job.id == "_props":
		cur = _props_scene()
		cam.position = Vector3(4.4, 2.5, 7.4)
		cam.rotation_degrees = Vector3(-14, 0, 0)
		env.environment.background_color = Color("#30343c")
	else:
		var idx = load("res://render/stages/index.gd")
		var t0 := Time.get_ticks_usec()
		cur = idx.build(job.id, job.length)
		job["build_ms"] = (Time.get_ticks_usec() - t0) / 1000.0
		var L: float = cur.get_meta("length_m")
		cam.position = Vector3(clampf(L * at, 6.4, L - 6.4), 2.2, 15.0)
		cam.rotation_degrees = Vector3(-8, 0, 0)
		env.environment.background_color = cur.get_meta("sky", Color("#20242c"))
	root.add_child(cur)


func _props_scene() -> Node3D:
	var P = load("res://render/props.gd")
	var n := Node3D.new()
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 20)
	floor_mi.mesh = pm
	n.add_child(floor_mi)
	var i := 0
	for k in P.PROP_KINDS:
		var p: Node3D = P.prop(k, k == "crate")
		p.position = Vector3((i % 8) * 1.15, 0, -1.6 * float(i / 8))
		n.add_child(p)
		i += 1
	i = 0
	for k in P.PICKUP_KINDS:
		var p: Node3D = P.pickup(k)
		p.position = Vector3(0.3 + i * 0.6, 0, 1.6)
		n.add_child(p)
		i += 1
	i = 0
	for k in P.PROJECTILE_KINDS:
		var p: Node3D = P.projectile(k)
		p.position = Vector3(i * 0.7, 1.75, 1.0)
		n.add_child(p)
		i += 1
	return n


func _process(_d: float) -> bool:
	frames += 1
	if frames == 6:
		var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var objs := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
		var img := root.get_viewport().get_texture().get_image()
		var path := out_dir.path_join("%s.png" % job.id)
		img.save_png(path)
		print("PREVIEW %s draw_calls=%d objects=%d build_ms=%.1f -> %s" % [job.id, dc, objs, job.get("build_ms", 0.0), path])
		_next()
	return false
