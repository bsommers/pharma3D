# ui report

## What I built
- `ui/hud.gd` `class_name Hud extends CanvasLayer`: `update(snap, dt)`, `on_event(type, payload)`, `reset()`, plus `set_level(meta, is_last)` (auto-looked-up from `snap.levelId` if never called), `show_pa(text, pete)`, `screen_state()` -> playing|clear|gameover|ending. Faithful port of clubpharmacy `src/ui/hud.js` (same 1280x720 coordinates, colours, sizes): Ned portrait + HP bar + lives + RX bags with refill outline + assist meter with ally face, score panel, combo pop, boss plate, pulsing GO arrow, title card, banner, PA slide-down, dialogue box with portrait/name/typewriter, STAGE CLEAR / GAME OVER overlays (TIME/KOs/CURES/SCORE + tip/quip), final ending card. ENDING/TIPS/QUIPS copied from `src/story/dialogue.js`.
- `ui/title_menu.gd` `class_name TitleMenu` (signals `start_level(level_id)`, `quit`): views main / levels / controls / options / confirm-quit. Main shows **Continue: <next uncleared>** once anything is cleared, else Play. Level select: Continue button on top, 2-column grid of the 13 levels (number, title, subtitle; CLEARED / NEXT tags). Store-at-night backdrop (`show_backdrop=false` to sit over a live 3D scene).
- `ui/pause_menu.gd` `class_name PauseMenu` (signals `resumed`, `restart`, `quit_to_title`): PAUSED · Resume · Restart · Controls · Options · Exit to Main Menu (confirm). PROCESS_MODE_ALWAYS, pauses the tree by default; Esc/P on main resumes.
- Shared: `ui/menu_base.gd` (MenuBase: view rebuild, focus, ui_cancel, Controls + Options views, `settings_changed` signal), `ui/ui_style.gd` (UiStyle: palette, fonts, code-built menu Theme), `ui/ui_settings.gd` (UiSettings: user://settings.json `{difficulty, mute, master, sfx, music, cleared[], best{}}`, `mark_cleared`, `next_uncleared`, `level_list`, `sim_difficulty`), `ui/portrait.gd` (UiPortrait: procedural toon busts per cast id).
- `ui/_preview/preview.tscn` (+ .gd) screenshot harness, `ui/_preview/check_ui.gd` headless logic checks.

## Verification evidence
- `tools/godot.sh --headless --path . -s res://ui/_preview/check_ui.gd` -> `check_ui: 0 failure(s)` (13 levels, persistence, continue logic, difficulty cycling, signals, pause resume, HUD helpers/states).
- All 9 preview modes run with no script errors (warnings-as-errors on). PNGs rendered with xvfb + opengl3 and inspected: hud, levels, title, dialogue+title card, stage clear, options. All read correctly, no overlaps beyond those in the original layout.
- the build box was unreachable (ssh "Invalid argument", plain and -6), so renders and checks ran locally under xvfb-run.

## Deviations
- Portraits are procedural busts (the 3D port has no 2D char art to crop).
- Difficulty options are easy/normal/hard as briefed; the sim uses easy/medium/hard/insane, so use `UiSettings.sim_difficulty(s)` (normal -> medium) when creating the game.
- All levels are selectable (no lock); progress shows as CLEARED/NEXT tags and the Continue button.
- HUD is passive: it never reads input. Main handles ENTER/ESC on clear/gameover/ending.
- No Top Scores view (best score per level is stored in settings.best for later).

## Mistakes and fixes
- `round()`/`floor()` return Variant -> warnings-as-errors; switched to roundf/floorf/absi.
- A helper named `_set` overrode Object._set; renamed `_put_setting`.

## Learnings
- Project treats GDScript warnings as errors; always use typed math builtins (roundf, floorf).

## Requests
- main (scenes/main.gd): instance Hud/TitleMenu/PauseMenu; feed `hud.update(snap, dt)` each frame and every drained event to `hud.on_event`; call `hud.reset()` on level start; on win call `UiSettings.mark_cleared(levelId, score)`; create the game with `diff = UiSettings.sim_difficulty(UiSettings.load_settings())`; on `TitleMenu.quit` call `get_tree().quit()`; pause key -> `pause_menu.open()`.
- audio: listen to `settings_changed` (mute/master/sfx/music, 0..1).
