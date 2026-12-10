const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { launchChromium } = require('./browser_launch.cjs');
const { depart } = require('./browser_briefing.cjs');

const base = process.env.DBW_URL || 'http://127.0.0.1:8772';
const out = process.env.DBW_EVIDENCE_DIR || 'work/camera';
fs.mkdirSync(out, { recursive: true });

async function check(browser, name, viewport, touch) {
  const context = await browser.newContext({ viewport, hasTouch: touch, isMobile: touch });
  const page = await context.newPage();
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => {
    if (message.type() === 'error') errors.push(message.text());
  });
  const q = () => page.evaluate(() => window.__dbwQA);
  const screen = name => page.waitForFunction(name => window.__dbwQA?.screen === name, name);
  const tap = async rect => {
    const state = await q();
    const canvas = await page.locator('#canvas').boundingBox();
    const x = canvas.x + (rect[0] + rect[2]/2) * canvas.width/state.view[0];
    const y = canvas.y + (rect[1] + rect[3]/2) * canvas.height/state.view[1];
    if (touch) await page.touchscreen.tap(x, y);
    else await page.mouse.click(x, y);
  };
  const camera = mode => page.waitForFunction(expected => {
    const state = window.__dbwQA;
    return state?.screen === 'run' && state.camera.mode === expected
      && (expected < 0 || Math.abs(Math.sin((state.camera.angle - expected*Math.PI/2)/2)) < .025);
  }, mode);

  // 0.25.0: the angle choice lives in the pause menu (Mola → Açı → Devam).
  const changeAngle = async state => {
    await tap(state.pause);
    await page.waitForFunction(() => window.__dbwQA?.paused);
    const menu = (await q()).pause_menu;
    const angle = (await q()).camera.button;
    assert(menu.some(rect => rect.join() === angle.join()), 'angle button is a pause menu item');
    await tap(angle);
    await tap(menu[0]);
    await page.waitForFunction(() => !window.__dbwQA?.paused);
  };
  try {
    await page.goto(base + '/?qa&qa_render=low');
    await screen('title');
    await tap((await q()).vehicles);
    await screen('vehicles');
    for (let view = 0; view < 4; view++) {
      await tap((await q()).view_button);
      await page.waitForFunction(expected => window.__dbwQA?.view_index === expected, view);
      await page.screenshot({ path: path.join(out, name + '-vehicle-' + view + '.png') });
    }
    await tap((await q()).back);
    await screen('title');
    await tap((await q()).play);
    await depart(page, tap);

    for (let direction = 0; direction < 4; direction++) {
      const state = await q();
      assert(state.pause[2] >= 44 && state.pause[3] >= 44);
      if (touch) await changeAngle(state);
      else await page.keyboard.press('KeyV');
      await camera(direction);
      await page.screenshot({ path: path.join(out, name + '-camera-' + direction + '.png') });
    }

    // Reload through the title and resume a normal run with the saved direction.
    await page.reload();
    await screen('title');
    await tap((await q()).play);
    const resumed = await page.waitForFunction(() => ['briefing', 'run'].includes(window.__dbwQA?.screen));
    await resumed.dispose();
    if ((await q()).screen === 'briefing') await depart(page, tap);
    await camera(3);
    const state = await q();
    if (touch) await changeAngle(state);
    else await page.keyboard.press('KeyV');
    await camera(-1);
    assert.deepEqual(errors, []);
    return { name, directions: 4, gallery: 4, reload: 'PASS' };
  } finally {
    await context.close();
  }
}

(async () => {
  const browser = await launchChromium();
  try {
    console.log(JSON.stringify(await check(browser, 'desktop', { width: 1280, height: 720 }, false)));
    console.log(JSON.stringify(await check(browser, 'portrait', { width: 390, height: 844 }, true)));
  } finally {
    await browser.close();
  }
})().catch(error => { console.error(error); process.exitCode = 1; });
