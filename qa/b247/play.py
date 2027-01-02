"""One B247 evidence collection. Never merge. Review raw frames independently.
Fixtures were saved and reloaded by Godot 4.8 with the exact Web PCK in a disposable
home. See provenance.gd.txt. No customer files, cheats, debug flags or game hooks.
Only initial IDB fixture seeding, then real browser input. A separate slow-storage
case delays delivery of genuine IndexedDB reads. No fake success or writes.
"""
import base64, hashlib, http.server, json, struct, threading, time
import urllib.request as net
from urllib.error import HTTPError
from time import sleep, monotonic as clock
from pathlib import Path

class Local(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args):
        super().__init__(*args, directory="web")
    def log_message(self, *a):
        pass
    def do_GET(self):
        if self.path == "/blank":
            self.send_response(200)
            self.send_header("Content-Type","text/html")
            self.end_headers()
            self.wfile.write(b"<!doctype html><title>Disposable fixture loader</title>")
        else:
            super().do_GET()

db=json.loads(Path(__file__).with_name("fixtures.json").read_text())
server=http.server.ThreadingHTTPServer(("127.0.0.1",8080),Local)
threading.Thread(target=server.serve_forever,daemon=True).start()
url="http://127.0.0.1:8080/"
start=clock()
session=""
frames=0
W,H=844,390
case=""
def event(*items):
    print(round(clock()-start,3),case,*items,flush=True)
def wd(path,payload=None,method="POST"):
    data=json.dumps(payload or {}).encode() if method=="POST" else None
    q=net.Request("http://127.0.0.1:9515"+session+path,data,
                  {"Content-Type":"application/json"},method=method)
    try:
        with net.urlopen(q,timeout=25) as response:
            return json.load(response)["value"]
    except HTTPError as e:
        raise RuntimeError(e.read().decode()[:350]) from None
def cdp(cmd,**params):
    return wd("/goog/cdp/execute",dict(cmd=cmd,params=params))
def js(code,*args,wait=False):
    return wd("/execute/"+("async" if wait else "sync"),dict(script=code,args=args))
def log():
    for e in wd("/log",dict(type="browser")):
        line=e["message"]
        if "LOG:" in line or e["level"]=="SEVERE":
            event("browser",e["timestamp"],line[:300])
def resize(w,h,delay=.85):
    global W,H
    W,H=w,h
    cdp("Emulation.setDeviceMetricsOverride",width=w,height=h,deviceScaleFactor=1,mobile=False)
    sleep(delay)
def snap(label,delay=.25):
    global frames
    sleep(delay)
    b=base64.b64decode(cdp("Page.captureScreenshot",format="png")["data"])
    w,h=struct.unpack(">II",b[16:24])
    frames+=1
    name=f"{frames:03}-{case}-{label}-{w}x{h}.png"
    Path("evidence",name).write_bytes(b)
    event("screen",name,hashlib.sha256(b).hexdigest()[:12],
          js("return [innerWidth,innerHeight,document.querySelector('canvas')?.width,document.querySelector('canvas')?.height]"))
    log()
    if (w,h)!=(W,H):event("HOLD wrong capture size")
def sizes(label):
    snap(label)
    for w in [960,1168]:
        resize(w,540)
        snap(label)
    resize(844,390)
def finger(kind,x=0,y=0):
    p=[] if kind=="End" else [dict(x=round(x*H/540),y=round(y*H/540),id=0)]
    cdp("Input.dispatchTouchEvent",type="touch"+kind,touchPoints=p)
def tap(x,y):
    event("touch",x,y)
    finger("Start",x,y)
    sleep(.105)
    finger("End")
def hold(dx,dy,seconds):
    event("stick",dx,dy,seconds)
    finger("Start",170,380)
    sleep(.08)
    finger("Move",170+dx,380+dy)
    sleep(seconds)
    finger("End")
    sleep(.32)
def pausekey(key="p"):
    event("key",key)
    n=80 if key=="p" else 27
    for kind in ["rawKeyDown","keyUp"]:
        cdp("Input.dispatchKeyEvent",type=kind,code="KeyP" if key=="p" else key,key=key,windowsVirtualKeyCode=n,nativeVirtualKeyCode=n)
        sleep(.1)
    sleep(.45)
def land():
    wd("/url",dict(url=url+"index.html"))
    for _ in range(55):
        if js("return !!document.querySelector('canvas') && !document.querySelector('#status')?.checkVisibility({visibilityProperty:true})"):
            break
        sleep(.45)
    else:raise RuntimeError("loading overlay")
    snap("title",4.3)
def load(name):
    global case
    case=name
    event("fixture",hashlib.sha256(db[name].encode()).hexdigest())
    wd("/url",dict(url=url+"blank"))
    resize(844,390,.1)
    ok=js("""
    const [data,done]=arguments;
    const op=indexedDB.open('/userfs',21);
    op.onupgradeneeded=()=>op.result.createObjectStore('FILE_DATA').createIndex('timestamp','timestamp',{unique:false});
    op.onerror=()=>done('open failed');
    op.onsuccess=()=>{
      const d=op.result, tx=d.transaction('FILE_DATA','readwrite'), s=tx.objectStore('FILE_DATA');
      s.clear();
      s.put({timestamp:new Date(),mode:33188,contents:new TextEncoder().encode(data)},'/userfs/wrr_save.json');
      tx.oncomplete=()=>{d.close();done('seeded')};
      tx.onabort=()=>done('aborted');
    }
    """,db[name],wait=True)
    assert ok=="seeded",ok
    land()
    tap(340,406)
    snap("continue",2.8)
def begin(name):
    load(name)
    tap(479 if name=="reset" else 584,404 if name in ["reset","late"] else 422)
    snap("start",1.3)
def fight(name,y):
    load(name)
    tap(584,y)
    sleep(2.5)
    sizes("brief")
    tap(526,441)
    snap("before-heavy",.45)
    tap(910,458)
    snap("after-heavy",.14)
    snap("recovery",.53)
def use(tag):
    snap("before-"+tag)
    tap(1046,418)
    snap("after-"+tag,.6)
def burger():
    begin("serve")
    # Stick radial travel is 88 logical units. Stops at floor edges.
    hold(-35,-80,1.01)
    use("patty")
    hold(90,-25,1.9)
    use("yellow-grill")
    sleep(7.4)
    use("take-ready")
    def to_plate():
        hold(-88,88,2.9)
        hold(26,0,1.51)
    to_plate()
    use("plate-a")
    hold(-70,-88,1.97)
    use("bun")
    to_plate()
    use("same-plate")
    use("pickup")
    hold(90,0,1.85)
    use("pass")
    sizes("post-service")

def paused(name):
    begin(name)
    snap("initial",1.8)
    finger("Start",170,380)
    sleep(.1)
    finger("Move",216,380)
    sleep(.32)
    pausekey()
    finger("End")
    snap("released-under-menu")
    tap(311,329)
    snap("resume")
    snap("resume-clock",2.35)
    for order in ["menu-first","portrait-first"]:
        if order=="menu-first":
            pausekey()
            snap(order+"-pause")
        resize(390,844)
        snap(order+"-upright")
        pausekey()
        pausekey("Escape")
        snap(order+"-keys-while-upright")
        # On Web the public controls ignore P and Escape in portrait. The
        # native test calls menu.pause directly here. Do not simulate that.
        resize(844,390)
        snap(order+"-level")
        if order=="portrait-first":
            pausekey()
            snap(order+"-pause")
        pausekey()
        snap(order+"-released")
        snap(order+"-clock",2.6)
    if name=="reset":
        hold(85,-77,1.65)
        use("reset")
        snap("clock-after-real-use",3.5)
def save_case():
    load("home")
    # Hold only the storage reader's delivery, after cold Continue.
    js("""
    const real=IDBObjectStore.prototype.get;
    const pending=[];
    window.gate={pending,release(){
      IDBObjectStore.prototype.get=real;
      const n=pending.length;
      for (const callback of pending.splice(0)) callback();
      return n;
    }};
    IDBObjectStore.prototype.get=function(key) {
      const q=real.apply(this,arguments);
      if(key==='/userfs/wrr_save.json' && this.name==='FILE_DATA'){
        q.addEventListener('success',e=>{
          const send=q.onsuccess;
          if(typeof send==='function'){
            e.stopImmediatePropagation();
            pending.push(()=>send.call(q,e));
          }
        },{once:true});
      }
      return q;
    };
    """)
    def state():
        event("real ack audit",js("return [performance.now(),gate.pending.length,window.wrrAsk,window.wrrKept]"))
    tap(1087,35)
    snap("saving",1.35)
    state()
    snap("first-prompt",8.6)
    state()
    snap("pending-choice",1.35)
    tap(584,343)
    snap("go-on",2.2)
    state()
    tap(340,406)
    snap("return-home",2.5)
    tap(1087,35)
    snap("second-saving",.45)
    snap("new-prompt",2.2)
    state()
    snap("still-waiting",1.4)
    event("release real callbacks",js("return gate.release()"))
    snap("ack",2.2)
    state()
    wd("/url",dict(url=url+"blank"))
    land()
    tap(340,406)
    snap("cold-continue",3)
def retry():
    begin("retry")
    sizes("help-after-F")
    resize(390,844)
    snap("rotate")
    resize(844,390)
    snap("back")
def late():
    begin("late")
    # Standard 150 s shift. No orders attempted. Record rail and let it settle.
    base=clock()
    for sec in [23,43,49,56,60,61.4,63,65,67,69,73,80,101,130,154]:
        sleep(max(0,base+sec-clock()))
        tag="elapsed-"+str(sec)
        if sec in [49,69]:
            sizes(tag)
        else:
            snap(tag,0)
    for i in range(12):
        paid=js("""
        const done=arguments[0],o=indexedDB.open('/userfs');
        o.onsuccess=()=>{
          const d=o.result,q=d.transaction('FILE_DATA').objectStore('FILE_DATA').get('/userfs/wrr_save.json');
          q.onsuccess=()=>{
            d.close();
            const s=JSON.parse(new TextDecoder().decode(q.result.contents));
            done([s.day,s.last_grade,s.last_pay,s.cash,s.done_today]);
          }
        }
        """,wait=True)
        event("persisted",paid)
        if paid[1]:
            break
        snap("await-result-"+str(i),5)
    sleep(2)
    sizes("end")
    if paid[1]!="F":event("HOLD no F receipt")
driver=wd("/session",{"capabilities":{"alwaysMatch":{
    "browserName":"chrome","goog:loggingPrefs":{"browser":"ALL"},
    "goog:chromeOptions":{"args":["--headless","--window-size=1280,900","--use-angle=swiftshader",
        "--disable-dev-shm-usage","--mute-audio"]}}}})
session="/session/"+driver["sessionId"]
event("Chrome",driver["capabilities"]["browserVersion"])
cdp("Emulation.setTouchEmulationEnabled",enabled=True,maxTouchPoints=5)
failed=[]
try:
    for name,test in [
        ("seat",lambda:fight("seat",367)),("dine",lambda:fight("dine",385)),
        ("porch",lambda:fight("porch",388)),("serve",burger),
        ("normal",lambda:paused("normal")),("reset",lambda:paused("reset")),
        ("home",save_case),("retry",retry),("late",late)]:
        try:
            test()
        except Exception as e:
            event("HOLD",name,repr(e))
            failed.append(name)
            try:snap("interrupted")
            except Exception:pass
            if len(failed)>=3:break
finally:
    wd("",method="DELETE")
    server.shutdown()
    event("captured",frames,"exceptions",failed,"independent review required")
    with Path("evidence/frames.sha256").open("w") as logbook:
        for p in sorted(Path("evidence").glob("*.png")):
            print(hashlib.sha256(p.read_bytes()).hexdigest(),p.name,file=logbook)
if failed:raise SystemExit(1)
