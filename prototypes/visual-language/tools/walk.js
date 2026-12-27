// node walk.js <built folder> <shots>: starts a run, finishes it, watches the landing, and edits the plan
const {chromium}=require('playwright-core');const path=require('path');(async()=>{const [dir,out]=process.argv.slice(2);
const b=await chromium.launch({executablePath:process.env.HOME+'/Library/Caches/ms-playwright/chromium_headless_shell-1260/chrome-headless-shell-mac-arm64/chrome-headless-shell'});
const mk=async(n,o={})=>{const p=await b.newPage({viewport:{width:1360,height:900},...o});p.on('pageerror',e=>console.log('ERR',e.message));await p.goto('file://'+path.resolve(dir,n+'.html'));return p};
const btn=(p,t)=>p.getByRole('button',{name:t}).first();const shot=(p,n)=>p.screenshot({path:`${out}/w-${n}.png`});
let p=await mk('Plan');await btn(p,'Run').click();await btn(p,'Reset and run').click();await p.waitForTimeout(500);await btn(p,'Skip ahead to the run').click();await p.waitForTimeout(1500);await shot(p,'takeoff');await p.waitForTimeout(6500);await shot(p,'flying');
await btn(p,'Skip ahead to the finished').click();await p.waitForTimeout(900);await shot(p,'land1');await p.waitForTimeout(2600);await shot(p,'land2');await p.waitForTimeout(6000);await shot(p,'land3');
const a=await p.locator('.landing canvas').screenshot();await p.waitForTimeout(1500);console.log('settled',a.equals(await p.locator('.landing canvas').screenshot()));
p=await mk('RunLive');await p.getByRole('button',{name:/^Stopped|Dec 22/}).first().click();await p.waitForTimeout(300);await shot(p,'old');p=await mk('RunLive');await p.getByRole('button',{name:'Stop',exact:true}).click();await p.waitForTimeout(1200);await shot(p,'stop1');await p.waitForTimeout(3500);await shot(p,'stopped');
p=await mk('RunLive',{reducedMotion:'reduce'});const c=()=>p.locator('.scene canvas').screenshot();const x=await c();await p.waitForTimeout(800);console.log('still with reduced motion',x.equals(await c()));await btn(p,'Skip ahead').click();await p.waitForTimeout(200);await shot(p,'calm');
p=await mk('Plan');await p.locator('textarea').click();await p.keyboard.press('Meta+ArrowDown');await p.locator('textarea').evaluate(t=>{t.setSelectionRange(t.value.trimEnd().length,t.value.trimEnd().length)});await p.keyboard.press('Enter');await p.keyboard.type('Check the results page.');
console.log(await p.locator('textarea').evaluate(t=>[t.value.slice(-60),getComputedStyle(t).lineHeight,t.scrollHeight-t.clientHeight]),await p.locator('.save').innerText());await shot(p,'typed');
await btn(p,'Save').click();console.log(await p.locator('.save').innerText());await b.close()})()
