// Wins a quest fight in a real browser and kills the whole browser the moment the K.O. card is up (Vig on #34, Dec 23).
//   Export "Web" from a copy whose exclude_filter leaves tools/ in, then:
//   CHROME=/path/to/chromium node tools/web_save_check.mjs kill DIR      killed on the K.O. card: the win has to be in the browser's storage
//   CHROME=...               node tools/web_save_check.mjs slow DIR      the same, with a browser that takes 3 s longer to put a file away
//   CHROME=...               node tools/web_save_check.mjs cook DIR      a cook-off lost on the cooking, slow, killed on its first page
//   CHROME=...               node tools/web_save_check.mjs late DIR      14 s longer: he's told and held, and the K.O. card comes by itself once it's in
//   CHROME=...               node tools/web_save_check.mjs stalled DIR   storage that never answers: held, told, and only GO ON ANYWAY gets him the card
//   CHROME=...               node tools/web_save_check.mjs again DIR     he goes on without one win being kept, then wins again: the second is held too, and kept once
// THROTTLE=8 runs the page at an eighth of this machine's speed.
// Needs playwright (npm i playwright, outside the repo). Prints WEB SAVE PASS or what went wrong. DIR is the export.
import { createRequire } from 'module';
import { execFileSync } from 'child_process';
import http from 'http';
import fs from 'fs';
import path from 'path';
const { chromium } = createRequire((process.env.NODE_TOOLS || process.cwd()) + '/')('playwright');

const [, , what, dir] = process.argv;
const profile = fs.mkdtempSync('/tmp/wrr_web_save_'), bad = [];
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' };
const server = http.createServer((q, r) => {
  const name = path.basename(new URL(q.url, 'http://x').pathname), file = path.join(dir, name);
  if (!fs.existsSync(file)) return r.writeHead(404).end();
  r.writeHead(200, { 'Content-Type': types[path.extname(name)] || 'application/octet-stream', 'Cross-Origin-Opener-Policy': 'same-origin', 'Cross-Origin-Embedder-Policy': 'require-corp' });
  if (name !== 'index.html') return fs.createReadStream(file).pipe(r);
  const args = q.url.includes('play') ? '[]' : '["--","--autoplay","--segments=' + ({ cook: 'web_cook', again: 'web_again' }[what] || 'web_kill') + '"]';
  r.end(fs.readFileSync(file, 'utf8').replace('"args":[]', `"args":${args}`));
});
await new Promise((r) => server.listen(0, r));
const url = `http://localhost:${server.address().port}`;
const nap = (ms) => new Promise((r) => setTimeout(r, ms));
let c, p, lines;
const open = async (page) => {
  c = await chromium.launchPersistentContext(profile, { executablePath: process.env.CHROME, viewport: { width: 480, height: 222 }, hasTouch: true, args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  p = c.pages()[0];
  lines = [];
  p.on('console', (m) => { lines.push([Date.now(), m.text()]); if (/SCRIPT ERROR|Failed to save/.test(m.text())) bad.push(m.text().slice(0, 200)); });
  await p.addInitScript((late) => {  // Godot lists what the browser holds, then copies. A slow phone sits between the two.
    const cursor = IDBIndex.prototype.openKeyCursor;
    IDBIndex.prototype.openKeyCursor = function (...a) {
      const q = cursor.apply(this, a), out = {};
      q.onsuccess = (e) => { if (e.target.result || !window.wrrSlow) out.onsuccess(e); else setTimeout(() => out.onsuccess({ target: { result: null } }), window.wrrLate || late); };
      q.onerror = (e) => out.onerror && out.onerror(e);
      return out;
    };
  }, what === 'late' ? 14000 : 3000);
  if (process.env.THROTTLE) await (await c.newCDPSession(p)).send('Emulation.setCPUThrottlingRate', { rate: Number(process.env.THROTTLE) });
  await p.goto(url + page);
};
const said = async (re, ms) => { for (const t = Date.now(); Date.now() - t < ms; await nap(4)) { const l = lines.find((x) => re.test(x[1])); if (l) return l; } bad.push(`never said ${re}`); return [0, '']; };
const kill = async () => {
  try { execFileSync('pkill', ['-9', '-f', profile]); } catch (e) { /* it was already gone */ }
  await nap(1000);
  for (const f of ['SingletonLock', 'SingletonCookie', 'SingletonSocket']) fs.rmSync(`${profile}/${f}`, { force: true });
};
const PLAYED = 'autoplay_save.json', MINE = 'wrr_save.json';

await open('/index.html');
await said(/^WEB FIGHT/, process.env.THROTTLE ? 600000 : 100000);
if (what === 'stalled') await p.evaluate(() => { IDBFactory.prototype.open = () => ({}); });
if (['slow', 'cook', 'late'].includes(what)) await p.evaluate(() => { window.wrrSlow = true; });
if (what === 'again') {
  await p.evaluate(() => { window.wrrSlow = true; window.wrrLate = 45000; });
  const first = await said(/^WEB FIRST KO/, 90000);
  if (!lines.some((x) => /^WEB HELD/.test(x[1]))) bad.push('the first win was never held');
  await p.evaluate(() => { window.wrrLate = 6000; });
  lines = lines.filter((x) => x[0] > first[0]);
  await said(/^WEB FIGHT/, 100000);
}
const ended = await said(/Street fight won|Cook-off lost/, 60000);
const ko = await said(/^WEB KO/, 60000);
const held = lines.find((x) => /^WEB HELD/.test(x[1]));
console.log(`K.O. card ${ko[0] - ended[0]} ms after the fight ended${held ? `, told ${held[0] - ended[0]} ms after it` : ''}`);
if (['late', 'stalled', 'again'].includes(what) && !(held && held[0] < ko[0])) bad.push('it never held him back and told him');
if (what !== 'stalled') {
  await kill();
  console.log(`killed ${Date.now() - ko[0] - 1000} ms after the card`);
  await open('/index.icon.png');
  // What the browser itself kept. The same file then stands in as the player's own save, for a real CONTINUE.
  const kept = await p.evaluate(([from, to]) => new Promise((done) => {
    const o = indexedDB.open('/userfs');
    o.onsuccess = () => {
      const t = o.result.transaction('FILE_DATA', 'readwrite').objectStore('FILE_DATA');
      t.getAllKeys().onsuccess = (e) => {
        const key = e.target.result.find((k) => k.endsWith('/' + from));
        if (!key) return done(null);
        t.get(key).onsuccess = (g) => { t.put(g.target.result, key.replace(from, to)).onsuccess = () => done(new TextDecoder().decode(g.target.result.contents)); };
      };
    };
  }), [PLAYED, MINE]);
  if (what === 'cook') {
    const r = ((kept ? JSON.parse(kept) : {}).quest_state || {}).the_rival || {};
    console.log(`kept: step ${r.step}, next day ${r.next_day}`);
    if (r.step !== 1 || r.next_day !== 7) bad.push('the lost cook-off is not in the browser storage');
  } else {
  const s = kept ? JSON.parse(kept) : {}, q = (s.quest_state || {}).coupon_wars || {};
  console.log(`kept: step ${q.step}, next day ${q.next_day}, Strength ${s.strength}, jar ${s.fund}, fights won ${s.fights_won}, ${s.slot}`);
  if (q.step !== 1 || q.next_day !== 8 || s.strength !== 1 || s.fund !== 102 || s.fights_won !== 1) bad.push('the win is not in the browser storage');
  }
  await p.goto(url + '/index.html?play');
  await said(/Screen: title/, 60000);
  await nap(4000);
  await p.screenshot({ path: '/tmp/web_save_title.png', timeout: 60000 });
  for (let i = 0; i < 8 && !lines.some((x) => /Loaded save/.test(x[1])); i++) { await p.touchscreen.tap(...(process.env.TAP || '140,158').split(',').map(Number)); await nap(2500); }
  await said(/Loaded save: day 6, night/, 5000);
  await nap(6000);
  await p.screenshot({ path: '/tmp/web_save_cold.png', timeout: 60000 });
} else {
  await nap(1500);
  await p.screenshot({ path: '/tmp/web_save_stalled.png', timeout: 60000 });
  const words = await said(/^WEB SAID/, 5000);
  console.log(words[1]);
  if (!/Not saved yet/.test(words[1])) bad.push('it never said the save might not be kept');
  if (held && ko[0] - held[0] < 14000) bad.push('the card came before he said go on');
}
await kill();
server.close();
fs.rmSync(profile, { recursive: true, force: true });
console.log(bad.length ? 'WEB SAVE FAIL: ' + bad.join(' | ') : 'WEB SAVE PASS');
process.exit(bad.length ? 1 : 0);
