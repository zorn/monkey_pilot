// Types in the editor and uses the forms inside the canvas's own runtime. Needs rt/support.js (see rt.js).
const {chromium}=require('playwright-core');const fs=require('fs'),http=require('http');(async()=>{
const R=process.argv[2]+'/rt/';const s=http.createServer((q,r)=>{const f=R+q.url.slice(1);if(!fs.existsSync(f)){r.writeHead(404);return r.end()}r.writeHead(200,{'content-type':f.endsWith('.js')?'text/javascript':'text/html'});r.end(fs.readFileSync(f))}).listen(4878);
const b=await chromium.launch({executablePath:process.env.HOME+'/Library/Caches/ms-playwright/chromium_headless_shell-1260/chrome-headless-shell-mac-arm64/chrome-headless-shell'});
const go=async n=>{const p=await b.newPage({viewport:{width:1360,height:880}});p.setDefaultTimeout(8000);p.on('pageerror',e=>console.log(n,'ERR',e.message));await p.goto('http://localhost:4878/'+n+'.dc.html');await p.waitForTimeout(1200);return p};
await Promise.all([(async()=>{const p=await go('Editor2'),T=k=>p.textContent(`[data-${k}]`);console.log('start',await T('note'),'|',await T('count'));
await p.focus('textarea');await p.keyboard.press('Enter');await p.keyboard.type('Rename the ballot.');console.log('typed',await T('count'));
console.log('line up',await p.evaluate(()=>{const t=document.querySelector('textarea'),h=document.querySelector('.hl');return [t.scrollHeight,h.scrollHeight]}));
await p.click('[data-save]');console.log('saved',await T('note'),'|',await T('why'),'|',await p.textContent('.plan .st'),'| run on',await p.isEnabled('[data-runbtn]'));await p.screenshot({path:'../out/rt_ed.png'})})(),
(async()=>{const p=await go('FormSettings');console.log('minutes',await p.inputValue('#s-min'));await p.fill('#s-usd','8.00');await p.waitForTimeout(700);console.log('autosave',await p.locator('.saved').allTextContents())})(),
(async()=>{const p=await go('FormCleanUp');await p.locator('.pick').nth(3).click();console.log('picked',await p.textContent('[data-picked]'));await p.click('[data-clear]');console.log(await p.textContent('[data-picked]'),await p.isEnabled('[data-remove]'))})()]);await b.close();s.close()})()
