// Real input only. QA is an observer: no game/save setters, no teleport or HP edits.
const {chromium}=require('playwright'),fs=require('node:fs'),assert=require('node:assert/strict');
const assertHud=require('./hud_contract.cjs');
const finishes=[2100,2550], minimumTraffic=[25,31], plannedTraffic=[35,44];
const base=process.env.DBW_URL||'http://127.0.0.1:8915',mode=process.env.DBW_INPUT||'keyboard',out=process.env.DBW_EVIDENCE_DIR||'work/v012/browser-'+mode;
fs.mkdirSync(out,{recursive:true});const sleep=ms=>new Promise(r=>setTimeout(r,ms));
(async()=>{const browser=await require('./browser_launch.cjs').launchChromium();const result={status:'FAIL',input:mode,errors:[],combat:[],interludes:[],bosses:[]};let page;
try{
 const context=await browser.newContext({viewport:mode==='touch'?{width:390,height:844}:{width:1280,height:720},hasTouch:mode==='touch',isMobile:mode==='touch'});page=await context.newPage();const cdp=await context.newCDPSession(page);
 page.on('pageerror',e=>result.errors.push(e.message));page.on('console',m=>{if(m.type()==='error')result.errors.push(m.text());});
 if(mode==='pad')await page.addInitScript(()=>{const p={id:'Xbox 360 Controller (XInput STANDARD GAMEPAD)',index:0,connected:true,mapping:'standard',timestamp:0,axes:[0,0,0,0],buttons:Array.from({length:17},()=>({pressed:false,touched:false,value:0}))};window.__pad=p;Object.defineProperty(navigator,'getGamepads',{value:()=>{p.timestamp=performance.now();return[p];}});});
 const state=()=>page.evaluate(()=>window.__dbwQA),wait=fn=>page.waitForFunction(fn,null,{timeout:30000});
 const button=async(i,on)=>page.evaluate(({i,on})=>window.__pad.buttons[i]={pressed:on,touched:on,value:on?1:0},{i,on});
 const tapPad=async i=>{await button(i,true);await sleep(100);await button(i,false);await sleep(120);};
 const axis=async (x,y=0)=>page.evaluate(([x,y])=>{window.__pad.axes[0]=x;window.__pad.axes[1]=y;},[x,y]);
 const point=async(r,id)=>{const q=await state(),b=await page.locator('#canvas').boundingBox();return{x:b.x+(r[0]+r[2]/2)*b.width/q.view[0],y:b.y+(r[1]+r[3]/2)*b.height/q.view[1],...(id===undefined?{}:{id})};};
 const tap=async r=>{if(mode==='pad')return tapPad(0);const p=await point(r);if(mode==='touch')await page.touchscreen.tap(p.x,p.y);else await page.mouse.click(p.x,p.y);};
 await page.goto(base+'/?qa&qa_render=low');await wait(()=>window.__dbwQA?.screen==='title');
 if(mode==='pad')await page.evaluate(()=>{const e=new Event('gamepadconnected');Object.defineProperty(e,'gamepad',{value:window.__pad});dispatchEvent(e);});
 await tap((await state()).play);await wait(()=>window.__dbwQA?.screen==='run');
 let touchActive=false,held=new Set(),mine=false;
 const release=async()=>{if(mode==='pad'){await button(7,false);await button(2,false);await axis(0);}else if(mode==='touch'){if(touchActive)await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});touchActive=false;}else{for(const key of held)await page.keyboard.up(key);held.clear();await page.mouse.up({button:'left'});if(mine)await page.mouse.up({button:'right'});mine=false;}};
 for(let stage=0;stage<2;stage++){
  // 0.25.0: no briefing screen between the title or an interlude and the road.
  await wait(()=>window.__dbwQA?.screen==='run');
  let q=await state();assert.equal(q.chapter,stage);assert.equal(q.road_width,512);assert.equal(q.npc_scale,.8);assert.equal(q.lane_centers.length,6);
  assert.equal(q.health_panel_visible,false);assert.deepEqual(Object.keys((await state()).actions).sort(),['drive_fire','drive_mine']);
  const biomes=new Set(),seenTraffic=new Set(),visibleTraffic=new Map(),directions=new Set();let rearSpawns=0, photographedRear=false;
  const start=Date.now();
  if(mode==='pad')await button(7,true);else if(mode==='keyboard'){const p=await point((await state()).road);await page.mouse.move(p.x,p.y);await page.mouse.down({button:'left'});}
  while(true){q=await state();assert.equal(q.screen,'run');assertHud(q);
   biomes.add(q.biome);assert.equal(biomes.size,1,'a stage cannot change biome mid-drive');
   const direction=q.camera?.direction??0, angle=q.camera?.angle??0;
   if(!directions.has(direction)&&Math.abs(Math.sin((angle-direction*Math.PI/2)/2))<.03){
    directions.add(direction);await page.screenshot({path:out+`/stage${stage+1}-direction${direction}.png`});
   }
   for(const e of q.traffic){
    if(e.visible&&!q.boss.active)visibleTraffic.set(e.id,e.type);
    if(!seenTraffic.has(e.id)){seenTraffic.add(e.id);if(e.spawn_y>0){rearSpawns++;assert(e.spawn_view_edge===undefined ? e.y-54>q.camera_bottom : e.spawn_y-54>e.spawn_view_edge,'new rear traffic starts wholly beyond camera');}}
   }
   if(q.over){await release();result.combat.push({stage:stage+1,biome:[...biomes][0],rearSpawns,visibleTraffic:visibleTraffic.size,kinds:[...new Set(visibleTraffic.values())],directions:[...directions],hp:q.hp,distance:q.distance,boss:q.boss,ending:q.ending_text});assert.equal(q.distance,q.finish,'story odometer stops at the goal');assert(q.boss.casts>=2,'at least one real attack in both phases');assert(q.boss.defeated&&q.ending_text.includes('ETAP TAMAMLANDI'),'actual boss victory, not timeout/death');if(q.camera)if(q.view[1]>q.view[0])assert.deepEqual([...directions],[0],'automatic camera keeps a portrait phone upright');else{assert(directions.has(1)&&directions.has(3),'automatic camera turns both ways in landscape');assert(!directions.has(2),'automatic camera never flips the road screen-down');}if(q.boss_at){assert.equal(q.finish,finishes[stage]);assert(visibleTraffic.size>=minimumTraffic[stage]&&visibleTraffic.size<=plannedTraffic[stage],`visible combat traffic for stage ${stage+1}: ${visibleTraffic.size}`);assert.equal(new Set(visibleTraffic.values()).size,3);}break;}
   assert(Date.now()-start<(q.finish*165+80000),'combat timeout at '+JSON.stringify({player:q.player,boss:q.boss,camera:q.camera}));
   if(stage===1&&!q.boss.active&&!q.boss.defeated)assert(q.music.track.endsWith('icyadventure-loopable.ogg')&&q.music.playing,'packaged road music is playing');
   if(q.boss.active)assert(q.music.track.endsWith('retrobossfight-loopable.ogg')&&q.music.playing,'packaged battle music is playing');
   if(q.boss.rear&&q.boss.vulnerable&&!photographedRear){photographedRear=true;await page.screenshot({path:out+'/stage2-rear-core.png'});}
   if(q.boss.active&&!result.bosses.some(b=>b.name===q.boss.name&&b.phase===q.boss.phase)){result.bosses.push({name:q.boss.name,phase:q.boss.phase});await page.screenshot({path:out+`/stage${stage+1}-boss${q.boss.phase}.png`});}
   const [px,py]=q.player;let best=q.lane,bestCost=Infinity;
   for(let lane=0;lane<q.lane_centers.length;lane++){const x=q.lane_centers[lane];let cost=Math.abs(x-px)*.04;for(const e of q.traffic)if(e.state!=="withdraw"&&e.lane===lane&&Math.abs(e.y-py)<165)cost+=(165-Math.abs(e.y-py))*2;for(const o of q.hazards)if(Math.abs(o.x-x)<25&&Math.abs(o.y-py)<150)cost+=250;if(q.pickup_targets.some(p=>p.lane===lane&&p.y>100&&p.y<py))cost-=q.hp<75?90:30;for(const warning of q.warnings){if(warning.kind==="shot"&&Math.abs(warning.target[0]-x)<34)cost+=110;}if(q.boss.active){for(const t of q.boss.targets)if(Math.abs(t[0]-x)<34)cost+=180;if(q.boss.vulnerable)cost+=Math.abs(q.boss.position[0]-x)*1.5;}if(cost<bestCost){bestCost=cost;best=lane;}}
   const dx=q.lane_centers[best]-px,v=Math.abs(dx)<8?0:Math.sign(dx)*.95,rear=q.boss.rear||q.traffic.some(e=>e.state!=="withdraw"&&Math.abs(e.x-px)<36&&e.y>py-5&&e.y<py+210);
   const vyWorld=Math.abs(py-282)<9?0:Math.sign(282-py)*.8;
   const speedScale=Math.max(1,Math.hypot(v,vyWorld));
   const vx=(v*Math.cos(angle)-vyWorld*Math.sin(angle))/speedScale;
   const vy=(v*Math.sin(angle)+vyWorld*Math.cos(angle))/speedScale;
   if(mode==='pad'){await axis(vx,vy);await button(2,rear);}
   else if(mode==='touch'){
    const j=q.joystick,b=await page.locator('#canvas').boundingBox(),origin=await point(j,0);origin.x+=vx*j[2]*.43*b.width/q.view[0];origin.y+=vy*j[3]*.43*b.height/q.view[1];const fire=await point(q.actions.drive_fire,1),points=[origin,fire];if(rear)points.push(await point(q.actions.drive_mine,2));
    if(touchActive)await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:points});touchActive=true;
   }else{const next=new Set();
    if(Math.abs(vx)>.3)next.add(vx<0?'ArrowLeft':'ArrowRight');
    if(Math.abs(vy)>.3)next.add(vy<0?'ArrowUp':'ArrowDown');
    for(const key of held)if(!next.has(key))await page.keyboard.up(key);
    for(const key of next)if(!held.has(key))await page.keyboard.down(key);
    held=next;if(rear!==mine){if(rear)await page.mouse.down({button:'right'});else await page.mouse.up({button:'right'});mine=rear;}}
   await sleep(100);
  }
  q=await state();if(mode==='pad'){await axis(-.9);await wait(()=>window.__dbwQA.result_focus===0);await axis(0);}await tap(q.result[0]);await wait(()=>window.__dbwQA?.screen==='road_story');
  const steps=new Set(),frames=new Set();let rotated=false,reloaded=false,capturedCliffExit=false;const started=Date.now();
  if(mode==='touch'&&stage===0){
   await tap((await state()).skip);
   await wait(()=>window.__dbwQA.chapter.skip_dialogue);
  }
  while(true){
   q=await state();if(q.screen!=='road_story')break;assert.equal(q.interlude,stage+1);assert(q.fits,'compact dialogue must retain all words in its actual bounds');assert(!q.combat);assert(Date.now()-started<150000,'interlude timeout');
   if(q.chapter.step==='approach')assert(q.music.track.endsWith('eeriechoir.ogg')&&q.music.playing,'packaged cliff music is playing');
   if(q.cliff?.aion_car){assert(q.cliff.aion_car[1]-37>=q.cliff.edge_y,'car never crosses visible cliff rim');if(q.cliff.actors)frames.add(q.cliff.frame);if(['check','thanks','wreck'].includes(q.chapter.step))assert(!q.cliff.aion_visible,'Aion is seated before the exit');}
   if(!capturedCliffExit&&q.chapter.step==='aion_exit'&&q.elapsed>1.25&&q.elapsed<1.9&&q.cliff.actor_scale!==undefined){
    assert.equal(q.cliff.actor_scale,.9,'both actors are scaled by 90 percent only here');
    assert(q.cliff.aion_visible&&q.cliff.door>.95,'Aion exits only through the fully open passenger door');
    assert.equal(q.cliff.kurt_facing,'left','Kurt looks towards the car on his left');
    assert(Math.abs(q.cliff.aion_angle)>.08,'the stopped car keeps the yaw caused by impact');
    capturedCliffExit=true;
    await page.screenshot({path:out+'/interlude2-passenger-contact.png'});
   }
   if(q.chapter.step==='roadside'){
    assert.deepEqual(q.cast.map(actor=>actor.id),['aion','emre','eren']);
    assert.equal(q.caption_visible,mode!=='touch');
   }
   if(!steps.has(q.chapter.step)){
    steps.add(q.chapter.step);
    const png=await page.screenshot({path:out+`/interlude${stage+1}-${q.chapter.step}.png`});
    if(stage===0&&q.chapter.step==='race'&&q.view[1]>q.view[0]){
     result.greenFallbackPixels=await page.evaluate(async base64=>{
      const blob=await (await fetch('data:image/png;base64,'+base64)).blob();
      const image=await createImageBitmap(blob);
      const canvas=new OffscreenCanvas(image.width,image.height);
      const context=canvas.getContext('2d');
      context.drawImage(image,0,0);
      const {data}=context.getImageData(0,0,image.width,image.height);
      let count=0;
      for(let i=0;i<data.length;i+=4)if(data[i]===28&&data[i+1]===56&&data[i+2]===53)count++;
      return count;
     },png.toString('base64'));
     assert(result.greenFallbackPixels<10,'road art covers the lower edge throughout the portrait race');
    }
    if(stage===0&&q.chapter.step==='race'&&q.view[0]>q.view[1]){
     // 0.24.0: shoulder swaths must still fill both sides of a wide screen.
     result.sideVoidRatio=await page.evaluate(async base64=>{
      const blob=await (await fetch('data:image/png;base64,'+base64)).blob();
      const image=await createImageBitmap(blob);
      const canvas=new OffscreenCanvas(image.width,image.height);
      const context=canvas.getContext('2d');context.drawImage(image,0,0);
      const band=Math.floor(image.width*.1),top=Math.floor(image.height*.12),bottom=Math.floor(image.height*.7);
      let dark=0,total=0;
      for(const x0 of [0,image.width-band]){
       const {data}=context.getImageData(x0,top,band,bottom-top);
       for(let i=0;i<data.length;i+=4){total++;if(data[i]<22&&data[i+1]<22&&data[i+2]<26)dark++;}
      }
      return dark/total;
     },png.toString('base64'));
     assert(result.sideVoidRatio<.2,'roadside scenery fills both screen edges in the landscape race');
    }
   }
   if(q.paused){await tap(q.resume);continue;}
   if(stage===1&&q.chapter.step==='check'&&mode==='touch'&&!rotated){const pos=q.cliff.kurt_foot;await page.setViewportSize({width:844,height:390});await wait(()=>window.__dbwQA.paused);assert.deepEqual((await state()).cliff.kurt_foot,pos);await tap((await state()).resume);rotated=true;continue;}
   if(stage===1&&q.chapter.step==='thanks'&&mode==='keyboard'&&!reloaded){await page.reload();await wait(()=>window.__dbwQA?.screen==='title');await tap((await state()).play);await wait(()=>window.__dbwQA?.screen==='road_story');assert.equal((await state()).chapter.step,'thanks');reloaded=true;continue;}
   if(['race','trap','roadside','approach','impact','brake','exit','aion_exit'].includes(q.chapter.step)){await sleep(75);continue;}
   if(q.next_visible)await tap(q.next);await sleep(150);
  }
  assert(steps.has(stage===0?'trap':'impact'));
  if(stage===0)assert(steps.has('roadside'),'the rescue scene must survive one-tap skip');
  if(mode==='touch'&&stage===0)assert(steps.has('race')&&!steps.has('eren'),'skip all retains animation and passes the lines');
  else assert(steps.has(stage===0?'eren':'promise'));
  if(stage===1){if(result.combat[1].distance===finishes[1])assert(capturedCliffExit,'observed both actors during the passenger exit');assert(steps.has('aion_exit'),'passenger-side exit played');assert(frames.has(0)&&frames.has(1)&&frames.has(2)&&frames.has(3),'all four new Kurt poses actually play');result.cliffFrames=[...frames];result.cliffReload=reloaded;result.cliffRotation=rotated;}
  result.interludes.push({number:stage+1,steps:[...steps]});
  await wait(stage===0?()=>window.__dbwQA?.screen==='run':()=>window.__dbwQA?.screen==='ending');
 }
 let q=await state();assert.equal(q.title,'DEVAM EDECEK');assert.equal(q.stage,2);assert.equal(q.phase,'continued');assert.equal(q.scrollbars,0);
 const prose=[];while(true){q=await state();assert(q.reader.fits);prose.push(q.reader.text);if(q.reader.page+1===q.reader.pages)break;if(mode==='pad')await tapPad(15);else if(mode==='touch')await tap(q.reader.next);else await page.keyboard.press('ArrowRight');await sleep(180);}
 assert(prose.join(' ').includes('yeni bir araba'));assert(prose.join(' ').includes('oynanamaz'));await page.screenshot({path:out+'/continued.png'});
 if(mode==='touch')await page.setViewportSize({width:390,height:844});
 await page.reload();await wait(()=>window.__dbwQA?.screen==='title');await tap((await state()).play);await wait(()=>window.__dbwQA?.screen==='ending');assert.equal((await state()).phase,'continued');result.reopen='PASS: stays at continued; no unbuilt third stage';
 assert.deepEqual(result.errors,[]);result.status='PASS';console.log(JSON.stringify(result));
}catch(e){result.error=String(e);if(page)try{await page.screenshot({path:out+'/failure.png'});}catch{}throw e;}finally{fs.writeFileSync(out+'/linear-results.json',JSON.stringify(result,null,2)+'\n');await browser.close();}})().catch(e=>{console.error(e);process.exitCode=1;});
