// Fresh-save full day in the exported web build, real CDP touches only (390x844), no shortcuts.
// Usage: node web_full_day_check.js <url> <outdir> <full_day_route.json> [wrongSaladPicks] [wrongPassPicks] [cpuThrottle]
// Each walk: tap the game's gold arrow (tap-to-walk) and wait for the Use prompt; the evening (no arrow) replays the route.
// Walks are replayed from full_day_route.json (recorded by record_route.gd with the route test's pathfinding) and
// closed-loop: each walk stops when the "Use <spot>" prompt's gold border shows (screenshot pixels), else a small
// square search. Stations: one tap on Use, then the big button until done. Cards: Use, then Confirm.
const { chromium } = require('playwright'); const fs = require('fs');
const [,, url, out, routeFile, saladArg, passArg, throttleArg] = process.argv; const THROTTLE = parseFloat(throttleArg || '1'); const WRONG = { salad: [parseInt(saladArg || '0'), 107, 979], pass: [parseInt(passArg || '0'), 270, 797] }; // SPRING MIX while ROMAINE is next; BURGER while CLUB is next const route = JSON.parse(fs.readFileSync(routeFile));
const route = JSON.parse(fs.readFileSync(routeFile));
const K = 390 / 540; const sleep = ms => new Promise(r => setTimeout(r, ms));
const BUDGET = { prep: 20, wash: 45, grill: 75, fryer: 75, salad: 12, pass: 12 }; // seconds of big-button taps
(async () => {
  const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true });
  const page = await ctx.newPage(); const cdp = await ctx.newCDPSession(page);
  // Slow device: Chrome's CPU throttle (rate N = N times slower), so the game runs at a low frame rate.
  if (THROTTLE > 1) await cdp.send('Emulation.setCPUThrottlingRate', { rate: THROTTLE });
  const fpsNow = async () => page.evaluate(() => new Promise(r => { let n = 0; const t0 = performance.now(); const f = () => { n++; if (performance.now() - t0 < 2000) requestAnimationFrame(f); else r(n / ((performance.now() - t0) / 1000)); }; requestAnimationFrame(f); }));
  let n = 0; const shot = async name => { await page.screenshot({ path: `${out}/${String(++n).padStart(2,'0')}-${name}.png` }); console.log('shot', name, new Date().toISOString().slice(11,19)); };
  const t = (type, x, y, id = 1) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: type === 'touchEnd' ? [] : [{ x: x*K, y: y*K, id }] });
  const tap = async (x, y) => { await t('touchStart', x, y, 2); await sleep(90); await t('touchEnd', x, y, 2); await sleep(300); };
  const ox = 80, oy = 1169 - 80;
  // Closed loop: the "Use <spot>" prompt's gold top border is visible only at the spot (screenshot pixels, no game calls).
  const promptVisible = async () => {
    const b64 = (await page.screenshot({ clip: { x: 215, y: 768, width: 160, height: 6 } })).toString('base64');
    return page.evaluate(async b64 => { const img = new Image(); img.src = 'data:image/png;base64,' + b64; await img.decode();
      const c = document.createElement('canvas'); c.width = img.width; c.height = img.height; const g = c.getContext('2d'); g.drawImage(img, 0, 0);
      const d = g.getImageData(0, 3, img.width, 1).data; let gold = 0, n = 0;
      for (let i = 0; i < d.length; i += 40) { n++; if (Math.abs(d[i]-176) < 40 && Math.abs(d[i+1]-138) < 40 && Math.abs(d[i+2]-79) < 40) gold++; }
      return gold > n * 0.7; }, b64);
  };
  const arrowCentre = async () => {
    const b64 = (await page.screenshot({ clip: { x: 0, y: 150, width: 390, height: 480 } })).toString('base64');
    return page.evaluate(async b64 => { const img = new Image(); img.src = 'data:image/png;base64,' + b64; await img.decode();
      const c = document.createElement('canvas'); c.width = img.width; c.height = img.height; const g = c.getContext('2d'); g.drawImage(img, 0, 0);
      const d = g.getImageData(0, 0, img.width, img.height).data; let sx = 0, sy = 0, n = 0;
      for (let y = 0; y < img.height; y += 2) for (let x = 0; x < img.width; x += 2) { const i = (y * img.width + x) * 4;
        if (Math.abs(d[i]-242) <= 3 && Math.abs(d[i+1]-210) <= 3 && Math.abs(d[i+2]-140) <= 3) /* the arrow is a flat colour; the new golden fries art is close but textured */ { sx += x; sy += y; n++; } }
      return n > 20 ? [sx / n, sy / n + 150 + 45] : null; /* the arrow and name sit ~45 px above the spot */ }, b64);
  };
  const pulse = async (dx, dz, ms) => { await t('touchStart', ox, oy); await sleep(40); await t('touchMove', ox + dx*58, oy + dz*58); await sleep(ms); await t('touchEnd', ox, oy); await sleep(250); };
  // Tap-to-walk: tap the gold arrow (or its name) the game draws toward the next spot, then wait for its Use prompt.
  const tapWalk = async () => {
    for (let attempt = 0; attempt < 4; attempt++) {
      const g = await arrowCentre(); if (!g) return false;
      await t('touchStart', g[0] / K, (g[1] - 45) / K, 2); await sleep(90); await t('touchEnd', 0, 0, 2);
      const end = Date.now() + 60000; while (Date.now() < end) { await sleep(700); if (await promptVisible()) return true; }
    }
    return false;
  };
  const walk = async moves => {
    if (moves.length) { await t('touchStart', ox, oy); await sleep(40);
      for (const [dx, dz, frames] of moves) { await t('touchMove', ox + dx*58, oy + dz*58); await sleep(frames * 1000 / 60);
        if (frames >= 8 && await promptVisible()) break; }
      await t('touchEnd', ox, oy); await sleep(500); }
    if (await promptVisible()) return true;
    // Follow the game's own guide arrow (gold #f2d28c pixels), as a player would: the camera keeps the player near
    // (190,440) on a portrait screen, so pulse from there toward the arrow and name until the Use prompt shows.
    for (let i = 0; i < 30; i++) {
      const g = await arrowCentre(); if (!g) break;
      const dx = g[0] - 190, dy = g[1] - 440, L = Math.hypot(dx, dy); if (L < 1) break;
      await pulse(dx / L, dy / L, L > 120 ? 300 : 150); if (await promptVisible()) { console.log('found by arrow', i + 1); return true; }
    }
    // Expanding square search around where the walk ended (short pulses), checking the prompt after each.
    const dirs = [[0,-1],[1,0],[0,1],[-1,0]]; let len = 1, k = 0;
    for (let ring = 0; ring < 7; ring++) for (let side = 0; side < 2; side++) { const [dx, dz] = dirs[k++ % 4];
      for (let i = 0; i < len; i++) { await pulse(dx, dz, 160); if (await promptVisible()) { console.log('found after search'); return true; } } if (side) len++; }
    return false;
  };
  await page.goto(url); await sleep(25000 * Math.max(1, THROTTLE / 2)); await shot('fresh-wake'); console.log('fps', (await fpsNow()).toFixed(1), 'throttle', THROTTLE);
  for (const leg of route) {
    let ok = await promptVisible(), how = 'already there';
    if (!ok && await arrowCentre()) { ok = await tapWalk(); how = 'tap-to-walk'; }
    if (!ok) { ok = await walk(leg.moves); how = 'joystick'; }
    await shot(`at-${leg.id}`); console.log('reached', leg.id, ok, how);
    await tap(leg.prompt[0], leg.prompt[1]); await sleep(1000);
    if (leg.confirm) { await shot(`${leg.id}-card`); await tap(leg.confirm[0], leg.confirm[1]); await sleep(2500); await shot(`${leg.id}-done`); continue; }
    await sleep(600); await shot(`${leg.id}-station`);
    if (WRONG[leg.id] && WRONG[leg.id][0]) { for (let i = 0; i < WRONG[leg.id][0]; i++) { await tap(WRONG[leg.id][1], WRONG[leg.id][2]); await sleep(400); } await shot(`${leg.id}-wrong-picks`); }
    const end = Date.now() + BUDGET[leg.id] * 1000; while (Date.now() < end) { await tap(270, 1113); await sleep(700); }
    await sleep(3000); await shot(`${leg.id}-done`);
  }
  await sleep(3000); await shot('morning');
  await tap(270, 795); await sleep(4000); await shot('replay');   // Replay day: back to a fresh 7 AM
  const settings = async name => { await tap(253, 148); await sleep(1800); await shot(name); };
  await settings('replay-settings'); await tap(270, 687); await sleep(1200); await tap(270, 607); await sleep(1500); await shot('set-high-large');
  await tap(270, 527); await sleep(1500);
  await tap(469, 148); await sleep(3000); await shot('reset-tapped');                    // HUD Reset: a fresh day
  await settings('after-reset-settings'); await tap(270, 527); await sleep(1500);
  await page.reload(); await sleep(25000); await shot('after-reload');
  await settings('after-reload-settings');
  await browser.close();
})().catch(e => { console.error(e); process.exit(1); });
