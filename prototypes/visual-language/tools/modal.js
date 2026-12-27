// node modal.js <built folder>: an edit can be cancelled, prompts before leaving, and dialogs hold the focus
const {chromium}=require('playwright-core');const path=require('path');(async()=>{const dir=process.argv[2];
const b=await chromium.launch({executablePath:process.env.HOME+'/Library/Caches/ms-playwright/chromium_headless_shell-1260/chrome-headless-shell-mac-arm64/chrome-headless-shell'});
const p=await b.newPage();p.on('pageerror',e=>console.log('ERR',e.message));const open=n=>p.goto('file://'+path.resolve(dir,n+'.html'));
await open('Plan');const t=p.locator('textarea'),was=await t.inputValue();await t.click();await p.keyboard.type('x');await p.locator('.save').getByRole('button',{name:'Cancel'}).click();console.log('cancel restores',await t.inputValue()===was);
await t.click();await p.keyboard.type('x');await p.locator('.side a',{hasText:'Vote on a ballot'}).click();console.log('leaving prompts',await p.locator('.veil h2').innerText());
for(const n of ['CleanUpSure','PlanDelete','TargetAppRemove','PlanEditing']){await open(n);const seen=new Set();for(let i=0;i<14;i++){await p.keyboard.press(i%2?'Shift+Tab':'Tab');await p.keyboard.press('Tab');seen.add(await p.evaluate(()=>{const e=document.activeElement;return e===document.body?'body':(e.closest('.veil')?'dialog':'OUTSIDE '+e.textContent.slice(0,20))}))}
await p.keyboard.press('Escape');const left=await p.evaluate(()=>[!!document.querySelector('.veil'),document.querySelectorAll('[inert]').length]);console.log(n,[...seen],'after Escape: dialog, inert =',left)}
await b.close()})()
