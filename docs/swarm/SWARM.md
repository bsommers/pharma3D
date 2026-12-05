# Swarm manifest — Mams Club 3D: Ned the Pharmacist

`TRACKER_ROOT=$PWD node tools/swarm-tracker/bin/swarm-plan.mjs` turns this file into `docs/swarm/prompts/<id>.md` and `.tracker/plan.json`.
Agent header: `## id | model | phase | role | Name`, then an `owns:` line, then the task.

## @meta
project: Mams Club 3D: Ned the Pharmacist
tagline: Godot 4 3D remake of the clubpharmacy lane brawler: same sim (parity-tested GDScript port), real 3D stages, Ned GLB + procedural toon cast

## @preamble
You are subagent `{{id}}` ({{name}}) building **Mams Club 3D** (Godot 4.7.2, GDScript) in `{{root}}`. Model tier: {{model}}.

Rules:
1. `ARCHITECTURE.md` is the binding contract. The 2D original is `~/src/fun/clubpharmacy` (read its ARCHITECTURE.md sections with offset/limit for character looks and stage dressing). Read only what your task needs.
2. You own ONLY: {{owns}}. Others are writing other files right now; never edit a file you do not own. List needs under "Requests" in your report.
3. Progress (live dashboard): `node {{tracker}}/bin/track.mjs {{id}} start "<plan>"`, then `progress <pct> "<what landed>"` at 4+ milestones, then `done "<result>"` (or `blocked`/`failed`). Run from {{root}}.
4. Godot: `tools/godot.sh` (local). **Offload heavy work to the remote build box** as described in `docs/swarm/LOCAL.md` (untracked: host, ssh and rsync commands). If that file is missing or the box is unreachable, run locally and say so. Write remote outputs OUTSIDE the synced tree. Never write the build box's name, addresses or paths into project files.
5. Verify for real: run it, screenshot it, look at it (about 6 images max). Report failures honestly. Never weaken a gate.
6. Finish with `docs/swarm/reports/{{id}}.md`: What I built · Verification evidence · Deviations · Mistakes and fixes · Learnings · Requests.
7. Keep chat output minimal; final reply 8 lines max. Save work early. Install no new dependencies. No git commands.
8. Context budget: read with offset/limit or grep, pipe command output through tail (40 lines max).
9. Checkpoint in `docs/swarm/progress/{{id}}.md` (30 lines max) at every milestone; if it exists when you start, you are resuming: read it first.

## sim | sonnet | p1 | code | Sim port, parity and bot gate
owns: sim/, tools/parity-dump.mjs, tests/
Port tools/js-ref (the JS sim) to GDScript bit-exactly per ARCHITECTURE §2; parity gate vs JS traces; botplay gate >= 80% per level.

## render-core | opus | p1 | code | 3D world, camera, Ned and main loop
owns: render/world_map.gd, render/camera_rig.gd, render/actor_view.gd, render/ned_view.gd, render/chars/ned_poses.gd, render/chars/rig.gd, render/shaders/, render/renderer.gd, scenes/
World mapping, chase camera, Ned GLB with procedural pose overlays, toon shader and rig base, snapshot -> scene sync, main loop and input, headless shot mode. (Orchestrator-owned.)

## cast | sonnet | p2 | art | Procedural toon cast
owns: render/chars/cast_heroes.gd, render/chars/cast_villains.gd, render/chars/cast_shoppers.gd, render/chars/cast_index.gd
Build every non-Ned character (ARCHITECTURE §5; looks from clubpharmacy ARCHITECTURE §5) on render/chars/rig.gd with the toon shader; all pose names.

## stages | sonnet | p2 | art | 13 warehouse stages and props
owns: render/stages/, render/props.gd
One stage builder per level id plus props, pickups and projectiles meshes (ARCHITECTURE §6).

## ui | sonnet | p2 | code | HUD, title, menus, dialogue
owns: ui/
HUD, title screen with level select, pause, dialogue box, banners, results (ARCHITECTURE §7), wired to snapshots and events.

## audio | sonnet | p3 | code | Audio port
owns: audio/, tools/render-audio.mjs
Pre-render clubpharmacy songs and SFX to OGG, play from sim events (ARCHITECTURE §8).

## qa | sonnet | p3 | qa | QA, shots and docs
owns: docs/, README.md, tools/shots.sh
Full-run QA on the build box: every level screenshotted with the bot playing, contact sheet, README with screenshots.
