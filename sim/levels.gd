extends RefCounted
class_name BrawlLevels
## Level data: data/levels/<id>.json (verbatim from clubpharmacy), loaded in LEVEL_IDS order. Numbers parse as float64.

const Defs = preload("res://sim/defs.gd")

static var _cache: Array = []


static func all() -> Array:
	if _cache.is_empty():
		for id in Defs.LEVEL_IDS:
			var f := FileAccess.open("res://data/levels/%s.json" % id, FileAccess.READ)
			if f == null:
				push_error("levels: missing data/levels/%s.json" % id)
				continue
			var lv = JSON.parse_string(f.get_as_text())
			if lv is Dictionary:
				_cache.append(lv)
	return _cache


static func get_level(id: String):
	## A deep copy of the level with this id (null if unknown).
	for lv in all():
		if lv.get("id") == id:
			return lv.duplicate(true)
	return null


static func ids() -> Array:
	return Defs.LEVEL_IDS.duplicate()
