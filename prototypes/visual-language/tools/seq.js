const {chromium}=require('playwright-core');(async()=>{
const b=await chromium.launch({executablePath:process.env.HOME+'/Library/Caches/ms-playwright/chromium_headless_shell-1260/chrome-headless-shell-mac-arm64/chrome-headless-shell'});
const p=await b.newPage({viewport:{width:1392,height:490}});await p.goto('file://'+process.argv[2]);
for(const t of [500,2200,4500,6600,7800,12500]){await p.evaluate(t=>document.getAnimations().forEach(a=>{a.pause();a.currentTime=t}),t);await p.screenshot({path:`../out/seq${t}.png`})}
await p.emulateMedia({reducedMotion:'reduce'});await p.reload();await p.screenshot({path:'../out/seqreduced.png'});
await p.setViewportSize({width:1400,height:1720});
const fs=require('fs');await p.setContent('<body style="margin:0;display:grid;grid-template-columns:1fr 1fr">'+[500,2200,4500,6600,7800,12500,'reduced'].map(t=>`<img style="width:700px" src="data:image/png;base64,${fs.readFileSync(`../out/seq${t}.png`,'base64')}">`).join(''));await p.waitForTimeout(300);await p.screenshot({path:'../out/seq.png',fullPage:true});await b.close()})()
