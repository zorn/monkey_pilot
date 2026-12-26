// node shot.js outdir w h file...
const {chromium}=require('playwright-core');const path=require('path');
(async()=>{const [out,w,h,...f]=process.argv.slice(2);
const b=await chromium.launch({executablePath:process.env.HOME+'/Library/Caches/ms-playwright/chromium_headless_shell-1260/chrome-headless-shell-mac-arm64/chrome-headless-shell'});
const p=await b.newPage({viewport:{width:+w,height:+h}});
p.on('pageerror',e=>console.log('ERR',e.message));
for(const x of f){await p.goto(x.startsWith('http')?x:'file://'+path.resolve(x));await p.waitForTimeout(500);
await p.screenshot({path:path.join(out,path.basename(x).replace(/\W+/g,'_')+'.png')})}
await b.close()})()
