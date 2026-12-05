# Mams Club 3D: Ned the Pharmacist — build spec and contract

A 3D remake of `~/src/fun/clubpharmacy` (the 2.5D browser brawler) in **Godot 4.7**. The gameplay is unchanged: the same lane
beat-'em-up, the same 13 departments, foes, bosses, waves, and numbers. Only the presentation becomes real 3D. Story, cast and tone:
see clubpharmacy's `docs/STORY.md` and `ARCHITECTURE.md` (§1, §2, §4, §5 still apply word for word for game rules and character looks).

## 1. Layers
```
data/levels/*.json, data/lore.json     copied verbatim from clubpharmacy (same schema, §7 there)
sim/      GDScript port of clubpharmacy src/sim + src/lib/brawler25d.js + src/levels/difficulty.js
          pure, deterministic, no nodes/scene access (RefCounted only). Parity-tested against the JS original.
render/   3D presentation: reads ONLY sim snapshots + events. World builder, camera rig, actor views, stages, fx.
ui/       HUD, title/menu, dialogue box, pause (Control nodes).
scenes/   main.tscn (Main: loop, input, wiring).
tests/    headless GDScript tests: units, JS-parity, botplay gate.
tools/js-ref/  vendored copy of the JS reference sim (read-only; used by tools/parity-dump.mjs).
```

## 2. Sim API (sim/game.gd, `class_name BrawlGame`)
- `BrawlGame.create(level: Dictionary, seed: int, opts := {}) -> BrawlGame` (opts: `diff`, `unlocked_assists`).
- `update(dt: float, input: Dictionary)`: input `{dx, dz, attack, jump, throw, special, assist}` exactly as JS (§4.1 there);
  fixed step `DT = 1/60`, buttons are *held*, the sim edge-detects.
- `snapshot() -> Dictionary`: **same keys and values as the JS `snapshot()`** (camelCase kept, e.g. `maxHp`, `levelId`).
- `drain_events() -> Array` of `[type: String, payload: Dictionary]` emitted since the last drain (the JS bus events, §4.6 there).
- Properties `t`, `ticks`, `score`, `outcome` (null or `{win, reason}`).
- RNG and integer math use `sim/js_compat.gd` so a (level, seed, input stream) gives bit-identical state to the JS sim.
- `sim/autopilot.gd` (`class_name BrawlBot`): `BrawlBot.create(skill, seed)`, `next_input(snapshot) -> input`. Port of src/sim/autopilot.js.

Gates: `tests/test_parity.gd` (snapshots match `tools/parity-dump.mjs` traces at every 30th tick, floats to 1e-6) and
`tests/botplay.gd` (bot clears each level on >= 80 % of seeds 1..5, as in the JS `npm run verify`).

## 3. World mapping (render/world_map.gd)
Sim units are 2D-art pixels. 3D metres, Godot axes (Y up, camera looks toward -Z):
- `X = x * 0.01` (a level 4600 px long is a 46 m aisle), `Y = y * 0.01` (Ned is 1.7 m), `Z = z * 0.02` (depth 0..300 -> 0..6 m;
  z = 0 is the back wall/shelving, z = 300 the front edge nearest the camera). Depth is doubled so the lane reads as a real floor.
- Facing: sim `face = +1` (right) -> model yaw so it looks toward +X; `-1` toward -X. Turning is smoothed in the view, never in the sim.

## 4. Camera (render/camera_rig.gd)
Low side-on chase camera: looks along -Z at the lane centre, ~2.2 m up, 9 m back, 38° FOV, pitched ~10° down. Its target x follows
`snapshot.cam.x + 640` (the sim's camera centre) with smoothing; during a wave lock it holds the lock window. Shake on heavy hits,
a slight dolly-in for boss intros. The view must keep the full depth band (z 0..300) visible at 16:9.

## 5. Actors (render/actor_view.gd + render/chars/)
- **Ned** uses `assets/chars/ned/ned_animated.glb` (Mixamo rig, 28 joints, 1.7 m, faces +Z; clips `Walking`, `Running`,
  `All_Night_Dance`). Walk/run come from the clips; every other sim pose (idle, attack1-3, jumpAttack, throw, special, hurt,
  down, getup, ko, jump, calm…) is a **procedural bone overlay** (render/chars/ned_poses.gd) driven by `pose` + `phase`, blended on top
  of the clip via `Skeleton3D.set_bone_pose_rotation`. Stage clear plays the dance.
- **Everyone else** is a procedural toon mesh assembled at runtime from primitives (capsules, spheres, boxes, lathes) on a small
  joint hierarchy (render/chars/rig.gd), posed from the same pose names and timings as the 2D `bipedPose()`. A builder per
  character in render/chars/cast_*.gd returns a rig. Toon look: two-tone ramp shader + inverted-hull outline (render/shaders/).
  Quadrupeds (Cujo, Kujo, Fox, Waste Beast) have their own builder but honour the same pose names.
- A `GLB override` hook: if `assets/chars/<id>/<id>.glb` exists, it replaces the procedural build (as Ned's does).
- Hit flash = emissive white pulse; shadows = real directional shadow + a soft blob decal.

## 6. Stages (render/stages/)
One builder per level id returning a Node3D: warehouse shell (floor, back racking at z<0, ceiling trusses and fluorescent strips,
hanging department signs) plus department dressing (see clubpharmacy ARCHITECTURE §6 for the list). Geometry runs along X for
the level `length`, with foreground pillars at Z > 6.5 m that fade when they occlude the player. Original names only (MAMS CLUB).
Props, pickups and projectiles: render/props.gd builds one mesh per kind in `PROP_KINDS` / `PICKUP_KINDS` / `PROJECTILE_KINDS`.

## 7. UI and main loop (scenes/main.tscn, scenes/main.gd, ui/)
Fixed 60 Hz sim stepping with an accumulator in `_process`; the renderer interpolates nothing at first (snapshot per frame).
Keys are as in the original: move = arrows/WASD, attack = Z/J, jump = X/K, throw = C/L, special = V/I, assist = B/U, pause = Esc/P;
gamepad too. HUD: hp bar, lives, score, RX bags + refill, assist meter, boss bar, GO arrow, banners, dialogue box.
Command line: `-- --level=<id> --seed=N --bot --autostart --shot=<png> --quit-after=<sec>` for headless shots and smoke tests.

## 8. Audio
Later phase: pre-render the clubpharmacy procedural songs/SFX to OGG with a Node tool, and play them from the same bus events.

## 9. Conventions
- Never weaken a gate to get green. Original parody content only: no real brands, logos or emblems.
- Headless runs: `tools/godot.sh --headless --path . -s tests/run_all.gd`. Heavy runs go on the the build box build box.
