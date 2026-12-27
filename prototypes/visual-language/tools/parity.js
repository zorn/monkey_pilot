// node parity.js <wireframe frames> <built folder> [part] [parts]: clicks each control in both versions and compares the words
const {chromium}=require('playwright-core');const fs=require('fs'),path=require('path');(async()=>{
const [wf,vl]=process.argv.slice(2).map(p=>path.resolve(p));
const b=await chromium.launch({executablePath:process.env.HOME+'/Library/Caches/ms-playwright/chromium_headless_shell-1260/chrome-headless-shell-mac-arm64/chrome-headless-shell'});
const names=fs.readdirSync(vl).filter(f=>f.endsWith('.html')&&f!=='index.html').map(f=>f.slice(0,-5)).filter((_,i)=>i%(+process.argv[5]||1)===(+process.argv[4]||0));
const words=(p)=>p.evaluate(()=>{const r=(document.querySelector('#screen')||document.querySelector('x-dc')||document.body).cloneNode(true);
r.querySelectorAll('script,style,template,helmet,.sheet .colored,.save .count,.shot,.overlay').forEach(e=>e.remove());
const ta=document.querySelector('textarea');
return (r.textContent+(ta?ta.value:'')+[...document.querySelectorAll('input:not([type=radio])')].map(i=>i.type==='checkbox'?i.checked:i.value).join()).replace(/wireframe only/g,'prototype only').replace(/Screenshot when it went wrong|Latest screenshot of (Flick|Remember the Bananas)|Screenshot, exactly as captured/g,'').replace(/(Publish|Buy bananas|Duplicate|December 1)↖ pointer/g,'').replace(/\b1 bugs/g,'1 bug').replace(/\s+/g,'')});
const ctl='button:not([disabled]),input[type=checkbox],a[href="#"]';
let typed=0,states=0,diffs=0,links=0;
const one=async n=>{const A=await b.newPage(),B=await b.newPage();const err=[];B.on('pageerror',e=>err.push(e.message));
const go=()=>Promise.all([A.goto('file://'+wf+'/'+n+'.dc.html'),B.goto('file://'+vl+'/'+n+'.html')]);
const cmp=async(step)=>{const [x,y]=[await words(A),await words(B)];states++;if(x!==y){let i=0;while(x[i]===y[i])i++;diffs++;console.log(`DIFF ${n} ${step}\n   wf ${x.slice(Math.max(0,i-15),i+60)}\n   vl ${y.slice(Math.max(0,i-15),i+60)}`)}};
const press=async(i)=>{for(const p of [A,B])await p.evaluate(([c,i])=>document.querySelectorAll(c)[i].click(),[ctl,i])};
const labels=()=>B.evaluate(c=>[...document.querySelectorAll(c)].map(e=>e.textContent.trim().slice(0,30)),ctl);
await go();await A.waitForTimeout(150);await cmp('start');
for(const h of await B.evaluate(()=>[...document.querySelectorAll('a')].map(a=>a.getAttribute('href')))){links++;if(h!=='#'&&!fs.existsSync(vl+'/'+h))console.log('BROKEN',n,h)}
const hw=await A.evaluate(()=>[...document.querySelectorAll('a')].map(a=>a.getAttribute('href').replace('.dc','')).join()),hv=await B.evaluate(()=>[...document.querySelectorAll('a')].map(a=>a.getAttribute('href')).join());if(hw!==hv)console.log('LINKS',n);
const first=await labels();
for(let i=0;i<first.length;i++){await go();await A.waitForTimeout(60);const na=await A.evaluate(c=>document.querySelectorAll(c).length,ctl);if(na!==first.length){console.log('CONTROLS',n,na,first.length);break}
await press(i);await cmp(first[i]);const second=await labels();for(let j=0;j<second.length;j++){if(j){await go();await press(i)}await press(j);await cmp(first[i]+' > '+second[j])}}
const type=async()=>{await go();for(const p of [A,B])await p.evaluate(()=>{const f=document.querySelector('textarea');f.value+='\n- One more step.';f.dispatchEvent(new Event('input',{bubbles:true}))})};
await go();if(await B.evaluate(()=>!!document.querySelector('textarea')&&!document.querySelector('.veil'))){await type();await cmp('typed');const l=await labels();for(let i=0;i<l.length;i++){await type();await press(i);await cmp('typed > '+l[i])}typed+=l.length}
if(err.length)console.log('ERR',n,[...new Set(err)]);await A.close();await B.close()};
const q=[...names];await Promise.all([1,2,3,4].map(async()=>{while(q.length)await one(q.shift())}));console.log({typed,states,diffs,links});await b.close()})()
