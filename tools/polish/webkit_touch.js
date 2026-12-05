// Browser-level replay for Safari WebDriver. Production never loads this script.
// The result describes injected touch events, separately from native digitizer tests.
async function checkTwoThumbs() {
  const canvas = document.querySelector('canvas');
  const wait = ms => new Promise(resolve => setTimeout(resolve, ms));
  function finger(id, x, y) {
    const options = {identifier:id,target:canvas,clientX:x,clientY:y,pageX:x,pageY:y,screenX:x,screenY:y};
    try { return new Touch(options); } catch { return options; }
  }
  function dispatch(type, active, changed) {
    const lists = {touches:active,targetTouches:active,changedTouches:changed};
    let event;
    try {
      event = new TouchEvent(type, {bubbles:true,cancelable:true,view:window,...lists});
      if (event.changedTouches.length !== changed.length) throw Error('Touch list unavailable');
    } catch {
      event = new Event(type, {bubbles:true,cancelable:true});
      for (const [key,value] of Object.entries(lists)) Object.defineProperty(event,key,{value});
    }
    canvas.dispatchEvent(event);
  }
  const w=innerWidth, h=innerHeight;
  const before=window.csuPolish;
  let left=finger(1,w*.17,h*.66), right=finger(2,w*.56,h*.51);
  dispatch('touchstart',[left],[left]);
  dispatch('touchstart',[left,right],[right]);
  for (let i=1; i<=8; i++) {
    left=finger(1,w*.17,h*(.66-.14*i/8));
    right=finger(2,w*.56+5*i,h*.51);
    dispatch('touchmove',[left,right],[left,right]);
    await wait(80);
  }
  await wait(480);
  const held=window.csuPolish;
  dispatch('touchend',[right],[left]);
  dispatch('touchend',[],[right]);
  await wait(400);
  const yaw=Math.abs(Math.atan2(Math.sin(held.yaw-before.yaw), Math.cos(held.yaw-before.yaw)));
  const distance=Math.hypot(held.xy[0]-before.xy[0],held.xy[1]-before.xy[1]);
  const sensitivity = Math.abs(yaw-2.25*40/Math.min(w,h)) < 0.04;
  return {yaw, distance, sensitivity, stick:held.stick, released:csuPolish.stick===0,
          passed:sensitivity && distance>0.1 && held.stick>0 && csuPolish.stick===0};
}
