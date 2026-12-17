// WRR #245 exact-artifact play: fresh save, no shortcuts, high contrast, normal drag at the dish pit,
// deliberate mistakes, mid-station reloads, repeated reloads after pay, evening, bed, morning, Replay.
// Real CDP touches only. The save is read from the game's own localStorage mirror (read-only evidence).
const { chromium } = require('playwright'); const fs = require('fs');
const [,, url, out, routeFile] = process.argv; const route = JSON.parse(fs.readFileSync(routeFile));
const K = 390/540; const sleep = ms => new Promise(r => setTimeout(r, ms)); const S = v => v / K; // screen px -> canvas units
const BUDGET = { prep: 20, grill: 75, fryer: 75, salad: 12, pass: 12 };
const log = (...a) => { const s = a.join(' '); console.log(s); fs.appendFileSync(`${out}/log.txt`, s + '\n'); };
(async () => {
  const browser = await chromium.launch({ args: ['--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist'] });
  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true });
  const page = await ctx.newPage(); const cdp = await ctx.newCDPSession(page);
  const errors = []; page.on('pageerror', e => errors.push(String(e))); page.on('console', m => { if (/SCRIPT ERROR|ERROR:/.test(m.text())) errors.push(m.text()); });
  let n = 0; const shot = async name => { await page.screenshot({ path: `${out}/${String(++n).padStart(2,'0')}-${name}.png` }); log('shot', name); };
  const t = (type, x, y, id = 1) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: type === 'touchEnd' ? [] : [{ x: x*K, y: y*K, id }] });
  const tap = async (x, y) => { await t('touchStart', x, y, 2); await sleep(90); await t('touchEnd', x, y, 2); await sleep(350); };
  const save = async () => page.evaluate(() => { try { return JSON.parse(localStorage.getItem('wrr_full_day:user://full_day_preview.json') || '{}'); } catch (e) { return {}; } });
  const saveLine = async tag => { const s = await save(); const h = s.history || [];
    log(`SAVE ${tag}: actions=${h.map(a => a.id || a.action || JSON.stringify(a)).join(',')} closes=${h.filter(a => (a.id || a.action || a) === 'close').length} open=${s.open||''} marks=${JSON.stringify(s.marks||{})} racked=${s.wash_racked||0} results=${JSON.stringify(s.results||{})} finished=${s.finished}`); return s; };
  const contrastOn = async () => { await tap(253, 148); await sleep(1200); await tap(270, 687); await sleep(800); await shot('settings-contrast-high'); await tap(270, 527); await sleep(1200); };
  const reload = async tag => { await page.reload(); await sleep(25000); await shot(`reload-${tag}-standard`); await contrastOn(); await shot(`reload-${tag}-hc`); await saveLine(`after reload ${tag}`); };
  const ox = 80, oy = 1169 - 80;
  const promptVisible = async () => { const b64 = (await page.screenshot({ clip: { x: 215, y: 768, width: 160, height: 6 } })).toString('base64');
    return page.evaluate(async b64 => { const img = new Image(); img.src = 'data:image/png;base64,' + b64; await img.decode(); const c = document.createElement('canvas'); c.width = img.width; c.height = img.height; const g = c.getContext('2d'); g.drawImage(img, 0, 0);
      const d = g.getImageData(0, 3, img.width, 1).data; let gold = 0, w = 0, k = 0; for (let i = 0; i < d.length; i += 40) { k++; if (Math.abs(d[i]-176) < 40 && Math.abs(d[i+1]-138) < 40 && Math.abs(d[i+2]-79) < 40) gold++; if (d[i] > 235 && d[i+1] > 235 && d[i+2] > 235) w++; }
      return gold > k * 0.7 || w > k * 0.7; }, b64); }; // high contrast draws the prompt border white
  const arrowCentre = async () => { const b64 = (await page.screenshot({ clip: { x: 0, y: 150, width: 390, height: 480 } })).toString('base64');
    return page.evaluate(async b64 => { const img = new Image(); img.src = 'data:image/png;base64,' + b64; await img.decode(); const c = document.createElement('canvas'); c.width = img.width; c.height = img.height; const g = c.getContext('2d'); g.drawImage(img, 0, 0);
      const d = g.getImageData(0, 0, img.width, img.height).data; let sx = 0, sy = 0, k = 0; for (let y = 0; y < img.height; y += 2) for (let x = 0; x < img.width; x += 2) { const i = (y * img.width + x) * 4; if (Math.abs(d[i]-242) <= 3 && Math.abs(d[i+1]-210) <= 3 && Math.abs(d[i+2]-140) <= 3) { sx += x; sy += y; k++; } }
      return k > 20 ? [sx / k, sy / k + 150 + 45] : null; }, b64); };
  const pulse = async (dx, dz, ms) => { await t('touchStart', ox, oy); await sleep(40); await t('touchMove', ox + dx*58, oy + dz*58); await sleep(ms); await t('touchEnd', ox, oy); await sleep(250); };
  const tapWalk = async () => { for (let a = 0; a < 3; a++) { const g = await arrowCentre(); if (!g) return false; await t('touchStart', g[0]/K, (g[1]-45)/K, 2); await sleep(90); await t('touchEnd', 0, 0, 2);
      const end = Date.now() + 45000; while (Date.now() < end) { await sleep(700); if (await promptVisible()) return true; } } return false; };
  const walk = async moves => { // tap-to-walk on the gold arrow first; then joystick replay, steering and a square search
    if (await promptVisible()) return 'already';
    if (await tapWalk()) return 'tap-to-walk';
    if (moves.length) { await t('touchStart', ox, oy); await sleep(40); for (const [dx, dz, f] of moves) { await t('touchMove', ox + dx*58, oy + dz*58); await sleep(f * 1000/60); if (f >= 8 && await promptVisible()) break; } await t('touchEnd', ox, oy); await sleep(500); }
    if (await promptVisible()) return 'joystick replay';
    for (let i = 0; i < 30; i++) { const g = await arrowCentre(); if (!g) break; const dx = g[0]-190, dy = g[1]-440, L = Math.hypot(dx, dy); if (L < 1) break; await pulse(dx/L, dy/L, L > 120 ? 300 : 150); if (await promptVisible()) return 'joystick toward arrow'; }
    const dirs = [[0,-1],[1,0],[0,1],[-1,0]]; let len = 1, k = 0;
    for (let ring = 0; ring < 7; ring++) for (let side = 0; side < 2; side++) { const [dx, dz] = dirs[k++ % 4]; for (let i = 0; i < len; i++) { await pulse(dx, dz, 160); if (await promptVisible()) return 'joystick search'; } if (side) len++; }
    return 'NOT REACHED'; };
  const drag = async (pts, holdEnd = 200) => { await t('touchStart', S(pts[0][0]), S(pts[0][1]), 3); await sleep(60);
    for (let i = 1; i < pts.length; i++) { const [a, b] = [pts[i-1], pts[i]]; for (let s = 1; s <= 6; s++) { await t('touchMove', S(a[0] + (b[0]-a[0])*s/6), S(a[1] + (b[1]-a[1])*s/6), 3); await sleep(25); } }
    await sleep(holdEnd); await t('touchEnd', 0, 0, 3); await sleep(400); };
  const PL = [107, 424], STREAM = 283, RACK = [195, 690];
  const plateAt = async () => { const b64 = (await page.screenshot({ clip: { x: 20, y: 245, width: 350, height: 530 } })).toString('base64');
    return page.evaluate(async b64 => { const img = new Image(); img.src = 'data:image/png;base64,' + b64; await img.decode(); const c = document.createElement('canvas'); c.width = img.width; c.height = img.height; const g = c.getContext('2d'); g.drawImage(img, 0, 0);
      const d = g.getImageData(0, 0, img.width, img.height).data; let sx = 0, sy = 0, k = 0; for (let y = 0; y < img.height; y += 3) for (let x = 0; x < img.width; x += 3) { const i = (y * img.width + x) * 4; if (d[i] > 200 && d[i+1] > 185 && d[i+2] > 150 && d[i] - d[i+2] < 60) { sx += x; sy += y; k++; } }
      return k > 150 ? [sx / k + 20, sy / k + 245] : null; }, b64); };
  const racked = async () => (await save()).wash_racked || 0;
  const plate = async (slip, no) => { // scrub by drag, rinse under the tap, rack by drag (slip: one carry dropped short of the rack first)
    const before = await racked();
    for (let i = 0; i < 2; i++) await drag([[PL[0]-55, PL[1]-40], [PL[0]+55, PL[1]-40], [PL[0]-55, PL[1]], [PL[0]+55, PL[1]], [PL[0]-55, PL[1]+40], [PL[0]+55, PL[1]+40]], 50);
    await sleep(800); let at = await plateAt() || PL; await drag([at, [STREAM, 424]], 3000); await sleep(1200);
    if (slip) { at = await plateAt() || [STREAM, 424]; await drag([at, [at[0] - 70, 560]], 100); await sleep(800); await shot('wash-slip'); }
    at = await plateAt() || [STREAM, 424]; await drag([at, RACK], 150); await sleep(2800);
    const done = async () => (await racked()) > before || ((await save()).history || []).includes('wash'); const ok = await done(); log(`plate ${no} by drag: ${ok ? 'racked' : 'NOT racked'}`);
    if (!ok) { for (let i = 0; i < 12 && !(await done()); i++) { await tap(270, 1113); await sleep(600); } log(`plate ${no} finished by big button fallback`); } };
  await page.goto(url); await sleep(25000); await shot('fresh-wake'); await saveLine('fresh');
  await contrastOn(); await shot('wake-hc');
  for (const leg of route) {
    const how = await walk(leg.moves); await shot(`at-${leg.id}`); log('reached', leg.id, how);
    await tap(leg.prompt[0], leg.prompt[1]); await sleep(1000);
    if (leg.confirm) { await shot(`${leg.id}-card`); await tap(leg.confirm[0], leg.confirm[1]); await sleep(2500); await shot(`${leg.id}-done`); await saveLine(`after ${leg.id}`);
      if (leg.id === 'close') { for (const [i, ms] of [[1, 50], [2, 1500], [3, 0]]) { if (ms) { await page.reload(); await sleep(ms); } await reload(`after-pay-${i}`); } }
      continue; }
    await sleep(600); await shot(`${leg.id}-station`);
    if (leg.id === 'wash') {
      await plate(true, 1); await shot('wash-plate1-racked'); await saveLine('wash after plate 1 (1 slip)');
      await reload('mid-wash'); await sleep(500);
      await plate(false, 2); await plate(false, 3); await sleep(3000); await shot('wash-done'); await saveLine('after wash'); continue; }
    if (leg.id === 'salad') { for (let i = 0; i < 3; i++) { await tap(107, 979); await sleep(500); } await shot('salad-wrong-picks'); await saveLine('salad after 3 wrong');
      await reload('mid-salad'); }
    if (leg.id === 'pass') { for (let i = 0; i < 2; i++) { await tap(270, 797); await sleep(500); } await shot('pass-wrong-picks'); }
    if (leg.id === 'grill') { for (let i = 0; i < 6; i++) { await tap(270, 1113); await sleep(700); } await shot('grill-mid'); await reload('mid-grill'); }
    const end = Date.now() + BUDGET[leg.id] * 1000; while (Date.now() < end) { await tap(270, 1113); await sleep(700); }
    await sleep(3000); await shot(`${leg.id}-done`); await saveLine(`after ${leg.id}`);
  }
  await sleep(3000); await shot('morning'); await saveLine('morning');
  await reload('morning');
  await tap(270, 795); await sleep(4000); await shot('replay'); await saveLine('after Replay');
  await reload('after-replay');
  log('page errors', errors.length, errors.slice(0, 5).join(' | '));
  await browser.close();
})().catch(e => { console.error(e); process.exit(1); });
