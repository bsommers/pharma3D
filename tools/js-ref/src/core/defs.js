// Shared definitions: the contract every module imports (ARCHITECTURE.md). Architect-owned; request changes in your report.
export const DT = 1 / 60;            // fixed simulation step (botplay, balance and the browser loop all use it)
export const ART = [];               // pixbuf art rows (unused: this game draws cartoon vectors at runtime; see src/art/)
export { VIEW } from './view.js';

/** Level ids in play order. Level files: src/levels/<id>.json; stage art: src/art/stages/<id>.js; music key = id. */
export const LEVEL_IDS = Object.freeze([
  'l01-pharmacy', 'l02-main-store', 'l03-cafe', 'l04-tire-shop', 'l05-specials', 'l06-customer-service', 'l07-rotisserie',
  'l08-bakery', 'l09-product-demos', 'l10-christmas-trees', 'l11-breakrooms', 'l12-bathrooms', 'l13-loading-docks',
]);

/** Character ids by art module owner (src/art/chars/<module>.js exports CHARS with these ids). */
export const CHAR_IDS = Object.freeze({
  heroes: ['ned', 'super-colby', 'cujo', 'kujo', 'tripper-dipper', 'lady-melanie', 'sam-wilner', 'dumb-bunny'],
  villains: ['pete', 'fox', 'waste-beast', 'toilet-hat', 'fencing-ferret', 'ferret-captain', 'parkway-raccoon', 'big-ringtail', 'rat-grunt'],
  shoppers: ['cart-rammer', 'sample-hog', 'coupon-clipper', 'bulk-buyer', 'impatient-patient', 'coughing-patient', 'crutch-swinger',
    'lug-nut-larry', 'flour-flinger', 'wreath-hurler', 'break-bob', 'demo-dan', 'pallet-jockey',
    'line-cutter-lou', 'combo-king', 'sample-hog-supreme', 'return-ranter', 'cake-colossus', 'lunch-thief'],
});

/** Boss of each level (enemy type id == character id). */
export const BOSSES = Object.freeze({
  'l01-pharmacy': 'line-cutter-lou', 'l02-main-store': 'big-ringtail', 'l03-cafe': 'combo-king', 'l04-tire-shop': 'kujo',
  'l05-specials': 'sample-hog-supreme', 'l06-customer-service': 'return-ranter', 'l07-rotisserie': 'fox', 'l08-bakery': 'cake-colossus',
  'l09-product-demos': 'tripper-dipper', 'l10-christmas-trees': 'ferret-captain', 'l11-breakrooms': 'lunch-thief',
  'l12-bathrooms': 'waste-beast', 'l13-loading-docks': 'pete',
});

/** Assist allies (B / U key when the assist meter is full) and the level whose clear unlocks them. */
export const ASSISTS = Object.freeze([
  { id: 'super-colby', unlockAfter: null, move: 'cape-dash' },          // flies across the lane, launches every foe it touches
  { id: 'cujo', unlockAfter: 'l04-tire-shop', move: 'bark-charge' },     // charges the lane, knocks down
  { id: 'tripper-dipper', unlockAfter: 'l09-product-demos', move: 'ring-beam' }, // green beam across the whole screen depth band
]);

/** Pickup kinds (art: PICKUPS[kind] in src/art/props.js). */
export const PICKUP_KINDS = Object.freeze(['chicken', 'sample', 'coffee', 'pills', 'carrot', 'cape', 'cash']);
/** Projectile kinds (art: PROJECTILES[kind]). */
export const PROJECTILE_KINDS = Object.freeze(['rx-bag', 'coupon', 'germ', 'flour', 'wreath', 'lugnut', 'toothpick', 'donut', 'tire', 'plunger', 'pallet', 'ring-beam']);
/** Breakable prop kinds (art: PROPS[kind]). */
export const PROP_KINDS = Object.freeze(['cart', 'shelf-endcap', 'sample-table', 'cafe-table', 'tire-stack', 'pallet', 'display-tv', 'cake-stand',
  'tree-small', 'wreath-rack', 'vending', 'trash-can', 'mop-bucket', 'crate', 'rx-counter-bin', 'chicken-warmer']);

/** Sim -> UI/audio bus events (payloads in ARCHITECTURE.md §4.6). */
export const EVENTS = Object.freeze(['level-start', 'wave', 'go', 'boss', 'boss-down', 'hit', 'whiff', 'hurt', 'down', 'ko', 'cure', 'pickup',
  'throw', 'special', 'assist', 'jump', 'land', 'break', 'dialogue', 'win', 'lose', 'life-lost']);

/** Legacy template tuning (the stub sim reads it). The real tuning lives in src/sim/roster.js (owner: sim). */
export const TUNING = Object.freeze({ playerSpeed: 5, playerHp: 3, hitRadius: 0.6, goalRadius: 0.7, invuln: 1 });
