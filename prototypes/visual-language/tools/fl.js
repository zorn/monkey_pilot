const {chromium}=require('playwright-core');const fs=require('fs');(async()=>{
const b=await chromium.launch({executablePath:process.env.HOME+'/Library/Caches/ms-playwright/chromium_headless_shell-1260/chrome-headless-shell-mac-arm64/chrome-headless-shell'});
const p=await b.newPage({viewport:{width:1392,height:560}});p.on('pageerror',e=>console.log('ERR',e.message));p.on('console',m=>m.type()=='error'&&console.log('CON',m.text()));
await p.goto('file://'+process.argv[2]+'/local/Flight.html');await p.waitForTimeout(200);
let i=0;const im=[];const shot=async()=>{const f=`../out/fl${i++}.png`;await p.screenshot({path:f});im.push(f)};
for(const s of [.2,2.2,2.6,1.6,2.2,.5,.6,2.2,2.6,4.2,1.4,1.2,1.1,1.2]){await p.evaluate(s=>flight.run(s),s);console.log(s,JSON.stringify(await p.evaluate(()=>flight.peek())));await shot()}
await p.setViewportSize({width:1400,height:2030});await p.setContent('<body style="margin:0;display:grid;grid-template-columns:1fr 1fr;gap:4px">'+im.map(f=>`<img style="width:698px" src="data:image/png;base64,${fs.readFileSync(f,'base64')}">`).join(''));await p.waitForTimeout(400);await p.screenshot({path:'../out/fl.png'});await b.close()})()
