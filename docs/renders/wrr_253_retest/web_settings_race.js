// Toggle Contrast+Text, wait <delayMs>, then load ?station=<st>; report what Settings shows. Optional CPU throttle.
const { chromium } = require('playwright');
const [,, base, out, st, tag, delayArg, thrArg] = process.argv; const delay = +delayArg; const THR = +(thrArg||1);
const sleep = ms => new Promise(r => setTimeout(r, ms));
(async () => {
  const browser = await chromium.launch({ args: ['--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist'] });
  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true });
  const page = await ctx.newPage(); const cdp = await ctx.newCDPSession(page);
  if (THR > 1) await cdp.send('Emulation.setCPUThrottlingRate', { rate: THR });
  const W = 25000 * Math.max(1, THR/2);
  const tap = async (x, y, after=600) => { await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x, y, id: 2 }] }); await sleep(90); await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] }); await sleep(after); };
  await page.goto(base); await sleep(W);
  await tap(183, 107, 2000 * Math.max(1,THR/2)); await tap(195, 496, 1500*Math.max(1,THR/2)); await tap(195, 438, 0);
  const t0 = Date.now(); await sleep(delay);
  await page.screenshot({ path: `${out}/${tag}-1-toggled.png` });
  await page.goto(base + '?station=' + st); await sleep(W);
  await tap(183, 107, 2500 * Math.max(1,THR/2)); await page.screenshot({ path: `${out}/${tag}-2-after-link.png` });
  console.log(tag, 'navigated', Date.now()-t0, 'ms after the last tap');
  await browser.close();
})().catch(e => { console.error(e); process.exit(1); });
