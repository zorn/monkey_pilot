// node vl.js <built folder> <shots folder> [names...]: shoots each screen and reports errors, overflow, and low contrast
const {chromium}=require('playwright-core');const fs=require('fs'),path=require('path');(async()=>{
const [dir,out,...only]=process.argv.slice(2);fs.mkdirSync(out,{recursive:true});
const b=await chromium.launch({executablePath:process.env.HOME+'/Library/Caches/ms-playwright/chromium_headless_shell-1260/chrome-headless-shell-mac-arm64/chrome-headless-shell'});
const names=only.length?only:fs.readdirSync(dir).filter(f=>f.endsWith('.html')).map(f=>f.slice(0,-5));
const one=async n=>{const p=await b.newPage({viewport:{width:1360,height:900}});const bad=[];p.on('pageerror',e=>bad.push('error '+e.message));p.on('console',m=>m.type()==='error'&&bad.push('console '+m.text()));p.on('requestfailed',r=>bad.push('missing '+r.url()));
await p.goto('file://'+path.resolve(dir,n+'.html'));await p.waitForTimeout(700);
bad.push(...await p.evaluate(()=>{const r=[];const lum=c=>{const v=c.map(x=>{x/=255;return x<=.03928?x/12.92:((x+.055)/1.055)**2.4});return .2126*v[0]+.7152*v[1]+.0722*v[2]};const rgb=s=>{const m=s.match(/[\d.]+/g)?.map(Number);return m&&(m[3]??1)>=.99?m.slice(0,3):null};
for(const e of document.querySelectorAll('#screen *')){const s=getComputedStyle(e);if(e.scrollWidth>e.clientWidth+1&&s.display!=='inline'&&e.clientWidth&&!/scene|landing/.test(e.className)&&!e.closest('svg'))r.push(`wide ${e.localName}.${e.className} ${e.scrollWidth}>${e.clientWidth}`);
if(![...e.childNodes].some(n=>n.nodeType===3&&n.data.trim())||e.closest('.scene')||!e.getClientRects().length||e.localName==='textarea')continue;let a=e,bg;while(a&&!(bg=rgb(getComputedStyle(a).backgroundColor)))a=a.parentElement;const fg=rgb(s.color);if(!fg||!bg)continue;const x=lum(fg),y=lum(bg),k=(Math.max(x,y)+.05)/(Math.min(x,y)+.05);if(k<4.5&&!e.disabled)r.push(`contrast ${k.toFixed(1)} ${e.localName}.${e.className} "${e.textContent.trim().slice(0,30)}"`)}
return r}));await p.screenshot({path:`${out}/${n}.png`});await p.close();console.log(n,bad.length?[...new Set(bad)]:'ok')};
const q=[...names];await Promise.all([1,2,3,4].map(async()=>{while(q.length)await one(q.shift())}));await b.close()})()
