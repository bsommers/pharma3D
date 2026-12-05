// Level schema validator (ARCHITECTURE.md §7). Pure and DOM-free.
// validateLevel(level) -> string[] of problems (empty = valid). The array also carries `.ok` and `.errors`
// so tools/validate-level.mjs (which expects {ok, errors}) works unchanged.
import { LEVEL_IDS, CHAR_IDS, BOSSES, ASSISTS, PICKUP_KINDS, PROP_KINDS } from '../core/defs.js';

const HEROES = new Set(CHAR_IDS.heroes);
const ALL_CHARS = new Set([...CHAR_IDS.heroes, ...CHAR_IDS.villains, ...CHAR_IDS.shoppers]);
/** Foes: every non-hero character id. */
export const FOE_TYPES = new Set([...Object.values(BOSSES), ...CHAR_IDS.villains, ...CHAR_IDS.shoppers]);
const SIDES = new Set(['left', 'right', 'both']);
const BEHAVIORS = new Set(['idle', 'toss-carrots']);
const MAX_LINE = 90;
const LOCK_WIDTH = 1280;

const num = (v) => typeof v === 'number' && Number.isFinite(v);

function checkDialogue(arr, where, errs, { min = 1, max = 5 } = {}) {
  if (!Array.isArray(arr)) { errs.push(`${where} must be an array`); return; }
  if (arr.length < min || arr.length > max) errs.push(`${where} must have ${min}-${max} lines (has ${arr.length})`);
  arr.forEach((l, i) => {
    const w = `${where}[${i}]`;
    if (!l || typeof l !== 'object') { errs.push(`${w} must be an object`); return; }
    if (!ALL_CHARS.has(l.who)) errs.push(`${w}.who "${l.who}" is not a known character id`);
    if (typeof l.text !== 'string' || !l.text) errs.push(`${w}.text must be a non-empty string`);
    else if (l.text.length > MAX_LINE) errs.push(`${w}.text is ${l.text.length} chars (max ${MAX_LINE})`);
  });
}

export function validateLevel(level) {
  const errs = [];
  const done = () => { errs.ok = errs.length === 0; errs.errors = errs.slice(); return errs; };
  if (!level || typeof level !== 'object' || Array.isArray(level)) { errs.push('level must be an object'); return done(); }
  const idx = LEVEL_IDS.indexOf(level.id);
  if (idx < 0) errs.push(`id "${level.id}" is not in LEVEL_IDS`);
  for (const k of ['title', 'subtitle']) if (typeof level[k] !== 'string' || !level[k]) errs.push(`${k} must be a non-empty string`);
  if (idx >= 0) {
    if (level.order !== idx + 1) errs.push(`order must be ${idx + 1}`);
    if (level.stage !== level.id) errs.push('stage must equal id');
    if (level.music !== level.id) errs.push('music must equal id');
  }
  const len = level.length;
  if (!num(len) || len < 2000) errs.push('length must be a number >= 2000');
  const L = num(len) ? len : Infinity;
  const ps = level.playerStart;
  if (!ps || !num(ps.x) || !num(ps.z)) errs.push('playerStart must be {x, z}');
  else { if (ps.x < 0 || ps.x > L) errs.push('playerStart.x out of range'); if (ps.z < 0 || ps.z > 300) errs.push('playerStart.z must be 0..300'); }
  checkDialogue(level.intro, 'intro', errs, { min: 2 });
  checkDialogue(level.outro, 'outro', errs, { min: 2 });

  const items = (arr, name, kinds) => {
    if (!Array.isArray(arr)) { errs.push(`${name} must be an array`); return; }
    arr.forEach((p, i) => {
      const w = `${name}[${i}]`;
      if (!p || typeof p !== 'object') { errs.push(`${w} must be an object`); return; }
      if (!kinds.includes(p.kind)) errs.push(`${w}.kind "${p.kind}" is unknown`);
      if (!num(p.x) || p.x < 0 || p.x > L) errs.push(`${w}.x out of range 0..length`);
      if (!num(p.z) || p.z < 0 || p.z > 300) errs.push(`${w}.z must be 0..300`);
      if (p.drop !== undefined && !PICKUP_KINDS.includes(p.drop)) errs.push(`${w}.drop "${p.drop}" is not a pickup kind`);
    });
  };
  items(level.props, 'props', PROP_KINDS);
  items(level.pickups, 'pickups', PICKUP_KINDS);

  const waves = level.waves;
  if (!Array.isArray(waves) || waves.length < 3 || waves.length > 7) errs.push('waves must be an array of 3-7 waves');
  else {
    let prev = -Infinity;
    waves.forEach((w, i) => {
      const p = `waves[${i}]`;
      if (!w || typeof w !== 'object') { errs.push(`${p} must be an object`); return; }
      if (!num(w.at) || w.at < 0 || w.at > L) errs.push(`${p}.at out of range 0..length`);
      else {
        if (w.at <= prev) errs.push(`${p}.at must be strictly greater than the previous wave's at (waves sorted)`);
        if (i > 0 && w.at < prev + LOCK_WIDTH * 0.5) errs.push(`${p}.at is too close to the previous wave`);
        if (w.at + LOCK_WIDTH > L) errs.push(`${p}.at + ${LOCK_WIDTH} exceeds length`);
        prev = w.at;
      }
      if (!Array.isArray(w.spawns) || !w.spawns.length) errs.push(`${p}.spawns must be a non-empty array`);
      else w.spawns.forEach((s, j) => {
        const q = `${p}.spawns[${j}]`;
        if (!s || typeof s !== 'object') { errs.push(`${q} must be an object`); return; }
        if (!FOE_TYPES.has(s.type)) errs.push(`${q}.type "${s.type}" is not a known foe`);
        if (!Number.isInteger(s.count) || s.count < 1 || s.count > 6) errs.push(`${q}.count must be an integer 1..6`);
        if (!SIDES.has(s.side)) errs.push(`${q}.side must be left|right|both`);
        if (!num(s.delay) || s.delay < 0) errs.push(`${q}.delay must be a number >= 0`);
        if (s.z !== undefined && (!num(s.z) || s.z < 0 || s.z > 300)) errs.push(`${q}.z must be 0..300`);
      });
      if (w.dialogue !== undefined) checkDialogue(w.dialogue, `${p}.dialogue`, errs, { min: 1, max: 3 });
      const isLast = i === waves.length - 1;
      if (isLast && w.boss !== true) errs.push(`${p} (last wave) must have boss:true`);
      if (!isLast && w.boss) errs.push(`${p}: only the last wave may have boss:true`);
      if (isLast && w.boss === true && Array.isArray(w.spawns)) {
        const want = BOSSES[level.id];
        if (!w.spawns.some((s) => s && s.type === want && s.count === 1)) errs.push(`${p} must spawn the level boss "${want}" (count 1)`);
      }
    });
  }

  if (level.npcs !== undefined) {
    if (!Array.isArray(level.npcs)) errs.push('npcs must be an array');
    else level.npcs.forEach((n, i) => {
      const w = `npcs[${i}]`;
      if (!n || typeof n !== 'object') { errs.push(`${w} must be an object`); return; }
      if (!HEROES.has(n.id)) errs.push(`${w}.id "${n.id}" is not a known hero/npc id`);
      if (!num(n.x) || n.x < 0 || n.x > L) errs.push(`${w}.x out of range`);
      if (!num(n.z) || n.z < 0 || n.z > 300) errs.push(`${w}.z must be 0..300`);
      if (!BEHAVIORS.has(n.behavior)) errs.push(`${w}.behavior must be idle|toss-carrots`);
    });
  }
  if (level.unlocks !== undefined) {
    const a = ASSISTS.find((x) => x.id === level.unlocks);
    if (!a) errs.push(`unlocks "${level.unlocks}" is not an assist id`);
    else if (a.unlockAfter !== level.id) errs.push(`unlocks "${a.id}" but ASSISTS says it unlocks after "${a.unlockAfter}"`);
  }
  for (const a of ASSISTS) if (a.unlockAfter === level.id && level.unlocks !== a.id) errs.push(`must declare unlocks:"${a.id}"`);
  return done();
}
