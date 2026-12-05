class_name CameraRig
extends Camera3D
## Low side-on chase camera (ARCHITECTURE §4). Follows the sim camera centre (cam.x + 640 px) with smoothing,
## keeps the whole lane depth in frame, shakes on heavy hits and dollies in a little for bosses.
const HEIGHT := 2.6
const BACK := 8.6          # metres in front of the lane's front edge... measured from z = 0
const LOOK_Y := 1.05
const LOOK_Z := 3.1
var _x := 0.0
var _shake := 0.0
var _boss := 0.0
var _seeded := false


func _init() -> void:
	fov = 40.0
	near = 0.1
	far = 250.0


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func update(snap: Dictionary, dt: float) -> void:
	var cam: Dictionary = snap.get("cam", {})
	var px: float = float(cam.get("x", 0.0)) + 640.0
	# Lean toward the player a little so lunges read, but stay on the sim camera.
	var pl: Dictionary = snap.get("player", {})
	if pl.has("x"):
		px = lerpf(px, float(pl.x), 0.25)
	var target := px * WorldMap.SX
	if not _seeded:
		_x = target
		_seeded = true
	_x = lerpf(_x, target, 1.0 - exp(-dt * 6.0))
	_boss = move_toward(_boss, 1.0 if snap.get("boss") != null else 0.0, dt * 0.8)
	_shake = maxf(0.0, _shake - dt * 2.5)
	var jit := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.08
	var back := BACK - _boss * 1.2
	var eye := Vector3(_x, HEIGHT - _boss * 0.2, LOOK_Z + back) + jit
	look_at_from_position(eye, Vector3(_x, LOOK_Y, LOOK_Z) + jit * 0.5, Vector3.UP)
