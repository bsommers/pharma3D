#!/usr/bin/env node
// JS-parity fixtures for the GDScript sim port (sim/game.gd). Runs the vendored JS reference sim (tools/js-ref) for every level
// x seed x mode and writes tests/fixtures/parity/<level>-<seed>-<mode>.json.
//   mode "script": a pseudo-random held-input stream from an LCG (scriptedInput below; tests/test_parity.gd has the same generator)
//   mode "bot":    the JS autopilot (skill 1, same seed) drives, for up to 10800 ticks (the 180 s botplay budget)
//   mode "bot2":   the same with the strong bot (skill 2: specials, assists, sidestep jumps)
// Each fixture: {level, seed, mode, ticks, inputs: [[dx, dz, buttonBits], ...per tick], frames: [{tick, snap, events}, ...]}
// A frame is recorded before the first tick, after every 30th tick and at the outcome; events = all bus events since the last frame.
// usage: node tools/parity-dump.mjs [--seeds 1,7] [--ticks 3600] [--bot-ticks 10800] [--level id]
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..');
const REF = join(ROOT, 'tools', 'js-ref', 'src');
const imp = (f) => import(pathToFileURL(join(REF, f)).href);
const [{ createGame }, { createBot }, { DT, LEVEL_IDS }] = await Promise.all(['sim/game.js', 'sim/autopilot.js', 'core/defs.js'].map(imp));

const args = { seeds: [1, 7], ticks: 3600, botTicks: 10800, level: null };
for (let i = 2; i < process.argv.length; i++) {
  const a = process.argv[i];
  if (a === '--seeds') args.seeds = process.argv[++i].split(',').map(Number);
  else if (a === '--ticks') args.ticks = Number(process.argv[++i]);
  else if (a === '--bot-ticks') args.botTicks = Number(process.argv[++i]);
  else if (a === '--level') args.level = process.argv[++i];
}
const BTN = ['attack', 'jump', 'throw', 'special', 'assist'];
const DX = [1, 1, 1, 1, 1, -1, 0, 0.5];
const DZ = [-1, -0.5, 0, 0, 0, 0.5, 1, 0.3];

/** Scripted input: a new random choice every 6 ticks (buttons held), attack toggles on even ticks so it edge-triggers. */
export function scriptedInput(st, tick) {
  if (tick % 6 === 0) st.u = (Math.imul(st.u, 1664525) + 1013904223) >>> 0;
  const r = st.u;
  return {
    dx: DX[r & 7], dz: DZ[(r >>> 3) & 7],
    attack: ((r >>> 6) & 3) !== 0 && tick % 2 === 0, jump: ((r >>> 8) & 7) === 0, throw: ((r >>> 11) & 7) === 0,
    special: ((r >>> 14) & 15) === 0, assist: ((r >>> 18) & 3) === 0,
  };
}

const outDir = join(ROOT, 'tests', 'fixtures', 'parity');
mkdirSync(outDir, { recursive: true });
const ids = args.level ? [args.level] : LEVEL_IDS;
for (const id of ids) {
  const level = JSON.parse(readFileSync(join(ROOT, 'data', 'levels', id + '.json'), 'utf8'));
  for (const seed of args.seeds) {
    for (const mode of ['script', 'bot', 'bot2']) {
      const g = createGame({ seed, level });
      const bot = createBot({ skill: mode === 'bot2' ? 2 : 1, seed });
      const st = { u: seed >>> 0 };
      const frames = [{ tick: 0, snap: g.snapshot(), events: [] }];
      const inputs = [];
      let ev = [];
      let tick = 0;
      const limit = mode !== 'script' ? args.botTicks : args.ticks; // bot runs the full 180 s botplay budget (bosses, wins)
      for (; tick < limit && !g.outcome; tick++) {
        const inp = mode !== 'script' ? bot.decide(g) : scriptedInput(st, tick);
        let bits = 0;
        BTN.forEach((b, i) => { if (inp[b]) bits |= 1 << i; });
        inputs.push([inp.dx, inp.dz, bits]);
        g.update(DT, inp);
        for (const e of g.state.ev) ev.push(e);
        if (g.ticks % 30 === 0 || g.outcome) { frames.push({ tick: g.ticks, snap: g.snapshot(), events: ev }); ev = []; }
      }
      const file = join(outDir, `${id}-${seed}-${mode}.json`);
      writeFileSync(file, JSON.stringify({ level: id, seed, mode, ticks: tick, outcome: g.outcome, inputs, frames }));
      console.log(`${id} seed=${seed} ${mode}: ${tick} ticks, ${frames.length} frames, outcome=${JSON.stringify(g.outcome)}`);
    }
  }
}
