#!/usr/bin/env node
// Pre-renders the clubpharmacy procedural WebAudio music and SFX to OGG Vorbis for the Godot port.
// Drives the ORIGINAL JS synthesis (src/audio + src/kits/audio-kit) inside headless Chrome with OfflineAudioContext,
// so the files sound like the live 2D game. Zero npm deps: a tiny local HTTP server serves the original sources and a
// render page; the page POSTs raw Float32 PCM back; Node writes WAV, encodes OGG with ffmpeg, and writes the manifest.
//
// usage: node tools/render-audio.mjs [--src ~/src/fun/clubpharmacy] [--chrome google-chrome] [--keep-wav]
// output: audio/music/<id>.ogg, audio/sfx/<name>.ogg, audio/manifest.json, audio/render_stats.json
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { spawn, spawnSync } from 'node:child_process';
import { fileURLToPath, pathToFileURL } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const arg = (k, d) => { const i = process.argv.indexOf(k); return i > 0 ? process.argv[i + 1] : d; };
const SRC = path.resolve(arg('--src', path.join(os.homedir(), 'src/fun/clubpharmacy')));
const CHROME = arg('--chrome', ['google-chrome', 'chromium', 'chromium-browser'].find((c) => spawnSync('which', [c]).status === 0));
const KEEP_WAV = process.argv.includes('--keep-wav');
const SR = 44100;
const MIN_SEG = 30;                 // seconds: short songs repeat whole passes until the loop segment is at least this long
const MUSIC_PREGAIN = 0.5;          // the original musicBus is vol.music * 0.5: bake the 0.5 so Godot music volume = setting
const OUT = path.join(ROOT, 'audio');
const WAV_DIR = fs.mkdtempSync(path.join(process.env.CLAUDE_CODE_TMPDIR || process.env.TMPDIR || os.tmpdir(), 'render-audio-'));

if (!fs.existsSync(path.join(SRC, 'src/audio/index.js'))) throw new Error('clubpharmacy sources not found at ' + SRC);
if (!CHROME) throw new Error('no Chrome/Chromium found (pass --chrome)');

// ---- event -> sfx rules (data form of the original EVENT_SFX; checked against it below) ----------------------------
const EVENTS = {
  hit: { key: 'heavy', cases: { true: 'punchHeavy' }, default: 'punchLight' },
  whiff: 'whiff', hurt: 'hurt', down: 'hurt', ko: 'ko', cure: 'cure', pickup: 'pickup', throw: 'throw', special: 'special',
  assist: { key: 'id', cases: { 'super-colby': 'colbyWhoosh', cujo: 'cujoBark', kujo: 'cujoBark' }, default: 'ringBeam' },
  jump: 'jump', land: 'land', go: 'go', boss: 'bossSting', win: 'winFanfare', lose: 'lose', 'life-lost': 'lose',
  break: { key: 'kind', cases: { glass: 'breakGlass', wood: 'breakWood' }, default: 'breakCardboard' },
  'level-start': 'ding', wave: 'ding',
};
const SILENT = { 'boss-down': 'music change only (back to level music)', dialogue: 'no sfx in the original (PA chime is a UI cue: sfx "chime")' };
const MUSIC_EVENTS = {
  'level-start': { from: ['music', 'levelId'] }, boss: { id: 'boss' }, 'boss-down': { id: '$level' }, win: { id: 'ending' }, lose: { id: null },
};

const { EVENT_SFX, SFX } = await import(pathToFileURL(path.join(SRC, 'src/audio/sfx.js')).href);
const { SONG_IDS, SONGS } = await import(pathToFileURL(path.join(SRC, 'src/audio/songs.js')).href);
const { LEVEL_IDS } = await import(pathToFileURL(path.join(SRC, 'src/core/defs.js')).href);
const { describeSong } = await import(pathToFileURL(path.join(SRC, 'src/kits/audio-kit/index.js')).href);

// Verify the data-form rules reproduce the original functions on the payloads that matter.
function ruleFor(rule, p) { if (typeof rule === 'string') return rule; const v = String(p?.[rule.key]); return rule.cases[v] ?? rule.default; }
const probes = [{}, { heavy: true }, { heavy: false }, { id: 'super-colby' }, { id: 'cujo' }, { id: 'kujo' }, { id: 'zap' }, { kind: 'glass' }, { kind: 'wood' }, { kind: 'cardboard' }];
for (const [ev, sfx] of Object.entries(EVENT_SFX)) for (const p of probes) {
  const want = typeof sfx === 'function' ? sfx(p) : sfx;
  if (ruleFor(EVENTS[ev], p) !== want) throw new Error(`event rule mismatch for ${ev} ${JSON.stringify(p)}: ${ruleFor(EVENTS[ev], p)} != ${want}`);
}
for (const ev of Object.keys(EVENTS)) if (!Object.hasOwn(EVENT_SFX, ev)) throw new Error('extra event rule ' + ev);

const jobs = [
  ...SONG_IDS.map((id) => ({ kind: 'music', name: id })),
  ...Object.keys(SFX).map((n) => ({ kind: 'sfx', name: n })),
  { kind: 'sfx', name: 'chime' },
];

// ---- render page --------------------------------------------------------------------------------------------------
const PAGE = `<!doctype html><meta charset=utf-8><body>render<script type=module>
import { scheduleSong, scheduleVoices, describeSfx, describeSong, voicesDuration } from '/src/kits/audio-kit/index.js';
import { SFX, SONGS, drumVoices } from '/src/audio/index.js';
const SR = ${SR}, MIN_SEG = ${MIN_SEG}, PRE = ${MUSIC_PREGAIN}, jobs = ${JSON.stringify(jobs)};
const CHIME = [{ src: 'sine', t: 0, dur: 0.5, gain: 0.35, att: 0.005, f: 784 }, { src: 'sine', t: 0.28, dur: 0.8, gain: 0.35, att: 0.005, f: 622 }];
async function music(id) {
  const song = SONGS[id], L = describeSong(song).length, k = Math.ceil(MIN_SEG / L);
  // k+1 passes back to back, keep the last k: their head carries the previous pass's tails, so the segment loops seamlessly
  const ctx = new OfflineAudioContext(1, Math.round((k + 1) * L * SR), SR), bus = ctx.createGain(); bus.gain.value = PRE; bus.connect(ctx.destination);
  for (let p = 0; p <= k; p++) { const t = p * L, pg = ctx.createGain(); pg.connect(bus); scheduleSong(ctx, pg, song, t); scheduleVoices(ctx, pg, drumVoices(song), t, { gain: 1 }); }
  const buf = await ctx.startRendering();
  return buf.getChannelData(0).slice(Math.round(L * SR));
}
async function sfx(name) {
  const voices = name === 'chime' ? CHIME : describeSfx(SFX, name);
  const ctx = new OfflineAudioContext(1, Math.ceil((voicesDuration(voices) + 0.06) * SR), SR);
  scheduleVoices(ctx, ctx.destination, voices, 0, { gain: 1 });
  return (await ctx.startRendering()).getChannelData(0);
}
try {
  for (const j of jobs) {
    const pcm = j.kind === 'music' ? await music(j.name) : await sfx(j.name);
    const r = await fetch('/out/' + j.kind + '/' + encodeURIComponent(j.name), { method: 'POST', body: pcm.buffer.slice(pcm.byteOffset, pcm.byteOffset + pcm.byteLength) });
    if (!r.ok) throw new Error('post failed ' + j.name);
  }
  await fetch('/done', { method: 'POST', body: 'ok' });
} catch (e) { await fetch('/done', { method: 'POST', body: 'error: ' + (e && e.stack || e) }); }
</script>`;

// ---- server ---------------------------------------------------------------------------------------------------------
const got = new Map();
let finish;
const finished = new Promise((r) => (finish = r));
const server = http.createServer((req, res) => {
  const url = new URL(req.url, 'http://x');
  if (req.method === 'POST') {
    const chunks = [];
    req.on('data', (c) => chunks.push(c));
    req.on('end', () => {
      const body = Buffer.concat(chunks);
      if (url.pathname === '/done') finish(body.toString());
      else { const [, , kind, name] = url.pathname.split('/'); got.set(`${kind}/${decodeURIComponent(name)}`, new Float32Array(body.buffer, body.byteOffset, body.byteLength / 4).slice()); }
      res.end('ok');
    });
    return;
  }
  if (url.pathname === '/render.html') { res.setHeader('content-type', 'text/html'); return res.end(PAGE); }
  if (url.pathname.startsWith('/src/')) {
    const f = path.resolve(SRC, '.' + url.pathname);
    if (!f.startsWith(path.join(SRC, 'src') + path.sep) || !fs.existsSync(f)) { res.statusCode = 404; return res.end(); }
    res.setHeader('content-type', 'text/javascript'); return res.end(fs.readFileSync(f));
  }
  res.statusCode = 404; res.end();
});
await new Promise((r) => server.listen(0, '127.0.0.1', r));
const port = server.address().port;
const profile = fs.mkdtempSync(path.join(WAV_DIR, 'chrome-'));
const chrome = spawn(CHROME, ['--headless=new', '--disable-gpu', '--no-first-run', '--no-default-browser-check', `--user-data-dir=${profile}`,
  '--remote-debugging-port=0', `http://127.0.0.1:${port}/render.html`], { stdio: ['ignore', 'ignore', 'pipe'] });
let chromeErr = '';
chrome.stderr.on('data', (d) => (chromeErr += d).length > 20000 && (chromeErr = chromeErr.slice(-10000)));
const timeout = setTimeout(() => finish('error: timeout'), 300000);
const status = await finished;
clearTimeout(timeout);
chrome.kill('SIGTERM');
server.close();
if (status !== 'ok') { console.error(status, '\n', chromeErr.slice(-2000)); process.exit(1); }

// ---- WAV + OGG + stats ----------------------------------------------------------------------------------------------
function wav(pcm) {
  const b = Buffer.alloc(44 + pcm.length * 2);
  b.write('RIFF', 0); b.writeUInt32LE(36 + pcm.length * 2, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
  b.writeUInt32LE(SR, 24); b.writeUInt32LE(SR * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(pcm.length * 2, 40);
  for (let i = 0; i < pcm.length; i++) b.writeInt16LE(Math.round(Math.max(-1, Math.min(1, pcm[i])) * 32767), 44 + i * 2);
  return b;
}
const db = (x) => (x > 0 ? +(20 * Math.log10(x)).toFixed(1) : -999);
const stats = {}, flags = [];
fs.mkdirSync(path.join(OUT, 'music'), { recursive: true }); fs.mkdirSync(path.join(OUT, 'sfx'), { recursive: true });
for (const j of jobs) {
  const key = `${j.kind}/${j.name}`, pcm = got.get(key);
  if (!pcm) throw new Error('missing render ' + key);
  let peak = 0, sq = 0, over = 0;
  for (const x of pcm) { const a = Math.abs(x); if (a > peak) peak = a; if (a >= 0.999) over++; sq += x * x; }
  const rms = Math.sqrt(sq / Math.max(1, pcm.length));
  stats[key] = { seconds: +(pcm.length / SR).toFixed(3), peak_db: db(peak), rms_db: db(rms), clipped_samples: over };
  if (peak < 0.01) flags.push(`${key}: near-silent (peak ${db(peak)} dB)`);
  if (over > 0) flags.push(`${key}: ${over} clipped samples`);
  const w = path.join(WAV_DIR, `${j.kind}-${j.name}.wav`), o = path.join(OUT, j.kind, `${j.name}.ogg`);
  fs.writeFileSync(w, wav(pcm));
  const r = spawnSync('ffmpeg', ['-hide_banner', '-loglevel', 'error', '-y', '-i', w, '-c:a', 'libvorbis', '-q:a', '5', o]);
  if (r.status !== 0) throw new Error('ffmpeg failed for ' + key + ': ' + r.stderr);
}

const music = {};
for (const id of SONG_IDS) {
  const T = describeSong(SONGS[id]), seg = got.get('music/' + id).length / SR;
  music[id] = { file: `res://audio/music/${id}.ogg`, bpm: T.bpm, bars: T.bars, passes: Math.round(seg / T.length), length: +seg.toFixed(4), loop: true, loop_begin: 0, loop_end: +seg.toFixed(4) };
}
const manifest = {
  generated_by: 'tools/render-audio.mjs (clubpharmacy WebAudio synthesis in headless Chrome OfflineAudioContext, flavor default)',
  sample_rate: SR, music_pregain: MUSIC_PREGAIN,
  music, level_music: Object.fromEntries([...LEVEL_IDS.map((l) => [l, l]), ['title', 'title'], ['boss', 'boss'], ['ending', 'ending']]),
  sfx: Object.fromEntries(jobs.filter((j) => j.kind === 'sfx').map((j) => [j.name, `res://audio/sfx/${j.name}.ogg`])),
  events: EVENTS, silent_events: SILENT, music_events: MUSIC_EVENTS,
};
fs.writeFileSync(path.join(OUT, 'manifest.json'), JSON.stringify(manifest, null, 1) + '\n');
fs.writeFileSync(path.join(OUT, 'render_stats.json'), JSON.stringify({ flags, stats }, null, 1) + '\n');
if (!KEEP_WAV) fs.rmSync(WAV_DIR, { recursive: true, force: true }); else console.log('wavs kept in', WAV_DIR);
console.log(`rendered ${SONG_IDS.length} songs + ${jobs.length - SONG_IDS.length} sfx; flags: ${flags.length ? '\n  ' + flags.join('\n  ') : 'none'}`);
