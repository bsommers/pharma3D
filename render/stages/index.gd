# Stage registry: build(level_id, length_px) -> Node3D (ARCHITECTURE §6).
extends RefCounted

const STAGES := {  # level id -> script path (loaded lazily)
	"l01-pharmacy": "res://render/stages/l01-pharmacy.gd",
	"l02-main-store": "res://render/stages/l02-main-store.gd",
	"l03-cafe": "res://render/stages/l03-cafe.gd",
	"l04-tire-shop": "res://render/stages/l04-tire-shop.gd",
	"l05-specials": "res://render/stages/l05-specials.gd",
	"l06-customer-service": "res://render/stages/l06-customer-service.gd",
	"l07-rotisserie": "res://render/stages/l07-rotisserie.gd",
	"l08-bakery": "res://render/stages/l08-bakery.gd",
	"l09-product-demos": "res://render/stages/l09-product-demos.gd",
	"l10-christmas-trees": "res://render/stages/l10-christmas-trees.gd",
	"l11-breakrooms": "res://render/stages/l11-breakrooms.gd",
	"l12-bathrooms": "res://render/stages/l12-bathrooms.gd",
	"l13-loading-docks": "res://render/stages/l13-loading-docks.gd",
}


static func ids() -> Array:
	return STAGES.keys()


## Builds the stage for level_id (falls back to the main store for unknown ids).
## Root metas: level_id, length_m, palette {wall, floor, accent, ink}, outdoor (bool), sky (Color, outdoor only).
static func build(level_id: String, length_px: float) -> Node3D:
	var path: String = STAGES.get(level_id, STAGES["l02-main-store"])
	return load(path).build(length_px)


## Fades foreground pillars that sit between the camera and a focus point (usually the player), alpha `low`.
## Call once per frame; cheap (a handful of pillars).
## Pillars rest at `rest` alpha (a soft foreground silhouette) and fade to `low` when they cover the focus.
static func update_foreground(stage: Node3D, cam_pos: Vector3, focus: Vector3, low := 0.18, dt := 1.0 / 60.0, rest := 0.7) -> void:
	for p in stage.get_tree().get_nodes_in_group("stage_foreground") if stage.is_inside_tree() else []:
		if not stage.is_ancestor_of(p):
			continue
		var pz: float = p.global_position.z
		var t := (cam_pos.z - pz) / maxf(0.01, cam_pos.z - focus.z)
		var x_on_line := cam_pos.x + (focus.x - cam_pos.x) * t
		var target := low if absf(x_on_line - p.global_position.x) < 1.8 else rest
		for mi in p.get_children():
			var m := (mi as MeshInstance3D).material_override as StandardMaterial3D
			if m:
				m.albedo_color.a = move_toward(m.albedo_color.a, target, dt * 4.0)
