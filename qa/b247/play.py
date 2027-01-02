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

import re, subprocess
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
lines=[]
holds=[]
def must(ok,what):
    if not ok:
        event("STOP",what)
        raise RuntimeError(what)
    event("verified",what)
def check(ok,what):
    event("observed" if ok else "HOLD",what)
    if not ok:holds.append(case+" "+what)
def log():
    for e in wd("/log",dict(type="browser")):
        line=e["message"]
        if "LOG:" in line or e["level"]=="SEVERE":
            event("browser",e["timestamp"],line[:300])
            lines.append(line)
def heard(word):
    return any(word in s for s in lines)
def waitlog(word,seconds=9):
    until=clock()+seconds
    while not heard(word) and clock()<until:
        sleep(.18)
        log()
    must(heard(word),word)
def maskdiff(a,b):
    return sum(x!=y for x,y in zip(a,b))
def meter(b):
    return json.loads(subprocess.check_output(["node",str(Path(__file__).with_name("measure.cjs"))],input=b))
def resize(w,h,delay=.75):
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
    must((w,h)==(W,H),f"size {W}x{H}")
    m=meter(b)
    event("visible", {k:(v.count("1") if k in ["clock","score"] else v) for k,v in m.items()})
    return m
def sizes(label,first=None):
    captures=[first or snap(label)]
    for w in [960,1168]:
        resize(w,540)
        captures.append(snap(label))
    resize(844,390)
    return captures
def finger(kind,x=0,y=0):
    p=[] if kind=="End" else [dict(x=round(x*H/540),y=round(y*H/540),id=0)]
    cdp("Input.dispatchTouchEvent",type="touch"+kind,touchPoints=p)
def tap(x,y):
    event("touch",x,y)
    finger("Start",x,y)
    sleep(.105)
    finger("End")
def elapsed_frames(seconds):
    # Wait for rendered frames, counting at most the stock 8 physics ticks
    # per frame. No interception, clock, or simulation modifications.
    actual=js("""
      const [goal,done]=arguments;
      const start=performance.now();let last=start,total=0,n=0;
      function step(){
        const now=performance.now();
        total+=Math.min(now-last,1000*8/60);
        last=now;n++;
        if(total>=goal*1000||now-start>18500)done([n,total,now-start]);
        else requestAnimationFrame(step)
      }
      requestAnimationFrame(step)
    """,seconds,wait=True)
    event("elapsed frames, capped ms, wall ms",actual)
def hold(dx,dy,seconds):
    event("stick",dx,dy,seconds)
    finger("Start",170,380)
    sleep(.09)
    finger("Move",170+dx,380+dy)
    try: elapsed_frames(seconds)
    finally:finger("End")
    sleep(.36)
def pausekey(key="p"):
    event("key",key)
    n=80 if key=="p" else 27
    for kind in ["rawKeyDown","keyUp"]:
        cdp("Input.dispatchKeyEvent",type=kind,code="KeyP" if key=="p" else key,key=key,windowsVirtualKeyCode=n,nativeVirtualKeyCode=n)
        sleep(.1)
    sleep(.45)

# Open an existing engine-created database. No creation, clearing, or
# guessed absolute path. Preserve directories, mode and typed array format.
def storage(write=None,expected=None):
    r=js("""
    const [data,expect,done]=arguments, o=indexedDB.open('/userfs');
    o.onupgradeneeded=()=>o.transaction.abort();
    o.onerror=()=>done({error:'no game db'});
    o.onsuccess=()=>{
      const d=o.result;
      if(!d.objectStoreNames.contains("FILE_DATA")){
        d.close();done({error:'FILE_DATA missing'});return;
      }
      const tx=d.transaction('FILE_DATA',data===null?'readonly':'readwrite');
      const s=tx.objectStore('FILE_DATA');let result={error:'no real save'};
      tx.oncomplete=()=>{d.close();done(result)};
      tx.onabort=()=>{d.close();done({error:'aborted'})};
      s.getAllKeys().onsuccess=e=>{
        const keys=e.target.result.filter(k=>typeof k==='string' && k.endsWith('/wrr_save.json'));
        if(keys.length!==1 || (expect!==null && keys[0]!==expect))return;
        const key=keys[0];
        s.get(key).onsuccess=ev=>{
          const f=ev.target.result;
          if(!f||!ArrayBuffer.isView(f.contents)||f.contents.BYTES_PER_ELEMENT!==1||!Number.isInteger(f.mode))return;
          result={key,mode:f.mode,type:f.contents.constructor.name,
                  stamp:String(f.timestamp),bytes:f.contents.length,
                  raw:new TextDecoder().decode(f.contents)};
          if(data!==null){
            f.contents=new f.contents.constructor(new TextEncoder().encode(data));
            f.timestamp=new Date();
            s.put(f,key);
            result.committed=true;
          }
        };
      }
    }""",write,expected,wait=True)
    return r
def icon():
    wd("/url",dict(url=url+"index.icon.png"))
    must(js("return location.pathname")=="/index.icon.png","same-origin icon")
def land():
    lines.clear()
    resize(844,390,.1)
    wd("/url",dict(url=url+"index.html"))
    waitlog("Screen: title",26)
    return snap("title",3.5)
def fresh(label):
    global session,case,key
    case=label+"-discovery"
    session=""
    driver=wd("/session",{"capabilities":{"alwaysMatch":{
        "browserName":"chrome","goog:loggingPrefs":{"browser":"ALL"},
        "goog:chromeOptions":{"args":["--headless","--window-size=1280,900","--use-angle=swiftshader",
            "--disable-dev-shm-usage","--mute-audio"]}}}})
    session="/session/"+driver["sessionId"]
    event("fresh disposable ChromeDriver profile",label,driver["capabilities"]["browserVersion"])
    cdp("Emulation.setTouchEmulationEnabled",enabled=True,maxTouchPoints=5)
    title=land()
    must(title["new"]>1100 and title["cont"]<800,"fresh red NEW GAME")
    tap(253,406)
    waitlog("New game. Day 1",14)
    waitlog("Screen: home",15)
    snap("normal-new-game",3.6)
    for _ in range(18):
        r=storage()
        if "key" in r:break
        sleep(.45)
    must("key" in r,"engine committed personal save in disposable profile")
    icon()
    r=storage(expected=r["key"])
    event("engine save shape",{k:v for k,v in r.items() if k!="raw"})
    key=r["key"]
    s=json.loads(r["raw"])
    must(s["day"]==1 and s["slot"]=="morning" and s["version"]==7,"normal writer day 1 morning v7")
def enter(d,route):
    title=land()
    must(title["cont"]>1000,"visible teal Continue in title row")
    tap(340,406)
    waitlog("Loaded save: day %d, %s."%(d["day"],d["slot"]),14)
    waitlog("Screen: "+route,16)
    return snap("reopened-"+route,1.55)
def load(name):
    global case
    case=name
    icon()
    data=db[name]
    d=json.loads(data)
    event("synthetic production-writer fixture",name,d["day"],d["slot"],d["run_seed"],d["done_today"],hashlib.sha256(data.encode()).hexdigest())
    a=storage(data,key)
    must(a.get("committed"),"transaction completed at engine key")
    b=storage(expected=key)
    must(b.get("raw")==data and a["mode"]==b["mode"] and b["bytes"]==len(data.encode()),"independent byte readback")
    return enter(d,"story" if name in ("seat","dine","porch") else "home" if name=="home" else "kitchen")
def begin(name):
    m=load(name)
    must(m["start"]>900 and m["paper"]>16000,"Start Shift panel")
    if name in ("normal","reset"):
        must((m["backup"]>1100)==(name=="reset"),"correct Day 3 backup button state")
    tap(479 if name=="reset" else 584,404 if name in ("reset","late") else 422)
    waitlog("Shift starts (150 s).")
    m=snap("start",1.4)
    if name in ("normal","reset"):
        must(m["stick"]>1050 and m["clock"].count("1")>35,"real active shift HUD and released stick")
        must((m["first"]>1100)==(name=="normal"),"seed 31 ticket vs seed 30 paused rail")
    return m
def compare_clock(a,b,moving,what):
    diff=maskdiff(a["clock"],b["clock"])
    event("clock white mask difference",diff,what)
    check(diff>=12 if moving else diff<12,what)
def menu(m):
    return m["paper"]>16000 and m["pause"]>1500
def pause_matrix(name):
    first=begin(name)
    ordinary=name=="normal"
    finger("Start",170,380)
    sleep(.1)
    finger("Move",228,380)
    motion=snap("steering",.23)
    pausekey()
    finger("End")
    m=snap("released-under-menu",.6)
    must(menu(m),"pause menu actually opened")
    tap(311,329)
    m=snap("resume",.85)
    must(not menu(m) and m["stick"]>1050 and motion["stick"]<900,"real stick displaced then recentered on release")
    later=snap("resume-clock",3)
    must(later["stick"]>1050,"stick remains released")
    compare_clock(m,later,ordinary,"Resume clock follows shift condition")
    for order in ["menu-first","portrait-first"]:
        if order=="menu-first":
            pausekey()
            must(menu(snap(order+"-pause")),"menu before rotation")
        resize(390,844)
        portrait=snap(order+"-upright")
        pausekey()
        pausekey("Escape")
        locked=snap(order+"-keys-while-upright")
        check(min(portrait["upright"],locked["upright"])>550,order+" portrait warning visible through keys")
        resize(844,390)
        level=snap(order+"-level")
        if order=="portrait-first":
            # Web ignores keys while upright and cannot request a native
            # OS suspend. Exercise the public action after returning level.
            must(not menu(level),"upright first, no menu via blocked keys")
            pausekey()
            level=snap(order+"-pause")
        must(menu(level),"menu present before P")
        pausekey()
        a=snap(order+"-released",.65)
        b=snap(order+"-clock",3)
        must(not menu(b) and b["stick"]>1050,"unpaused and released "+order)
        compare_clock(a,b,ordinary,order+" clock follows shift condition")
    if not ordinary:
        compare_clock(first,b,False,"no ticket clock creep until real USE")
        hold(85,-77,1.98)
        ready=snap("grill-before-USE")
        must(ready["use"]>2400 and ready["first"]<1100,"available reset at grill with no tickets")
        tap(1046,418)
        done=snap("grill-after-USE",1)
        later=snap("grill-after-clock",3.2)
        check(later["first"]>1100 and later["stick"]>1050,"first ticket after reset")
        compare_clock(done,later,True,"grill clock only advances after reset")
def close():
    global session
    if session:
        wd("",method="DELETE")
        session=""
def fight(name,y):
    load(name)
    tap(584,y)
    waitlog("Screen: street",16)
    sleep(1.5)
    brief=sizes("brief")
    check(all(m["paper"]>12000 and m["heavy"]>1300 for m in brief),"brief + red HEAVY visible across three widths")
    tap(526,441)
    m=snap("before-heavy",.45)
    must(m["paper"]<10000,"brief dismissed")
    tap(910,458)
    snap("after-heavy",.08)
    snap("recovery",.5)
def use(tag):
    m=snap("before-"+tag,.18)
    must(m["use"]>2200,"yellow USE available "+tag)
    tap(1046,418)
    return snap("after-"+tag,.48)
def burger():
    opening=begin("serve")
    check(opening["hint"]>100,"first-service guidance")
    # Floor clamps at x +/-3.4 and y +/-2.2. The real stick covers 4m/s.
    # Start from an edge to keep partial travel reproducible on slow screens.
    hold(-33,-82,1.03)
    use("patty")
    hold(90,-25,1.84)
    use("yellow-grill")
    elapsed_frames(6.45)
    use("take-ready")
    def plate():
        hold(-88,88,2.78)
        hold(24,0,1.57)
    plate()
    use("plate-a")
    hold(-70,-88,1.95)
    use("bun")
    plate()
    use("same-plate")
    use("pickup")
    hold(90,0,1.64)
    served=use("pass")
    check(served["use"]<1800 and maskdiff(opening["score"],served["score"])>8,"serve changed score and consumed plate")
    sizes("post-service",served)
def retry():
    m=begin("retry")
    check(all(f["hint"]>80 for f in sizes("help-after-F",m)),"visible retry guidance at three widths")
    resize(390,844)
    check(snap("rotate")["upright"]>550,"turn phone")
    resize(844,390)
    check(snap("back")["stick"]>1050,"landscape HUD returned")
def save_case():
    load("home")
    # Limit fault injection to the existing app acknowledgement request.
    # Delay delivery of already-successful reads. Never manufacture a value.
    js("""
    const file=arguments[0]; const real=IDBObjectStore.prototype.get;
    const pending=[];
    window.gate={pending,release(){
      IDBObjectStore.prototype.get=real;
      const n=pending.length;
      for (const callback of pending.splice(0)) callback();
      return n;
    }};
    IDBObjectStore.prototype.get=function(key) {
      const q=real.apply(this,arguments);
      if(key===file && this.name==='FILE_DATA'){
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
    """,key)
    def state():
        a=js("return [performance.now(),gate.pending.length,window.wrrAsk,window.wrrKept]")
        event("clock ms, withheld, asked, kept",a)
        return a
    t=clock()
    tap(1087,35)
    snap("saving",1.25)
    state()
    m=snap("first-prompt",8.65)
    a=state()
    must(clock()-t>8 and m["prompt"]>950 and m["paper"]>15000 and a[1]>0,"first prompt, reads still withheld")
    snap("pending-choice",1.35)
    lines.clear()
    tap(584,343)
    waitlog("Screen: title")
    title=snap("go-on",1.6)
    must(title["cont"]>900,"title with continue while unacknowledged")
    state()
    lines.clear()
    tap(340,406)
    waitlog("Loaded save: day 2, morning.")
    waitlog("Screen: home")
    snap("return-home",1.75)
    t=clock()
    tap(1087,35)
    snap("second-saving",.4)
    m=snap("new-prompt",2.1)
    b=state()
    must(clock()-t>1 and m["prompt"]>950 and m["paper"]>15000 and b[1]>0 and b[3]!=b[2],"fresh pending prompt after one second")
    snap("still-waiting",1.35)
    count=js("return gate.release()")
    event("released genuine read callbacks",count)
    waitlog("Screen: title",12)
    snap("ack",1.2)
    c=state()
    check(count>0 and c[3]==c[2] and c[2] is not None,"engine accepted latest storage result")
    icon()
    cold=json.loads(storage(expected=key)["raw"])
    check(cold["day"]==2 and cold["slot"]=="morning","persisted day 2")
    enter(cold,"home")
def late():
    begin("late")
    # Wait for real arrivals. The three frames must show the full 2+1+1 rail.
    def full(m):
        return min(m[k] for k in ("first","second","third","fourth"))>680
    found=False
    t=clock()
    while clock()-t<245:
        d=clock()-t
        sleep(6 if d<40 else 1.25 if 51<d<79 else 5)
        m=snap("shift-%ds"%round(clock()-t),0)
        if heard("Shift over:"):break
        if not found and full(m):
            found=all(full(x) for x in sizes("rail",m))
    check(found,"four visible cards at three widths")
    waitlog("Shift over:",6)
    check(any(re.search(r"Shift over: served 0, walked [1-9][0-9]*, burnt 0, grade F",s) for s in lines),"zero burn F with actual walkouts")
    sleep(3.4)
    result=sizes("result")
    check(all(m["paper"]>14000 for m in result),"result visible all three widths")
    icon()
    paid=json.loads(storage(expected=key)["raw"])
    event("persisted",paid["day"],paid["last_grade"],paid["last_pay"],paid["cash"],paid["done_today"])
    check(paid["last_grade"]=="F" and paid["done_today"].count("paid")==1,"one F settlement")
try:
    # Preflight is mandatory in both disposable profiles. No further
    # scenarios after a failed setup or failed input control gate.
    fresh("ordinary")
    pause_matrix("normal")
    close()
    fresh("equipment")
    pause_matrix("reset")
    event("Day 3 setup and control gates complete; clock results recorded separately")
    for name,test in [("slow",save_case),("seat",lambda:fight("seat",367)),
            ("dine",lambda:fight("dine",385)),("porch",lambda:fight("porch",388)),
            ("serve",burger),("retry",retry),("late",late)]:
        try:
            test()
        except Exception as exc:
            event("HOLD",name,repr(exc))
            holds.append(name+" "+repr(exc))
            if "transaction" in str(exc) or "readback" in str(exc) or "Loaded save" in str(exc) or "Continue" in str(exc):
                raise
except Exception as exc:
    event("SETUP OR CONTROL HALT",repr(exc))
    holds.append("HALT "+repr(exc))
    raise
finally:
    event("screenshots",frames,"unresolved",holds,"requires independent visual inspection")
    with Path("evidence/frames.sha256").open("w") as manifest:
        for p in sorted(Path("evidence").glob("*.png")):
            print(hashlib.sha256(p.read_bytes()).hexdigest(),p.name,file=manifest)
    close()
    server.shutdown()
if holds:raise SystemExit(1)
