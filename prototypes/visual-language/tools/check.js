const {chromium}=require('playwright-core');const fs=require('fs');
(async()=>{const b=await chromium.launch({executablePath:process.env.HOME+'/Library/Caches/ms-playwright/chromium_headless_shell-1260/chrome-headless-shell-mac-arm64/chrome-headless-shell'});
const H={};const only=process.argv.slice(2);
const fs1=fs.readdirSync('../local').filter(f=>!only.length||only.some(o=>f.includes(o)));
await Promise.all(fs1.map(async f=>{const p=await b.newPage({viewport:{width:1360,height:880}});await p.goto('file://'+require('path').resolve('../local/'+f));await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(400);
const r=await p.evaluate(()=>{const lum=c=>{c=c.map(v=>{v/=255;return v<=.03928?v/12.92:((v+.055)/1.055)**2.4});return .2126*c[0]+.7152*c[1]+.0722*c[2]};const pr=s=>s.match(/[\d.]+/g).map(Number);const bad=new Set();
const w=document.createTreeWalker(document.body,4);let n;while(n=w.nextNode()){if(!n.data.trim())continue;const e=n.parentElement;if(e.closest('svg,style'))continue;let q=e,bg=null;while(q){const c=pr(getComputedStyle(q).backgroundColor);if(c.length<4||c[3]>0){bg=c;break}q=q.parentElement}bg=bg||[255,255,255];const cs=getComputedStyle(e),fg=pr(cs.color);const a=lum(fg),z=lum(bg);const k=(Math.max(a,z)+.05)/(Math.min(a,z)+.05);const big=parseFloat(cs.fontSize)>=24;if(k<(big?3:4.5))bad.add(k.toFixed(2)+' '+n.data.trim().slice(0,30));
const rg=document.createRange();rg.selectNodeContents(n);for(const x of rg.getClientRects())if(x.right>1361)bad.add('OVER '+n.data.slice(0,30))}
for(const e of document.querySelectorAll('.btn,.main,.side,.runs'))if(e.scrollWidth>e.clientWidth+1&&!e.matches('.livev'))bad.add('SCROLLX '+e.className);
return{h:document.documentElement.scrollHeight,bad:[...bad]}});
H[f.replace('.html','')]=r.h;if(r.bad.length)console.log(f,r.bad.join(' | '));await p.setViewportSize({width:1360,height:r.h});await p.screenshot({path:'../out/'+f+'.png'});await p.close()}));
console.log(JSON.stringify(H));if(!only.length)fs.writeFileSync('../gen/heights.json',JSON.stringify(H));await b.close()})()
