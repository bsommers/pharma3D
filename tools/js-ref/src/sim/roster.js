// Mams Club roster and tuning (game-specific data; the engine is src/lib/brawler25d.js). ARCHITECTURE.md section 4.
// ENEMIES[id] = {name, hp, speed, dmg, reach, windup, cooldown, score, curable, style, projectile?, boss?, phases?, moves?, ...}
//   windup: seconds of telegraph; the attack pose lasts windup/0.3 so the windup is phase 0..0.3 (spec) and the strike lands at 0.3.

export const TUNING = Object.freeze({
  gravity: 1700, zMin: 12, zMax: 290, friction: 7,
  tokens: 2, tokensHard: 3,
  hurtStun: 0.3, downTime: 0.8, getupTime: 0.4, getupInv: 0.5, hurtInv: 0.35, koTime: 0.9, calmTime: 2.4,
  depthTol: 18, lowAttackY: 26, comboWindow: 0.35, comboReset: 2.0, dialogueLine: 2.5,
  meterPerHit: 4, meterPerCure: 15, cureScore: 500, respawnInv: 2.0, assistLife: 1.2,
  winMargin: 200, goalBonusPerLife: 500,
});

export const HERO = Object.freeze({
  id: 'ned', hp: 100, lives: 3, bags: 5, maxBags: 9, speed: 270, zSpeed: 160, airMul: 0.9, jumpV: 560,
  attacks: [
    { pose: 'attack1', dur: 0.26, hitAt: 0.45, dmg: 10, reach: 78, back: 8, depth: 20, knock: false, lunge: 90 },
    { pose: 'attack2', dur: 0.26, hitAt: 0.45, dmg: 11, reach: 80, back: 8, depth: 20, knock: false, lunge: 90 },
    { pose: 'attack3', dur: 0.40, hitAt: 0.5, dmg: 16, reach: 92, back: 8, depth: 22, knock: true, lunge: 140 },
  ],
  jumpAttack: { dmg: 12, reach: 84, back: 10, depth: 24, knock: true },
  special: { dur: 0.6, hitAt: 0.35, dmg: 14, rx: 125, depth: 46, cost: 8, cooldown: 1.0, inv: 0.75 },
  throw: { dur: 0.25, releaseAt: 0.4, speed: 560, dmg: 8, cooldown: 0.35, kind: 'rx-bag' },
  // Pharmacy auto-refill: while Ned holds fewer than `reserve` Rx bags, one bag is filled every `every` seconds (pills pickups go to maxBags).
  refill: { reserve: 3, every: 5 },
  buffer: 0.18, flourSlow: 0.6, coffeeBoost: 1.4,
});

/** Assist moves keyed by ASSISTS[].move (src/core/defs.js). */
export const ASSIST = Object.freeze({
  'cape-dash': { speed: 950, life: 1.05, dmg: 22, reach: 70, depth: 42, knock: true, pose: 'special' },
  'bark-charge': { speed: 680, life: 1.15, dmg: 18, reach: 80, depth: 44, knock: true, pose: 'attack1' },
  'ring-beam': { speed: 0, life: 0.8, dmg: 13, reach: 760, depth: 300, knock: false, pose: 'special', pulse: 0.2 },
});

/** Pickup effects: hp, bags, meter, score, boost (seconds). */
export const PICKUP = Object.freeze({
  chicken: { hp: 60 }, sample: { hp: 15 }, carrot: { hp: 20 }, coffee: { boost: 6 },
  pills: { bags: 3 }, cape: { meter: 100 }, cash: { score: 250 },
});

const M = (o) => ({ style: 'melee', curable: false, cooldown: 1.2, windup: 0.4, reach: 66, speed: 120, dmg: 6, score: 100, hp: 30, ...o });
const B = (o) => M({ boss: true, armor: true, curable: false, windup: 0.45, cooldown: 0.9, ...o, hp: Math.round(o.hp * 0.78) });

export const ENEMIES = Object.freeze({
  'impatient-patient': M({ name: 'Impatient Patient', hp: 26, speed: 165, dmg: 5, windup: 0.35, cooldown: 1.0, score: 100, curable: true, cry: "WHERE'S MY REFILL?!" }),
  'coughing-patient': M({ name: 'Coughing Patient', style: 'area', hp: 30, speed: 105, dmg: 3, windup: 0.5, cooldown: 2.4, score: 120, curable: true, reach: 80 }),
  'crutch-swinger': M({ name: 'Crutch Swinger', hp: 34, speed: 105, dmg: 7, reach: 104, windup: 0.45, cooldown: 1.4, score: 120, curable: true }),
  'cart-rammer': M({ name: 'Cart Rammer', style: 'charger', hp: 42, speed: 130, dmg: 11, windup: 0.7, cooldown: 2.4, score: 160, chargeSpeed: 540, chargeTime: 0.9 }),
  'sample-hog': M({ name: 'Sample Hog', style: 'tank', hp: 72, speed: 78, dmg: 10, windup: 0.55, cooldown: 1.6, score: 200, armor: true, heal: { at: 0.5, amount: 0.35 } }),
  'coupon-clipper': M({ name: 'Coupon Clipper', style: 'thrower', hp: 28, speed: 118, dmg: 5, windup: 0.4, cooldown: 1.8, score: 140, projectile: { kind: 'coupon', dmg: 5, speed: 380 } }),
  'bulk-buyer': M({ name: 'Bulk Buyer', style: 'tank', hp: 76, speed: 72, dmg: 11, windup: 0.6, cooldown: 1.7, score: 220, armor: true, guard: 4 }),
  'lug-nut-larry': M({ name: 'Lug-Nut Larry', style: 'thrower', hp: 40, speed: 110, dmg: 7, windup: 0.45, cooldown: 1.7, score: 180, projectile: { kind: 'lugnut', dmg: 7, speed: 400 } }),
  'flour-flinger': M({ name: 'Flour Flinger', style: 'thrower', hp: 30, speed: 115, dmg: 2, windup: 0.4, cooldown: 2.0, score: 150, projectile: { kind: 'flour', dmg: 2, speed: 340, slow: 2.2 } }),
  'wreath-hurler': M({ name: 'Wreath Hurler', style: 'thrower', hp: 32, speed: 110, dmg: 6, windup: 0.45, cooldown: 2.0, score: 160, projectile: { kind: 'wreath', dmg: 6, speed: 420, turn: 0.75, life: 1.7 } }),
  'break-bob': M({ name: 'Break Bob', hp: 46, speed: 88, dmg: 8, reach: 70, windup: 0.45, cooldown: 1.4, score: 150, cry: "I'M ON MY FIFTEEN" }),
  'demo-dan': M({ name: 'Demo Dan', style: 'thrower', hp: 36, speed: 112, dmg: 6, windup: 0.4, cooldown: 1.6, score: 170, projectile: { kind: 'toothpick', dmg: 6, speed: 460 } }),
  'pallet-jockey': M({ name: 'Pallet Jockey', style: 'charger', hp: 56, speed: 125, dmg: 13, windup: 0.7, cooldown: 2.4, score: 220, chargeSpeed: 560, chargeTime: 0.95 }),
  'rat-grunt': M({ name: 'Rat Grunt', hp: 30, speed: 158, dmg: 6, windup: 0.35, cooldown: 1.1, score: 110 }),
  'fencing-ferret': M({ name: 'Fencing Ferret', hp: 34, speed: 185, dmg: 7, reach: 96, windup: 0.35, cooldown: 1.3, score: 150, parry: 0.4 }),
  'parkway-raccoon': M({ name: 'Parkway Raccoon', hp: 42, speed: 145, dmg: 8, windup: 0.4, cooldown: 1.3, score: 150 }),
  'toilet-hat': B({ name: 'Toilet Hat', hp: 220, speed: 100, dmg: 9, style: 'thrower', moves: ['melee', 'throw'], projectile: { kind: 'plunger', dmg: 7, speed: 420 }, score: 800, taunt: 'FLUSH YOUR PLANS!' }),

  // ---- bosses (one per level; BOSSES in defs.js)
  'line-cutter-lou': B({ name: 'Line-Cutter Lou', hp: 170, speed: 120, dmg: 8, reach: 84, score: 1000, taunt: 'I WAS NEXT!', moves: ['melee', 'charge'], chargeSpeed: 500, chargeTime: 0.8 }),
  'big-ringtail': B({ name: 'Big Ringtail', hp: 230, speed: 125, dmg: 11, reach: 80, score: 1200, taunt: 'THE GANG RUNS THIS AISLE!', moves: ['melee', 'summon'], summon: { type: 'rat-grunt', count: 2, max: 3, every: 9 },
    phases: [{ at: 0.5, speedMul: 1.2, text: 'GET HIM, BOYS!', summon: { type: 'parkway-raccoon', count: 2 } }] }),
  'combo-king': B({ name: 'Combo King', hp: 290, speed: 92, dmg: 11, reach: 90, score: 1400, taunt: 'ADD FRIES FOR A DOLLAR!', armor: true, moves: ['melee', 'throw'], projectile: { kind: 'donut', dmg: 7, speed: 380 },
    phases: [{ at: 0.5, speedMul: 1.25, dmgMul: 1.2, text: 'SUPER-SIZE ME!' }] }),
  'kujo': B({ name: 'Kujo', hp: 320, speed: 135, dmg: 11, reach: 84, score: 1600, taunt: 'WOOF! (EVIL)', moves: ['melee', 'charge', 'throw'], chargeSpeed: 640, chargeTime: 0.9, projectile: { kind: 'tire', dmg: 9, speed: 400 },
    phases: [{ at: 0.5, speedMul: 1.2, text: 'BARK CHARGE!' }] }),
  'sample-hog-supreme': B({ name: 'Sample Hog Supreme', hp: 380, speed: 90, dmg: 12, reach: 90, score: 1800, taunt: 'ONE SAMPLE PER PERSON? NO.', armor: true, heal: { at: 0.4, amount: 0.25 }, moves: ['melee', 'charge'], chargeSpeed: 520, chargeTime: 0.8,
    phases: [{ at: 0.6, speedMul: 1.15, text: 'MORE SAMPLES!' }] }),
  'return-ranter': B({ name: 'Return Ranter', hp: 400, speed: 125, dmg: 10, reach: 130, score: 2000, taunt: 'I HAVE NO RECEIPT!', moves: ['melee', 'throw'], projectile: { kind: 'coupon', dmg: 8, speed: 460 },
    phases: [{ at: 0.5, speedMul: 1.25, text: 'LET ME SPEAK TO YOUR MANAGER!', summon: { type: 'impatient-patient', count: 2 } }] }),
  'fox': B({ name: 'The Fox', hp: 420, speed: 160, dmg: 10, reach: 84, score: 2200, taunt: 'FREE CHICKEN, FINDERS KEEPERS.', heal: { at: 0.5, amount: 0.25 }, moves: ['melee', 'charge'], chargeSpeed: 600, chargeTime: 0.8,
    phases: [{ at: 0.5, speedMul: 1.2, text: 'TOO SLOW, PHARMACIST!' }] }),
  'cake-colossus': B({ name: 'Cake Colossus', hp: 480, speed: 80, dmg: 14, reach: 100, score: 2400, taunt: 'LET THEM EAT SHEET CAKE.', armor: true, moves: ['melee', 'throw'], projectile: { kind: 'donut', dmg: 9, speed: 380 },
    phases: [{ at: 0.5, speedMul: 1.3, text: 'FROSTING RAGE!' }] }),
  'tripper-dipper': B({ name: 'Tripper Dipper', hp: 440, speed: 118, dmg: 10, reach: 88, score: 2600, taunt: 'THE BLENDER... SPEAKS...', moves: ['melee', 'throw'], projectile: { kind: 'ring-beam', dmg: 9, speed: 480 },
    phases: [{ at: 0.5, speedMul: 1.25, text: 'BLEND! BLEND! BLEND!' }] }),
  'ferret-captain': B({ name: 'Ferret Captain', hp: 480, speed: 175, dmg: 10, reach: 108, score: 2800, taunt: 'EN GARDE, ASPIRIN BOY!', parry: 0.3, moves: ['melee', 'charge'], chargeSpeed: 640, chargeTime: 0.7,
    phases: [{ at: 0.5, speedMul: 1.2, text: 'TOUCHE!', summon: { type: 'fencing-ferret', count: 2 } }] }),
  'lunch-thief': B({ name: 'Lunch Thief', hp: 520, speed: 150, dmg: 11, reach: 84, score: 3000, taunt: 'THAT SANDWICH WAS MINE NOW.', heal: { at: 0.5, amount: 0.2 }, moves: ['melee', 'charge'], chargeSpeed: 600, chargeTime: 0.8,
    phases: [{ at: 0.5, speedMul: 1.25, text: 'NOM NOM NOM!' }] }),
  'waste-beast': B({ name: 'The Waste Beast', hp: 600, speed: 105, dmg: 13, reach: 100, score: 3400, taunt: 'GLORP.', armor: true, moves: ['melee', 'area', 'summon'], summon: { type: 'rat-grunt', count: 2, max: 4, every: 10 },
    phases: [{ at: 0.5, speedMul: 1.25, dmgMul: 1.15, text: 'GLORP GLORP!' }] }),
  'pete': B({ name: 'Perring Parkway Pete', hp: 720, speed: 130, dmg: 12, reach: 96, score: 6000, taunt: 'THE MEDICINE IS MINE, PHARMACIST!', variant: 'forklift', moves: ['melee', 'charge', 'throw'], chargeSpeed: 600, chargeTime: 0.9,
    projectile: { kind: 'pallet', dmg: 10, speed: 420 },
    phases: [{ at: 0.66, speedMul: 1.1, text: 'FORKLIFT? WHO NEEDS IT!', variant: null, summon: { type: 'rat-grunt', count: 2 } },
      { at: 0.33, speedMul: 1.3, dmgMul: 1.2, text: 'ENOUGH! I AM ENRAGED!', summon: { type: 'rat-grunt', count: 2 } }] }),
});

/** Fallback stats for an unknown enemy type id so a new level never crashes the sim. */
export const DEFAULT_ENEMY = M({ name: 'Shopper' });
export const enemyDef = (id) => ENEMIES[id] ?? DEFAULT_ENEMY;

/** Default attack moves per style. */
export const STYLE_MOVES = Object.freeze({ melee: ['melee'], tank: ['melee'], charger: ['charge'], thrower: ['throw'], area: ['area'], summoner: ['melee', 'summon'] });
