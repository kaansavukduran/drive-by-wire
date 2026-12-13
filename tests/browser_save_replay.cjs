// Exercise both replay entry points with disposable browser profiles.
const assert = require('node:assert/strict');
const { launchChromium } = require('./browser_launch.cjs');
const url = process.env.DBW_URL || 'http://127.0.0.1:8915';
const saveKey = 'dbw.save_v1';

(async () => {
 const browser = await launchChromium();
 try {
  for (const finished of [false, true]) {
   const context = await browser.newContext({
    viewport: finished ? {width:1280,height:720} : {width:320,height:568},
    isMobile:!finished, hasTouch:!finished
   });
   try {
    const page = await context.newPage();
    const errors = [];
    page.on('pageerror',error => errors.push(error.message));
    await context.addInitScript(({key, finished}) => {
     if (localStorage.getItem(key)) return;
     localStorage.setItem(key, JSON.stringify({
      version:1,best_score:3240,boss_practice:finished ? [0,1] : [0],
      campaign:{format:'linear-v1',stage:finished ? 2 : 1,
       phase:finished ? 'continued' : 'briefing',score:3140,failures:2}
     }));
    }, {key:saveKey,finished});
    await page.goto(url+'/?qa');
    const state = () => page.evaluate(() => window.__dbwQA);
    const readSave = () => page.evaluate(key => JSON.parse(localStorage.getItem(key)),saveKey);
    const wait = screen => page.waitForFunction(value=>window.__dbwQA?.screen===value,screen);
    const click = async rect => {
     const {view}=await state(), canvas=await page.locator('#canvas').boundingBox();
     const x=canvas.x+(rect[0]+rect[2]/2)*canvas.width/view[0];
     const y=canvas.y+(rect[1]+rect[3]/2)*canvas.height/view[1];
     if (finished) await page.mouse.click(x,y);
     else await page.touchscreen.tap(x,y);
    };
    await wait('title');
    await page.keyboard.press('Shift+Tab');
    assert.equal(await page.evaluate(()=>document.activeElement.id),'help-link');
    await page.keyboard.press('Enter');
    await page.waitForFunction(()=>document.activeElement.id==='accessible-help');
    await page.keyboard.press('Tab');
    assert.equal(await page.evaluate(()=>document.activeElement.id),'help-return');
    await page.keyboard.press('Escape');
    await page.waitForFunction(()=>document.activeElement.id==='canvas');
    await page.keyboard.press('F1');
    await page.waitForFunction(()=>document.activeElement.id==='accessible-help');
    await page.keyboard.press('Escape');
    await page.waitForFunction(()=>document.activeElement.id==='canvas');

    const before = await readSave();
    await click((await state()).endings);
    await wait('endings');
    const chapters = await state();
    assert.equal(chapters.replays[1].length,finished ? 4 : 0);
    await click(chapters.replays[finished ? 1 : 0]);
    await wait('road_story');
    const movie = await state();
    assert.equal(movie.interlude,finished ? 2 : 1);
    assert.equal(movie.chapter.skip_dialogue,false);
    await click(movie.skip);
    if (!finished) {
     await page.waitForFunction(()=>window.__dbwQA.chapter?.step==='roadside');
     assert.equal((await state()).cast.length,3);
    }
    await wait('endings');
    assert.deepEqual(await readSave(),before,'watch does not change the story or score');
    if (finished) {
     await click((await state()).back);
     await wait('title');
     await click((await state()).play);
     await wait('ending');
     // The duplicate-input guard is used when arriving from the live rescue.
     await click((await state()).primary);
    } else {
     await click((await state()).overview);
    }
    await wait('run');
    assert.equal((await state()).chapter,0);
    assert.equal((await state()).finish,2100);
    assert.deepEqual(await readSave(),before);
    if (!finished) {
     const {pause,view}=await state(), box=await page.locator('#canvas').boundingBox();
     assert(pause[3]*box.height/view[1]>=44,'Mola is at least 44 CSS pixels tall');
     await click(pause);
     await page.waitForFunction(()=>window.__dbwQA.paused);
     await page.setViewportSize({width:568,height:320});
     await page.waitForFunction(()=>window.__dbwQA.view[0]>window.__dbwQA.view[1]);
     assert.equal((await state()).paused,true);
    }
    await page.goto(url+'/?qa');
    await wait('title');
    assert.deepEqual(await readSave(),before);
    await click((await state()).play);
    await wait(finished ? 'ending' : 'run');
    if (!finished) assert.equal((await state()).chapter,1);
    assert.deepEqual(errors,[]);
    console.log('PASS',finished ? 'final → repeat → reload → final' : 'stage 2 → repeat → reload → stage 2');
   } finally { await context.close(); }
  }
 } finally { await browser.close(); }
})().catch(error=>{ console.error(error); process.exitCode=1; });
