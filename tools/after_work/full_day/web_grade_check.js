// Real-touch grade evidence in the exported web build (Chromium, 390x844 portrait, CDP touch events; no direct calls).
// Serve the unzipped browser artifact, then:
//   node web_grade_check.js "http://localhost:8765/index.html?station=salad" <outdir> <wrongSaladPicks> [wrongPassPicks]
// Steps: Use Cold orders (one tap opens it) > N wrong picks (SPRING MIX while ROMAINE is next) > 6 big-button taps (both bowls)
//   > joystick down-right 0.7 s to the pass > Use Pass > M wrong picks (BURGER while CLUB is next)
//   > 6 big-button taps (both tickets) > Use Clock out (grade card) > Collect pay. A screenshot after each step.
// Coordinates are in the 540-wide UI canvas, scaled to 390 CSS px (dumped from day_scene at 390x844).
const { chromium } = require('playwright');
const [,, url, out, wrongArg, passArg] = process.argv; const wrong = parseInt(wrongArg || '0'); const passWrong = parseInt(passArg || '0');
const K = 390 / 540; // canvas units -> CSS px at 390x844
const sleep = ms => new Promise(r => setTimeout(r, ms));
(async () => {
  const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true, deviceScaleFactor: 1 });
  const page = await ctx.newPage(); const cdp = await ctx.newCDPSession(page);
  page.on('console', m => { const t = m.text(); if (/ERROR|SCRIPT/.test(t)) console.log('console:', t); });
  let n = 0; const shot = async name => { await page.screenshot({ path: `${out}/${String(++n).padStart(2,'0')}-${name}.png` }); console.log('shot', name); };
  const touch = async (type, x, y) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: type === 'touchEnd' ? [] : [{ x: x * K, y: y * K, id: 1 }] });
  const tap = async (x, y, hold = 90) => { await touch('touchStart', x, y); await sleep(hold); await touch('touchEnd', x, y); await sleep(250); };
  const walk = async (dx, dy, ms) => { // joystick: press centre, push towards (dx,dy), hold
    const cx = 88, cy = 1068, L = Math.hypot(dx, dy), ex = cx + dx / L * 55, ey = cy + dy / L * 55;
    await touch('touchStart', cx, cy); await sleep(60);
    for (let i = 1; i <= 5; i++) { await touch('touchMove', cx + (ex - cx) * i / 5, cy + (ey - cy) * i / 5); await sleep(30); }
    const end = Date.now() + ms; while (Date.now() < end) { await touch('touchMove', ex, ey); await sleep(100); }
    await touch('touchEnd', ex, ey); await sleep(400);
  };
  await page.goto(url, { waitUntil: 'load' });
  await page.waitForFunction(() => !document.querySelector('#status') || getComputedStyle(document.querySelector('#status')).display === 'none' || document.querySelector('#status').style.visibility === 'hidden', null, { timeout: 180000 }).catch(() => {});
  await sleep(15000); await shot('salad-shortcut');
  await tap(410, 1107); await sleep(1500); await shot('salad-open');  // "Use Cold orders": one tap opens it (then the 0.3 s shield)
  for (let i = 0; i < wrong; i++) { await tap(107, 979); await sleep(500); } // SPRING MIX while ROMAINE is next: a wrong pick
  if (wrong) await shot('salad-wrong-picks');
  for (let i = 0; i < 6; i++) { await tap(270, 1112); await sleep(900); }   // big button: add next, x6 = both bowls
  await sleep(2500); await shot('salad-done');
  await walk(140, 191, 700); await shot('at-pass');                      // joystick: down-right to the pass
  await tap(410, 1107); await sleep(1500); await shot('pass-open');    // "Use Pass": one tap opens it
  for (let i = 0; i < passWrong; i++) { await tap(270, 797); await sleep(500); } // BURGER while CLUB is next: a wrong pick
  if (passWrong) await shot('pass-wrong-picks');
  for (let i = 0; i < 6; i++) { await tap(270, 1112); await sleep(1200); } // big button: 2 tickets x (sandwich, garnish, bell)
  await sleep(2500); await shot('pass-done');
  await tap(410, 1107); await sleep(1200); await shot('close-card');    // "Use Clock out": the grade card
  await tap(302, 677); await sleep(2000); await shot('paid');            // Collect pay
  await browser.close();
})().catch(e => { console.error(e); process.exit(1); });
