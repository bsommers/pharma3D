extends SceneTree
## Headless test runner: tools/godot.sh --headless --path . -s tests/run_all.gd [-- --only=parity|botplay]
## Exits 0 when every gate passes, 1 otherwise.

const Parity = preload("res://tests/test_parity.gd")
const Botplay = preload("res://tests/botplay.gd")


func _init() -> void:
	var only: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	var ok: bool = true
	if only == "" or only == "parity":
		print("== parity (JS reference traces) ==")
		ok = Parity.run() and ok
	if only == "" or only == "botplay":
		print("== botplay (>= 80% of seeds 1..5 per level) ==")
		ok = Botplay.run() and ok
	print("RESULT: ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
