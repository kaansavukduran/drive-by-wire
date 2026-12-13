// Exercise mobile hit areas and held input during a real layout change.
const assert = require('node:assert/strict');
const { launchChromium } = require('./browser_launch.cjs');
const root = (process.env.DBW_URL || 'http://127.0.0.1:8915').replace(/\/$/, '');

(async () => {
 const browser = await launchChromium();
 try {
  const context = await browser.newContext({
   viewport: { width: 320, height: 568 }, isMobile: true, hasTouch: true
  });
  await context.addInitScript(() => {
   if (localStorage.getItem('dbw.save_v1')) return;
   localStorage.setItem('dbw.save_v1', JSON.stringify({ version: 1, boss_practice: [0, 1] }));
  });
  const page = await context.newPage();
  const cdp = await context.newCDPSession(page);
  const state = () => page.evaluate(() => window.__dbwQA);
  const wait = (predicate, arg) => page.waitForFunction(predicate, arg);
  const canvas = () => page.locator('#canvas').boundingBox();
  const point = async (rect, id, fraction = 0.5) => {
   const { view } = await state();
   const box = await canvas();
   return {
    x: box.x + (rect[0] + rect[2] * fraction) * box.width / view[0],
    y: box.y + (rect[1] + rect[3] / 2) * box.height / view[1],
    id
   };
  };
  const tap = async rect => {
   const { x, y } = await point(rect, 0);
   await page.touchscreen.tap(x, y);
  };
  const expectedStart = /\/play\/[^/]+\/$/;
  await page.goto(root + '/?qa&qa_render=low');
  await wait(() => window.__dbwQA?.screen === 'title');
  assert.match(new URL(page.url()).pathname, expectedStart);
  await tap((await state()).endings);
  await wait(() => window.__dbwQA?.screen === 'endings');
  await tap((await state()).practice[1].rect);
  await wait(() => window.__dbwQA?.boss?.name === 'Yankı-02');
  const portrait = await canvas();
  assert(portrait.x >= 0 && portrait.y >= 0);
  assert(portrait.x + portrait.width <= 320 && portrait.y + portrait.height <= 568,
   'the low-power portrait canvas fits the CSS viewport without cropping');

  const run = await state();
  const points = [
   await point(run.joystick, 0, .84),
   await point(run.actions.drive_fire, 1),
   await point(run.actions.drive_mine, 2)
  ];
  await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: points });
  await wait(({ start, mines }) => {
   const q = window.__dbwQA;
   return q.player[0] > start + 12 && q.fire && q.mine_held && q.mine_drops > mines;
  }, { start: run.player[0], mines: run.mine_drops });
  await page.setViewportSize({ width: 568, height: 320 });
  await wait(() => window.__dbwQA.paused && window.__dbwQA.view[0] > window.__dbwQA.view[1]);
  await cdp.send('Input.dispatchTouchEvent', { type: 'touchCancel', touchPoints: [] });

  const paused = await state();
  const box = await canvas();
  const widthScale = box.width / paused.view[0];
  const heightScale = box.height / paused.view[1];
  assert(paused.pause[3] * heightScale >= 44, 'landscape Mola must reach 44 CSS px');
  assert.equal(paused.pause_menu.length, 7);
  for (const [x, y, width, height] of paused.pause_menu) {
   assert(width * widthScale >= 44 && height * heightScale >= 44,
    'all landscape pause actions must reach 44 CSS px');
   assert(x >= 0 && y >= 0 && x + width <= paused.view[0] && y + height <= paused.view[1],
    'all pause controls fit inside the canvas after rotation');
  }
  assert(paused.pause_menu[1][0] > paused.pause_menu[0][0], 'pause controls use both columns');
  assert.deepEqual((await state()).boss.targets, paused.boss.targets);
  await tap(paused.pause_menu[0]);
  await wait(() => !window.__dbwQA.paused);
  const resumed = await state();
  assert.equal(resumed.fire, false);
  assert.equal(resumed.mine_held, false);
  assert(resumed.stick.every(value => value === 0));

  const nextMine = await point(resumed.actions.drive_mine, 3);
  await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [nextMine] });
  await wait(() => window.__dbwQA.mine_held);
  await cdp.send('Input.dispatchTouchEvent', { type: 'touchCancel', touchPoints: [] });
  await wait(() => !window.__dbwQA.mine_held);

  // Open a disposable first-interlude checkpoint to verify the story buttons too.
  await page.evaluate(() => {
   localStorage.setItem('dbw.save_v1', JSON.stringify({
    version: 1, campaign: { format: 'linear-v1', stage: 0, phase: 'interlude' }
   }));
  });
  await page.reload();
  await wait(() => window.__dbwQA?.screen === 'title');
  await tap((await state()).play);
  await wait(() => window.__dbwQA?.screen === 'road_story');
  const interlude = await state();
  const interludeScale = (await canvas()).height / interlude.view[1];
  for (const button of [interlude.pause, interlude.skip, interlude.next]) {
   assert(button[3] * interludeScale >= 44, 'landscape story controls must reach 44 CSS px');
  }
  await tap(interlude.skip);
  await wait(() => window.__dbwQA.chapter?.step === 'race' && window.__dbwQA.chapter.skip_dialogue);
  await wait(() => window.__dbwQA.chapter?.step === 'roadside');
  const rescue = await state();
  assert.deepEqual(rescue.cast.map(actor => actor.id), ['aion', 'emre', 'eren']);
  assert.equal(rescue.caption_visible, false);
  await tap(rescue.pause);
  await wait(() => window.__dbwQA.paused);
  await page.reload();
  await wait(() => window.__dbwQA?.screen === 'title');
  await tap((await state()).play);
  await wait(() => window.__dbwQA.chapter?.step === 'roadside');
  assert.equal((await state()).chapter.skip_dialogue, true);
  await wait(() => window.__dbwQA?.screen === 'run' && window.__dbwQA.chapter === 1);
  console.log('PASS: rescue after skip and reload, low-power bounds, landscape targets, rotation, fresh mine input and one-tap story skip');
 } finally {
  await browser.close();
 }
})().catch(error => { console.error(error); process.exitCode = 1; });
