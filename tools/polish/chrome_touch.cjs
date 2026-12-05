// Drive the exported game through Chromium's actual multi-touch input.
const { chromium } = require('playwright-core');
const profiles = [[402,874], [874,402], [820,1180], [1180,820]];
(async () => {
  const browser = await chromium.launch({channel:'chrome', headless:true, args:['--enable-gpu']});
  try {
    for (const [width,height] of profiles) {
      const context = await browser.newContext({viewport:{width,height}, isMobile:true, hasTouch:true});
      const page = await context.newPage();
      const cdp = await context.newCDPSession(page);
      await page.goto((process.env.POLISH_WEB || 'http://127.0.0.1:8964')+'/?polish-qa&phone&touch&notitle&server=off&weather=off&time=2026-12-02T12:15');
      await page.waitForFunction('window.csuPolish?.touch && window.csuPlayableAt',null,{timeout:120000});
      const state=()=>page.evaluate(()=>window.csuPolish);
      const tap=async pt=>page.touchscreen.tap(pt[0]*width,pt[1]*height);
      const wait=async expr=>{try {await page.waitForFunction(expr,null,{timeout:9000});return true;}catch{return false;}};
      const s=await state();
      const report={width,height};
      await tap(s.buttons.run);
      report.run=await wait('csuPolish.running !== '+s.running);
      await tap(s.buttons.view);
      report.view=await wait('csuPolish.shoulder !== '+s.shoulder);
      const start=await state();
      const points=[{x:width*.17,y:height*.66,id:1},{x:width*.56,y:height*.56,id:2}];
      const dispatch=(type,touchPoints)=>cdp.send('Input.dispatchTouchEvent',{type,touchPoints});
      await dispatch('touchStart',points);
      for(let i=1;i<=8;i++){
        await dispatch('touchMove',[{...points[0],y:points[0].y-i*3.2},{...points[1],x:points[1].x+i*5}]);
        await page.waitForTimeout(70);
      }
      await page.waitForTimeout(650);
      const held=await state();
      await dispatch('touchEnd',[]);
      report.released=await wait('csuPolish.stick === 0');
      report.stick=held.stick;
      report.distance=Math.hypot(held.xy[0]-start.xy[0],held.xy[1]-start.xy[1]);
      report.yaw=Math.abs(held.yaw-start.yaw);
      // A shared movement delta previously turned the 40 px swipe by up to 2.96 radians.
      const expectedYaw=2.25*40/Math.min(width,height);
      report.sensitivity=Math.abs(report.yaw-expectedYaw)<0.04;
      for (const [key,test] of [['Campus menu','csuPolish.controls["Close menu"]'],['Settings','csuPolish.controls.Resume'],['Resume','csuPolish.touch && !csuPolish.frozen']]){
        const pos=(await state()).controls[key];
        if(pos) await tap(pos);
        report[key]=Boolean(pos) && await wait(test);
      }
      console.log(JSON.stringify(report));
      if (!report.run || !report.view || !report.released || !report.sensitivity || report.distance<0.1 || !report.stick || !report['Campus menu'] || !report.Settings || !report.Resume) process.exitCode=1;
      await context.close();
    }
  } finally {await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
