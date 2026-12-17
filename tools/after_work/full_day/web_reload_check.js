// Mid-station reload in the exported web build, real CDP touches only (390x844): open a station with one tap,
// play a little (optionally a wrong pick), reload the page, and screenshot what comes back.
// Usage: node web_reload_check.js <base url> <outdir> <station> [wrongPicks] [cpuThrottle]
const { chromium } = require('playwright');
const [,, base, out, station, wrongArg, throttleArg] = process.argv; const wrong = parseInt(wrongArg || '0'); const THROTTLE = parseFloat(throttleArg || '1');
const K = 390 / 540; const sleep = ms => new Promise(r => setTimeout(r, ms));
const WRONG_AT = { salad: [107, 979], pass: [270, 797] };
(async () => {
  const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true });
  const page = await ctx.newPage(); const cdp = await ctx.newCDPSession(page);
  if (THROTTLE > 1) await cdp.send('Emulation.setCPUThrottlingRate', { rate: THROTTLE });
  let n = 0; const shot = async name => { await page.screenshot({ path: `${out}/${String(++n).padStart(2,'0')}-${station}-${name}.png` }); console.log('shot', name); };
  const tap = async (x, y) => { await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x: x*K, y: y*K, id: 2 }] }); await sleep(90); await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] }); await sleep(400); };
  const wait = 25000 * Math.max(1, THROTTLE / 2);
  await page.goto(`${base}?station=${station}`); await sleep(wait); await shot('at-station');
  await tap(410, 1107); await sleep(1500); await shot('open');                   // one tap on Use opens it
  for (let i = 0; i < wrong; i++) { await tap(...WRONG_AT[station]); await sleep(600); }
  for (let i = 0; i < 3; i++) { await tap(270, 1113); await sleep(1200); }        // a little progress on the big button
  await sleep(1500); await shot('before-reload');
  await page.reload(); await sleep(wait); await shot('after-reload');               // plain URL: ?station was dropped
  await browser.close();
})().catch(e => { console.error(e); process.exit(1); });
