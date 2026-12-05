// Used only by the loopback test server. Normal Safari tabs receive native touches.
(async () => {
  const params = new URLSearchParams(location.search);
  const run = params.get('measurement');
  if (location.hostname !== '127.0.0.1' || !run) return;
  const delay = ms => new Promise(resolve => setTimeout(resolve,ms));
  const post = row => fetch('/observations',{method:'POST',body:JSON.stringify({run,...row})});
  const until = async (check,ms) => {
    const end = performance.now()+ms;
    while (!check()) {
      if (performance.now()>end) return false;
      await delay(150);
    }
    return true;
  };
  if (!await until(()=>window.csuPolish?.touch && window.csuPlayableAt,120000)) {
    await post({type:'error',reason:'game did not become playable'});
    return;
  }
  if (params.has('gestures')) {
    const surface = document.querySelector('canvas');
    surface.setAttribute('role','img');
    surface.setAttribute('aria-label','Game touch surface');
    const events=[];
    let peak=0;
    for (const type of ['touchstart','touchend','touchcancel']) {
      document.addEventListener(type,e=>{
        peak=Math.max(peak,e.touches.length);
        for(const p of e.changedTouches) events.push([type,p.clientX,p.clientY]);
        if(events.length>60) events.splice(0,events.length-60);
      },true);
    }
    setInterval(()=>post({type:'touch',peak,events,game:csuPolish,frame:[innerWidth,innerHeight],screenSize:[screen.width,screen.height],visible:document.visibilityState}),220);
    return;
  }
  const views=await (await fetch('/views.json')).json();
  if (params.has('reverse')) views.reverse(); // Replay the full route in the opposite order.
  const selected=params.get('views')?.split(',');
  for (const {name,at,id} of views) {
    if(selected && !selected.includes(name))continue;
    const chunk=id.replace('_lumen','_LUMEN');
    csuPolishPlace(...at,chunk);
    await delay(300);
    const near=()=>Math.hypot(csuPolish.xy[0]-at[0],csuPolish.xy[1]-at[2])<2;
    const placed=await until(()=>!csuPolish.placing && csuPolish.chunks.includes(chunk) && near() && csuPolish.indoor,20000);
    if(!placed) {
      await post({name,error:'placement',inside:csuPolish.indoor,at:csuPolish.xy,
        loaded:csuPolish.chunks.includes(chunk),placing:csuPolish.placing,visible:document.visibilityState});
      continue;
    }
    await delay(4000);
    const samples=[], scales=[];
    const firstDrawn=csuPolish.drawnFrames, firstEngineMs=csuPolish.engineMs;
    const started=performance.now();
    let frameCount=0;
    let lastCallback=started, longestFrame=0;
    const buckets=[];
    let active=true;
    let stayedVisible=document.visibilityState === "visible";
    const visibility=()=>{if(document.hidden)stayedVisible=false;};
    document.addEventListener("visibilitychange",visibility);
    const raf=()=>{
      if (!active) return;
      const time=performance.now();
      longestFrame=Math.max(longestFrame,time-lastCallback);
      lastCallback=time;
      frameCount++;
      requestAnimationFrame(raf);
    };
    requestAnimationFrame(raf);
    for(let i=0;i<4;i++){
      const tick=performance.now(), prior=frameCount;
      await delay(1050);
      samples.push(csuPolish.fps);
      scales.push(csuPolish.scale);
      buckets.push(Math.round(1000*(frameCount-prior)/(performance.now()-tick)));
    }
    active=false;
    document.removeEventListener("visibilitychange",visibility);
    const elapsedMs=performance.now()-started;
    const avg=1000*frameCount/elapsedMs;
    longestFrame=Math.max(longestFrame,performance.now()-lastCallback);
    // The game publishes both counters together. Count rendered engine frames even
    // if WebKit delays the independent requestAnimationFrame callback.
    const engineElapsed=csuPolish.engineMs-firstEngineMs;
    const drawnCount=csuPolish.drawnFrames-firstDrawn;
    const drawnFps=engineElapsed>0 ? 1000*drawnCount/engineElapsed : null;
    const drawnWallFps=Number.isFinite(drawnCount) ? 1000*drawnCount/elapsedMs : null;
    const stats=window.csuStats || {};
    await post({name,id,samples,scales,draws:stats.draw_calls,triangles:stats.primitives,processMs:stats.process_ms,physicsMs:stats.physics_ms,renderCpuMs:stats.render_cpu_ms,renderGpuMs:stats.render_gpu_ms,canvas:[document.querySelector("canvas").width,document.querySelector("canvas").height],rafFps:+avg.toFixed(1),drawnCount,engineElapsedMs:engineElapsed,drawnWallFps:drawnWallFps === null ? null : +drawnWallFps.toFixed(1),drawnFps:drawnFps === null ? null : +drawnFps.toFixed(1),buckets,longestFrameMs:Math.round(longestFrame),frameCount,elapsedMs:Math.round(elapsedMs),inside:csuPolish.indoor,near:near(),visible:stayedVisible ? document.visibilityState : "interrupted",viewport:[innerWidth,innerHeight]});
  }
  await post({type:'done'});
})();
