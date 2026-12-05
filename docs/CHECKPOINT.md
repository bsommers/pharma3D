# Checkpoint — pharma3D (Godot 4.7.2 3D remake of ~/src/fun/clubpharmacy)

## Decisions (user, 2026-12-04)
- Same lane-brawler sim (GDScript port, parity with JS), Godot 4, procedural toon cast + Ned GLB (assets/chars/ned/ned_animated.glb: Mixamo rig, clips Walking/Running/All_Night_Dance only; other poses = procedural bone overlays).
- Tracker: gantt-swarm-tracker (sound studio) on http://127.0.0.1:4791/ (`node ~/src/gantt-swarm-tracker/bin/serve.mjs --root . --port 4791`). Stock 4790 tracker stopped.
- Backfill: vendored gantt tracker into all ~/src/fun games + game-factory template, via worktrees, branch chore/gantt-tracker + PR (not merged).
- Offload heavy runs (tests, botplay, shots via xvfb + opengl3) to the build box; the build box has Godot at ~/src/fun/pharma3D/.tools/godot/.

## Done
- sim: GDScript port, parity 78/78 vs JS, botplay 13/13 x 5 seeds (`tools/godot.sh --headless --path . -s tests/run_all.gd`).
- stages: 13 stages + props (render/stages, render/props.gd). ui: Hud/TitleMenu/PauseMenu (ui/).
- render-core: BipedPose, ToonRig, toon/outline shaders, NedView + NedPoseModifier (GLB verified in all poses), ActorView, Renderer3D, CameraRig, scenes/main.{tscn,gd} (bot shot mode works).
- tracker: gantt-swarm-tracker#2 merged (token panel, media galleries, WAV waveforms, symlinked out/dist). All 17 PRs merged incl. game-factory#17 (c2dfdff: scaffolders copy swarm/{bin,dashboard,lib}). Local clones NOT pulled (dirty): cheesemageddon, colbdysseus, pawedracer, pawgger2. pharma3D tracker: `TRACKER_ROOT=$PWD TRACKER_PORT=4791 node tools/swarm-tracker/dashboard/server.mjs`.
- cast (36 chars + variants), audio (16 songs, 28 SFX, AudioDirector wired). L10 outdoor lighting fixed. 13-level bot shots: out/shots13/.
- GLB lives at assets/chars/ned/ned_animated.glb (was misplaced at root; fixed).

## In flight
- nothing. 2026-12-05: pushed to github.com/bsommers/pharma3D (public, branch master; push as gh account bsommers, then switch back). README + docs/screenshots/ committed (4989936).

## Next (optional, none requested)
1. Listen-test audio; collect the user's playtest feedback.
2. More README shots with enemies on screen (L01/L03/L07 caught between waves).
3. Pull the 4 dirty game clones (cheesemageddon, colbdysseus, pawedracer, pawgger2) once their local work is sorted.
