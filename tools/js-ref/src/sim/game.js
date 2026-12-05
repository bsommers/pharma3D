// Mams Club: Ned the Pharmacist, the simulation (ARCHITECTURE.md section 4). Pure, deterministic, DOM-free.
//   createGame({seed, level, bus, assists}) -> {update(dt,input), snapshot(), clone(), t, score, outcome, ticks}
// The generic mechanics live in src/lib/brawler25d.js; the Mams Club numbers live in src/sim/roster.js.
// Game state is ONE plain-data object (no functions, bus kept outside) so clone() is structuredClone.
import { ASSISTS, DT, BOSSES } from '../core/defs.js';
import {
  clamp, sign, rngCreate, rngNext, rngRange, rngInt, rngPick, rngChance, makeActor, setState, phase01, stepKinematics, hitsTarget, inRadius, separate,
  tokensCreate, tokenAcquire, tokenRelease, tokenPrune, assignSurround, cameraCreate, cameraFollow, cameraLock, cameraUnlock, cameraNoteMove, cameraClampX,
  waveCreate, waveTrigger, waveDue, waveCleared, waveAllDone, dlgCreate, dlgPush, dlgStep, dlgCurrent, projSpawn, projStep, projHits,
  propCreate, propHit, pickupNear, hazardCreate, hazardStep, hazardContains,
} from '../lib/brawler25d.js';
import { LEVELS } from '../levels/index.js';
import { TUNING, HERO, ASSIST, PICKUP, ENEMIES, enemyDef, STYLE_MOVES } from './roster.js';

// Inline fallback level (used when src/levels/index.js has no l01-pharmacy). Same schema as src/levels/<id>.json.
const FALLBACK_LEVEL = Object.freeze({
  id: 'l01-pharmacy', title: 'The Pharmacy', subtitle: 'Refill rage', order: 1, stage: 'l01-pharmacy', music: 'l01-pharmacy', length: 4600, playerStart: { x: 140, z: 170 },
  intro: [{ who: 'ned', text: 'Everyone stay calm. The pharmacy is NOT out of everything.' }, { who: 'lady-melanie', text: 'Ned, my blood-pressure pills...' }],
  outro: [{ who: 'ned', text: 'Line cleared. Next stop: the main store.' }],
  props: [{ kind: 'rx-counter-bin', x: 700, z: 120, drop: 'chicken' }, { kind: 'trash-can', x: 1500, z: 230 }, { kind: 'crate', x: 2300, z: 100, drop: 'pills' }, { kind: 'cart', x: 3100, z: 220, drop: 'sample' }],
  pickups: [{ kind: 'chicken', x: 1900, z: 150 }, { kind: 'cape', x: 3500, z: 160 }],
  waves: [
    { at: 600, spawns: [{ type: 'impatient-patient', count: 2, side: 'right', delay: 0 }] },
    { at: 1800, spawns: [{ type: 'impatient-patient', count: 2, side: 'both', delay: 0 }, { type: 'crutch-swinger', count: 1, side: 'right', delay: 1.5 }] },
    { at: 3000, spawns: [{ type: 'coughing-patient', count: 2, side: 'both', delay: 0 }, { type: 'impatient-patient', count: 2, side: 'left', delay: 2 }] },
    { at: 3320, boss: true, spawns: [{ type: 'line-cutter-lou', count: 1, side: 'right', delay: 0 }], dialogue: [{ who: 'line-cutter-lou', text: 'I was NEXT!' }] },
  ],
});
let _levels = null;
export const setLevelIndex = (levels) => { _levels = levels; };
export const DEFAULT_LEVEL = LEVELS.find((l) => l.id === 'l01-pharmacy') ?? FALLBACK_LEVEL;

const VIEW_W = 1280;
const BTN = ['attack', 'jump', 'throw', 'special', 'assist'];
const ENV = { gravity: TUNING.gravity, zMin: TUNING.zMin, zMax: TUNING.zMax, friction: TUNING.friction };
const FREE = (st) => st === 'idle' || st === 'walk';
const DOWNISH = (st) => st === 'down' || st === 'getup' || st === 'ko';

// ---------------------------------------------------------------- init
export function initState(level, seed = 1, opts = {}) {
  const lv = structuredClone(level);
  const len = lv.length ?? 4600;
  const mods = { hp: lv.hpScale ?? 1, speed: lv.speedScale ?? 1, dmg: lv.dmgScale ?? 1, every: lv.cooldownScale ?? 1, tokens: lv.maxTokens ?? TUNING.tokens };
  const start = lv.playerStart ?? { x: 140, z: 170 };
  const s = {
    seed, level: lv, levelId: lv.id ?? 'level', length: len, mods, t: 0, ticks: 0, score: 0, outcome: null, lives: HERO.lives, uid: 0, rng: rngCreate(seed), ev: [],
    started: false, ready: false, winPending: false, combo: 0, comboT: 0, banner: null, fx: [], buf: { attack: 0, jump: 0, throw: 0, special: 0, assist: 0 }, prev: {},
    chain: { n: 0, t: 0 }, throwCd: 0, specCd: 0, assists: opts.assists ?? ['super-colby'], assistIdx: 0,
    p: makeActor({ id: 'ned', x: start.x, z: start.z, hp: HERO.hp, maxHp: HERO.hp, bags: HERO.bags, refillT: 0, meter: 0, boost: 0, slow: 0, hitDone: false, atkN: 0, throwDone: false, state: 'idle' }),
    foes: [], allies: [], npcs: [], projs: [], pickups: [], props: [], hazards: [],
    cam: cameraCreate({ length: len, viewW: VIEW_W }), wd: waveCreate(structuredClone(lv.waves ?? [])), tk: tokensCreate(mods.tokens), dlg: dlgCreate(TUNING.dialogueLine),
  };
  for (const pr of lv.props ?? []) s.props.push(propCreate({ uid: ++s.uid, kind: pr.kind, x: pr.x, z: pr.z, drop: pr.drop ?? null }));
  for (const pk of lv.pickups ?? []) s.pickups.push({ uid: ++s.uid, kind: pk.kind, x: pk.x, z: pk.z, t: 0 });
  for (const n of lv.npcs ?? []) s.npcs.push({ uid: ++s.uid, id: n.id, behavior: n.behavior ?? 'idle', x: n.x ?? len * 0.5, z: n.z ?? 200, face: -1, tick: 6, t: 0 });
  s.cam.x = clamp(start.x - VIEW_W * 0.3, 0, s.cam.maxX);
  s.p.face = 1;
  dlgPush(s.dlg, lv.intro);
  return s;
}

const emit = (s, type, payload = {}) => { s.ev.push([type, payload]); };
const fx = () => {}; // renderer derives effects from bus events (snapshot.fx stays [])

// ---------------------------------------------------------------- player damage / death
function chip(s, dmg) {
  const P = s.p;
  if (P.inv > 0 || DOWNISH(P.state) || s.outcome) return;
  P.hp = Math.max(0, P.hp - dmg); P.flash = 0.1; emit(s, 'hurt', { hp: P.hp });
  if (P.hp <= 0) die(s);
}
function hurtPlayer(s, dmg, o = {}) {
  const P = s.p;
  if (P.inv > 0 || DOWNISH(P.state) || s.outcome) return false;
  dmg = Math.max(1, Math.round(dmg * s.mods.dmg));
  P.hp = Math.max(0, P.hp - dmg); P.flash = 0.12; s.combo = 0; P.throwDone = true;
  emit(s, 'hurt', { hp: P.hp }); emit(s, 'hit', { x: P.x, z: P.z, dmg, target: 'player', heavy: !!o.knock });
  fx(s, 'hit', P.x, 60, P.z, { heavy: !!o.knock });
  if (P.hp <= 0) { P.vx = (o.dir ?? -P.face) * 200; die(s); return true; }
  if (o.knock) { setState(P, 'down', TUNING.downTime); P.vy = 260; P.vx = (o.dir ?? -P.face) * 240; emit(s, 'down', { id: 'ned' }); }
  else { setState(P, 'hurt', TUNING.hurtStun); P.vx = (o.dir ?? -P.face) * 110; P.inv = TUNING.hurtInv; }
  return true;
}
function die(s) {
  const P = s.p;
  setState(P, 'ko', 1.4); P.vy = 200; s.lives--;
  emit(s, 'life-lost', { lives: s.lives });
  if (s.lives <= 0) { s.outcome = { win: false, reason: 'dead' }; emit(s, 'lose', {}); }
}
function respawn(s) {
  const P = s.p;
  P.hp = P.maxHp; P.x = s.cam.x + 160; P.z = 170; P.y = 0; P.vx = P.vy = 0; P.inv = TUNING.respawnInv; P.boost = 0; P.slow = 0;
  setState(P, 'idle', 0); s.chain.n = 0;
}

// ---------------------------------------------------------------- foes
function spawnFoe(s, type, x, z, o = {}) {
  const def = enemyDef(type);
  const hp = Math.max(1, Math.round(def.hp * s.mods.hp));
  const f = makeActor({
    uid: ++s.uid, id: type, team: 'foe', x, z, face: o.face ?? (x < s.cam.x + VIEW_W / 2 ? 1 : -1), hp, maxHp: hp, state: o.entered ? 'idle' : 'enter',
    cd: rngRange(s.rng, 0.4, 1.4), mv: null, phaseIdx: 0, speedMul: 1, dmgMul: 1, variant: def.variant ?? null, guard: def.guard ?? 0, healed: false, entered: !!o.entered,
    knockImm: 0, wait: 0, sumT: def.summon ? 3 : 0, atk: null, moving: false, calmT: 0, boss: !!def.boss,
  });
  s.foes.push(f);
  if (def.boss) { emit(s, 'boss', { id: type, name: def.name }); s.banner = { text: def.taunt ?? def.name, t: 2.2 }; }
  return f;
}
const hittable = (f) => !DOWNISH(f.state) && f.state !== 'calm' && f.inv <= 0;
const activeFoe = (f) => f.state !== 'calm' && f.state !== 'ko';

function releaseTok(s, f) { tokenRelease(s.tk, f.uid); }
function addMeter(s, n) { s.p.meter = Math.min(100, s.p.meter + n); }

function damageFoe(s, f, dmg, o = {}) {
  if (!hittable(f) && !(o.force)) return false;
  const def = enemyDef(f.id), dir = o.dir ?? sign(f.x - s.p.x) ?? 1;
  const front = sign(s.p.x - f.x) === f.face;
  if (def.parry && front && !o.knock && f.state === 'idle' && rngChance(s.rng, def.parry)) {
    f.flash = 0.08; emit(s, 'hit', { x: f.x, z: f.z, dmg: 0, target: 'foe', heavy: false }); fx(s, 'spark', f.x, 60, f.z); return true;
  }
  if (f.guard > 0 && front) {
    f.guard -= o.knock ? 2 : 1; f.flash = 0.06; emit(s, 'hit', { x: f.x, z: f.z, dmg: 0, target: 'foe', heavy: false }); fx(s, 'spark', f.x, 60, f.z); addMeter(s, 1); return true;
  }
  f.hp -= dmg; f.flash = 0.12;
  s.combo++; s.comboT = TUNING.comboReset;
  if (o.meter !== false) addMeter(s, TUNING.meterPerHit);
  emit(s, 'hit', { x: f.x, z: f.z, dmg, target: 'foe', heavy: !!o.knock });
  fx(s, 'hit', f.x, 60, f.z, { heavy: !!o.knock });
  if (f.state === 'attack' || f.state === 'eat') releaseTok(s, f);
  if (f.hp <= 0) {
    f.hp = 0; setState(f, 'ko', TUNING.koTime); f.vx = dir * 260; f.vy = 220; f.atk = null; releaseTok(s, f);
    s.score += Math.round(def.score);
    emit(s, 'ko', { id: f.id, x: f.x, z: f.z, score: def.score });
    if (def.boss) emit(s, 'boss-down', { id: f.id });
    return true;
  }
  // boss phases
  while (def.phases && f.phaseIdx < def.phases.length && f.hp / f.maxHp <= def.phases[f.phaseIdx].at) {
    const ph = def.phases[f.phaseIdx++];
    if (ph.speedMul) f.speedMul = ph.speedMul; if (ph.dmgMul) f.dmgMul = ph.dmgMul;
    if ('variant' in ph) f.variant = ph.variant;
    if (ph.text) s.banner = { text: ph.text, t: 2.0 };
    if (ph.summon) for (let i = 0; i < ph.summon.count; i++) spawnFoe(s, ph.summon.type, clamp(f.x + (i % 2 ? 160 : -160), s.cam.x + 80, s.cam.x + 1200), rngRange(s.rng, 50, 260), { entered: true });
  }
  const knockOk = o.knock && f.knockImm <= 0;
  if (knockOk) {
    setState(f, 'down', TUNING.downTime); f.vy = 250; f.vx = dir * 250; f.atk = null; f.knockImm = def.boss ? 3 : (def.armor ? 1.5 : 0); emit(s, 'down', { id: f.id });
  } else if (!def.armor) {
    setState(f, 'hurt', TUNING.hurtStun); f.vx = dir * 90; f.atk = null; f.cd = Math.max(f.cd, 0.35); f.mv = null;
  } else f.vx += dir * 40;
  return true;
}

function cureFoe(s, f) {
  const def = enemyDef(f.id);
  setState(f, 'calm', TUNING.calmTime); f.atk = null; f.face = sign(f.x - s.p.x) || 1; releaseTok(s, f);
  s.score += TUNING.cureScore; addMeter(s, TUNING.meterPerCure);
  s.banner = { text: 'PRESCRIPTION FILLED!', t: 1.4 };
  emit(s, 'cure', { id: f.id, x: f.x, z: f.z, score: TUNING.cureScore }); fx(s, 'cure', f.x, 80, f.z);
  void def;
}

function startAttack(s, f, def, kind) {
  const windup = Math.max(0.3, def.windup ?? 0.4);
  setState(f, 'attack', windup / 0.3);
  f.atk = { kind, windup, struck: false, charging: false, hit: false, lockZ: f.z };
  f.mv = null;
  if (kind === 'charge') f.atk.lockZ = s.p.z;
}

function endAttack(s, f, def) {
  setState(f, 'idle', 0); f.atk = null; f.mv = null; releaseTok(s, f);
  f.cd = (def.cooldown ?? 1.2) * s.mods.every * rngRange(s.rng, 0.85, 1.25);
}

function foeStrike(s, f, def) {
  const P = s.p, a = f.atk, dmg = (def.dmg ?? 6) * f.dmgMul;
  if (a.kind === 'melee') {
    if (hitsTarget(f, P, { reach: def.reach, back: 0, depth: TUNING.depthTol, maxY: TUNING.lowAttackY, radius: 20 })) hurtPlayer(s, dmg, { dir: f.face, knock: !!def.boss && f.phaseIdx > 0 && rngChance(s.rng, 0.25) });
  } else if (a.kind === 'area') {
    s.hazards.push(hazardCreate({ uid: ++s.uid, kind: 'germ', x: f.x + f.face * 90, z: f.z, r: 80, life: 4.5 }));
    emit(s, 'throw', { kind: 'germ', team: 'foe' });
    if (hitsTarget(f, P, { reach: 90, depth: 24, maxY: 40, radius: 20 })) hurtPlayer(s, dmg, { dir: f.face });
  } else if (a.kind === 'throw') {
    const pj = def.projectile ?? { kind: 'coupon', dmg: 5, speed: 380 };
    projSpawn(s.projs, ++s.uid, { kind: pj.kind, x: f.x + f.face * 40, y: 44, z: f.z, vx: f.face * pj.speed, face: f.face, team: 'foe', dmg: (pj.dmg ?? dmg) * f.dmgMul, turn: pj.turn, life: pj.life ?? 2.6, slow: pj.slow });
    emit(s, 'throw', { kind: pj.kind, team: 'foe' });
  } else if (a.kind === 'summon') {
    const sm = def.summon;
    for (let i = 0; i < sm.count; i++) spawnFoe(s, sm.type, clamp(f.x + (i % 2 ? 120 : -120), s.cam.x + 80, s.cam.x + 1200), clamp(f.z + (i % 2 ? 40 : -40), 30, 270), { entered: true });
    f.sumT = sm.every ?? 9;
  }
}

function updateAttack(s, f, def, dt) {
  const a = f.atk, P = s.p;
  if (a.kind === 'charge') {
    f.z += clamp(a.lockZ - f.z, -dt * 40, dt * 40) * (f.t < a.windup * 0.5 ? 1 : 0); // brief lane tracking at the start, then locked
    if (!a.charging && f.t >= a.windup) { a.charging = true; a.struck = true; a.lockZ = f.z; emit(s, 'throw', { kind: 'charge', team: 'foe' }); }
    if (a.charging) {
      if (f.t >= a.windup + (def.chargeTime ?? 0.9)) a.charging = false;
      else {
        f.x += f.face * (def.chargeSpeed ?? 520) * f.speedMul * dt;
        if (f.x < s.cam.x + 20 || f.x > s.cam.x + VIEW_W - 20) { a.charging = false; f.x = clamp(f.x, s.cam.x + 20, s.cam.x + VIEW_W - 20); }
        if (!a.hit && hitsTarget(f, P, { reach: 38, back: 24, depth: TUNING.depthTol, maxY: TUNING.lowAttackY, radius: 20 })) {
          if (hurtPlayer(s, (def.dmg ?? 10) * f.dmgMul, { dir: f.face, knock: true })) { a.hit = true; a.charging = false; }
        }
      }
    }
  } else if (!a.struck && f.t >= a.windup) { a.struck = true; foeStrike(s, f, def); }
  if (f.t >= f.dur) endAttack(s, f, def);
}

function pickMove(s, f, def) {
  const moves = def.moves ?? STYLE_MOVES[def.style] ?? ['melee'];
  let m = moves[rngInt(s.rng, moves.length)];
  if (m === 'summon' && !(f.sumT <= 0 && s.foes.filter((x) => x.team === 'foe' && x.id === def.summon?.type && activeFoe(x)).length < (def.summon?.max ?? 3))) m = moves.find((k) => k !== 'summon') ?? 'melee';
  return m;
}

function moveToward(f, tx, tz, spd, dt) {
  const dx = tx - f.x, dz = tz - f.z;
  const mx = clamp(dx, -spd * dt, spd * dt), mz = clamp(dz, -spd * 0.8 * dt, spd * 0.8 * dt);
  f.x += mx; f.z += mz; f.moving = Math.abs(mx) + Math.abs(mz) > 0.01;
}

function updateFoe(s, f, dt, slots) {
  const def = enemyDef(f.id), P = s.p;
  const landed = stepKinematics(f, dt, ENV); void landed;
  f.cd -= dt; if (f.knockImm > 0) f.knockImm -= dt; if (f.sumT > 0) f.sumT -= dt;
  f.moving = false;
  if (def.boss && f.state !== 'enter' && f.state !== 'ko') f.x = clamp(f.x, s.cam.x + 110, s.cam.x + VIEW_W - 110); // knockdowns never fling the boss out of frame
  switch (f.state) {
    case 'enter': {
      const dir = f.x < s.cam.x + VIEW_W / 2 ? 1 : -1;
      f.face = dir; f.x += dir * def.speed * 1.5 * dt; f.moving = true;
      const em = def.boss ? 110 : 60;
      if (f.x > s.cam.x + em && f.x < s.cam.x + VIEW_W - em) {
        f.entered = true;
        if (def.boss) { setState(f, 'taunt', 0.9); f.inv = 0.9; } else setState(f, 'idle', 0);
      }
      return;
    }
    case 'taunt': if (f.t >= f.dur) setState(f, 'idle', 0); return;
    case 'hurt': if (f.t >= f.dur) setState(f, 'idle', 0); return;
    case 'down': if (f.t >= f.dur && f.y <= 0) { setState(f, 'getup', TUNING.getupTime); f.inv = TUNING.getupTime + 0.1; } return;
    case 'getup': if (f.t >= f.dur) setState(f, 'idle', 0); return;
    case 'ko': return;
    case 'calm': f.x += f.face * 70 * dt; f.moving = true; return;
    case 'eat': if (f.t >= f.dur) setState(f, 'idle', 0); return;
    case 'attack': updateAttack(s, f, def, dt); return;
    default: break;
  }
  if (f.x < s.cam.x + 30) f.x = s.cam.x + 30; else if (f.x > s.cam.x + VIEW_W - 30) f.x = s.cam.x + VIEW_W - 30;
  if (P.state === 'ko') return;
  const dist = P.x - f.x, adx = Math.abs(dist), dzv = Math.abs(P.z - f.z), side = sign(dist) || f.face;
  f.face = side;
  const spd = def.speed * s.mods.speed * f.speedMul;
  if (def.heal && !f.healed && f.hp / f.maxHp <= def.heal.at) { f.healed = true; f.hp = Math.min(f.maxHp, f.hp + Math.round(f.maxHp * def.heal.amount)); setState(f, 'eat', 1.0); return; }
  if (f.cd > 0) { const sl = slots.get(f.uid); if (sl) moveToward(f, sl.x, sl.z, spd * 0.8, dt); return; }
  if (!f.mv) f.mv = pickMove(s, f, def);
  if (f.mv === 'summon') { startAttack(s, f, def, 'summon'); return; }
  if (!s.tk.held.includes(f.uid) && !(adx < 780 && tokenAcquire(s.tk, f.uid))) { const sl = slots.get(f.uid); if (sl) moveToward(f, sl.x, sl.z, spd * 0.8, dt); return; }
  f.wait += dt;
  if (f.wait > 2.5 && f.mv !== 'melee') { f.mv = 'melee'; f.wait = 0; }
  const R = def.reach ?? 66;
  let tx = P.x - side * R * 0.6, ready = false;
  if (f.mv === 'melee') ready = adx <= R * 0.85 && dzv <= 11;
  else if (f.mv === 'area') { tx = P.x - side * 70; ready = adx <= 110 && dzv <= 22; }
  else if (f.mv === 'throw') { tx = P.x - side * 340; ready = adx <= 470 && adx >= 90 && dzv <= 11; }
  else if (f.mv === 'charge') { tx = P.x - side * 440; ready = adx >= 220 && adx <= 720 && dzv <= 11; }
  if (ready) { f.wait = 0; startAttack(s, f, def, f.mv); return; }
  moveToward(f, f.mv === 'melee' || f.mv === 'area' ? tx : (adx > 470 || adx < 220 ? tx : f.x), P.z, spd, dt);
}

// ---------------------------------------------------------------- player strikes
function playerStrike(s, box, dmg, knock) {
  const P = s.p; let n = 0;
  for (const f of s.foes) {
    if (f.team !== 'foe' || !hittable(f)) continue;
    const ok = box.radius360 ? inRadius(P, f, { rx: box.rx, depth: box.depth }) : hitsTarget(P, f, box);
    if (ok && damageFoe(s, f, dmg, { knock, dir: box.radius360 ? sign(f.x - P.x) || P.face : P.face })) n++;
  }
  for (const pr of s.props) {
    if (pr.broken) continue;
    const ok = box.radius360 ? inRadius(P, pr, { rx: box.rx, depth: box.depth }) : hitsTarget(P, pr, { ...box, radius: 26 });
    if (ok) { n++; if (propHit(pr, knock ? 2 : 1)) breakProp(s, pr); else { emit(s, 'hit', { x: pr.x, z: pr.z, dmg: 0, target: 'prop', heavy: false }); fx(s, 'spark', pr.x, 40, pr.z); } }
  }
  return n;
}
function breakProp(s, pr) {
  emit(s, 'break', { kind: pr.kind, x: pr.x, z: pr.z }); fx(s, 'break', pr.x, 40, pr.z);
  if (pr.drop) s.pickups.push({ uid: ++s.uid, kind: pr.drop, x: pr.x, z: pr.z, t: 0 });
}

// ---------------------------------------------------------------- player update
function updatePlayer(s, dt, inp) {
  const P = s.p;
  const landed = stepKinematics(P, dt, ENV);
  if (P.boost > 0) P.boost -= dt; if (P.slow > 0) P.slow -= dt;
  if (s.throwCd > 0) s.throwCd -= dt; if (s.specCd > 0) s.specCd -= dt; if (s.chain.t > 0) s.chain.t -= dt;
  // Pharmacy auto-refill (HERO.refill): never run dry of prescriptions for long.
  if (P.bags < HERO.refill.reserve) {
    P.refillT = (P.refillT ?? 0) + dt;
    if (P.refillT >= HERO.refill.every) { P.refillT = 0; P.bags++; emit(s, 'pickup', { kind: 'pills', refill: true }); }
  } else P.refillT = 0;
  const spd = HERO.speed * (P.boost > 0 ? HERO.coffeeBoost : 1) * (P.slow > 0 ? HERO.flourSlow : 1);
  const zs = HERO.zSpeed * (P.boost > 0 ? HERO.coffeeBoost : 1) * (P.slow > 0 ? HERO.flourSlow : 1);
  let dx = inp.dx, dz = inp.dz; const len = Math.hypot(dx, dz); if (len > 1) { dx /= len; dz /= len; }
  const st = P.state, buf = s.buf;
  if (st === 'ko') { if (P.t >= P.dur && !s.outcome) respawn(s); return; }
  if (st === 'hurt') { if (P.t >= P.dur) setState(P, 'idle', 0); return; }
  if (st === 'down') { if (P.t >= P.dur && P.y <= 0) { setState(P, 'getup', TUNING.getupTime); P.inv = TUNING.getupInv; } return; }
  if (st === 'getup') { if (P.t >= P.dur) setState(P, 'idle', 0); return; }
  if (st === 'jump' || st === 'jumpAttack') {
    P.x += dx * spd * HERO.airMul * dt; P.z += dz * zs * HERO.airMul * dt;
    if (st === 'jump' && buf.attack > 0) { buf.attack = 0; P.state = 'jumpAttack'; P.t = 0; P.dur = 0.5; P.hitDone = false; }
    if (P.state === 'jumpAttack' && !P.hitDone && P.t > 0.04) {
      const ja = HERO.jumpAttack;
      if (playerStrike(s, ja, ja.dmg, ja.knock) > 0) P.hitDone = true;
    }
    if (landed) { setState(P, 'idle', 0); emit(s, 'land', {}); }
    return;
  }
  if (st === 'attack') {
    const at = HERO.attacks[P.atkN - 1];
    if (!P.hitDone && P.t >= at.hitAt * at.dur) { P.hitDone = true; if (playerStrike(s, at, at.dmg, at.knock) === 0) emit(s, 'whiff', {}); }
    if (P.t >= at.dur) {
      s.chain.n = P.atkN < 3 ? P.atkN : 0; s.chain.t = TUNING.comboWindow;
      if (buf.attack > 0 && P.atkN < 3) { buf.attack = 0; beginAttack(s, P.atkN + 1); } else setState(P, 'idle', 0);
    }
    return;
  }
  if (st === 'throw') {
    const th = HERO.throw;
    if (!P.throwDone && P.t >= th.releaseAt * th.dur) {
      P.throwDone = true;
      projSpawn(s.projs, ++s.uid, { kind: th.kind, x: P.x + P.face * 34, y: 58, z: P.z, vx: P.face * th.speed, face: P.face, team: 'player', dmg: th.dmg, life: 1.1 });
      emit(s, 'throw', { kind: th.kind, team: 'player' });
    }
    if (P.t >= th.dur) setState(P, 'idle', 0);
    return;
  }
  if (st === 'special') {
    const sp = HERO.special;
    if (!P.hitDone && P.t >= sp.hitAt * sp.dur) { P.hitDone = true; playerStrike(s, { radius360: true, rx: sp.rx, depth: sp.depth }, sp.dmg, true); }
    if (P.t >= sp.dur) setState(P, 'idle', 0);
    return;
  }
  // free (idle/walk)
  if (Math.abs(dx) > 0.05) P.face = sign(dx);
  P.x += dx * spd * dt; P.z += dz * zs * dt;
  const moving = Math.abs(dx) + Math.abs(dz) > 0.05;
  if (moving && st !== 'walk') setState(P, 'walk', 0); else if (!moving && st !== 'idle') setState(P, 'idle', 0);
  if (buf.special > 0 && s.specCd <= 0) {
    buf.special = 0; const sp = HERO.special; if (P.hp > sp.cost) P.hp -= sp.cost;
    setState(P, 'special', sp.dur); P.hitDone = false; P.inv = sp.inv; s.specCd = sp.cooldown; emit(s, 'special', {}); return;
  }
  if (buf.assist > 0 && P.meter >= 100) { buf.assist = 0; callAssist(s); }
  if (buf.throw > 0 && P.bags > 0 && s.throwCd <= 0) {
    buf.throw = 0; P.bags--; s.throwCd = HERO.throw.cooldown; setState(P, 'throw', HERO.throw.dur); P.throwDone = false; return;
  }
  if (buf.jump > 0) { buf.jump = 0; P.vy = HERO.jumpV; setState(P, 'jump', 0); emit(s, 'jump', {}); return; }
  if (buf.attack > 0) {
    buf.attack = 0;
    const n = s.chain.t > 0 && s.chain.n >= 1 && s.chain.n < 3 ? s.chain.n + 1 : 1;
    beginAttack(s, n);
  }
}
function beginAttack(s, n) {
  const P = s.p, at = HERO.attacks[n - 1];
  P.atkN = n; setState(P, 'attack', at.dur); P.state = 'attack'; P.hitDone = false; P.vx = P.face * at.lunge;
}
function callAssist(s) {
  const P = s.p, id = s.assists[s.assistIdx % s.assists.length], def = ASSISTS.find((a) => a.id === id) ?? ASSISTS[0], mv = ASSIST[def.move];
  s.assistIdx++; P.meter = 0;
  const a = { uid: ++s.uid, id: def.id, move: def.move, x: P.x - P.face * 60, y: def.move === 'cape-dash' ? 70 : 0, z: P.z, face: P.face, t: 0, life: mv.life, hit: [], pulse: 0 };
  if (def.move === 'ring-beam') a.x = P.x + P.face * 20;
  s.allies.push(a); emit(s, 'assist', { id: def.id });
}
function updateAllies(s, dt) {
  for (const a of s.allies) {
    const mv = ASSIST[a.move]; a.t += dt;
    a.x += a.face * mv.speed * dt;
    const box = { reach: mv.reach, back: 20, depth: mv.depth, radius: 22 };
    const src = { x: a.x, z: a.z, face: a.face };
    if (a.move === 'ring-beam') {
      a.pulse -= dt;
      if (a.pulse <= 0) {
        a.pulse = mv.pulse;
        for (const f of s.foes) if (f.team === 'foe' && hittable(f) && (f.x - a.x) * a.face > -20 && (f.x - a.x) * a.face < mv.reach) damageFoe(s, f, mv.dmg, { knock: false, dir: a.face, meter: false });
      }
    } else {
      for (const f of s.foes) if (f.team === 'foe' && !a.hit.includes(f.uid) && hittable(f) && hitsTarget(src, f, box)) { a.hit.push(f.uid); damageFoe(s, f, mv.dmg, { knock: true, dir: a.face, meter: false, force: false }); }
      for (const pr of s.props) if (!pr.broken && hitsTarget(src, pr, { ...box, radius: 30 })) if (propHit(pr, 3)) breakProp(s, pr);
    }
  }
  s.allies = s.allies.filter((a) => a.t < a.life);
}

// ---------------------------------------------------------------- projectiles, hazards, pickups, npcs
function updateProjectiles(s, dt) {
  const keep = [];
  for (const p of s.projs) {
    if (!projStep(p, dt)) continue;
    if (p.x < s.cam.x - 300 || p.x > s.cam.x + VIEW_W + 300) continue;
    let used = false;
    if (p.team === 'player') {
      for (const f of s.foes) {
        if (f.team !== 'foe' || !hittable(f) || !projHits(p, f, { dx: 34, dz: 20 })) continue;
        const def = enemyDef(f.id);
        if (def.curable) cureFoe(s, f); else damageFoe(s, f, p.dmg, { knock: false, dir: p.face });
        used = true; break;
      }
    } else if (projHits(p, s.p, { dx: 30, dz: 18, maxY: 40 }) && s.p.inv <= 0 && !DOWNISH(s.p.state)) {
      if (hurtPlayer(s, p.dmg, { dir: sign(p.vx) })) { if (p.slow) s.p.slow = p.slow; used = true; }
    }
    if (!used) keep.push(p);
  }
  s.projs = keep;
}
function updateHazards(s, dt) {
  const P = s.p;
  for (const h of s.hazards) {
    if (!hazardStep(h, dt)) continue;
    if (h.tick <= 0 && P.y < 30 && hazardContains(h, P) && !DOWNISH(P.state)) {
      h.tick = 0.5;
      if (h.kind === 'germ') chip(s, 3);
      else if (h.kind === 'spill') hurtPlayer(s, 2, { knock: true, dir: P.face });
      else if (h.kind === 'flour') P.slow = 1.5;
    }
  }
  s.hazards = s.hazards.filter((h) => h.t < h.life);
}
function updatePickups(s, dt) {
  const P = s.p, keep = [];
  for (const pk of s.pickups) {
    pk.t += dt;
    const fx_ = PICKUP[pk.kind] ?? {};
    const need = (fx_.hp && P.hp < P.maxHp) || (fx_.bags && P.bags < HERO.maxBags) || fx_.boost || fx_.meter || fx_.score;
    if (P.state !== 'ko' && need && P.y < 60 && pickupNear(pk, P)) {
      if (fx_.hp) P.hp = Math.min(P.maxHp, P.hp + fx_.hp);
      if (fx_.bags) P.bags = Math.min(HERO.maxBags, P.bags + fx_.bags);
      if (fx_.boost) P.boost = fx_.boost;
      if (fx_.meter) P.meter = Math.min(100, P.meter + fx_.meter);
      if (fx_.score) s.score += fx_.score;
      emit(s, 'pickup', { kind: pk.kind }); continue;
    }
    keep.push(pk);
  }
  s.pickups = keep;
  for (const n of s.npcs) {
    n.t += dt;
    if (n.behavior === 'toss-carrots') { n.tick -= dt; if (n.tick <= 0) { n.tick = 7; if (s.pickups.filter((k) => k.kind === 'carrot').length < 2 && Math.abs(n.x - s.cam.x - 600) < 900) s.pickups.push({ uid: ++s.uid, kind: 'carrot', x: n.x + 90, z: n.z, t: 0 }); } }
  }
}

// ---------------------------------------------------------------- main step
function readInput(input = {}) {
  const num = (v) => (Number.isFinite(v) ? clamp(v, -1, 1) : 0);
  const o = { dx: num(input.dx), dz: num(input.dz ?? input.dy) };
  for (const b of BTN) o[b] = !!input[b];
  return o;
}

export function step(s, dt, input) {
  s.ev.length = 0;
  if (s.outcome) return;
  const inp = readInput(input);
  s.t += dt; s.ticks++;
  if (!s.started) { s.started = true; emit(s, 'level-start', { levelId: s.levelId, music: s.level.music ?? s.levelId }); }
  let edge = false;
  for (const b of BTN) {
    if (inp[b] && !s.prev[b]) { s.buf[b] = HERO.buffer; edge = true; } else if (s.buf[b] > 0) s.buf[b] = Math.max(0, s.buf[b] - dt);
    s.prev[b] = inp[b];
  }
  if (s.banner) { s.banner.t -= dt; if (s.banner.t <= 0) s.banner = null; }
  if (s.dlg.lines.length) {
    const ended = dlgStep(s.dlg, dt, edge);
    if (ended) emit(s, 'dialogue', { who: s.dlg.lines[0]?.who ?? ended.who, text: s.dlg.lines[0]?.text ?? '' });
    if (!s.dlg.lines.length && s.winPending) finishWin(s);
    if (s.dlg.lines.length === (s.level.intro?.length ?? 0) - 0 && !s.ready) { /* intro still queued */ }
    if (!s.ready && s.dlg.lines.length === 0) s.ready = true;
    return;
  }
  s.ready = true;
  for (const f of s.fx) f.t += dt;
  s.fx = s.fx.filter((f) => f.t < 0.5);
  if (s.comboT > 0) { s.comboT -= dt; if (s.comboT <= 0) s.combo = 0; }

  // waves
  const w = waveTrigger(s.wd, s.cam.x);
  if (w) {
    cameraLock(s.cam, w.at ?? s.cam.x, (w.at ?? s.cam.x) + VIEW_W);
    emit(s, 'wave', { index: s.wd.i });
    if (w.dialogue?.length) dlgPush(s.dlg, w.dialogue);
  }
  for (const sp of waveDue(s.wd, dt)) {
    const left = sp.side === 'left';
    spawnFoe(s, sp.type, left ? s.cam.x - 70 : s.cam.x + VIEW_W + 70, sp.z ?? rngRange(s.rng, 40, 270), { face: left ? 1 : -1 });
  }

  updatePlayer(s, dt, inp);
  const P = s.p;
  if (P.state !== 'ko') {
    P.x = Math.max(cameraClampX(s.cam, P.x, 36), s.cam.x + 36);
    if (!s.cam.locked) P.x = Math.min(P.x, s.length - 20);
    P.z = clamp(P.z, TUNING.zMin, TUNING.zMax);
  }
  cameraFollow(s.cam, P.x, dt);
  bossCamera(s, dt);
  cameraNoteMove(s.cam);

  // foes
  const live = s.foes.filter((f) => f.team === 'foe');
  tokenPrune(s.tk, live.filter((f) => f.state === 'attack' || f.state === 'idle' || f.state === 'eat').map((f) => f.uid));
  s.tk.max = s.mods.tokens;
  const slots = assignSurround(live.filter((f) => f.state === 'idle' && f.cd > 0 || (f.state === 'idle' && !s.tk.held.includes(f.uid))), P, {});
  for (const f of s.foes) {
    if (f.team !== 'foe') continue;
    updateFoe(s, f, dt, slots);
    if ((f.state === 'ko' && f.t >= f.dur) || (f.state === 'calm' && f.t >= f.dur)) f.dead = true;
  }
  separate(s.foes.filter((f) => f.team === 'foe' && (f.state === 'idle' || f.state === 'enter')), { dx: 40, dz: 14, push: 0.6 });
  s.foes = s.foes.filter((f) => !f.dead);
  updateAllies(s, dt); updateProjectiles(s, dt); updateHazards(s, dt); updatePickups(s, dt);
  for (const pr of s.props) if (pr.flash > 0) pr.flash -= dt;

  // wave clear, win
  const alive = s.foes.filter((f) => f.team === 'foe' && activeFoe(f)).length;
  if (waveCleared(s.wd, alive)) { cameraUnlock(s.cam); emit(s, 'go', {}); }
  if (!s.winPending && !s.outcome && waveAllDone(s.wd) && alive === 0 && P.x > s.length - TUNING.winMargin) {
    s.winPending = true;
    if (s.level.outro?.length) dlgPush(s.dlg, s.level.outro); else finishWin(s);
  }
  if (s.cam.go && s.wd.i >= s.wd.waves.length && !s.cam.locked) { /* GO persists until the end of the level */ s.cam.goFrom = Math.min(s.cam.goFrom, s.cam.x); }
}
/** Boss fight framing: while the wave lock holds, slide the locked window toward the Ned/boss midpoint (bounded, smoothed, deterministic). */
const BOSS_CAM_RANGE = 260, BOSS_CAM_SPEED = 260;
function bossCamera(s, dt) {
  const c = s.cam;
  if (!c.locked) { s.bossOff = 0; return; }
  const boss = s.foes.find((f) => f.boss && f.team === 'foe' && f.state !== 'ko' && !f.dead);
  const maxOff = Math.max(0, Math.min(BOSS_CAM_RANGE, c.maxX - c.lockLo));
  let target = 0;
  if (boss && boss.entered) target = clamp((s.p.x + boss.x) / 2 - VIEW_W / 2 - c.lockLo, 0, maxOff);
  else if (boss) target = maxOff; // boss still walking in from the right: look toward the entrance
  const off = s.bossOff ?? 0;
  s.bossOff = off + clamp(target - off, -BOSS_CAM_SPEED * dt, BOSS_CAM_SPEED * dt);
  c.x = c.lockLo + s.bossOff; c.lockHi = c.x + VIEW_W;
}
function finishWin(s) {
  if (s.outcome) return;
  s.score += s.lives * TUNING.goalBonusPerLife + Math.round(s.p.hp * 10) + Math.max(0, Math.round((180 - s.t) * 5));
  s.outcome = { win: true, reason: 'cleared' }; emit(s, 'win', { score: s.score });
}

// ---------------------------------------------------------------- snapshot
function playerPose(P) {
  switch (P.state) {
    case 'walk': return ['walk', (P.t * 2.4) % 1];
    case 'jump': return ['jump', clamp(1 - (P.vy + HERO.jumpV) / (2 * HERO.jumpV), 0, 1)];
    case 'jumpAttack': return ['jumpAttack', clamp(P.t / 0.5, 0, 1)];
    case 'attack': return [HERO.attacks[P.atkN - 1].pose, phase01(P)];
    case 'hurt': case 'down': case 'getup': case 'ko': case 'special': case 'throw': return [P.state, phase01(P)];
    default: return ['idle', (P.t * 0.7) % 1];
  }
}
function foePose(f) {
  switch (f.state) {
    case 'enter': return ['walk', (f.t * 2.4) % 1];
    case 'taunt': return ['taunt', phase01(f)];
    case 'attack': return [f.atk?.kind === 'charge' ? 'attack2' : 'attack1', phase01(f)];
    case 'hurt': case 'down': case 'getup': case 'ko': case 'calm': return [f.state, f.state === 'calm' ? (f.t * 1.5) % 1 : phase01(f)];
    case 'eat': return ['taunt', phase01(f)];
    default: return f.moving ? ['walk', (f.t * 2.4) % 1] : ['idle', (f.t * 0.7) % 1];
  }
}
const r1 = (v) => Math.round(v * 10) / 10;

export function snapshot(s) {
  const P = s.p, [pose, ph] = playerPose(P);
  const actors = [];
  for (const f of s.foes) {
    const [fp, fph] = foePose(f), def = enemyDef(f.id);
    actors.push({ uid: f.uid, id: f.id, variant: f.variant, team: 'foe', x: r1(f.x), y: r1(f.y), z: r1(f.z), face: f.face, hp: f.hp, maxHp: f.maxHp, pose: fp, phase: fph, flash: f.flash, boss: !!def.boss, name: def.name, calm: f.state === 'calm', atk: f.atk?.kind ?? null, windup: f.state === 'attack' && !f.atk.struck, charging: !!f.atk?.charging });
  }
  for (const a of s.allies) actors.push({ uid: a.uid, id: a.id, variant: null, team: 'ally', x: r1(a.x), y: a.y, z: r1(a.z), face: a.face, hp: 1, maxHp: 1, pose: ASSIST[a.move].pose, phase: clamp(a.t / a.life, 0, 1), flash: 0, boss: false, name: a.id, calm: false });
  for (const n of s.npcs) actors.push({ uid: n.uid, id: n.id, variant: null, team: 'npc', x: n.x, y: 0, z: n.z, face: n.face, hp: 1, maxHp: 1, pose: 'idle', phase: (n.t * 0.7) % 1, flash: 0, boss: false, name: n.id, calm: false });
  const boss = s.foes.find((f) => f.boss && f.state !== 'ko');
  const bdef = boss ? enemyDef(boss.id) : null;
  return {
    t: s.t, ticks: s.ticks, levelId: s.levelId, score: s.score, outcome: s.outcome ? { ...s.outcome } : null, lives: s.lives, combo: s.combo,
    banner: s.banner ? { text: s.banner.text, t: s.banner.t } : null,
    cam: { x: r1(s.cam.x), locked: s.cam.locked, go: s.cam.go, lockLo: s.cam.lockLo, lockHi: s.cam.lockHi }, length: s.length,
    player: { x: r1(P.x), y: r1(P.y), z: r1(P.z), hp: P.hp, maxHp: P.maxHp, face: P.face, state: P.state, pose, phase: ph, flash: P.flash, inv: P.inv, bags: P.bags, refill01: P.bags < HERO.refill.reserve ? Math.round(((P.refillT ?? 0) / HERO.refill.every) * 100) / 100 : 0, meter: P.meter, assistId: s.assists[s.assistIdx % s.assists.length], id: 'ned', speedBoost: P.boost > 0, vy: r1(P.vy), special: s.specCd <= 0, atkN: P.atkN ?? 0 },
    actors,
    projectiles: s.projs.map((p) => ({ uid: p.uid, kind: p.kind, x: r1(p.x), y: p.y, z: r1(p.z), vx: p.vx, face: p.face, t: p.t, team: p.team })),
    pickups: s.pickups.map((k) => ({ uid: k.uid, kind: k.kind, x: k.x, z: k.z, t: k.t })),
    props: s.props.map((p) => ({ uid: p.uid, kind: p.kind, x: p.x, z: p.z, hp01: p.hp / p.maxHp, broken: p.broken })),
    hazards: s.hazards.map((h) => ({ uid: h.uid, kind: h.kind, x: h.x, z: h.z, r: h.r, t: h.t })),
    boss: boss ? { name: bdef.name, hp: boss.hp, maxHp: boss.maxHp } : null,
    dialogue: dlgCurrent(s.dlg), fx: [],
  };
}

// ---------------------------------------------------------------- contract wrapper
function wrap(s, bus) {
  return {
    update(dt = DT, input = {}) { step(s, dt, input); if (bus) for (const [type, payload] of s.ev) bus.emit(type, payload); },
    snapshot: () => snapshot(s),
    clone: () => wrap(structuredClone({ ...s, ev: [] }), null), // events off: the bot's look-ahead must not fire sounds
    get t() { return s.t; }, get score() { return s.score; }, get outcome() { return s.outcome; }, get ticks() { return s.ticks; },
    get state() { return s; },
  };
}

export function createGame({ seed = 1, level = DEFAULT_LEVEL, bus = null, unlockedAssists, assists } = {}) {
  void _levels; void BOSSES; void rngNext; void rngPick; void ENEMIES;
  return wrap(initState(level, seed, { assists: unlockedAssists ?? assists }), bus);
}
