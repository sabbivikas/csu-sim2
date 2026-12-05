import os,json,time,urllib.request,urllib.error,subprocess,sys,base64
from pathlib import Path
os.chdir(Path(__file__).resolve().parents[2])
name,device=sys.argv[1:3]
out=Path('shots/polish/safari');out.mkdir(exist_ok=True,parents=True)
def req(path,payload=None,method=None):
    r=urllib.request.Request(os.environ.get('POLISH_DRIVER','http://localhost:8966')+path, data=json.dumps(payload).encode() if payload is not None else None, headers={'Content-Type':'application/json'}, method=method)
    try:
        return json.load(urllib.request.urlopen(r,timeout=150))['value']
    except urllib.error.HTTPError as e: raise RuntimeError(e.read().decode())
sid=req('/session',{'capabilities':{'alwaysMatch':{'browserName':'Safari','platformName':'iOS','safari:useSimulator':True,'safari:deviceUDID':device}}})['sessionId']
base='/session/'+sid
def js(expr):return req(base+'/execute/sync',{'script':'return '+expr,'args':[]})
def wait(expr,timeout=110):
    start=time.monotonic()
    while time.monotonic()-start<timeout:
        v=js(expr)
        if v:return v
        time.sleep(.3)
    raise TimeoutError(expr)
def shot(label):
    (out/(name+'-'+label+'.png')).write_bytes(base64.b64decode(req(base+'/screenshot')))
def tap(xy):
    w,h=js('[innerWidth,innerHeight]')
    x,y=[round(xy[0]*w),round(xy[1]*h)]
    moves=[{'type':'pointerMove','duration':0,'x':x,'y':y},{'type':'pointerDown','button':0},{'type':'pause','duration':100},{'type':'pointerUp','button':0}]
    req(base+'/actions',{'actions':[{'type':'pointer','id':'thumb','parameters':{'pointerType':'touch'},'actions':moves}]})
def rotate(target):
    w,h=js('[innerWidth,innerHeight]')
    if (w>h)==(target=='Landscape'):return
    subprocess.run(['xcodebuild','-quiet','test-without-building','-xctestrun',os.environ['POLISH_ROTATION_TEST'],'-destination','id='+device,'-parallel-testing-enabled','NO','-only-testing:RotateTests/Rotation/test'+target],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    wait('innerWidth '+('>' if target=='Landscape' else '<')+' innerHeight');time.sleep(1)
def named_tap(label,condition):
    for attempt in range(2):
        pt=js('csuPolish.controls['+json.dumps(label)+']')
        if js(condition):return True
        if pt:tap(pt)
        try: return bool(wait(condition,4))
        except TimeoutError: continue
    return False
failures = []
try:
    req(base+'/url',{'url':os.environ.get('POLISH_WEB','http://127.0.0.1:8964')+'/?polish-qa&server=off&notitle&touch&weather=off&time=2026-12-02T12:15'})
    wait('window.csuPolish?.touch && window.csuPlayableAt',160)
    for orientation in ([] if '--fps-only' in sys.argv else ['Portrait','Landscape']):
        rotate(orientation);time.sleep(1.3)
        s=js('csuPolish');dims=js('[innerWidth,innerHeight]');shot(orientation+'-play')
        result={'device':name,'orientation':orientation,'viewport':dims}
        for action,expr in [('run','csuPolish.running'),('view','[csuPolish.shoulder,csuPolish.firstPerson].join()')]:
            old=js(expr);tap(js('csuPolish.buttons.'+action))
            try: result[action]=bool(wait('('+expr+')!== '+json.dumps(old),4))
            except TimeoutError: result[action]=False
        ground=js('csuPolish.height')
        tap(js('csuPolish.buttons.jump'))
        try: result['jump']=bool(wait('csuPolish.height > '+str(ground+.10),2))
        except TimeoutError: result['jump']=False
        script=Path('tools/polish/webkit_touch.js').read_text()
        result['browserTouchReplay']=req(base+'/execute/async',{'script':script+'; const done = arguments[arguments.length-1]; checkTwoThumbs().then(done,e=>done({error:String(e)}));','args':[]})
        result['menu']=named_tap('Campus menu','csuPolish.frozen && csuPolish.controls["Close menu"]')
        shot(orientation+'-menu')
        result['settings']=named_tap('Settings','csuPolish.controls.Resume')
        if result['settings']:shot(orientation+'-settings')
        result['resume']=named_tap('Resume','csuPolish.touch && !csuPolish.frozen')
        if not result['resume']: named_tap('Close menu','csuPolish.touch')
        print(json.dumps(result),flush=True)
        if not all(result[k] for k in ['run','view','jump','menu','settings','resume']) or not result['browserTouchReplay'].get('passed'):
            failures.append(orientation)
    if '--fps' in sys.argv or '--fps-only' in sys.argv:
        rotate('Landscape')
        for v in json.load(open('shots/polish/views.json')):
            if os.environ.get('POLISH_VIEWS') and v['name'] not in os.environ['POLISH_VIEWS'].split(','):continue
            chunk=v['id'].replace('_lumen','_LUMEN')
            js('csuPolishPlace('+','.join(map(str,v['at']))+','+json.dumps(chunk)+')')
            near='Math.hypot(csuPolish.xy[0]-('+str(v['at'][0])+'),csuPolish.xy[1]-('+str(v['at'][2])+'))<2'
            try:wait('!csuPolish.placing && csuPolish.chunks.includes('+json.dumps(chunk)+') && '+near,14)
            except TimeoutError:
                print(json.dumps({'device':name,'name':v['name'],'error':'placement timeout'}),flush=True);continue
            time.sleep(float(os.environ.get('POLISH_SETTLE','2.5')))
            samples=[]
            for i in range(4):
                time.sleep(1.05);samples.append(js('csuPolish.fps'))
            print(json.dumps({'device':name,'name':v['name'],'samples':samples,'height':js('csuPolish.height'),'inside':js('csuPolish.indoor')}),flush=True)
finally:
    req(base,method='DELETE')

if failures:
    sys.exit("Failed touch checks in " + ", ".join(failures))
