# stages report: 13 warehouse stages, props, pickups and projectiles

## What I built
- `render/stages/_common.gd`: shared helpers. `Builder` batches every primitive (box, cyl, cone, sphere, torus, hex) into one
  `MultiMeshInstance3D` per (shape, material kind) with per-instance colours, so a whole stage is about 20 to 30 batches.
  Material kinds: `flat` (toon diffuse/specular StandardMaterial3D), `ceil` (flat, no shadow), `glow` (unshaded), `glass` (alpha),
  `metal`. It also has `label()`/`board()`/`hang_sign()` (Label3D, facing +Z), `shell()` (floor, tile/concrete lines, safety lines,
  back wall, steel racking with cartons and `skip` spans, ceiling lights and trusses, hanging department signs, foreground
  pillars), `racking()`, `pillars()`, `stanchions()`, `flatbed()`, `spans_every()`.
- `render/stages/<level-id>.gd` x13: `static func build(length_px: float) -> Node3D`. Each uses the world mapping X = x*0.01 with
  geometry from X -14 to L+14 m, floor Z 0..6, dressing at Z < 0.6, and pillars at Z 7.2. The department dressing follows
  clubpharmacy §6: pharmacy counters with PICK UP / DROP OFF and Rx bins; main-store TV wall and paper towers; cafe DOG HOUSE
  counter, soda fountain and awnings; tire bays with lifts and tire racks; specials pool floats, gnomes and $1 bins; service desk
  with NOW SERVING; rotisserie ovens and hot case; bakery ovens, cake cases and flour; demo booths with banners; the outdoor night
  tree lot (sky, facade, string lights, snow, fence; meta `outdoor` and `sky`); break-room lockers, vending and tables; tiled
  bathrooms with stalls and sinks; loading docks with trailers and chevrons, and Pete's MAMS RX EXPRESS truck at the lane end.
- `render/stages/index.gd`: `static func build(level_id, length_px) -> Node3D`. It loads each stage script lazily and falls back to
  l02 for an unknown id. It also has `ids()` and `update_foreground(stage, cam_pos, focus, low=0.28, dt)`, which fades the
  pillars (group `stage_foreground`) that sit on the camera-to-player line.
  Root metas: `level_id`, `length_m`, `palette`, `outdoor`, `sky` (outdoor only).
- `render/props.gd`: `prop(kind, broken=false)`, `pickup(kind)`, `projectile(kind)` for every kind in the defs.js lists (the
  `PROP_KINDS`/`PICKUP_KINDS`/`PROJECTILE_KINDS` constants match `sim/defs.gd`), plus `PROP_SIZE` (2D w/h in m).
  Props stand on the origin facing +X, pickups rest just above it, and projectiles are centred on it.
- `render/stages/_preview/preview.gd`: a SceneTree script that renders each stage (and `--props`) to PNG with a game-like camera
  (Z 15, Y 2.2, 38 deg FOV, -8 deg pitch) and prints draw calls and build time.
  Usage: `godot --path . --resolution 1280x720 -s render/stages/_preview/preview.gd -- [--only=ids] [--at=0.25] [--props] [--out=dir]`.

## Verification evidence
- All scripts pass `--check-only`. All 13 stages and the props sheet render with no script errors (opengl3, xvfb):
  draw calls per frame are l01 27, l02 19, l03 25, l04 22, l05 29, l06 24, l07 29, l08 28, l09 25, l10 33, l11 21, l12 23,
  l13 22 (budget 400). Build time is 5 to 15 ms per stage. The props sheet has 191 draw calls for all 35 items at once, which is
  about 5 per item.
- PNGs are in `render/stages/_preview/out/`. I looked at all 13 stages and the props sheet. The palettes match the 2D originals,
  the signs are readable, and there are no real brands.
- The first renders ran on the build box. The final full run was local (xvfb + opengl3) because the build box SSH connection
  dropped intermittently.

## Deviations
- No lights or environment in stages (left to render-core); stages only carry `palette`/`sky` metas. Preview adds its own sun/ambient.
- Foreground pillars are individual MeshInstance3Ds with their own alpha materials (not batched) so they can fade.
- Glass/glow batches cast no shadows.

## Mistakes and fixes
- `sign()` clashed with the GDScript builtin `sign`, so it is now `Builder.board()`.
- Colours were washed out because per-instance MultiMesh colours bypass `vertex_color_is_srgb`. The fix converts colours to
  linear in `Builder.add()`.
- Truss and light-housing shadows striped the floor diagonally, so they now use the `ceil` kind (no shadow).
- `var h := b.rf()` failed type inference on the untyped builder, so the variable is now declared with an explicit type.

## Learnings
- MultiMesh with `use_colors` and a vertex-colour material turns a full aisle into one draw call per shape.
- With the camera at Y 2.2 and Z 15 pitched about 8 deg, only about Y 0..4.7 m of the back wall is visible. Signs at Y 3..4.1
  read well, and anything above about 5 m is only seen in dolly or boss shots.

## Requests
- render-core: call `index.build(level_id, length)` once per level, and call `index.update_foreground(stage, cam.global_position,
  player_world_pos)` each frame. Use the `sky` meta as the background for outdoor l10. Hit flash on props can use
  `material_overlay` on the prop's MultiMeshInstance3D children. Props are hidden or replaced with `prop(kind, true)` on `break`.
- render-core: the preview lighting (sun 0.45 and ambient 0.45 with a toon diffuse) looks right. A brighter sun clips light palettes.
