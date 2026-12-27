// node sheet.js out.png cols width file.png... : lay screenshots side by side
const {chromium}=require('playwright-core');const path=require('path');(async()=>{const [o,c,w,...f]=process.argv.slice(2);
const b=await chromium.launch({executablePath:process.env.HOME+'/Library/Caches/ms-playwright/chromium_headless_shell-1260/chrome-headless-shell-mac-arm64/chrome-headless-shell'});const p=await b.newPage({viewport:{width:+w,height:800}});
const fs=require('fs');await p.setContent(`<body style="margin:0;display:grid;grid-template-columns:repeat(${c},1fr);gap:8px">`+f.map(x=>`<img style="width:100%" src="data:image/png;base64,${fs.readFileSync(x,'base64')}">`).join(''));await p.waitForTimeout(500);await p.screenshot({path:o,fullPage:true});await b.close()})()
