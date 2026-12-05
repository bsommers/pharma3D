class_name WorldMap
extends RefCounted
## Sim px -> metres (ARCHITECTURE §3). X along the store, Y up, Z depth (0 = back wall, 6 m = front edge, toward the camera).
const SX := 0.01
const SY := 0.01
const SZ := 0.02
const LANE_DEPTH_M := 300.0 * SZ


static func pos(x: float, y: float, z: float) -> Vector3:
	return Vector3(x * SX, y * SY, z * SZ)


static func of(d: Dictionary) -> Vector3:
	return pos(float(d.get("x", 0.0)), float(d.get("y", 0.0)), float(d.get("z", 0.0)))
