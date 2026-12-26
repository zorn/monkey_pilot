const {chromium}=require('playwright-core');const fs=require('fs'),http=require('http');(async()=>{
const R=process.argv[2]+'/rt/';const s=http.createServer((q,r)=>{const f=R+q.url.slice(1);if(!fs.existsSync(f)){r.writeHead(404);return r.end()}r.writeHead(200,{'content-type':f.endsWith('.js')?'text/javascript':'text/html'});r.end(fs.readFileSync(f))}).listen(4877);
const b=await chromium.launch({executablePath:process.env.HOME+'/Library/Caches/ms-playwright/chromium_headless_shell-1260/chrome-headless-shell-mac-arm64/chrome-headless-shell'});
const im=[];const go=async(n,o)=>{const p=await b.newPage({viewport:{width:1392,height:880},...o});p.on('pageerror',e=>console.log(n,'ERR',e.message));p.on('console',m=>m.type()=='error'&&console.log(n,'CON',m.text().slice(0,300)));await p.goto('http://localhost:4877/'+n+'.dc.html');await p.waitForTimeout(1500);return p};
const sh=async(p,n,o)=>{const f='../out/rt_'+n+'.png';await p.screenshot({path:f,...o});im.push(f)};
await Promise.all([(async()=>{const p=await go('Flight');await p.click('[data-run]');await p.waitForTimeout(6200);const say=()=>p.textContent('[data-say]');console.log(await say());
await p.click('[data-step]');await p.waitForTimeout(400);await p.click('[data-step]');await p.waitForTimeout(3500);console.log(await say());await sh(p,'steps');
await p.click('[data-finish]');await p.waitForTimeout(4600);await sh(p,'coast',{clip:{x:36,y:36,width:1320,height:404}});await p.waitForSelector('text=The run is finished',{timeout:15000});await p.waitForTimeout(1900);await sh(p,'done',{clip:{x:36,y:36,width:1320,height:404}});console.log(await p.locator('[data-run]').isEnabled(),await p.locator('[data-step]').isEnabled())})(),
(async()=>{const p=await go('FlyLive',{viewport:{width:1360,height:880}});await sh(p,'live')})(),(async()=>{const p=await go('Flight',{reducedMotion:'reduce'});await sh(p,'calm')})()]);
await b.close();s.close();console.log(im.join(' '))})()
