extends RefCounted
## Mams Club roster and tuning: port of clubpharmacy src/sim/roster.js. All numbers are float64.

const JS = preload("res://sim/js_compat.gd")

const TUNING: Dictionary = {
	"gravity": 1700.0, "zMin": 12.0, "zMax": 290.0, "friction": 7.0,
	"tokens": 2.0, "tokensHard": 3.0,
	"hurtStun": 0.3, "downTime": 0.8, "getupTime": 0.4, "getupInv": 0.5, "hurtInv": 0.35, "koTime": 0.9, "calmTime": 2.4,
	"depthTol": 18.0, "lowAttackY": 26.0, "comboWindow": 0.35, "comboReset": 2.0, "dialogueLine": 2.5,
	"meterPerHit": 4.0, "meterPerCure": 15.0, "cureScore": 500.0, "respawnInv": 2.0, "assistLife": 1.2,
	"winMargin": 200.0, "goalBonusPerLife": 500.0,
}

const HERO: Dictionary = {
	"id": "ned", "hp": 100.0, "lives": 3, "bags": 5.0, "maxBags": 9.0, "speed": 270.0, "zSpeed": 160.0, "airMul": 0.9, "jumpV": 560.0,
	"attacks": [
		{"pose": "attack1", "dur": 0.26, "hitAt": 0.45, "dmg": 10.0, "reach": 78.0, "back": 8.0, "depth": 20.0, "knock": false, "lunge": 90.0},
		{"pose": "attack2", "dur": 0.26, "hitAt": 0.45, "dmg": 11.0, "reach": 80.0, "back": 8.0, "depth": 20.0, "knock": false, "lunge": 90.0},
		{"pose": "attack3", "dur": 0.40, "hitAt": 0.5, "dmg": 16.0, "reach": 92.0, "back": 8.0, "depth": 22.0, "knock": true, "lunge": 140.0},
	],
	"jumpAttack": {"dmg": 12.0, "reach": 84.0, "back": 10.0, "depth": 24.0, "knock": true},
	"special": {"dur": 0.6, "hitAt": 0.35, "dmg": 14.0, "rx": 125.0, "depth": 46.0, "cost": 8.0, "cooldown": 1.0, "inv": 0.75},
	"throw": {"dur": 0.25, "releaseAt": 0.4, "speed": 560.0, "dmg": 8.0, "cooldown": 0.35, "kind": "rx-bag"},
	"refill": {"reserve": 3.0, "every": 5.0},
	"buffer": 0.18, "flourSlow": 0.6, "coffeeBoost": 1.4,
}

const ASSIST: Dictionary = {
	"cape-dash": {"speed": 950.0, "life": 1.05, "dmg": 22.0, "reach": 70.0, "depth": 42.0, "knock": true, "pose": "special"},
	"bark-charge": {"speed": 680.0, "life": 1.15, "dmg": 18.0, "reach": 80.0, "depth": 44.0, "knock": true, "pose": "attack1"},
	"ring-beam": {"speed": 0.0, "life": 0.8, "dmg": 13.0, "reach": 760.0, "depth": 300.0, "knock": false, "pose": "special", "pulse": 0.2},
}

const PICKUP: Dictionary = {
	"chicken": {"hp": 60.0}, "sample": {"hp": 15.0}, "carrot": {"hp": 20.0}, "coffee": {"boost": 6.0},
	"pills": {"bags": 3.0}, "cape": {"meter": 100.0}, "cash": {"score": 250.0},
}

const STYLE_MOVES: Dictionary = {"melee": ["melee"], "tank": ["melee"], "charger": ["charge"], "thrower": ["throw"], "area": ["area"], "summoner": ["melee", "summon"]}

# Raw enemy table in source order; kind "M" = M(o), "B" = B(o).
const _RAW: Array = [
	["M", "impatient-patient", {"name": "Impatient Patient", "hp": 26, "speed": 165, "dmg": 5, "windup": 0.35, "cooldown": 1.0, "score": 100, "curable": true, "cry": "WHERE'S MY REFILL?!"}],
	["M", "coughing-patient", {"name": "Coughing Patient", "style": "area", "hp": 30, "speed": 105, "dmg": 3, "windup": 0.5, "cooldown": 2.4, "score": 120, "curable": true, "reach": 80}],
	["M", "crutch-swinger", {"name": "Crutch Swinger", "hp": 34, "speed": 105, "dmg": 7, "reach": 104, "windup": 0.45, "cooldown": 1.4, "score": 120, "curable": true}],
	["M", "cart-rammer", {"name": "Cart Rammer", "style": "charger", "hp": 42, "speed": 130, "dmg": 11, "windup": 0.7, "cooldown": 2.4, "score": 160, "chargeSpeed": 540, "chargeTime": 0.9}],
	["M", "sample-hog", {"name": "Sample Hog", "style": "tank", "hp": 72, "speed": 78, "dmg": 10, "windup": 0.55, "cooldown": 1.6, "score": 200, "armor": true, "heal": {"at": 0.5, "amount": 0.35}}],
	["M", "coupon-clipper", {"name": "Coupon Clipper", "style": "thrower", "hp": 28, "speed": 118, "dmg": 5, "windup": 0.4, "cooldown": 1.8, "score": 140, "projectile": {"kind": "coupon", "dmg": 5, "speed": 380}}],
	["M", "bulk-buyer", {"name": "Bulk Buyer", "style": "tank", "hp": 76, "speed": 72, "dmg": 11, "windup": 0.6, "cooldown": 1.7, "score": 220, "armor": true, "guard": 4}],
	["M", "lug-nut-larry", {"name": "Lug-Nut Larry", "style": "thrower", "hp": 40, "speed": 110, "dmg": 7, "windup": 0.45, "cooldown": 1.7, "score": 180, "projectile": {"kind": "lugnut", "dmg": 7, "speed": 400}}],
	["M", "flour-flinger", {"name": "Flour Flinger", "style": "thrower", "hp": 30, "speed": 115, "dmg": 2, "windup": 0.4, "cooldown": 2.0, "score": 150, "projectile": {"kind": "flour", "dmg": 2, "speed": 340, "slow": 2.2}}],
	["M", "wreath-hurler", {"name": "Wreath Hurler", "style": "thrower", "hp": 32, "speed": 110, "dmg": 6, "windup": 0.45, "cooldown": 2.0, "score": 160, "projectile": {"kind": "wreath", "dmg": 6, "speed": 420, "turn": 0.75, "life": 1.7}}],
	["M", "break-bob", {"name": "Break Bob", "hp": 46, "speed": 88, "dmg": 8, "reach": 70, "windup": 0.45, "cooldown": 1.4, "score": 150, "cry": "I'M ON MY FIFTEEN"}],
	["M", "demo-dan", {"name": "Demo Dan", "style": "thrower", "hp": 36, "speed": 112, "dmg": 6, "windup": 0.4, "cooldown": 1.6, "score": 170, "projectile": {"kind": "toothpick", "dmg": 6, "speed": 460}}],
	["M", "pallet-jockey", {"name": "Pallet Jockey", "style": "charger", "hp": 56, "speed": 125, "dmg": 13, "windup": 0.7, "cooldown": 2.4, "score": 220, "chargeSpeed": 560, "chargeTime": 0.95}],
	["M", "rat-grunt", {"name": "Rat Grunt", "hp": 30, "speed": 158, "dmg": 6, "windup": 0.35, "cooldown": 1.1, "score": 110}],
	["M", "fencing-ferret", {"name": "Fencing Ferret", "hp": 34, "speed": 185, "dmg": 7, "reach": 96, "windup": 0.35, "cooldown": 1.3, "score": 150, "parry": 0.4}],
	["M", "parkway-raccoon", {"name": "Parkway Raccoon", "hp": 42, "speed": 145, "dmg": 8, "windup": 0.4, "cooldown": 1.3, "score": 150}],
	["B", "toilet-hat", {"name": "Toilet Hat", "hp": 220, "speed": 100, "dmg": 9, "style": "thrower", "moves": ["melee", "throw"], "projectile": {"kind": "plunger", "dmg": 7, "speed": 420}, "score": 800, "taunt": "FLUSH YOUR PLANS!"}],
	["B", "line-cutter-lou", {"name": "Line-Cutter Lou", "hp": 170, "speed": 120, "dmg": 8, "reach": 84, "score": 1000, "taunt": "I WAS NEXT!", "moves": ["melee", "charge"], "chargeSpeed": 500, "chargeTime": 0.8}],
	["B", "big-ringtail", {"name": "Big Ringtail", "hp": 230, "speed": 125, "dmg": 11, "reach": 80, "score": 1200, "taunt": "THE GANG RUNS THIS AISLE!", "moves": ["melee", "summon"], "summon": {"type": "rat-grunt", "count": 2, "max": 3, "every": 9},
		"phases": [{"at": 0.5, "speedMul": 1.2, "text": "GET HIM, BOYS!", "summon": {"type": "parkway-raccoon", "count": 2}}]}],
	["B", "combo-king", {"name": "Combo King", "hp": 290, "speed": 92, "dmg": 11, "reach": 90, "score": 1400, "taunt": "ADD FRIES FOR A DOLLAR!", "armor": true, "moves": ["melee", "throw"], "projectile": {"kind": "donut", "dmg": 7, "speed": 380},
		"phases": [{"at": 0.5, "speedMul": 1.25, "dmgMul": 1.2, "text": "SUPER-SIZE ME!"}]}],
	["B", "kujo", {"name": "Kujo", "hp": 320, "speed": 135, "dmg": 11, "reach": 84, "score": 1600, "taunt": "WOOF! (EVIL)", "moves": ["melee", "charge", "throw"], "chargeSpeed": 640, "chargeTime": 0.9, "projectile": {"kind": "tire", "dmg": 9, "speed": 400},
		"phases": [{"at": 0.5, "speedMul": 1.2, "text": "BARK CHARGE!"}]}],
	["B", "sample-hog-supreme", {"name": "Sample Hog Supreme", "hp": 380, "speed": 90, "dmg": 12, "reach": 90, "score": 1800, "taunt": "ONE SAMPLE PER PERSON? NO.", "armor": true, "heal": {"at": 0.4, "amount": 0.25}, "moves": ["melee", "charge"], "chargeSpeed": 520, "chargeTime": 0.8,
		"phases": [{"at": 0.6, "speedMul": 1.15, "text": "MORE SAMPLES!"}]}],
	["B", "return-ranter", {"name": "Return Ranter", "hp": 400, "speed": 125, "dmg": 10, "reach": 130, "score": 2000, "taunt": "I HAVE NO RECEIPT!", "moves": ["melee", "throw"], "projectile": {"kind": "coupon", "dmg": 8, "speed": 460},
		"phases": [{"at": 0.5, "speedMul": 1.25, "text": "LET ME SPEAK TO YOUR MANAGER!", "summon": {"type": "impatient-patient", "count": 2}}]}],
	["B", "fox", {"name": "The Fox", "hp": 420, "speed": 160, "dmg": 10, "reach": 84, "score": 2200, "taunt": "FREE CHICKEN, FINDERS KEEPERS.", "heal": {"at": 0.5, "amount": 0.25}, "moves": ["melee", "charge"], "chargeSpeed": 600, "chargeTime": 0.8,
		"phases": [{"at": 0.5, "speedMul": 1.2, "text": "TOO SLOW, PHARMACIST!"}]}],
	["B", "cake-colossus", {"name": "Cake Colossus", "hp": 480, "speed": 80, "dmg": 14, "reach": 100, "score": 2400, "taunt": "LET THEM EAT SHEET CAKE.", "armor": true, "moves": ["melee", "throw"], "projectile": {"kind": "donut", "dmg": 9, "speed": 380},
		"phases": [{"at": 0.5, "speedMul": 1.3, "text": "FROSTING RAGE!"}]}],
	["B", "tripper-dipper", {"name": "Tripper Dipper", "hp": 440, "speed": 118, "dmg": 10, "reach": 88, "score": 2600, "taunt": "THE BLENDER... SPEAKS...", "moves": ["melee", "throw"], "projectile": {"kind": "ring-beam", "dmg": 9, "speed": 480},
		"phases": [{"at": 0.5, "speedMul": 1.25, "text": "BLEND! BLEND! BLEND!"}]}],
	["B", "ferret-captain", {"name": "Ferret Captain", "hp": 480, "speed": 175, "dmg": 10, "reach": 108, "score": 2800, "taunt": "EN GARDE, ASPIRIN BOY!", "parry": 0.3, "moves": ["melee", "charge"], "chargeSpeed": 640, "chargeTime": 0.7,
		"phases": [{"at": 0.5, "speedMul": 1.2, "text": "TOUCHE!", "summon": {"type": "fencing-ferret", "count": 2}}]}],
	["B", "lunch-thief", {"name": "Lunch Thief", "hp": 520, "speed": 150, "dmg": 11, "reach": 84, "score": 3000, "taunt": "THAT SANDWICH WAS MINE NOW.", "heal": {"at": 0.5, "amount": 0.2}, "moves": ["melee", "charge"], "chargeSpeed": 600, "chargeTime": 0.8,
		"phases": [{"at": 0.5, "speedMul": 1.25, "text": "NOM NOM NOM!"}]}],
	["B", "waste-beast", {"name": "The Waste Beast", "hp": 600, "speed": 105, "dmg": 13, "reach": 100, "score": 3400, "taunt": "GLORP.", "armor": true, "moves": ["melee", "area", "summon"], "summon": {"type": "rat-grunt", "count": 2, "max": 4, "every": 10},
		"phases": [{"at": 0.5, "speedMul": 1.25, "dmgMul": 1.15, "text": "GLORP GLORP!"}]}],
	["B", "pete", {"name": "Perring Parkway Pete", "hp": 720, "speed": 130, "dmg": 12, "reach": 96, "score": 6000, "taunt": "THE MEDICINE IS MINE, PHARMACIST!", "variant": "forklift", "moves": ["melee", "charge", "throw"], "chargeSpeed": 600, "chargeTime": 0.9,
		"projectile": {"kind": "pallet", "dmg": 10, "speed": 420},
		"phases": [{"at": 0.66, "speedMul": 1.1, "text": "FORKLIFT? WHO NEEDS IT!", "variant": null, "summon": {"type": "rat-grunt", "count": 2}},
			{"at": 0.33, "speedMul": 1.3, "dmgMul": 1.2, "text": "ENOUGH! I AM ENRAGED!", "summon": {"type": "rat-grunt", "count": 2}}]}],
]

static var _enemies: Dictionary = {}
static var _default: Dictionary = {}


static func _fl(v):
	## deep copy with every int turned into a float (JS has one number type)
	match typeof(v):
		TYPE_INT:
			return float(v)
		TYPE_ARRAY:
			var a: Array = []
			for e in v:
				a.append(_fl(e))
			return a
		TYPE_DICTIONARY:
			var d: Dictionary = {}
			for k in v:
				d[k] = _fl(v[k])
			return d
	return v


static func _m(o: Dictionary) -> Dictionary:
	var d: Dictionary = {"style": "melee", "curable": false, "cooldown": 1.2, "windup": 0.4, "reach": 66.0, "speed": 120.0, "dmg": 6.0, "score": 100.0, "hp": 30.0}
	for k in o:
		d[k] = o[k]
	return d


static func _b(o: Dictionary) -> Dictionary:
	var d: Dictionary = {"boss": true, "armor": true, "curable": false, "windup": 0.45, "cooldown": 0.9}
	for k in o:
		d[k] = o[k]
	d["hp"] = JS.round_js(float(o["hp"]) * 0.78)
	return _m(d)


static func _ensure() -> void:
	if not _enemies.is_empty():
		return
	for row in _RAW:
		var o: Dictionary = _fl(row[2])
		_enemies[row[1]] = _m(o) if row[0] == "M" else _b(o)
	_default = _m({"name": "Shopper"})


static func enemies() -> Dictionary:
	_ensure()
	return _enemies


static func enemy_def(id) -> Dictionary:
	_ensure()
	var d = _enemies.get(id)
	return d if d != null else _default
