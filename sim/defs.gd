extends RefCounted
## Shared definitions: port of clubpharmacy src/core/defs.js (+ VIEW from core/view.js).

const DT: float = 1.0 / 60.0

const LEVEL_IDS: Array = [
	"l01-pharmacy", "l02-main-store", "l03-cafe", "l04-tire-shop", "l05-specials", "l06-customer-service", "l07-rotisserie",
	"l08-bakery", "l09-product-demos", "l10-christmas-trees", "l11-breakrooms", "l12-bathrooms", "l13-loading-docks",
]

const CHAR_IDS: Dictionary = {
	"heroes": ["ned", "super-colby", "cujo", "kujo", "tripper-dipper", "lady-melanie", "sam-wilner", "dumb-bunny"],
	"villains": ["pete", "fox", "waste-beast", "toilet-hat", "fencing-ferret", "ferret-captain", "parkway-raccoon", "big-ringtail", "rat-grunt"],
	"shoppers": ["cart-rammer", "sample-hog", "coupon-clipper", "bulk-buyer", "impatient-patient", "coughing-patient", "crutch-swinger",
		"lug-nut-larry", "flour-flinger", "wreath-hurler", "break-bob", "demo-dan", "pallet-jockey",
		"line-cutter-lou", "combo-king", "sample-hog-supreme", "return-ranter", "cake-colossus", "lunch-thief"],
}

const BOSSES: Dictionary = {
	"l01-pharmacy": "line-cutter-lou", "l02-main-store": "big-ringtail", "l03-cafe": "combo-king", "l04-tire-shop": "kujo",
	"l05-specials": "sample-hog-supreme", "l06-customer-service": "return-ranter", "l07-rotisserie": "fox", "l08-bakery": "cake-colossus",
	"l09-product-demos": "tripper-dipper", "l10-christmas-trees": "ferret-captain", "l11-breakrooms": "lunch-thief",
	"l12-bathrooms": "waste-beast", "l13-loading-docks": "pete",
}

const ASSISTS: Array = [
	{"id": "super-colby", "unlockAfter": null, "move": "cape-dash"},
	{"id": "cujo", "unlockAfter": "l04-tire-shop", "move": "bark-charge"},
	{"id": "tripper-dipper", "unlockAfter": "l09-product-demos", "move": "ring-beam"},
]

const PICKUP_KINDS: Array = ["chicken", "sample", "coffee", "pills", "carrot", "cape", "cash"]
const PROJECTILE_KINDS: Array = ["rx-bag", "coupon", "germ", "flour", "wreath", "lugnut", "toothpick", "donut", "tire", "plunger", "pallet", "ring-beam"]
const PROP_KINDS: Array = ["cart", "shelf-endcap", "sample-table", "cafe-table", "tire-stack", "pallet", "display-tv", "cake-stand",
	"tree-small", "wreath-rack", "vending", "trash-can", "mop-bucket", "crate", "rx-counter-bin", "chicken-warmer"]

const EVENTS: Array = ["level-start", "wave", "go", "boss", "boss-down", "hit", "whiff", "hurt", "down", "ko", "cure", "pickup",
	"throw", "special", "assist", "jump", "land", "break", "dialogue", "win", "lose", "life-lost"]

const VIEW: Dictionary = {"w": 1280.0, "h": 720.0, "floorTop": 392.0, "floorBottom": 700.0, "zMax": 300.0, "sBack": 0.78, "sFront": 1.0}
