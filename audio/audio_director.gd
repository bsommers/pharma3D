class_name AudioDirector
extends Node
## Plays the pre-rendered clubpharmacy music and SFX (tools/render-audio.mjs -> audio/manifest.json) from the sim bus
## events, like the original src/audio/index.js: event -> SFX rules, level music with boss/ending switches, crossfaded
## looping music, a small pool of SFX players with repeat throttling. Never touches the sim; audio must never crash the game.
##
## Usage: add as a child, then set_music(id), on_event(type, payload) for every sim event, apply_settings(settings dict).

const MANIFEST_PATH := "res://audio/manifest.json"
const POOL_SIZE := 8
const CROSSFADE := 0.6            ## seconds
const THROTTLE_MS := 45           ## same SFX retriggered sooner than this is dropped
const MAX_SAME := 3               ## at most this many copies of one SFX at once
const SILENT_DB := -80.0

var manifest: Dictionary = {}
var current_music: String = ""    ## music id currently playing ("" = none)
var level_music: String = ""      ## the level's own music (boss-down returns here)

var _vol := {"mute": false, "master": 0.8, "sfx": 0.8, "music": 0.6}
var _streams: Dictionary = {}     ## res path -> AudioStream (cache)
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _fade_in: AudioStreamPlayer = null   ## player fading toward full
var _fade_w := {}                 ## player -> weight 0..1
var _pool: Array[AudioStreamPlayer] = []
var _pool_name: Dictionary = {}   ## player -> sfx name
var _pool_gain: Dictionary = {}   ## player -> random gain
var _last_ms: Dictionary = {}     ## sfx name -> ticks msec of last start
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_manifest()
	_music_a = _make_player("MusicA")
	_music_b = _make_player("MusicB")
	_fade_w[_music_a] = 0.0
	_fade_w[_music_b] = 0.0
	for i in POOL_SIZE:
		_pool.append(_make_player("Sfx%d" % i))
	_rng.seed = 0xA0D10


func _ready() -> void:
	if _fade_in != null and not _fade_in.playing:
		_fade_in.play()


func _make_player(n: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = n
	p.volume_db = SILENT_DB
	add_child(p)
	return p


func _load_manifest() -> void:
	var f := FileAccess.open(MANIFEST_PATH, FileAccess.READ)
	if f == null:
		push_warning("AudioDirector: no %s" % MANIFEST_PATH)
		return
	var data = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		manifest = data
	else:
		push_warning("AudioDirector: bad manifest")


## Imported resource when available, else the raw .ogg from disk (fresh checkout before the first import).
func load_stream(res_path: String) -> AudioStream:
	if _streams.has(res_path):
		return _streams[res_path]
	var s: AudioStream = null
	if ResourceLoader.exists(res_path):
		s = load(res_path) as AudioStream
	if s == null and FileAccess.file_exists(res_path):
		s = AudioStreamOggVorbis.load_from_file(res_path)
	if s != null:
		_streams[res_path] = s
	return s


func music_ids() -> Array:
	return manifest.get("music", {}).keys()


func sfx_names() -> Array:
	return manifest.get("sfx", {}).keys()


# ---- settings -------------------------------------------------------------------------------------------------------

## Keys as in ui/ui_settings.gd: mute (bool), master, sfx, music (0..1). Missing keys keep their value.
func apply_settings(s: Dictionary) -> void:
	if s.has("mute"):
		_vol.mute = bool(s.mute)
	for k in ["master", "sfx", "music"]:
		if s.has(k):
			_vol[k] = clampf(float(s[k]), 0.0, 1.0)
	_apply_music_volume()
	for p in _pool:
		if p.playing:
			p.volume_db = _db(_sfx_linear() * float(_pool_gain.get(p, 1.0)))


func _db(lin: float) -> float:
	return SILENT_DB if lin <= 0.0001 else maxf(SILENT_DB, linear_to_db(lin))


func _music_linear() -> float:
	return 0.0 if _vol.mute else float(_vol.master) * float(_vol.music)   # the 0.5 music bus factor is baked into the files


func _sfx_linear() -> float:
	return 0.0 if _vol.mute else float(_vol.master) * float(_vol.sfx)


func _apply_music_volume() -> void:
	for p in [_music_a, _music_b]:
		p.volume_db = _db(_music_linear() * float(_fade_w[p]))


# ---- music ----------------------------------------------------------------------------------------------------------

## Starts (crossfading) the looping music for a music id, level id, 'title', 'boss' or 'ending'. "" stops (fades out).
func set_music(id: String) -> void:
	var mid := _resolve_music(id)
	if mid == current_music:
		return
	if id != "" and mid == "":
		push_warning("AudioDirector: unknown music '%s'" % id)
		return
	current_music = mid
	var old := _fade_in
	_fade_in = null
	if mid != "":
		var info: Dictionary = manifest.music[mid]
		var stream := load_stream(String(info.file))
		if stream == null:
			push_warning("AudioDirector: cannot load music %s" % info.file)
			current_music = ""
		else:
			if "loop" in stream:
				stream.loop = true
				stream.loop_offset = float(info.get("loop_begin", 0.0))
			var p := _music_b if old == _music_a else _music_a
			p.stop()
			p.stream = stream
			_fade_w[p] = 0.0
			if p.is_inside_tree():
				p.play()             # else _ready() starts it
			_fade_in = p
	_apply_music_volume()


func _resolve_music(id: String) -> String:
	if id == "":
		return ""
	var music: Dictionary = manifest.get("music", {})
	if music.has(id):
		return id
	var lm: Dictionary = manifest.get("level_music", {})
	if lm.has(id) and music.has(String(lm[id])):
		return String(lm[id])
	return ""


func _process(delta: float) -> void:
	var step := delta / CROSSFADE
	var changed := false
	for p in [_music_a, _music_b]:
		var w: float = _fade_w[p]
		var target := 1.0 if p == _fade_in else 0.0
		if w != target:
			_fade_w[p] = move_toward(w, target, step)
			changed = true
			if target == 0.0 and _fade_w[p] <= 0.0:
				p.stop()
	if changed:
		_apply_music_volume()


# ---- events and SFX -------------------------------------------------------------------------------------------------

## Feed every sim event here (type, payload) as BrawlGame emits them.
func on_event(type: String, payload: Dictionary = {}) -> void:
	_music_for_event(type, payload)
	var n := resolve_sfx(type, payload)
	if n != "":
		play_sfx(n)


## The SFX name the manifest maps an event (+ payload) to; "" when the event is silent or unknown.
func resolve_sfx(type: String, payload: Dictionary = {}) -> String:
	var rule = manifest.get("events", {}).get(type)
	if rule is String:
		return rule
	if rule is Dictionary:
		var v = payload.get(String(rule.key))
		var key := "" if v == null else str(v)
		var cases: Dictionary = rule.get("cases", {})
		return String(cases[key]) if cases.has(key) else String(rule.get("default", ""))
	return ""


func _music_for_event(type: String, payload: Dictionary) -> void:
	match type:
		"level-start":
			var m = payload.get("music")
			if m == null or String(m) == "":
				m = payload.get("levelId", "")
			level_music = String(m)
			set_music(level_music)
		"boss":
			set_music("boss")
		"boss-down":
			set_music(level_music)
		"win":
			set_music("ending")
		"lose":
			set_music("")


## Plays one SFX by name (also for UI cues such as "chime" and "blip"). Returns false when dropped or unknown.
func play_sfx(sfx_name: String) -> bool:
	var path = manifest.get("sfx", {}).get(sfx_name)
	if path == null or _vol.mute or not is_inside_tree():
		return false
	var now := Time.get_ticks_msec()
	if _last_ms.has(sfx_name) and now - int(_last_ms[sfx_name]) < THROTTLE_MS:
		return false
	var same := 0
	for p in _pool:
		if p.playing and _pool_name.get(p) == sfx_name:
			same += 1
	if same >= MAX_SAME:
		return false
	var stream := load_stream(String(path))
	if stream == null:
		return false
	var pick: AudioStreamPlayer = null
	var oldest := INF
	for p in _pool:
		if not p.playing:
			pick = p
			break
		var started := float(_last_ms.get(_pool_name.get(p, ""), 0))
		if started < oldest:
			oldest = started
			pick = p
	_last_ms[sfx_name] = now
	var g := _rng.randf_range(0.9, 1.1)          # the original's per-shot gain jitter
	pick.stop()
	pick.stream = stream
	pick.volume_db = _db(_sfx_linear() * g)
	_pool_name[pick] = sfx_name
	_pool_gain[pick] = g
	pick.play()
	return true


func stop_all() -> void:
	set_music("")
	for p in _pool:
		p.stop()
