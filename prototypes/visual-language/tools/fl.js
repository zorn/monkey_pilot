const {chromium}=require('playwright-core');const fs=require('fs');(async()=>{
const b=await chromium.launch({executablePath:process.env.HOME+'/Library/Caches/ms-playwright/chromium_headless_shell-1260/chrome-headless-shell-mac-arm64/chrome-headless-shell'});
const p=await b.newPage({viewport:{width:1392,height:560}});p.on('pageerror',e=>console.log('ERR',e.message));
await p.goto('file://'+process.argv[2]+'/local/Flight.html');await p.waitForTimeout(200);
let ph='',k=0;const im=[];const shot=async()=>{const f=`../out/fl${im.length}.png`;await p.screenshot({path:f});im.push(f)};let log=[],kick=[],r0=0;
for(let i=0;i<90*5;i++){await p.evaluate(()=>flight.run(.2));const s=await p.evaluate(()=>flight.peek());const at=(i*.2).toFixed(1);
 if(s.rud&&!r0)kick.push(at);r0=s.rud;const g=s.ph+s.steps+s.lights.map(l=>l[1]).join();if(g!==ph){log.push(at+' '+s.ph+' '+s.steps+' '+JSON.stringify(s.lights)+' v'+s.v);ph=g}
 if(s.ph==='roll'&&k%6==5||s.ph==='land'&&k%5==4||s.ph==='fly'&&k%28==0||s.ph==='done'&&k%9==8)if(im.length<24)await shot();k++;if(s.ph==='done'&&k>10&&log.length>30)break}
console.log(log.join('\n'));console.log('tail moves at',kick.join(' '));
await p.setViewportSize({width:1500,height:Math.ceil(im.length/2)*305});await p.setContent('<body style="margin:0;display:grid;grid-template-columns:1fr 1fr;gap:4px">'+im.map(f=>`<img style="width:748px" src="data:image/png;base64,${fs.readFileSync(f,'base64')}">`).join(''));await p.waitForTimeout(400);await p.screenshot({path:'../out/fl.png'});await b.close()})()
