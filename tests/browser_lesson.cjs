// The tutorial uses the title's ordinary help flow and the game's real controls.
const assert = require('node:assert/strict');
const { launchChromium } = require('./browser_launch.cjs');
const url = process.env.DBW_URL || 'http://127.0.0.1:8915';

(async () => {
 const browser = await launchChromium();
 try {
  for (const touch of [false, true]) {
   const context = await browser.newContext({
    viewport:touch ? {width:320,height:568} : {width:1280,height:720},
    isMobile:touch,hasTouch:touch
   });
   try {
    const page = await context.newPage();
    const errors = [];
    page.on('pageerror',error=>errors.push(error.message));
    const state = () => page.evaluate(()=>window.__dbwQA);
    const wait = (predicate,value) => page.waitForFunction(predicate,value);
    const save = () => page.evaluate(()=>localStorage.getItem('dbw.save_v1'));
    const point = async (rect,relativeX=.5) => {
     const {view}=await state(), box=await page.locator('#canvas').boundingBox();
     return {x:box.x+(rect[0]+rect[2]*relativeX)*box.width/view[0],
      y:box.y+(rect[1]+rect[3]/2)*box.height/view[1]};
    };
    const click = async rect => {
     const {x,y} = await point(rect);
     if (touch) await page.touchscreen.tap(x,y);
     else await page.mouse.click(x,y);
    };
    await page.goto(url+'/?qa');
    await wait(()=>window.__dbwQA?.screen==='title');
    const before = await save();
    await click((await state()).help);
    await wait(()=>window.__dbwQA?.help_visible);
    await click((await state()).help_lesson);
    await wait(()=>window.__dbwQA?.screen==='run' && window.__dbwQA.lesson===0);
    const game = await state();
    if (touch) {
     const cdp = await context.newCDPSession(page);
     await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[await point(game.joystick)]});
     await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[await point(game.joystick,.85)]});
     await wait(()=>window.__dbwQA.lesson===1);
     await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});
     await click(game.actions.drive_fire);
     await wait(()=>window.__dbwQA.lesson===2);
     await click(game.actions.drive_mine);
    } else {
     await page.keyboard.down('ArrowRight');
     await wait(()=>window.__dbwQA.lesson===1);
     await page.keyboard.up('ArrowRight');
     await page.keyboard.press('Space');
     await wait(()=>window.__dbwQA.lesson===2);
     await page.keyboard.press('KeyX');
    }
    await wait(()=>window.__dbwQA.over);
    const result = await state();
    assert.equal(result.lesson,3);
    assert.equal(result.traffic.length,0);
    assert.match(result.ending_text,/SÜRÜŞ DENEMESİ TAMAM/);
    await click(result.result[1]);
    await wait(()=>window.__dbwQA?.screen==='title');
    assert.equal(await save(),before,'lesson must not write a save');
    assert.deepEqual(errors,[]);
    console.log('PASS',touch?'320 px touch':'desktop keyboard');
   } finally { await context.close(); }
  }
 } finally { await browser.close(); }
})().catch(error=>{ console.error(error);process.exitCode=1; });
