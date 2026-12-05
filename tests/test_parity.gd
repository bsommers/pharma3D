extends RefCounted
## JS-parity gate: replays every tests/fixtures/parity/*.json trace (written by tools/parity-dump.mjs from the JS reference sim)
## through BrawlGame and requires every recorded snapshot field and event to match (numbers to 1e-6 absolute), and the
## per-tick inputs (scripted LCG stream or BrawlBot decisions) to match exactly.

const JS = preload("res://sim/js_compat.gd")
const Defs = preload("res://sim/defs.gd")

const DIR: String = "res://tests/fixtures/parity"
const TOL: float = 1e-6
## Inputs are compared to 1e-12 only because Godot's JSON number parser is not correctly rounded (it can be 1 ulp off
## the JS value, e.g. 0.9699999999999989 -> ...988); the bot/LCG inputs are bit-identical in memory.
const INPUT_TOL: float = 1e-12
const BTN: Array = ["attack", "jump", "throw", "special", "assist"]
const DX: Array = [1.0, 1.0, 1.0, 1.0, 1.0, -1.0, 0.0, 0.5]
const DZ: Array = [-1.0, -0.5, 0.0, 0.0, 0.0, 0.5, 1.0, 0.3]


static func scripted_input(st: Dictionary, tick: int) -> Dictionary:
	## Same generator as scriptedInput() in tools/parity-dump.mjs.
	if tick % 6 == 0:
		st.u = (JS.mul32(st.u, 1664525) + 1013904223) & 0xFFFFFFFF
	var r: int = st.u
	return {"dx": DX[r & 7], "dz": DZ[(r >> 3) & 7], "attack": ((r >> 6) & 3) != 0 and tick % 2 == 0, "jump": ((r >> 8) & 7) == 0,
		"throw": ((r >> 11) & 7) == 0, "special": ((r >> 14) & 15) == 0, "assist": ((r >> 18) & 3) == 0}


static func _is_num(v) -> bool:
	return typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT


static func diff(js, gd, path: String) -> String:
	## "" when equal, else a description of the first difference.
	if _is_num(js) and _is_num(gd):
		var a: float = float(js)
		var b: float = float(gd)
		if a == b or absf(a - b) <= TOL:
			return ""
		return "%s: js=%s gd=%s" % [path, JS.num_str(a), JS.num_str(b)]
	if typeof(js) != typeof(gd) and not ((js is String or js is StringName) and (gd is String or gd is StringName)):
		return "%s: type js=%s gd=%s (%s vs %s)" % [path, type_string(typeof(js)), type_string(typeof(gd)), str(js), str(gd)]
	if js is Array:
		if js.size() != gd.size():
			return "%s: length js=%d gd=%d" % [path, js.size(), gd.size()]
		for i in js.size():
			var d: String = diff(js[i], gd[i], "%s[%d]" % [path, i])
			if d != "":
				return d
		return ""
	if js is Dictionary:
		for k in js:
			if not gd.has(k):
				return "%s.%s: missing in gd" % [path, k]
			var d2: String = diff(js[k], gd[k], "%s.%s" % [path, k])
			if d2 != "":
				return d2
		for k in gd:
			if not js.has(k):
				return "%s.%s: extra in gd (%s)" % [path, k, str(gd[k])]
		return ""
	if js != gd:
		return "%s: js=%s gd=%s" % [path, str(js), str(gd)]
	return ""


static func run_fixture(path: String) -> String:
	var fx = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (fx is Dictionary):
		return "unreadable fixture"
	var level = BrawlLevels.get_level(fx.level)
	if level == null:
		return "unknown level " + str(fx.level)
	var seed: int = int(fx.seed)
	var g := BrawlGame.create(level, seed)
	var bot := BrawlBot.create(2.0 if fx.mode == "bot2" else 1.0, seed)
	var st: Dictionary = {"u": seed & 0xFFFFFFFF}
	var frames: Array = fx.frames
	var fi: int = 0
	var d: String = diff(frames[0].snap, g.snapshot(), "tick0.snap")
	if d != "":
		return d
	fi = 1
	var ev: Array = []
	var n: int = int(fx.ticks)
	for tick in n:
		var inp: Dictionary = bot.next_input(g.snapshot()) if fx.mode != "script" else scripted_input(st, tick)
		var bits: int = 0
		for i in BTN.size():
			if inp[BTN[i]]:
				bits |= 1 << i
		var want: Array = fx.inputs[tick]
		if absf(float(want[0]) - float(inp.dx)) > INPUT_TOL or absf(float(want[1]) - float(inp.dz)) > INPUT_TOL or int(want[2]) != bits:
			return "tick %d input: js=%s gd=%s" % [tick, JS.jstr(want), JS.jstr([inp.dx, inp.dz, bits])]
		g.update(Defs.DT, inp)
		ev.append_array(g.drain_events())
		if g.ticks % 30 == 0 or g.outcome != null:
			if fi >= frames.size():
				return "tick %d: gd recorded more frames than js" % g.ticks
			var fr: Dictionary = frames[fi]
			fi += 1
			if int(fr.tick) != g.ticks:
				return "frame tick js=%d gd=%d" % [int(fr.tick), g.ticks]
			d = diff(fr.snap, g.snapshot(), "tick%d.snap" % g.ticks)
			if d != "":
				return d
			d = diff(fr.events, ev, "tick%d.events" % g.ticks)
			if d != "":
				return d
			ev = []
	if fi != frames.size():
		return "frame count js=%d gd=%d" % [frames.size(), fi]
	if g.outcome != null or fx.outcome != null:
		d = diff(fx.outcome, g.outcome, "outcome")
		if d != "":
			return d
	return ""


static func run() -> bool:
	var dir := DirAccess.open(DIR)
	if dir == null:
		print("parity: no fixtures in %s (run: node tools/parity-dump.mjs)" % DIR)
		return false
	var files: Array = []
	for f in dir.get_files():
		if f.ends_with(".json"):
			files.append(f)
	files.sort()
	if files.is_empty():
		print("parity: no fixtures")
		return false
	var fails: int = 0
	for f in files:
		var err: String = run_fixture(DIR + "/" + f)
		if err == "":
			print("parity ok   ", f)
		else:
			fails += 1
			print("parity FAIL ", f, ": ", err)
	print("parity: %d/%d fixtures match" % [files.size() - fails, files.size()])
	return fails == 0
