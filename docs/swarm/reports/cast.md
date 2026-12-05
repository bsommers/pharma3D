# cast report: procedural toon cast

## What I built
- `render/chars/cast_index.gd`: `ids()` (36 ids = clubpharmacy CHAR_IDS incl. a procedural `ned` fallback), `build(id)`,
  `build_variant(id, variant)`. Unknown/empty id -> grey placeholder CastRig (never null, never an error).
  Inner class `CastRig extends ToonRig` (no new class_name, so no class-cache refresh is needed) adds:
  `human(spec)` (body + face + hair from a spec dict: glasses, shades, moustache, beard, brows, ears, nose, gown, coat, belly...),
  `quad_body()` + own quadruped gait for every BipedPose name (walk trot, lunge bite, rear-up attack3, jump tuck, recoil,
  on-side lie for down/ko, sit for taunt/calm; lie/spin/bob via apply_body), `chain()` swaying tails/scarves/receipt/rope,
  `hunch`, `seated` (Pete on forklift), `cap()`, and the calm Rx bag.
- Calm bag: hidden white bag with a teal Rx label on `hand_r`. Its hand-local transform is solved once so that in the calm pose it
  sits upright against the chest (belly-aware); CastRig also pulls both arms in at chest height in calm so it reads as a hug.
  Quadrupeds carry it in the jaw. Visible only when pose == "calm".
- `cast_heroes.gd` (ned fallback, super-colby, cujo, kujo, tripper-dipper [+`hypnotised` spiral eyes], lady-melanie,
  sam-wilner, dumb-bunny), `cast_villains.gd` (pete [+`forklift`: Pete seated on a yellow forklift with mast/forks/guard],
  fox, waste-beast, toilet-hat, fencing-ferret, ferret-captain, parkway-raccoon, big-ringtail, rat-grunt),
  `cast_shoppers.gd` (13 regulars + 6 bosses from the 2D spec table: heights = px x 0.01 m, palettes copied).
- Silhouette props: shopping cart, sample trays, coupon fan, bulk pack on shoulder, Rx slip + watch, tissue box + scarf,
  crutch + leg cast, lug wrench, flour sack + toque, wreath + beanie, lunch box, blender + headset, pallet jack + hard hat,
  queue stanchion, hot-dog crown + soda sceptre, giant tray + tall hat, receipt whip, three frosted cake tiers + candle,
  stolen lunch bags + mask; plunger + toilet hat, foil + fencing mask, sabre + captain cap, traffic cone, gold chain, pipe +
  pot helmet, capes, tails. Original designs only (Colby's shield is a plain red disc with a "C" ring).

## Verification evidence
- Headless: every id + both variants + unknown id built, posed in all 16 pose names plus a bogus one, set_flash: no script errors.
  Part counts 34-42 per character (forklift variant 58 incl. vehicle); heights 0.92-2.6 m.
- rig_preview lineups for all 36 ids rendered on the build box (12 parallel). the build box then became unreachable (ssh "Invalid argument" for
  both v4 and -6), so those PNGs are still on the build box. The contact sheet and close-up strips were rendered locally:
  `out/cast/contact.png` (all ids + variants + placeholder, idle, side view), `out/cast/strips/*.png`, `out/cast/check*.png`.
  I reviewed the contact sheet plus close-ups of Colby, Cujo/Kujo, Pete, Pete-forklift, Fox, Waste Beast, the gang, Cake Colossus,
  Return Ranter, Coupon Clipper, Lady Melanie and hypnotised Tripper.

## Deviations
- Builders take a pre-made CastRig `build(r, id, variant) -> bool`, not a free function returning a rig.
- Bag for quadrupeds is on the jaw, not on hand_r. The human bag is on hand_r, as specified.
- Bunny body is 0.92 m. The ears bring it to about 1.12 m.

## Mistakes and fixes
- The first bag sat at face height, because the calm forearm points up. Fixed by solving its transform from the chest and pulling
  the arms in during calm.
- Capes stuck up past the shoulders, and the mastiff's box head read as a crate. Fixed with lower capes and a round head + capsule muzzle.
- Rat ears were edge-on in profile (invisible from the side camera). They are now discs facing sideways.

## Learnings
- The camera is side-on, so faces read only in profile. Noses, snouts, brims, glasses temples and props sticking forward or backward
  matter more than eyes.

## Requests (render-core)
1. GL Compatibility (opengl3) caps shader instance uniforms at 4096 items. ~250+ toon parts log
   "Too many instances using shader instance variables" (154 errors for a 10-rig lineup), and `flash` then does not work on
   those parts. A stage with ~10 actors x ~40 parts will hit this. Options: raise
   `rendering/limits/global_shader_variables/buffer_size` (Forward+), or drive flash per rig with a duplicated material / a
   per-rig uniform instead of an instance uniform.
2. With the shadowed DirectionalLight in rig_preview, toon colours wash out badly (skin turns white, #e8963c orange turns yellow).
   The unshadowed contact sheet shows the true palettes. Please check the toon light() ramp and shadow energy in the game env.
3. rig_preview ignores `root.size` under xvfb (output is 1280x720), so the 10-pose lineup is clipped at both ends.
4. actor_view: `variant` should go to `CastIndex.build_variant(id, variant)`. The forklift is grounded on the rig root, not on
   body, so it does not roll with lie/spin.
