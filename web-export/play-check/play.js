// WRR lighter way in for a play check. node play.js FOLDER [WxH] [SAVE]
//   FOLDER  the unzipped itch file, with load-save.html dropped beside index.html
//   WxH     window size, 320x180 by default. Smaller draws faster in software graphics
//   SAVE    fight-day1, fight-strong, ngplus, or none
// Then type steps, one a line. X and Y are in the picture's own pixels:
//   tap X Y            touch and lift
//   hold X Y X2 Y2 MS  put a finger down at X Y, slide to X2 Y2, keep it there MS milliseconds (the thumbstick)
//   shot NAME          saves NAME.png and prints the frame rate
//   log                the game's own log lines since the last one
//   reopen             closes the browser and opens it again on the same profile (a cold restart)
//   wait MS            quit
// Needs: npm i playwright. Set CHROME=/path/to/chrome to use your own browser, GPU=1 to use a graphics chip.
const http=require('http'),fs=require('fs'),path=require('path'),rl=require('readline');
const {chromium}=require(process.env.PLAYWRIGHT||'playwright');
const [,,dir,size='320x180',save='none']=process.argv;const [W,H]=size.split('x').map(Number);
const mime={'.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png'};
const srv=http.createServer((q,r)=>{const f=path.join(dir,path.basename(q.url.split('?')[0])||'index.html');if(!fs.existsSync(f)){r.writeHead(404);return r.end()}
 r.writeHead(200,{'content-type':mime[path.extname(f)]||'application/octet-stream','content-length':fs.statSync(f).size});fs.createReadStream(f).pipe(r)});
(async()=>{await new Promise(r=>srv.listen(+(process.env.PORT||8787),r));const base='http://localhost:'+srv.address().port+'/';
 const profile=fs.mkdtempSync(path.join(require('os').tmpdir(),'wrr-qa-'));let c,p,t,logs=[],errs=0;
 const open=async u=>{c=await chromium.launchPersistentContext(profile,{executablePath:process.env.CHROME,headless:!process.env.SHOW,viewport:{width:W,height:H},isMobile:true,hasTouch:true,
   args:['--no-sandbox','--autoplay-policy=no-user-gesture-required','--ignore-gpu-blocklist',...(process.env.GPU?[]:['--use-angle=swiftshader','--enable-unsafe-swiftshader'])]});
  p=c.pages()[0]||await c.newPage();p.on('console',m=>{const s=m.text();if(/^LOG:/.test(s))logs.push(s);if(/SCRIPT ERROR/.test(s)){errs++;logs.push(s)}});p.on('pageerror',e=>{errs++;logs.push('PAGE ERROR '+e)});
  t=await c.newCDPSession(p);await p.goto(base+u);const s=Date.now();while(Date.now()-s<180000&&!logs.some(x=>/Screen: title/.test(x)))await p.waitForTimeout(200);console.log('title after '+((Date.now()-s)/1000).toFixed(0)+' s')};
 const touch=(k,a)=>t.send('Input.dispatchTouchEvent',{type:k,touchPoints:a});
 const fps=()=>p.evaluate(()=>new Promise(r=>{let n=0,s=performance.now();const f=()=>{n++;performance.now()-s>2000?r((n/2).toFixed(1)):requestAnimationFrame(f)};f()}));
 await open(save==='none'?'index.html':'load-save.html?save='+save);
 for await(const line of rl.createInterface({input:process.stdin})){const a=line.trim().split(/\s+/),n=a.map(Number);try{
  if(a[0]==='tap'){await touch('touchStart',[{x:n[1],y:n[2],id:0}]);await p.waitForTimeout(120);await touch('touchEnd',[])}
  else if(a[0]==='hold'){await touch('touchStart',[{x:n[1],y:n[2],id:0}]);await touch('touchMove',[{x:n[3],y:n[4],id:0}]);await p.waitForTimeout(n[5]);await touch('touchEnd',[])}
  else if(a[0]==='wait')await p.waitForTimeout(n[1]);
  else if(a[0]==='shot'){await p.screenshot({path:(a[1]||'shot')+'.png',timeout:120000});console.log((a[1]||'shot')+'.png  '+await fps()+' frames a second')}
  else if(a[0]==='log'){console.log(logs.join('\n')+'\nerrors: '+errs);logs=[]}
  else if(a[0]==='reopen'){await c.close();logs=[];await open('index.html')}
  else if(a[0]==='quit')break;else if(a[0])console.log('unknown step: '+a[0])}catch(e){console.log('STEP FAILED '+line+': '+e.message)}}
 await c.close();srv.close()})();
