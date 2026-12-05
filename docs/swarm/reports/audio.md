# audio: Audio port report

## What I built
- `tools/render-audio.mjs` (zero npm deps): a local HTTP server serves the original clubpharmacy `src/` read-only plus a render page; headless Chrome runs the ORIGINAL `scheduleSong` + `drumVoices` + `scheduleVoices` (flavor `default`) in an `OfflineAudioContext` (44.1 kHz mono), POSTs Float32 PCM back; Node writes WAV, encodes OGG Vorbis (ffmpeg libvorbis q5), writes `audio/manifest.json` and `audio/render_stats.json`. Re-run: `node tools/render-audio.mjs [--src <clubpharmacy>] [--keep-wav]` (~80 s).
- Output: 16 songs `audio/music/<id>.ogg` (13 levels + boss, title, ending), 28 SFX `audio/sfx/<name>.ogg` (all SFX recipes incl. DEFAULT_SFX blip/splash, plus the PA `chime`).
- Seamless loops: render k+1 passes back to back and keep the last k, so the head carries the previous pass's release tails. Songs shorter than 30 s use 2 passes (l04, l05, l09, l10, l13), so every segment is 30.0-58.2 s. Music is pre-scaled by 0.5 (the original musicBus factor), so the Godot music volume equals the setting.
- `manifest.json`: `music` (file, bpm, bars, passes, length, loop_begin/loop_end), `level_music`, `sfx`, `events` (event -> sfx, payload rules for hit.heavy / assist.id / break.kind), `silent_events`, `music_events`. The tool checks the data rules against the original `EVENT_SFX` functions on probe payloads and stops on any mismatch.
- `audio/audio_director.gd` (`class_name AudioDirector extends Node`): `set_music(id)` (0.6 s crossfade between two players, loops, accepts music or level ids, "" fades out), `on_event(type, payload)` (music switches as in the original: level-start -> payload.music or levelId, boss -> boss, boss-down -> level music, win -> ending, lose -> stop; then the mapped SFX), `play_sfx(name)` (8 pooled players, 45 ms same-name throttle, at most 3 copies of one SFX, the original's 0.9-1.1 gain jitter), `apply_settings(s)` (mute/master/sfx/music, as in ui_settings.gd), `stop_all()`. PROCESS_MODE_ALWAYS. Loads the imported resource, or falls back to `AudioStreamOggVorbis.load_from_file`.
- `audio/_test/test_audio.gd`: the gate.

## Verification evidence
- `tools/godot.sh --headless --path . -s audio/_test/test_audio.gd` -> `streams ok: 44 (music 16, sfx 28)`, `RESULT: PASS`, exit 0, with no leak warnings. Checks: every stream loads and has length > 0; each music length matches the manifest within 0.05 s and is 30-90 s; all 13 levels + title have music; every `sim/defs.gd` EVENTS entry is mapped, music-only, or listed as silent; every mapped sfx exists; payload rules; the music flow through the events; the looping flag; throttle, mute, and set_music before the node enters the tree.
- Run on the build box (pass) first. the build box then went unreachable ("Invalid argument" with both plain ssh and -6), so the final runs were local (pass).
- Levels (WAV stats from the tool; OGG volumedetect agrees): music peak -0.5 to -8.3 dBFS, RMS -21.2 to -23.9 dB; SFX peak -3.1 to -25.8 dBFS. No silent or clipping files (0 clipped samples; tool flags: none). Quietest by design: whiff (-25.8 pk), couponFlutter (-24.6 pk). Hottest: boss, l04, and l11 music near -0.5 dB peak (no clipped samples; OGG boss -1.1 dB).
- Loop seam: the jump between the last and first sample of every song is below the largest sample-to-sample step inside that song (for example l13 0.013, l04 0.244 vs 0.257). This is a numbers check only; nobody has listened to the loops.

## Deviations
- Silent events: `dialogue` (no sfx in the original; the PA chime came from ui/pa.js, so it is available as `play_sfx("chime")`) and `boss-down` (music only).
- The original live player schedules drums via drumVoices; that is what I rendered (not the kit's PCM `renderSong`), so the files match the live game.

## Mistakes and fixes
- The first test ran in `_init`, before the tree existed, which raised "Playback ... not inside the scene tree". I moved it to `_initialize` + `await`. The director now defers set_music playback to `_ready` and drops SFX outside the tree.
- Leak warnings at exit came from active playbacks on the dummy driver. The test now frees the director and waits 5 frames before quitting.
- The first local `--import` crashed mid-scan (6 of 44 files imported); the second run imported everything.

## Learnings
- An OfflineAudioContext in headless Chrome with a POST-back server is a reliable zero-dependency way to bake WebAudio output.

## Requests
- render-core (scenes/main.gd), suggested wiring:
  - `_ready`: `audio = AudioDirector.new(); add_child(audio); audio.apply_settings(UiSettings.load_settings())`
  - in the drain loop (`for ev in game.drain_events():`): `audio.on_event(ev[0], ev[1])`. This also handles level, boss, ending, and stop music.
  - `_to_title()`: `audio.set_music("title")`
  - menus' `settings_changed(settings)` signal: `audio.apply_settings(settings)`
  - optional: `audio.play_sfx("chime")` for the PA/dialogue banner and `audio.play_sfx("blip")` for menu moves.
- The test runner owner may add `audio/_test/test_audio.gd` to tests/run_all.gd (`--only=audio`).
