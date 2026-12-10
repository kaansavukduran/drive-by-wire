const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { launchChromium } = require('./browser_launch.cjs');
const { depart } = require('./browser_briefing.cjs');

const base = process.env.DBW_URL || 'http://127.0.0.1:8765';
const evidence = process.env.DBW_EVIDENCE_DIR || 'work/vehicle-stack';
const ids = ['roadster', 'courier', 'comet'];
const names = ['Yol Arkadaşı', 'Postacı', 'Kuyruklu Yıldız'];

async function verify(browser, name, viewport, touch) {
  const context = await browser.newContext({ viewport, hasTouch: touch, isMobile: touch });
  const page = await context.newPage();
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => {
    if (message.type() === 'error') errors.push(message.text());
  });
  const state = () => page.evaluate(() => window.__dbwQA);
  const screen = name => page.waitForFunction(name => window.__dbwQA?.screen === name, name);
  async function tap(rect) {
    const { view } = await state();
    const box = await page.locator('#canvas').boundingBox();
    const x = box.x + (rect[0] + rect[2] * .5) * box.width / view[0];
    const y = box.y + (rect[1] + rect[3] * .5) * box.height / view[1];
    if (touch) await page.touchscreen.tap(x, y);
    else await page.mouse.click(x, y);
  }

  try {
    await page.goto(new URL('?qa&qa_render=low', base + '/').href);
    await screen('title');
    await tap((await state()).vehicles);
    await screen('vehicles');
    for (const [row, id] of ids.entries()) {
      await tap((await state()).buttons[row]);
      await page.waitForFunction(id => window.__dbwQA?.selected === id, id);
      const vehicle = await state();
      assert.equal(vehicle.stack_row, row);
      assert.equal(vehicle.stack_frame, 13);
      assert(vehicle.fits);
      assert.equal(vehicle.status, `Seçili: ${names[row]}`);
      await page.screenshot({ path: path.join(evidence, `${name}-${id}.png`) });
    }

    await page.reload();
    await screen('title');
    await tap((await state()).play);
    // 0.25.0: depart() handles the direct road start.
    await depart(page, tap);
    let driving = await state();
    assert.equal(driving.vehicle_stack.row, 2, 'vehicle selection persists into actual driving');
    assert.equal(driving.vehicle_stack.frame, 6);
    if (!touch) {
      await page.keyboard.down('ArrowRight');
      await page.waitForFunction(() => window.__dbwQA?.vehicle_stack?.frame > 6);
      driving = await state();
      assert(Math.abs(driving.sprite[0] - driving.player[0]) <= .5);
      assert(Math.abs(driving.sprite[1] - driving.player[1]) <= .5);
      await page.screenshot({ path: path.join(evidence, 'desktop-bank-right.png') });
      await page.keyboard.up('ArrowRight');
      await page.keyboard.down('ArrowLeft');
      await page.waitForFunction(() => window.__dbwQA?.vehicle_stack?.frame < 6);
      await page.keyboard.up('ArrowLeft');
      await page.waitForFunction(() => window.__dbwQA?.vehicle_stack?.frame === 6);
    } else {
      const cdp = await context.newCDPSession(page);
      const [jx, jy, width, height] = driving.joystick;
      const box = await page.locator('#canvas').boundingBox();
      const [vw, vh] = driving.view;
      for (const direction of [1, -1]) {
        const x = box.x + (jx + width * (.5 + .4 * direction)) * box.width / vw;
        const y = box.y + (jy + height * .5) * box.height / vh;
        await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x, y }] });
        await page.waitForFunction(direction =>
          (window.__dbwQA?.vehicle_stack?.frame - 6) * direction > 0, direction);
        await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
        await page.waitForFunction(() => window.__dbwQA?.vehicle_stack?.frame === 6);
      }
    }
    assert.deepEqual(errors, []);
    return { name, status: 'PASS', vehicles: ids, bank: 'left, right, neutral' };
  } finally {
    await context.close();
  }
}

(async () => {
  fs.mkdirSync(evidence, { recursive: true });
  const browser = await launchChromium();
  try {
    const results = [];
    results.push(await verify(browser, 'desktop', { width: 1280, height: 720 }, false));
    results.push(await verify(browser, 'portrait', { width: 390, height: 844 }, true));
    fs.writeFileSync(path.join(evidence, 'stack-results.json'), JSON.stringify(results, null, 2));
    console.log(JSON.stringify(results));
  } finally {
    await browser.close();
  }
})().catch(error => { console.error(error); process.exitCode = 1; });
