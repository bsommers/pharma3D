# Mams Club 3D: Ned the Pharmacist

A 3D remake of [clubpharmacy](https://github.com/bsommers/clubpharmacy), the 2.5D browser beat-'em-up, in **Godot 4.7**.
The medicine shipment is missing: Ned the pharmacist fights through thirteen warehouse-club departments to get it back.

Gameplay is unchanged from the original: the same lane brawler with the same foes, bosses, waves and numbers. The simulation is a
GDScript port of the JavaScript game, checked against it frame by frame. What changes is the presentation: real 3D stages, a chase
camera, Ned as a rigged GLB model, and a procedural toon cast.

![Title screen](docs/screenshots/title.jpg)

| | |
|---|---|
| ![Christmas Tree Forest](docs/screenshots/l10-christmas-trees.jpg) | ![Loading Docks](docs/screenshots/l13-loading-docks.jpg) |
| *L10 Christmas Tree Forest* | *L13 Loading Docks* |
| ![The Food Court Cafe](docs/screenshots/l03-cafe.jpg) | ![Rotisserie Chicken Stand](docs/screenshots/l07-rotisserie.jpg) |
| *L03 The Food Court Cafe* | *L07 Rotisserie Chicken Stand* |

![The Pharmacy Counter](docs/screenshots/l01-pharmacy.jpg)
*L01 The Pharmacy Counter*

## Play

```sh
tools/install_godot.sh        # once: downloads Godot 4.7.2 into .tools/ (git-ignored)
tools/godot.sh --path .       # start the game
```

| Action | Keys |
|---|---|
| Move | Arrows / WASD |
| Attack (3-hit combo) | Z / J |
| Jump | X / K |
| Throw | C / L |
| Special | V / I |
| Assist | B / U |
| Pause | Esc / P |

Gamepads work too. Pick any department from **Levels** on the title screen; cleared departments and settings are saved.

### Departments

1. The Pharmacy Counter
2. Main Store Aisles
3. The Food Court Cafe
4. Tire Shop
5. Weekly Specials
6. Customer Service Desk
7. Rotisserie Chicken Stand
8. In-Store Bakery
9. Product Demo Alley
10. Christmas Tree Forest
11. Employee Breakrooms
12. The Bathrooms
13. Loading Docks

## How it is built

```
data/levels/   level JSON, copied verbatim from clubpharmacy
sim/           deterministic GDScript port of the JS simulation (no nodes, RefCounted only)
render/        3D view: stages, props, camera rig, Ned's GLB, procedural toon cast, toon + outline shaders
ui/            HUD, title menu, pause menu, settings
audio/         music and sound effects, pre-rendered to OGG from the original's procedural audio
scenes/        main scene: fixed 60 Hz loop, input, wiring
tests/         parity and botplay gates
tools/         Godot wrapper, screenshot script, JS reference sim, audio renderer
```

- **Sim parity.** The sim is a bit-exact port. `tools/parity-dump.mjs` records traces from the JS original (`tools/js-ref/`),
  and `tests/test_parity.gd` checks that the GDScript port produces the same snapshots.
- **Ned** is the rigged GLB in `assets/chars/ned/`. The model has walking, running and dance clips; every other move (combos,
  throws, hurt, knockdowns) is a procedural bone overlay driven by the same pose names and timings as the 2D game.
- **Everyone else** (36 characters, including the quadrupeds) is assembled at runtime from primitive meshes on a small joint rig,
  with a toon ramp and an inverted-hull outline.

[ARCHITECTURE.md](ARCHITECTURE.md) is the full spec.

## Tests

```sh
tools/godot.sh --headless --path . -s tests/run_all.gd                    # parity + botplay
tools/godot.sh --headless --path . -s tests/run_all.gd -- --only=parity   # one gate
```

- **Parity:** 78 traces match the JS sim.
- **Botplay:** the autopilot must clear each of the 13 departments on at least 80% of seeds 1 to 5. It currently clears all 13 on
  every seed.

### Headless screenshots

```sh
xvfb-run -a tools/godot.sh --rendering-driver opengl3 --path . -- \
  --level=l10-christmas-trees --seed=1 --bot --fast=4 --shot=out/l10.png --shot-at=22
tools/shots.sh out/shots          # every department
```

Other flags: `--autostart`, `--diff=easy|medium|hard|insane`, `--shot-every`, `--quit-after=<sec>`. With `--shot` and no `--level`, the
title screen is captured.

## Credits

An original parody: Mams Club and everyone in it are made up.
