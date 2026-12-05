// Mams Club bot: createBot({skill, seed}) -> {decide(game) -> input}. Reads snapshot() only (no clone look-ahead, fast).
// skill 0 = novice (walks right, mashes attack, never dodges); 1 = competent; 2+ = strong (adds specials, assists, dodges, pickups).
// Behaviour: skip dialogue, dodge telegraphed charges by lane change, jump/sidestep projectiles, throw bags at curables, spin when surrounded,
// call the assist when the meter is full, pick up healing when hurt, align lane + punch in range, walk right when clear.
import { ENEMIES } from './roster.js';

const sgn = (v) => (v < 0 ? -1 : v > 0 ? 1 : 0);

export function createBot({ skill = 1, seed = 1 } = {}) {
  let s = (seed | 0) || 1;
  const rand = () => { s = (Math.imul(s, 1664525) + 1013904223) | 0; return (s >>> 0) / 4294967296; };
  let tog = false, dodgeUntil = 0, dodgeDir = 1;

  return {
    skill,
    decide(g) {
      const sn = g.snapshot(), P = sn.player;
      tog = !tog;
      const out = { dx: 0, dz: 0, attack: false, jump: false, throw: false, special: false, assist: false };
      if (sn.dialogue) { out.attack = tog; return out; }
      if (P.state === 'ko') return out;
      const foes = sn.actors.filter((a) => a.team === 'foe' && !a.calm && a.pose !== 'ko');
      const standing = foes.filter((f) => f.pose !== 'down' && f.pose !== 'getup');
      const walkRight = () => { out.dx = 1; out.dz = Math.abs(P.z - 150) > 20 ? Math.sign(150 - P.z) * 0.6 : 0; };
      if (skill <= 0) { // novice: right + mash
        walkRight(); out.attack = tog && standing.some((f) => Math.abs(f.x - P.x) < 90); return out;
      }
      const dist = (f) => Math.abs(f.x - P.x) + Math.abs(f.z - P.z) * 1.5;
      foes.sort((a, b) => dist(a) - dist(b));
      const strong = skill >= 1.5;

      // ---- dodge: charges, projectiles, melee windups on my lane
      let threat = null;
      for (const f of standing) {
        if (!f.windup && !f.charging) continue;
        const dx = (P.x - f.x) * f.face, dzz = Math.abs(P.z - f.z);
        if (f.atk === 'charge' && dx > -40 && dx < 760 && dzz < 34) { threat = { z: f.z, kind: 'charge' }; break; }
      }
      for (const p of sn.projectiles) {
        if (p.team !== 'foe') continue;
        const dx = (P.x - p.x) * Math.sign(p.vx || p.face);
        if (dx > 0 && dx < 280 && Math.abs(P.z - p.z) < 26 && P.y < 30) { threat = threat ?? { z: p.z, kind: 'proj', dx }; }
      }
      if (threat && skill >= 1) {
        if (threat.kind === 'proj' && threat.dx < 130 && P.y <= 0 && P.state !== 'attack') { out.jump = tog; }
        dodgeDir = P.z > threat.z ? 1 : P.z < threat.z ? -1 : (P.z > 150 ? -1 : 1);
        if (P.z + dodgeDir * 40 > 285 || P.z + dodgeDir * 40 < 15) dodgeDir = -dodgeDir;
        dodgeUntil = sn.t + 0.35;
      }
      if (sn.t < dodgeUntil && P.state !== 'attack' && threat) { out.dz = dodgeDir; const t = standing[0]; if (t) out.dx = 0.06 * sgn(t.x - P.x); return out; }

      // ---- melee windups close to me on my lane: sidestep (jump if cornered)
      if (strong) {
        for (const f of standing) {
          if (f.windup && f.atk === 'melee' && Math.abs(f.x - P.x) < (ENEMIES[f.id]?.reach ?? 70) + 25 && Math.abs(f.z - P.z) < 16 && P.state !== 'attack' && f.phase > 0.12) {
            out.jump = tog && P.y <= 0 && rand() < 0.5; break;
          }
        }
      }

      // ---- pickups
      let pk = null, pd = 1e9;
      for (const k of sn.pickups) {
        const want = (['chicken', 'sample', 'carrot'].includes(k.kind) && P.hp < P.maxHp * (strong ? 0.75 : 0.55)) || (k.kind === 'pills' && P.bags < 3) || k.kind === 'cape' || k.kind === 'coffee' || k.kind === 'cash';
        const d = Math.abs(k.x - P.x) + Math.abs(k.z - P.z);
        if (want && d < (k.kind === 'cash' ? 260 : 520) && d < pd && k.x > sn.cam.x - 10 && k.x < sn.cam.x + 1280) { pk = k; pd = d; }
      }

      const near = standing[0] ?? foes[0];
      // ---- special when surrounded
      const close = standing.filter((f) => Math.abs(f.x - P.x) < 130 && Math.abs(f.z - P.z) < 45);
      if (strong && P.special && close.length >= 3 && P.hp > 30 && P.state !== 'special') { out.special = true; return out; }
      if (strong && P.special && close.length >= 2 && P.hp > 55 && close.some((f) => f.boss)) { out.special = true; return out; }
      // ---- assist
      if (strong && P.meter >= 100 && standing.length >= 2 && P.state !== 'attack') { out.assist = true; }
      if (strong && P.meter >= 100 && standing.some((f) => f.boss)) out.assist = true;

      if (!near) {
        if (pk) { out.dx = sgn(pk.x - P.x) * Math.min(1, Math.abs(pk.x - P.x) / 20); out.dz = Math.max(-1, Math.min(1, (pk.z - P.z) / 12)); return out; }
        if (sn.cam.locked) { // waiting for spawns: drift to the middle of the lane
          out.dx = 0.0; out.dz = Math.abs(P.z - 150) > 30 ? sgn(150 - P.z) * 0.5 : 0; return out;
        }
        walkRight(); return out;
      }
      // health pickup en route when no foe is in striking distance
      if (pk && dist(near) > 160) { out.dx = sgn(pk.x - P.x) * Math.min(1, Math.abs(pk.x - P.x) / 20); out.dz = Math.max(-1, Math.min(1, (pk.z - P.z) / 12)); return out; }

      // ---- choose a target: curable first when I have bags, else the nearest
      let tgt = near;
      const cur = standing.filter((f) => ENEMIES[f.id]?.curable && f.pose !== 'hurt');
      if (P.bags > 0 && cur.length) tgt = cur[0];
      const dx = tgt.x - P.x, dz = tgt.z - P.z, adx = Math.abs(dx), adz = Math.abs(dz);
      const curable = ENEMIES[tgt.id]?.curable && P.bags > 0;
      const reach = 78;

      if (curable && adx < 520 && adx > 60) {
        out.dz = adz > 7 ? Math.max(-1, Math.min(1, dz / 10)) : 0;
        out.dx = 0.06 * sgn(dx) + (adx > 360 ? sgn(dx) * 0.8 : 0);
        if (adz <= 9 && P.face === sgn(dx) && P.state !== 'attack') out.throw = tog;
        return out;
      }
      // align lane, approach, punch
      out.dz = adz > 6 ? Math.max(-1, Math.min(1, dz / 10)) : 0;
      const want = tgt.boss || ENEMIES[tgt.id]?.reach > 90 ? reach * 0.8 : reach * 0.62;
      if (adx > want + 6) out.dx = sgn(dx); else if (adx < want - 30 && adx < 40) out.dx = -sgn(dx) * 0.4; else out.dx = 0.06 * sgn(dx);
      if (P.state === 'attack') out.dx = 0.06 * sgn(dx);
      // ranged foes far away: close in fast
      if (adx <= reach + 8 && adz <= 14) out.attack = tog || P.state === 'attack';
      // at high skill, keep out of the way of foes standing in a windup behind me: no-op (kept simple)
      return out;
    },
  };
}
