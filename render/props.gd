# Props, pickups and projectiles (ARCHITECTURE §6). One procedural mesh per kind in the clubpharmacy defs lists.
# prop(kind): base centred at the origin on the floor, facing +X, footprint ~= 2D w (px * 0.01) and height h.
# pickup(kind): small item resting just above the origin (renderer adds bob/spin).
# projectile(kind): centred on the origin, facing +X (renderer adds spin).
# Each returns a Node3D whose children are batched MultiMeshInstance3Ds (a few draw calls each).
extends RefCounted

const C = preload("res://render/stages/_common.gd")

const PROP_KINDS := ["cart", "shelf-endcap", "sample-table", "cafe-table", "tire-stack", "pallet", "display-tv", "cake-stand",
	"tree-small", "wreath-rack", "vending", "trash-can", "mop-bucket", "crate", "rx-counter-bin", "chicken-warmer"]
const PICKUP_KINDS := ["chicken", "sample", "coffee", "pills", "carrot", "cape", "cash"]
const PROJECTILE_KINDS := ["rx-bag", "coupon", "germ", "flour", "wreath", "lugnut", "toothpick", "donut", "tire", "plunger", "pallet", "ring-beam"]

## 2D footprint (w, h) in metres, from clubpharmacy src/art/props.js.
const PROP_SIZE := {
	"cart": Vector2(0.9, 0.7), "shelf-endcap": Vector2(0.9, 1.3), "sample-table": Vector2(1.0, 0.7), "cafe-table": Vector2(0.7, 0.8),
	"tire-stack": Vector2(0.7, 0.9), "pallet": Vector2(1.0, 0.4), "display-tv": Vector2(0.9, 1.0), "cake-stand": Vector2(0.7, 1.0),
	"tree-small": Vector2(0.6, 1.0), "wreath-rack": Vector2(0.9, 1.2), "vending": Vector2(0.76, 1.3), "trash-can": Vector2(0.44, 0.6),
	"mop-bucket": Vector2(0.5, 0.7), "crate": Vector2(0.64, 0.56), "rx-counter-bin": Vector2(0.7, 0.7), "chicken-warmer": Vector2(0.9, 0.8),
}

const INK := "#202428"
const RED := "#c8102e"


static func _new(name: String) -> Array:
	var n := Node3D.new()
	n.name = name
	return [n, C.Builder.new(n, name)]


## Breakable prop. broken = true gives a knocked-over, squashed version.
static func prop(kind: String, broken := false) -> Node3D:
	var nb := _new("Prop_" + kind.replace("-", "_"))
	var n: Node3D = nb[0]
	var b = nb[1]
	match kind:
		"cart": _cart(b)
		"shelf-endcap": _endcap(b)
		"sample-table": _sample_table(b)
		"cafe-table": _cafe_table(b)
		"tire-stack": _tire_stack(b)
		"pallet": _pallet(b)
		"display-tv": _display_tv(b)
		"cake-stand": _cake_stand(b)
		"tree-small": _tree_small(b)
		"wreath-rack": _wreath_rack(b)
		"vending": _vending(b)
		"trash-can": _trash_can(b)
		"mop-bucket": _mop_bucket(b)
		"crate": _crate(b)
		"rx-counter-bin": _rx_bin(b)
		"chicken-warmer": _chicken_warmer(b)
		_:
			push_warning("props.prop: unknown kind " + kind)
			b.block(0, 0, 0, Vector3(0.6, 0.6, 0.6), "#ff00ff")
	b.finish()
	n.set_meta("kind", kind)
	n.set_meta("size", PROP_SIZE.get(kind, Vector2(0.6, 0.6)))
	if broken:
		var tilt := Node3D.new()
		for c in n.get_children():
			n.remove_child(c)
			tilt.add_child(c)
		tilt.rotation = Vector3(0.25, 0.0, -0.45)
		tilt.scale = Vector3(1.0, 0.55, 1.0)
		n.add_child(tilt)
		n.set_meta("broken", true)
	return n


static func pickup(kind: String) -> Node3D:
	var nb := _new("Pickup_" + kind)
	var n: Node3D = nb[0]
	var b = nb[1]
	var y := 0.18
	match kind:
		"chicken":
			b.block(0, 0.02, 0, Vector3(0.36, 0.06, 0.26), "#f0e0c0")
			b.sphere(Vector3(0, y, 0), 0.15, "#b8642a", "flat", Vector3(1.3, 0.8, 1.0))
			for s in [-1.0, 1.0]:
				b.sphere(Vector3(0.14, y - 0.02, s * 0.07), 0.06, "#a85a1a", "flat", Vector3(1.4, 0.8, 0.8))
			b.box(Vector3(0, y + 0.03, 0), Vector3(0.38, 0.22, 0.28), Color(0.9, 0.95, 1.0, 0.25), Vector3.ZERO, "glass")
		"sample":
			b.block(0, 0.02, 0, Vector3(0.3, 0.03, 0.3), "#f4f4f4")
			for k in 3:
				b.cyl(Vector3(-0.08 + k * 0.08, 0.1, (k % 2) * 0.06 - 0.03), 0.035, 0.1, "#ffffff")
				b.sphere(Vector3(-0.08 + k * 0.08, 0.16, (k % 2) * 0.06 - 0.03), 0.03, "#e8a040")
		"coffee":
			b.cyl(Vector3(0, y, 0), 0.08, 0.24, "#f4f0e6")
			b.cyl(Vector3(0, y, 0), 0.085, 0.08, "#8a4a20")
			b.cyl(Vector3(0, y + 0.13, 0), 0.09, 0.03, INK)
			b.box(Vector3(0, y + 0.18, 0), Vector3(0.05, 0.08, 0.05), "#ffffff", Vector3(0, 0, 0.3), "glow")
		"pills":
			b.cyl(Vector3(0, y - 0.02, 0), 0.09, 0.2, "#f08a2a")
			b.cyl(Vector3(0, y + 0.11, 0), 0.1, 0.06, "#ffffff")
			b.box(Vector3(0, y - 0.02, 0.085), Vector3(0.12, 0.08, 0.01), "#ffffff")
		"carrot":
			b.cone(Vector3(0, y, 0), 0.07, 0.3, "#f08a2a", Vector3(0, 0, PI))
			for k in 3:
				b.cone(Vector3((k - 1) * 0.03, y + 0.2, 0), 0.025, 0.12, "#30a040", Vector3(0, 0, (k - 1) * 0.4))
		"cape":
			b.box(Vector3(0, y - 0.05, 0), Vector3(0.34, 0.05, 0.3), RED, Vector3(0, 0.3, 0))
			b.box(Vector3(0.02, y - 0.015, 0.01), Vector3(0.3, 0.04, 0.26), "#a00c24", Vector3(0, 0.3, 0.06))
			b.sphere(Vector3(0, y + 0.01, 0.02), 0.06, "#ffd21f", "flat", Vector3(1, 0.3, 1))
		"cash":
			for k in 3:
				b.box(Vector3(0, 0.03 + k * 0.025, 0), Vector3(0.32, 0.02, 0.16), "#5aa050", Vector3(0, -0.15 + k * 0.15, 0))
			b.box(Vector3(0, 0.1, 0), Vector3(0.05, 0.03, 0.17), "#ffffff", Vector3(0, 0.15, 0))
			b.sphere(Vector3(0.0, 0.22, 0.0), 0.06, "#ffd21f", "glow", Vector3(1, 1, 0.3))
		_:
			push_warning("props.pickup: unknown kind " + kind)
			b.sphere(Vector3(0, y, 0), 0.12, "#ff00ff")
	b.finish()
	n.set_meta("kind", kind)
	return n


static func projectile(kind: String) -> Node3D:
	var nb := _new("Projectile_" + kind.replace("-", "_"))
	var n: Node3D = nb[0]
	var b = nb[1]
	match kind:
		"rx-bag":
			b.box(Vector3.ZERO, Vector3(0.22, 0.28, 0.1), "#f4f4f8")
			b.box(Vector3(0, 0.1, 0), Vector3(0.23, 0.07, 0.11), RED)
			b.box(Vector3(0, 0.155, 0), Vector3(0.18, 0.03, 0.06), "#e0e0e8")
		"coupon":
			b.box(Vector3.ZERO, Vector3(0.28, 0.16, 0.01), "#f6e27a")
			b.box(Vector3(-0.04, 0, 0.006), Vector3(0.14, 0.04, 0.003), RED)
			b.box(Vector3(0.1, 0, 0.006), Vector3(0.005, 0.14, 0.003), INK)
		"germ":
			b.sphere(Vector3.ZERO, 0.1, "#7ad040")
			for k in 8:
				var a := k * PI / 4.0
				var d := Vector3(cos(a), sin(a), 0.0)
				b.cyl(d * 0.12, 0.012, 0.07, "#4a9a20", Vector3(0, 0, a - PI * 0.5))
				b.sphere(d * 0.16, 0.022, "#c8f060")
			for s in [-1.0, 1.0]:
				b.sphere(Vector3(0.04 * s, 0.03, 0.085), 0.025, "#ffffff")
				b.sphere(Vector3(0.04 * s, 0.03, 0.105), 0.011, INK)
			for s in [-1.0, 1.0]:
				b.cyl(Vector3(0, 0, 0.12 * s), 0.012, 0.07, "#4a9a20", Vector3(PI * 0.5, 0, 0))
		"flour":
			b.box(Vector3.ZERO, Vector3(0.24, 0.3, 0.14), "#f4ecd8")
			b.box(Vector3(0, -0.01, 0), Vector3(0.245, 0.1, 0.145), RED)
			b.box(Vector3(0, 0.16, 0), Vector3(0.2, 0.04, 0.1), "#e8dcc0")
		"wreath":
			b.torus(Vector3.ZERO, 0.14, "#1d6a3e", Vector3(PI * 0.5, 0, 0), 1.4)
			for k in 6:
				var a := k * PI / 3.0
				b.sphere(Vector3(cos(a), sin(a), 0.03) * Vector3(0.12, 0.12, 1.0), 0.02, RED)
			b.sphere(Vector3(0, -0.13, 0.04), 0.035, RED, "flat", Vector3(1.6, 0.8, 0.6))
		"lugnut":
			b.add("hex", C.xform(Vector3.ZERO, Vector3(0.28, 0.12, 0.28), Vector3(PI * 0.5, 0, 0)), "#aab0bb", "metal")
			b.cyl(Vector3(0, 0, 0.065), 0.05, 0.02, "#505864", Vector3(PI * 0.5, 0, 0))
		"toothpick":
			b.cyl(Vector3.ZERO, 0.01, 0.32, "#d8b068", Vector3(0, 0, PI * 0.5))
			b.cone(Vector3(0.17, 0, 0), 0.01, 0.03, "#d8b068", Vector3(0, 0, -PI * 0.5))
			b.sphere(Vector3(-0.12, 0, 0), 0.035, "#60a030")
			b.sphere(Vector3(-0.12, 0, 0.02), 0.014, RED)
		"donut":
			b.torus(Vector3.ZERO, 0.15, "#d89a50", Vector3(PI * 0.5, 0, 0), 1.6)
			b.torus(Vector3(0, 0, 0.02), 0.145, "#f4b6c8", Vector3(PI * 0.5, 0, 0), 1.1)
			for k in 6:
				var a := k * 1.05 + 0.3
				b.box(Vector3(cos(a) * 0.11, sin(a) * 0.11, 0.05), Vector3(0.03, 0.008, 0.008), b.pick(["#ffffff", "#40c8f0", "#ffd21f"]), Vector3(0, 0, a))
		"tire":
			b.torus(Vector3.ZERO, 0.22, "#222228", Vector3(PI * 0.5, 0, 0), 1.8)
			b.cyl(Vector3.ZERO, 0.11, 0.12, "#8a8e96", Vector3(PI * 0.5, 0, 0), "metal")
		"plunger":
			b.cyl(Vector3(-0.08, 0, 0), 0.015, 0.36, "#a07040", Vector3(0, 0, PI * 0.5))
			b.sphere(Vector3(0.12, 0, 0), 0.09, RED, "flat", Vector3(0.6, 1.0, 1.0))
			b.cyl(Vector3(0.155, 0, 0), 0.075, 0.02, "#8a0a1e", Vector3(0, 0, PI * 0.5))
		"pallet":
			for k in 4:
				b.box(Vector3(0, 0, -0.18 + k * 0.12), Vector3(0.44, 0.025, 0.08), "#c49a6a")
			for k in 3:
				b.box(Vector3(-0.19 + k * 0.19, -0.04, 0), Vector3(0.06, 0.07, 0.46), "#a07850")
		"ring-beam":
			b.torus(Vector3.ZERO, 0.2, "#78ff8a", Vector3(0, 0, PI * 0.5), 0.6)
			b.torus(Vector3.ZERO, 0.12, "#d8ffe0", Vector3(0, 0, PI * 0.5), 0.6)
			b.sphere(Vector3.ZERO, 0.06, "#ffffff", "glow")
		_:
			push_warning("props.projectile: unknown kind " + kind)
			b.sphere(Vector3.ZERO, 0.1, "#ff00ff")
	if kind == "ring-beam":
		# Beam reads as energy: move its tori into the unshaded batch.
		var t: Array = b.batches.get("torus|flat", [[], []])
		b.batches.erase("torus|flat")
		b.batches["torus|glow"] = t
	b.shadows = kind != "ring-beam"
	b.finish()
	n.set_meta("kind", kind)
	return n


# ---------------------------------------------------------------- props

static func _cart(b) -> void:
	# Wire basket, child seat, handle, chassis, casters.
	b.box(Vector3(0.0, 0.55, 0), Vector3(0.72, 0.36, 0.5), Color(0.75, 0.78, 0.82, 0.35), Vector3.ZERO, "glass")
	for k in 7:
		b.box(Vector3(-0.36 + k * 0.12, 0.55, 0.25), Vector3(0.012, 0.36, 0.012), "#b8bcc4", Vector3.ZERO, "metal")
		b.box(Vector3(-0.36 + k * 0.12, 0.55, -0.25), Vector3(0.012, 0.36, 0.012), "#b8bcc4", Vector3.ZERO, "metal")
	for y in [0.37, 0.73]:
		for z in [0.25, -0.25]:
			b.box(Vector3(0, y, z), Vector3(0.74, 0.015, 0.015), "#b8bcc4", Vector3.ZERO, "metal")
	b.box(Vector3(-0.3, 0.6, 0), Vector3(0.14, 0.18, 0.46), RED)
	b.cyl(Vector3(-0.44, 0.78, 0), 0.02, 0.56, RED, Vector3(PI * 0.5, 0, 0))
	b.box(Vector3(0.0, 0.14, 0), Vector3(0.7, 0.03, 0.44), "#8a8e96", Vector3.ZERO, "metal")
	for x in [-0.3, 0.32]:
		for z in [-0.2, 0.2]:
			b.cyl(Vector3(x, 0.05, z), 0.05, 0.03, INK, Vector3(PI * 0.5, 0, 0))
			b.box(Vector3(x, 0.1, z), Vector3(0.02, 0.1, 0.02), "#8a8e96")
	b.block(0.05, 0.38, 0.0, Vector3(0.25, 0.2, 0.2), "#f08a2a")


static func _endcap(b) -> void:
	b.block(0, 0, 0, Vector3(0.9, 0.12, 0.5), "#30343a")
	b.block(0, 0.12, -0.22, Vector3(0.9, 1.18, 0.06), "#e8e8e8")
	for s in [-0.44, 0.44]:
		b.block(s, 0.12, 0, Vector3(0.03, 1.18, 0.5), "#e8e8e8")
	var cols := ["#3a6ab0", "#f0c020", "#c83a2a", "#30a040", "#f4f4f4"]
	for lvl in 3:
		var y := 0.12 + lvl * 0.4
		b.block(0, y, 0, Vector3(0.86, 0.03, 0.46), "#c0c4c8")
		for k in 4:
			b.block(-0.3 + k * 0.2, y + 0.03, 0.02, Vector3(0.17, b.rf(0.2, 0.33), 0.3), cols[(lvl + k) % cols.size()])
	b.block(0, 1.3, -0.2, Vector3(0.9, 0.2, 0.06), RED)
	b.label("SALE", Vector3(0, 1.4, -0.16), 0.08, "#ffffff")


static func _sample_table(b) -> void:
	b.block(0, 0.66, 0, Vector3(1.0, 0.04, 0.55), "#f4f4f4")
	b.block(0.0, 0.08, 0.26, Vector3(1.0, 0.6, 0.02), "#2f7fd8")
	for x in [-0.45, 0.45]:
		for z in [-0.24, 0.24]:
			b.block(x, 0, z, Vector3(0.03, 0.66, 0.03), "#606468")
	for k in 5:
		b.cyl(Vector3(-0.3 + k * 0.12, 0.74, 0.1), 0.03, 0.08, "#ffffff")
	b.block(0.3, 0.7, -0.1, Vector3(0.24, 0.04, 0.24), "#404448", "metal")
	b.block(-0.3, 0.7, -0.12, Vector3(0.12, 0.2, 0.12), "#e8a040")


static func _cafe_table(b) -> void:
	b.cyl(Vector3(0, 0.02, 0), 0.22, 0.04, INK)
	b.cyl(Vector3(0, 0.38, 0), 0.035, 0.72, "#404448")
	b.cyl(Vector3(0, 0.74, 0), 0.35, 0.04, "#f4f0e6")
	b.cyl(Vector3(0.1, 0.81, 0.05), 0.05, 0.1, RED)
	b.cyl(Vector3(-0.12, 0.77, -0.05), 0.08, 0.02, "#ffffff")
	b.cyl(Vector3(-0.12, 0.8, -0.05), 0.025, 0.12, "#b0482a", Vector3(0, 0, PI * 0.5))


static func _tire_stack(b) -> void:
	for k in 4:
		b.torus(Vector3(b.rf(-0.03, 0.03), 0.11 + k * 0.22, b.rf(-0.03, 0.03)), 0.34, "#1c1c22", Vector3.ZERO, 1.0)
		b.cyl(Vector3(0, 0.11 + k * 0.22, 0), 0.16, 0.12, "#8a8e96", Vector3.ZERO, "metal")
	b.block(0, 0.88, 0.0, Vector3(0.18, 0.02, 0.12), "#f2c200")


static func _pallet(b) -> void:
	for k in 5:
		b.block(0, 0.1, -0.4 + k * 0.2, Vector3(1.0, 0.025, 0.12), "#c49a6a")
	for k in 3:
		b.block(-0.45 + k * 0.45, 0, 0, Vector3(0.1, 0.1, 0.9), "#a07850")
	b.block(-0.2, 0.125, 0, Vector3(0.5, 0.27, 0.7), "#c8a070")
	b.block(0.28, 0.125, 0.05, Vector3(0.36, 0.2, 0.5), "#d8b888")


static func _display_tv(b) -> void:
	b.block(0, 0, 0, Vector3(0.6, 0.06, 0.4), INK)
	b.block(0, 0.06, 0, Vector3(0.08, 0.3, 0.08), "#404448")
	b.block(0, 0.36, 0, Vector3(0.9, 0.6, 0.06), "#101216")
	b.box(Vector3(0, 0.66, 0.032), Vector3(0.82, 0.52, 0.01), "#3aa0ff", Vector3.ZERO, "glow")
	b.box(Vector3(0.15, 0.72, 0.04), Vector3(0.3, 0.2, 0.005), "#ffd040", Vector3.ZERO, "glow")
	b.block(0.0, 0.96, -0.02, Vector3(0.6, 0.06, 0.02), RED)


static func _cake_stand(b) -> void:
	b.block(0, 0, 0, Vector3(0.6, 0.55, 0.45), "#f4f4f4")
	b.block(0, 0.1, 0.23, Vector3(0.6, 0.35, 0.01), "#c8102e")
	b.cyl(Vector3(0, 0.65, 0), 0.04, 0.2, "#e8e8e8")
	b.cyl(Vector3(0, 0.76, 0), 0.28, 0.02, "#e8e8e8")
	b.cyl(Vector3(0, 0.84, 0), 0.24, 0.14, "#f4b6c8")
	b.cyl(Vector3(0, 0.95, 0), 0.16, 0.08, "#ffffff")
	for k in 6:
		var a := k * PI / 3.0
		b.sphere(Vector3(cos(a) * 0.2, 0.92, sin(a) * 0.2), 0.03, RED)


static func _tree_small(b) -> void:
	b.cyl(Vector3(0, 0.06, 0), 0.16, 0.12, RED)
	b.cyl(Vector3(0, 0.18, 0), 0.04, 0.16, "#5a3a20")
	for k in 3:
		b.cone(Vector3(0, 0.38 + k * 0.2, 0), 0.3 - k * 0.07, 0.38 - k * 0.06, "#2f9a4a")
	for k in 7:
		var a := k * 2.4
		var y := 0.3 + k * 0.08
		var r := 0.26 - k * 0.025
		b.sphere(Vector3(cos(a) * r, y, sin(a) * r), 0.03, ["#ff4040", "#ffd040", "#4080ff"][k % 3], "glow")
	b.sphere(Vector3(0, 0.98, 0), 0.04, "#ffd040", "glow")


static func _wreath_rack(b) -> void:
	for s in [-0.42, 0.42]:
		b.box(Vector3(s, 0.6, 0), Vector3(0.04, 1.2, 0.04), "#8a5a30", Vector3(0.25, 0, 0))
		b.box(Vector3(s, 0.6, 0), Vector3(0.04, 1.2, 0.04), "#8a5a30", Vector3(-0.25, 0, 0))
	for y in [0.35, 0.75]:
		b.box(Vector3(0, y + 0.3, 0.0), Vector3(0.9, 0.03, 0.03), "#8a5a30")
		for k in 3:
			var x := -0.28 + k * 0.28
			b.torus(Vector3(x, y + 0.12, 0.1), 0.13, "#1d6a3e", Vector3(PI * 0.5 - 0.25, 0, 0), 1.5)
			b.sphere(Vector3(x, y, 0.15), 0.03, RED, "flat", Vector3(1.6, 0.8, 0.6))
	b.block(0, 1.12, 0, Vector3(0.5, 0.1, 0.02), RED)


static func _vending(b) -> void:
	b.block(0, 0, 0, Vector3(0.76, 1.3, 0.6), "#b41e2c")
	b.box(Vector3(-0.08, 0.8, 0.301), Vector3(0.5, 0.8, 0.01), "#e8f8ff", Vector3.ZERO, "glow")
	for r in 3:
		for c in 3:
			b.box(Vector3(-0.24 + c * 0.16, 0.55 + r * 0.24, 0.31), Vector3(0.11, 0.15, 0.01), ["#ffd040", "#ff6a3a", "#40c8f0"][(r + c) % 3])
	b.box(Vector3(0.28, 0.85, 0.305), Vector3(0.12, 0.3, 0.01), INK)
	b.box(Vector3(-0.08, 0.2, 0.305), Vector3(0.45, 0.12, 0.01), "#101216")


static func _trash_can(b) -> void:
	b.cyl(Vector3(0, 0.27, 0), 0.2, 0.54, "#3a4a5a")
	b.cyl(Vector3(0, 0.56, 0), 0.22, 0.05, "#2a3440")
	b.cyl(Vector3(0, 0.6, 0), 0.1, 0.04, "#2a3440")
	b.box(Vector3(0, 0.3, 0.2), Vector3(0.12, 0.12, 0.01), "#40a060")


static func _mop_bucket(b) -> void:
	b.block(0, 0.06, 0, Vector3(0.42, 0.34, 0.3), "#f2c21a")
	b.block(0, 0.4, 0, Vector3(0.38, 0.02, 0.26), "#5a8aa0")
	b.block(0.16, 0.4, 0, Vector3(0.12, 0.12, 0.28), "#e0b010")
	for x in [-0.16, 0.16]:
		for z in [-0.12, 0.12]:
			b.cyl(Vector3(x, 0.03, z), 0.03, 0.02, INK, Vector3(PI * 0.5, 0, 0))
	b.cyl(Vector3(-0.05, 0.55, 0), 0.015, 0.95, "#a07040", Vector3(0, 0, 0.12))
	b.sphere(Vector3(0.0, 0.36, 0), 0.09, "#e8e4d8", "flat", Vector3(1.3, 0.7, 1.3))


static func _crate(b) -> void:
	b.block(0, 0, 0, Vector3(0.6, 0.52, 0.5), "#b88a50")
	for y in [0.05, 0.47]:
		b.block(0, y - 0.04, 0.255, Vector3(0.62, 0.08, 0.02), "#8a6030")
	b.box(Vector3(0, 0.26, 0.256), Vector3(0.66, 0.06, 0.02), "#8a6030", Vector3(0, 0, 0.68))
	for s in [-0.28, 0.28]:
		b.block(s, 0, 0.255, Vector3(0.06, 0.52, 0.02), "#8a6030")
	b.box(Vector3(0.15, 0.4, 0.27), Vector3(0.16, 0.06, 0.005), INK)


static func _rx_bin(b) -> void:
	b.block(0, 0, 0, Vector3(0.68, 0.5, 0.5), "#f4f8f6")
	b.block(0, 0.1, 0.255, Vector3(0.68, 0.08, 0.01), "#1f9d8b")
	for k in 4:
		b.block(-0.22 + k * 0.15, 0.4, b.rf(-0.1, 0.1), Vector3(0.12, 0.25, 0.08), "#f4f4f8")
		b.box(Vector3(-0.22 + k * 0.15, 0.6, 0.0), Vector3(0.122, 0.05, 0.082), RED)
	b.box(Vector3(0, 0.33, 0.258), Vector3(0.16, 0.12, 0.005), RED)
	b.label("Rx", Vector3(0, 0.33, 0.262), 0.06, "#ffffff")


static func _chicken_warmer(b) -> void:
	b.block(0, 0, 0, Vector3(0.9, 0.35, 0.5), "#606468", "metal")
	b.box(Vector3(0, 0.55, 0), Vector3(0.88, 0.4, 0.48), Color(1.0, 0.75, 0.45, 0.3), Vector3.ZERO, "glass")
	b.box(Vector3(0, 0.36, 0), Vector3(0.86, 0.02, 0.46), "#ff9a2a", Vector3.ZERO, "glow")
	for k in 3:
		b.block(-0.28 + k * 0.28, 0.37, 0, Vector3(0.22, 0.05, 0.2), "#f0e0c0")
		b.sphere(Vector3(-0.28 + k * 0.28, 0.48, 0), 0.09, "#b8642a", "flat", Vector3(1.3, 0.8, 1.0))
	b.block(0, 0.75, 0, Vector3(0.92, 0.05, 0.52), "#606468", "metal")
	b.box(Vector3(0, 0.74, 0.0), Vector3(0.8, 0.02, 0.4), "#ffb04a", Vector3.ZERO, "glow")
