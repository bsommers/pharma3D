class_name Renderer3D
extends Node3D
## Snapshot -> 3D scene (ARCHITECTURE §5–6). Owns lighting, environment, stage, camera, and one node per sim entity
## keyed by uid. Reads ONLY snapshot dictionaries and drained events.
const STAGE_INDEX := preload("res://render/stages/index.gd")
const PROPS := preload("res://render/props.gd")

var camera: CameraRig
var stage: Node3D
var env: WorldEnvironment
var sun: DirectionalLight3D
var level_id := ""
var player_view: ActorView
var actors := {}        ## uid -> ActorView
var projectiles := {}   ## uid -> Node3D
var pickups := {}
var props := {}         ## uid -> [Node3D, broken]
var hazards := {}
var _fx: Array = []     ## [node, age, life]
var _hazard_mat := {}


func _init() -> void:
	camera = CameraRig.new()
	add_child(camera)


func load_level(level: Dictionary) -> void:
	clear()
	level_id = String(level.get("id", "l01-pharmacy"))
	stage = STAGE_INDEX.build(level_id, float(level.get("length", 4600)))
	add_child(stage)
	var outdoor: bool = stage.get_meta("outdoor", false)
	env = WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = stage.get_meta("sky", Color("#202430")) if outdoor else Color("#1a1d24")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.78, 0.85)
	e.ambient_light_energy = 1.0 if outdoor else 0.45
	if outdoor:
		e.ambient_light_color = Color(0.7, 0.78, 1.0)
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.4
	e.fog_enabled = not outdoor
	e.fog_light_color = Color(0.55, 0.58, 0.65)
	e.fog_density = 0.004
	env.environment = e
	add_child(env)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 0.9 if outdoor else 0.45
	if outdoor:
		sun.light_color = Color(0.8, 0.86, 1.0)  # moonlight
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)
	var fill := OmniLight3D.new()   # warm key near the lane so faces read under the fluorescent wash
	fill.name = "lane_fill"
	fill.omni_range = 14.0
	fill.light_energy = 1.4 if outdoor else 0.6
	fill.light_color = Color(1.0, 0.95, 0.85)
	fill.shadow_enabled = false
	add_child(fill)


func clear() -> void:
	for d in [actors, projectiles, pickups, hazards]:
		for k in d:
			d[k].queue_free()
		d.clear()
	for k in props:
		props[k][0].queue_free()
	props.clear()
	if player_view:
		player_view.queue_free()
		player_view = null
	for n in [stage, env, sun, get_node_or_null("lane_fill")]:
		if n:
			n.queue_free()
	stage = null
	for f in _fx:
		f[0].queue_free()
	_fx.clear()


func sync(snap: Dictionary, dt: float) -> void:
	var t: float = float(snap.get("t", 0.0))
	var pl: Dictionary = snap.get("player", {})
	if player_view == null:
		player_view = ActorView.new().setup("ned")
		add_child(player_view)
	player_view.sync(pl, t, dt)
	if player_view.model is NedView:
		var o = snap.get("outcome")
		(player_view.model as NedView).celebrate = o is Dictionary and o.get("win", false)
	# Blink while invulnerable after a hit.
	player_view.visible = not (float(pl.get("inv", 0.0)) > 0.0 and int(t * 20.0) % 2 == 0 and String(pl.get("pose", "")) != "special")
	_sync_actors(snap.get("actors", []), t, dt)
	_sync_simple(projectiles, snap.get("projectiles", []), func(d): return PROPS.projectile(String(d.kind)),
		func(n: Node3D, d: Dictionary):
			n.position = WorldMap.of(d)
			n.rotation.y = 0.0 if float(d.get("face", 1)) >= 0.0 else PI
			n.rotation.z = -float(d.get("t", 0.0)) * 10.0 * (1.0 if float(d.get("face", 1)) >= 0.0 else -1.0))
	_sync_simple(pickups, snap.get("pickups", []), func(d): return PROPS.pickup(String(d.kind)),
		func(n: Node3D, d: Dictionary):
			n.position = WorldMap.pos(float(d.x), 6.0 + 4.0 * sin(t * 3.0 + float(d.uid)), float(d.z))
			n.rotation.y = t * 1.5)
	_sync_props(snap.get("props", []))
	_sync_hazards(snap.get("hazards", []), t)
	_step_fx(dt)
	camera.update(snap, dt)
	var fill := get_node_or_null("lane_fill")
	if fill:
		fill.position = Vector3(camera.position.x, 3.2, 7.0)
	if stage and stage.is_inside_tree():
		STAGE_INDEX.update_foreground(stage, camera.global_position, player_view.global_position + Vector3(0, 1, 0), 0.18, dt)


func _sync_actors(list: Array, t: float, dt: float) -> void:
	var seen := {}
	for a in list:
		var uid = a.get("uid")
		seen[uid] = true
		var v: ActorView = actors.get(uid)
		if v == null or v.char_id != String(a.get("id", "")) or v.variant != a.get("variant"):
			if v:
				v.queue_free()
			v = ActorView.new().setup(String(a.get("id", "")), a.get("variant"))
			add_child(v)
			actors[uid] = v
		v.sync(a, t, dt)
	for uid in actors.keys():
		if not seen.has(uid):
			actors[uid].queue_free()
			actors.erase(uid)


func _sync_simple(store: Dictionary, list: Array, make: Callable, place: Callable) -> void:
	var seen := {}
	for d in list:
		var uid = d.get("uid")
		seen[uid] = true
		var n: Node3D = store.get(uid)
		if n == null:
			n = make.call(d)
			add_child(n)
			store[uid] = n
		place.call(n, d)
	for uid in store.keys():
		if not seen.has(uid):
			store[uid].queue_free()
			store.erase(uid)


func _sync_props(list: Array) -> void:
	var seen := {}
	for d in list:
		var uid = d.get("uid")
		seen[uid] = true
		var broken: bool = d.get("broken", false)
		var rec = props.get(uid)
		if rec == null or rec[1] != broken:
			if rec:
				rec[0].queue_free()
			var n: Node3D = PROPS.prop(String(d.kind), broken)
			add_child(n)
			rec = [n, broken]
			props[uid] = rec
		rec[0].position = WorldMap.pos(float(d.x), 0.0, float(d.z))
		# Wobble when damaged.
		var hp01: float = float(d.get("hp01", 1.0))
		rec[0].rotation.z = 0.0 if broken else (1.0 - hp01) * 0.06 * sin(Time.get_ticks_msec() * 0.03)
	for uid in props.keys():
		if not seen.has(uid):
			props[uid][0].queue_free()
			props.erase(uid)


func _sync_hazards(list: Array, t: float) -> void:
	_sync_simple(hazards, list, func(d): return _hazard_node(String(d.kind)),
		func(n: Node3D, d: Dictionary):
			var r: float = float(d.get("r", 40.0)) * WorldMap.SX * 1.6
			n.position = WorldMap.pos(float(d.x), 0.0, float(d.z))
			n.scale = Vector3(r, r * (0.15 if String(d.kind) == "spill" else 0.7), r) * (1.0 + 0.05 * sin(t * 4.0)))


func _hazard_node(kind: String) -> Node3D:
	if not _hazard_mat.has(kind):
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = {"germ": Color(0.55, 0.85, 0.3, 0.45), "flour": Color(1, 1, 0.97, 0.6), "spill": Color(0.35, 0.55, 0.9, 0.55)}.get(kind, Color(1, 1, 1, 0.4))
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_hazard_mat[kind] = m
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	mi.mesh = s
	mi.material_override = _hazard_mat[kind]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func on_event(type: String, p: Dictionary) -> void:
	match type:
		"hit":
			var heavy: bool = p.get("heavy", false)
			camera.shake(0.6 if heavy else 0.25)
			_burst(WorldMap.pos(float(p.get("x", 0)), 110.0, float(p.get("z", 0))), Color(1, 0.95, 0.5), 0.5 if heavy else 0.32)
		"hurt":
			camera.shake(0.45)
		"cure":
			_burst(WorldMap.pos(float(p.get("x", 0)), 120.0, float(p.get("z", 0))), Color(0.4, 1, 0.6), 0.6)
		"ko":
			_burst(WorldMap.pos(float(p.get("x", 0)), 60.0, float(p.get("z", 0))), Color(1, 0.6, 0.3), 0.55)
		"break":
			camera.shake(0.3)
			_burst(WorldMap.pos(float(p.get("x", 0)), 50.0, float(p.get("z", 0))), Color(0.9, 0.8, 0.6), 0.5)
		"special":
			camera.shake(0.35)
		"boss":
			camera.shake(0.5)


func _burst(at: Vector3, c: Color, size: float) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 8
	s.rings = 4
	mi.mesh = s
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 2.0
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	mi.scale = Vector3.ONE * size * 0.3
	add_child(mi)
	_fx.append([mi, 0.0, 0.25, size])


func _step_fx(dt: float) -> void:
	for i in range(_fx.size() - 1, -1, -1):
		var f: Array = _fx[i]
		f[1] += dt
		var k: float = f[1] / f[2]
		if k >= 1.0:
			f[0].queue_free()
			_fx.remove_at(i)
			continue
		f[0].scale = Vector3.ONE * f[3] * (0.3 + k)
		(f[0].material_override as StandardMaterial3D).albedo_color.a = 1.0 - k


# ---------------------------------------------------------------- title backdrop
## A posed cast on a real stage with a slow drifting camera, drawn behind the title menu.
const TITLE_CAST := [
	# id, x offset px, z px, face, pose cycle. The menu panel covers about +/-170 px around x0, so the cast frames it.
	["ned", -300, 250, 1, ["idle", "attack1", "attack2", "attack3", "idle", "throw", "idle", "taunt"]],
	["super-colby", -470, 160, 1, ["taunt"]],
	["lady-melanie", -580, 70, 1, ["idle"]],
	["cujo", 300, 220, -1, ["idle"]],
	["tripper-dipper", 470, 140, -1, ["taunt"]],
	["pete", 330, 40, -1, ["taunt"]],
	["rat-grunt", 560, 30, -1, ["walk"]],
]
var _title := false
var _title_t := 0.0
var _title_x0 := 2200.0


func show_title(level: Dictionary, x0_px := 2200.0) -> void:
	load_level(level)
	_title = true
	_title_t = 0.0
	_title_x0 = x0_px
	for i in TITLE_CAST.size():
		var c: Array = TITLE_CAST[i]
		var v := ActorView.new().setup(String(c[0]))
		add_child(v)
		actors["title-%d" % i] = v


func hide_title() -> void:
	_title = false


func title_tick(dt: float) -> void:
	if not _title:
		return
	_title_t += dt
	var t := _title_t
	for i in TITLE_CAST.size():
		var c: Array = TITLE_CAST[i]
		var v: ActorView = actors.get("title-%d" % i)
		if v == null:
			continue
		var cycle: Array = c[4]
		var slot := int(t / 0.9) % cycle.size()
		var phase := fmod(t / 0.9, 1.0)
		var walk_dx := 0.0
		if String(cycle[0]) == "walk":
			walk_dx = sin(t * 0.6) * 60.0
		v.sync({"x": _title_x0 + float(c[1]) + walk_dx, "y": 0.0, "z": float(c[2]), "face": c[3],
			"pose": cycle[slot], "phase": phase, "flash": 0}, t + i * 0.37, dt)
	var xm := _title_x0 * WorldMap.SX
	var eye := Vector3(xm + sin(t * 0.12) * 0.8, 2.2 + sin(t * 0.09) * 0.2, 3.0 + 8.4)
	camera.look_at_from_position(eye, Vector3(xm + sin(t * 0.12) * 0.3, 1.0, 2.6), Vector3.UP)
	var fill := get_node_or_null("lane_fill")
	if fill:
		fill.position = Vector3(xm, 3.2, 7.0)
	_step_fx(dt)
