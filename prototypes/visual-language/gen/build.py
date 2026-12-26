import sys,os,json,html
sys.path.insert(0,os.path.dirname(__file__))
from art import *
D=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LOCAL='--local' in sys.argv
IMG={'draft':'/_blob/862931fe1bb09f138c664d54bcb2435c','pub':'/_blob/b46da25e2e1cc3a25eaed217ce5a1ad4','home':'/_blob/e06149b0986ff2d5d48b38d58cdab4e7'}
if LOCAL:IMG={'draft':D+'/shots/draft.png','pub':D+'/shots/pub_crop.png','home':D+'/shots/home_crop.png'}
# ---------- status icons: every status differs by shape as well as color
def ic(k,t):
    if t=='rpg' or t in SKY:
        m={'met':["......kk",".....kak","kk..kak.","kakkak..",".kaak...","..kk...."],'bad':["kk..kk","kakkak",".kaak.",".kaak.","kakkak","kk..kk"],'never':["kkkkkk","k....k","k....k","k....k","k....k","kkkkkk"],'run':["kk....","kakk..","kaaakk","kaaakk","kakk..","kk...."],'stop':["kkkkkk","kaaaak","kaaaak","kaaaak","kaaaak","kkkkkk"]}[k]
        c={'met':'#7be08a','bad':'#ff9a80','never':'#9fb2c8','run':'#ffd94a','stop':'#c8d3e0'}[k]
        return px(m,2,{'a':c,'k':c if k=='never' else '#0b1020'},'flex:none;margin-top:4px')
    if t=='farm':
        g={'met':'<path d="M12 22V9" stroke="#2f6b34" stroke-width="2.5"/><path d="M12 10C5 3 2 8 1 12c5-2 8-2 11-2zM12 10c7-7 10-2 11 2-5-2-8-2-11-2z" fill="#4f9a43"/><path d="M10 11q-3 5 1 8M14 11q3 5-1 8" fill="none" stroke="#c98a00" stroke-width="3" stroke-linecap="round"/>',
        'bad':'<path d="M12 22q1-9-3-13" fill="none" stroke="#7a5138" stroke-width="2.5"/><path d="M9 9C3 8 2 13 3 18c2-5 4-6 6-9zM9 9c6-3 8 1 9 5-4-3-6-4-9-5z" fill="#b5772f"/><circle cx="18" cy="18" r="4.5" fill="#b8321f"/><path d="M18 14v8" stroke="#fff" stroke-width="1.2"/>',
        'never':'<ellipse cx="12" cy="19" rx="10" ry="4" fill="#8a6246"/><circle cx="8" cy="18" r="1.4" fill="#f7e8d0"/><circle cx="13" cy="19" r="1.4" fill="#f7e8d0"/><circle cx="17" cy="18" r="1.4" fill="#f7e8d0"/>',
        'run':'<path d="M12 3c5 7 7 10 7 13a7 7 0 0 1-14 0c0-3 2-6 7-13z" fill="#2b7fb5"/>',
        'stop':'<path d="M4 10h16M4 16h16M7 6v16M17 6v16" stroke="#7a5138" stroke-width="2.5" stroke-linecap="round"/>'}[k]
        return f'<svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" style="flex:none;margin:-3px 0 0 -2px">{g}</svg>'
    g={'met':'<circle cx="8" cy="8" r="7" fill="currentColor"/><path d="M4.6 8.2l2.3 2.4 4.5-5" fill="none" stroke="var(--cut)" stroke-width="1.8"/>','bad':'<path d="M8 .8L15.2 8 8 15.2.8 8z" fill="currentColor"/><path d="M8 4.4v4.4M8 10.2v1.7" stroke="var(--cut)" stroke-width="1.8"/>','never':'<circle cx="8" cy="8" r="6" fill="none" stroke="currentColor" stroke-width="1.6" stroke-dasharray="2.4 2.3"/>','run':'<path d="M3 1.5l11 6.5-11 6.5z" fill="currentColor"/>','stop':'<rect x="2" y="2" width="12" height="12" rx="2" fill="currentColor"/>'}[k]
    return f'<svg aria-hidden="true" width="13" height="13" viewBox="0 0 16 16" style="flex:none;margin-top:3px">{g}</svg>'
def st(k,txt,t):return f'<span class="st {"go" if k=="run" else k}">{ic(k,t)}<span>{txt}</span></span>'
SKY=('sky1','sky2','sky3','sky4')
def side(t,live,foc=False):
    cur=('run','Running, 0:41') if live else ('bad','1 of 3 not met, 2 bugs')
    def pl(n,s,on=False):return f'<a href="#" class="plan{" on"+(" focus" if foc else "") if on else ""}"{" aria-current=page" if on else ""}><span class="nm">{n}</span>{st(*s,t)}</a>'.replace('aria-current=page','aria-current="page"')
    return f'''<nav class="side" aria-label="Sidebar"><div class="grp"><a href="#" class="app">Flick</a>{pl('Draft, edit, and publish a ballot',cur,True)}{pl('Vote on a ballot',('met','All met'))}{pl('Close a ballot and share the results',('never','Never run'))}<a href="#" class="plan add">New test plan</a></div><div class="grp"><a href="#" class="app">Remember the Bananas</a>{pl('Add and finish a to-do',('bad','1 of 3 not met, 2 bugs'))}{pl('Organize to-dos into lists',('met','All met'))}{pl('Finish a to-do on a specific date',('never','Never run'))}</div><a href="#" class="app low">Add target app</a><div class="foot"><a href="#" class="app low">Settings</a></div></nav>'''
def runs(t,scr,foc=False):
    def r(b,k,x,rel,on=False):return f'<a href="#" class="run{" on"+(" focus" if foc else "") if on else ""}"><b>{b}</b>{st(k,x,t)}<small>{rel}</small></a>'
    live=r('Running now','run','0:41 so far','v1.4 candidate, 3f9c2ab',True) if scr=='live' else ''
    idle={'moments':px(SLEEP,4),**{k:parked(3,True) for k in SKY}}.get(t,'') if scr=='plan' else ''
    return f'''<section class="runs" aria-label="Runs"><a href="#" class="tp{" on"+(" focus" if foc else "") if scr=="plan" else ""}"><svg aria-hidden="true" width="16" height="16" viewBox="0 0 16 16"><path d="M3 1.5h7l3 3v10H3zM5.5 7h5M5.5 10h5" fill="none" stroke="currentColor" stroke-width="1.5"/></svg>Test plan</a><div class="rh"><h2>Runs</h2><button class="btn pri"{" disabled" if scr=="live" else ""}>Run</button></div>{live}{r('Today, 4:52 PM','bad','1 of 3 not met, 2 bugs','v1.4 candidate, 3f9c2ab',scr=='report')}{r('Dec 22, 4:40 PM','stop','Stopped, 2 of 3 not reached','No label, 81d04ce')}{r('Dec 18, 6:02 PM','met','All met','v1.3, 5be7710')}<div class="idle">{idle}</div></section>'''
MD='''# Draft, edit, and publish a ballot

An organizer can prepare a ballot, fix it, and open it for voting.

## Before you start

- No existing data or account is needed.

## 1. A draft ballot can be edited

- From the home page, create a ballot asking "What's for lunch?" with the answers Tacos and Pizza, and the URL slug `lunch`.
  - **Expect:** the ballot's admin page says it is not yet published.
- Edit the ballot, and add the answer Sushi.
  - **Expect:** the admin page lists Tacos, Pizza, and Sushi.

## 2. A published ballot is ready for voters

- Publish the ballot.
  - **Expect:** the page shows a voting link and no longer offers to edit the ballot.'''
def md():
    o=[]
    for l in MD.split('\n'):
        e=html.escape(l,quote=False)
        if l.startswith('#'):c='h'
        elif '**Expect' in l:c='x';e=e.replace('**Expect:**','<b>**Expect:**</b>')
        else:c=''
        ind=' style="padding-left:4ch;text-indent:-2ch"' if l.startswith('  -') else ' style="padding-left:2ch;text-indent:-2ch"' if l.startswith('-') else ''
        o.append(f'<div class="l {c}"{ind}>{e.strip() or "&#160;"}</div>')
    return ''.join(o)
def plan(t):return f'''<main class="main planv"><header class="bar"><div><h1>Test plan</h1><p>MonkeyPilot follows these steps in Flick each time you press Run, then reports whether each <b>Expect</b> line was met. Edit the plan here, in Markdown.</p></div><button class="btn">Delete test plan</button></header><div class="md">{md()}</div><footer class="save"><span>No unsaved changes</span><button class="btn" disabled>Cancel</button><button class="btn" disabled>Save</button></footer></main>'''
def pointer(t):
    arrow={'rpg':px(["k.........","kk........","kWk.......","kWWk......","kWWWk.....","kWWWWk....","kWWWWWk...","kWWWkkk...","kWkWk.....","kk.kWk....","....kk...."],3,{'k':'#0b1020','W':'#ffd94a'})}
    for k in SKY:arrow[k]=arrow['rpg']
    arrow['moments']=px(["k.........","kk........","kWk.......","kWWk......","kWWWk.....","kWWWWk....","kWWWWWk...","kWWWkkk...","kWkWk.....","kk.kWk....","....kk...."],3,{'k':'#1c1d1f','W':'#fff'})
    fill={'flight':'#ff8cf0','farm':'#ffe07a'}.get(t,'#fff')
    a=arrow.get(t) or f'<svg aria-hidden="true" width="24" height="28" viewBox="0 0 24 28" style="display:block"><path d="M2 2v20l5.5-5 3.6 8.4 4.2-1.8-3.6-8.2H19z" fill="{fill}" stroke="#1c1d1f" stroke-width="2" stroke-linejoin="round"/></svg>'
    return f'<div class="ptr" style="position:absolute;left:29.5%;top:88%">{a}</div>'
def scene(t):
    if t in SKY:return flying()
    if t=='rpg':return f'<div class="scene"><svg aria-hidden="true" viewBox="0 0 178 50" width="100%" height="100%" preserveAspectRatio="xMidYMax slice" shape-rendering="crispEdges" style="display:block">{jungle()}</svg><div class="walk">{walker(4)}</div></div>'
    if t=='moments':return f'<div class="scene"><svg aria-hidden="true" viewBox="0 0 178 34" width="100%" height="100%" preserveAspectRatio="xMidYMax meet" shape-rendering="crispEdges" style="display:block">{meadow("#c3c6c0","#4a4d52","#c98a00","#7d8186")}</svg><div class="walk">{walker(4)}</div></div>'
    if t=='farm':return f'<div class="scene">{farm()}</div>'
    if t=='flight':return f'<div class="scene">{route()}</div>'
    return ''
def live(t):
    you={'quiet':glyph(18),'dark':glyph(18,cut='#4a3d10'),'moments':px(HEAD,1.5)}.get(t,'')
    return f'''<main class="main livev"><header class="top"><div><h1>Running now</h1><p class="sub">Flick, v1.4 candidate, main at 3f9c2ab</p></div><button class="btn stop">Stop</button></header><p class="whole"><b>Whole run:</b> <span class="num">0:41</span> so far, about <span class="num">$0.21</span> of usage. It stops itself at 10 minutes or $5.<br><span class="sub">You can leave this screen while it runs.</span></p><div class="cols"><div class="steps"><h2>1. A draft ballot can be edited</h2><div class="step"><span>Create a ballot</span>{st('met','Met',t)}</div><div class="step"><span>Edit the ballot</span>{st('met','Met',t)}</div><h2>2. A published ballot is ready for voters</h2><div class="step now"><span>Publish the ballot</span><span class="st go">{you or ic('run',t)}<span>Now</span></span></div><h2 class="fh">Findings so far</h2><p class="find"><b>Bug:</b> "Recieve" is misspelled on the home page</p></div><figure><div class="frame"><img src="{IMG['draft']}" alt="Flick's ballot admin page, with the Publish Ballot button near the bottom">{pointer(t)}</div><figcaption>Clicking "Publish"</figcaption></figure></div>{scene(t)}</main>'''
def report(t):
    arr={'moments':px(SIT,4),'rpg':f'<div style="display:flex;align-items:end;gap:8px">{px(FIRE,4,FIREPAL)}{px(SIT,4)}</div>','farm':headsvg(104,hat=True),'flight':patch(112),**{k:parked(2,False) for k in SKY}}.get(t,'')
    def bug(title,mark,ex,hap,steps,src,img,alt):
        return f'''<article class="bug"><header><h3>{title}</h3><span class="mark">{mark}</span><button class="btn">Copy as Markdown</button></header><div class="bb"><div><p><b>Expected:</b> {ex}</p><p><b>Happened:</b> {hap}</p><h4>Steps to reproduce</h4><ol>{''.join(f'<li>{s}</li>' for s in steps)}</ol><p class="src">Likely source: <code>{src}</code></p></div><img src="{IMG[img]}" alt="{alt}"></div></article>'''
    n=lambda a,b,k:f'<div class="cnt {k}"><b>{a}</b> <span>{b}</span></div>'
    res=lambda x,k,y:f'<div class="res"><span>{x}</span>{st(k,y,t)}<a href="#">Screenshots</a></div>'
    note=lambda x,extra='':f'<div class="note"><p>{x}</p>{extra}<button class="btn">Copy as Markdown</button></div>'
    det=''.join(f'<dt>{k}</dt><dd>{v}</dd>' for k,v in(('Persona','QA tester'),('Viewport','1280 × 800'),('Release','v1.4 candidate, 3f9c2ab'),('Took','0:58, about $0.38 of usage'),('Repo','Did not change during the run'),('Disk space','12 MB')))
    return f'''<main class="main repv"><header class="top"><div><h1>2 bugs. 1 of 3 expected results not met.</h1><p class="sub">Today, 4:52 PM. v1.4 candidate, 3f9c2ab.</p><div class="tabs"><button class="btn on" aria-pressed="true">Report</button><button class="btn" aria-pressed="false">Test plan used</button></div></div><div class="arr">{arr}</div></header><div class="cnts">{n(2,'bugs','bad')}{n(2,'met','met')}{n(1,'not met','bad')}{n(0,'not reached','never')}</div><h2>Bugs</h2>{bug('A published ballot can still be edited','Reproduced','The page no longer offers to edit the ballot.','The Edit link is still there, and it opens the form.',['Create a ballot with two answers.','Publish it.','Look at the admin page.'],'ballot_live/show.ex, line 88','pub','The published ballot page, still showing an Edit Ballot link')}{bug('"Recieve" is misspelled on the home page','Seen once','The word is spelled "Receive".','The introduction says "Recieve".',['Open the home page.'],'page_html/home.html.heex, line 12','home','The home page introduction, with Recieve misspelled')}<h2>Expected results</h2><div class="ress">{res('The admin page says the ballot is not yet published','met','Met')}{res('The admin page lists Tacos, Pizza, and Sushi','met','Met')}{res('The page shows a voting link and no longer offers to edit','bad','Not met')}</div><h2>Suggestions</h2>{note('Publishing gives no confirmation, so it was unclear that it worked.')}<h2>Plan corrections</h2>{note('The plan says "home page," but ballots are created from "New ballot."','<button class="btn">Edit test plan</button>')}<h2>Run details</h2><dl>{det}</dl><div class="tabs end"><button class="btn">Watch video</button><button class="btn">Show logs</button><button class="btn">Delete run</button></div></main>'''
BASE='''*{box-sizing:border-box;font-synthesis-weight:none}body{margin:0}.app0{display:grid;grid-template-columns:250px 250px minmax(0,1fr);min-height:100vh;font:14px/1.45 var(--f);color:var(--ink);background:var(--bg)}
.app0 h1,.app0 h2,.app0 h3,.app0 h4,.app0 p,.app0 ol,.app0 dl,.app0 dd,.app0 figure{margin:0}.app0 a{color:inherit;text-decoration:none}.app0 b{font-weight:700}
.side{padding:16px 12px;display:flex;flex-direction:column;gap:18px}.grp{display:flex;flex-direction:column;gap:3px}.app{display:block;padding:5px 10px;font-weight:700}.low{font-weight:400}.foot{margin-top:auto}.plan{display:flex;flex-direction:column;gap:2px;padding:7px 10px 7px 14px}.st{display:inline-flex;gap:6px;align-items:flex-start;font-size:12.5px}
.runs{padding:16px 12px;display:flex;flex-direction:column;gap:6px}.tp{display:flex;gap:9px;align-items:center;padding:9px 10px;font-weight:600}.rh{display:flex;justify-content:space-between;align-items:center;padding:12px 0 6px 10px}.rh h2{font-size:16px}.run{display:flex;flex-direction:column;gap:2px;padding:9px 10px}.run small{font-size:12.5px}.idle{margin-top:auto;align-self:center;padding-bottom:8px}
.main{padding:22px 28px;display:flex;flex-direction:column;gap:14px;min-width:0}.btn{font:inherit;color:inherit;min-height:38px;padding:0 16px;white-space:nowrap;cursor:pointer}.btn:focus-visible,.app0 a:focus-visible{outline:3px solid var(--foc);outline-offset:2px}
.planv{padding:0;gap:0}.bar{display:flex;gap:24px;align-items:flex-start;justify-content:space-between;padding:18px 28px}.bar p{max-width:64ch}.main h1{font-size:23px;line-height:1.25}.md{flex:1;padding:22px 28px;font:13.5px/1.6 var(--m)}.save{display:flex;gap:10px;align-items:center;padding:12px 28px}.save span{margin-right:auto}
.top{display:flex;justify-content:space-between;gap:20px;align-items:flex-start}.cols{display:grid;grid-template-columns:minmax(0,5fr) minmax(0,8fr);gap:24px}.main h2{font-size:16px;line-height:1.35}.steps{display:flex;flex-direction:column;gap:6px}.steps h2+.step{margin-top:2px}.step+h2,.fh{margin-top:12px!important}.step{display:flex;justify-content:space-between;gap:12px;padding:7px 10px}.step .st{font-size:14px;font-weight:700}
.frame{position:relative;overflow:hidden;line-height:0}.frame img{width:100%;display:block}figcaption{margin-top:9px;font-weight:700}.scene{position:relative;flex:1;min-height:150px;overflow:hidden}.walk{position:absolute}.fb{display:none}
.tabs{display:flex;gap:8px;margin-top:14px}.cnts{display:flex;gap:28px;align-items:baseline}.cnt b{font-size:24px}.repv h2{margin-top:10px!important;font-size:18px}.bug{padding:16px 18px}.bug header{display:flex;align-items:center;gap:14px}.bug h3{font-size:16px;margin-right:auto!important}.mark{white-space:nowrap}.bb{display:grid;grid-template-columns:minmax(0,1fr) 270px;gap:24px;margin-top:10px}.bb>div{display:flex;flex-direction:column;gap:7px}.bb img{width:100%;height:170px;object-fit:cover;object-position:left center;display:block}.bug h4{font-size:14px;margin-top:4px!important}.bug ol{padding-left:22px}.res{display:grid;grid-template-columns:minmax(0,1fr) 92px auto;gap:16px;padding:10px 14px;align-items:center}.res .st{font-size:14px;font-weight:700}.app0 .res a{text-decoration:underline;text-underline-offset:3px}.note{display:flex;gap:10px;align-items:center;padding:10px 10px 10px 16px}.note p{margin-right:auto!important}.app0 dl{display:grid;grid-template-columns:120px 1fr;gap:6px 16px}.md.focus{outline:3px solid var(--foc);outline-offset:-3px}.end{margin-top:4px}
@keyframes flipa{0%,49.9%{visibility:visible}50%,100%{visibility:hidden}}@keyframes flipb{0%,49.9%{visibility:hidden}50%,100%{visibility:visible}}'''
def quiet(dark,extra=''):
    v=('--ink:#ececee;--bg:#1d1e20;--sub:#a9abb0;--line:#393b3f;--side:#292b2e;--sel:#3d4046;--now:#4a3d10;--fbg:#f5cf4a;--met:#6fd0a0;--bad:#ff9d7d;--run:#f5cf4a;--cut:#1d1e20;--btn:#34363a;--bl:#4c4f55;--card:#26282b;--pri:#f5cf4a;--foc:#7db4ff' if dark else
       '--ink:#1c1d1f;--bg:#ffffff;--sub:#5d6066;--line:#dfe0e3;--side:#f1f2f3;--sel:#dcdde0;--now:#ffe58a;--fbg:#ffd23d;--met:#1b6e4d;--bad:#b23c17;--run:#7a5800;--cut:#ffffff;--btn:#ffffff;--bl:#c6c8cd;--card:#fafafb;--pri:#ffd23d;--foc:#2467d1')
    return f'''.app0{{--f:-apple-system,BlinkMacSystemFont,"SF Pro Text",system-ui,sans-serif;--m:ui-monospace,"SF Mono",Menlo,monospace;{v}}}
.side{{background:var(--side);border-right:1px solid var(--line)}}.runs{{border-right:1px solid var(--line)}}.app{{font-size:12.5px;color:var(--sub)}}.low{{font-size:14px;color:var(--ink)}}.plan,.run,.tp{{border-radius:7px}}.st,.run small,.sub,.bar p,.save span,.mark,.src,.app0 dt{{color:var(--sub)}}.on .nm,.run b{{font-weight:600}}.plan.on,.run.on,.tp.on{{background:var(--sel)}}.on .st,.run.on small{{color:var(--ink)}}.st.met svg{{color:var(--met)}}.st.bad svg{{color:var(--bad)}}.st.go svg{{color:var(--run)}}.step .st,.res .st{{color:var(--ink)}}
.btn{{background:var(--btn);border:1px solid var(--bl);border-radius:8px;min-height:34px;font-weight:500}}.btn.pri{{background:var(--pri);border-color:transparent;color:#1c1d1f;font-weight:600;padding:0 20px}}.btn[disabled]{{background:transparent;color:var(--sub);border-color:var(--line)}}.btn.on{{background:var(--sel);border-color:transparent}}.main h1{{font-weight:650;letter-spacing:-.01em}}.bar,.md{{border-bottom:1px solid var(--line)}}.md .h{{font-weight:700}}.md .x b{{color:var(--bad)}}.step{{border-radius:7px}}.step.now{{background:var(--now);font-weight:600}}.app0 .on.focus{{background:var(--fbg);color:#1c1d1f}}.app0 .on.focus .st,.app0 .on.focus small,.app0 .on.focus .st svg{{color:#1c1d1f;--cut:var(--fbg)}}.step.now .st svg{{color:var(--ink)}}.frame{{border-radius:10px;border:1px solid var(--line)}}.num{{font-variant-numeric:tabular-nums}}
.bug{{background:var(--card);border:1px solid var(--line);border-radius:12px}}.bb img{{border-radius:8px;border:1px solid var(--line)}}.ress,.note{{border:1px solid var(--line);border-radius:12px;background:var(--card)}}.res+.res{{border-top:1px solid var(--line)}}.cnt b{{font-weight:650}}.bug code{{font:13px var(--m)}}.ptr{{animation:tap 2.4s ease-in-out infinite}}@keyframes tap{{0%,70%,100%{{transform:none}}80%{{transform:translate(-2px,-2px) scale(.88)}}}}{extra}'''
PIX='.fb{display:block}.fa{animation:flipa .5s linear infinite}.fb{animation:flipb .5s linear infinite;visibility:hidden}'
T={}
T['quiet']=dict(font='',css=quiet(False));T['dark']=dict(font='',css=quiet(True))
T['moments']=dict(font='Jersey+20',css=quiet(False,'''.btn.pri,.btn.stop,.app0 .on.btn{font-family:"Jersey 20",system-ui;font-size:20px;font-weight:400;border-radius:0;border:0;box-shadow:0 -3px #1c1d1f,0 3px #1c1d1f,-3px 0 #1c1d1f,3px 0 #1c1d1f,inset 0 -4px #d99b00;margin:3px}.btn.stop{background:#fff;box-shadow:0 -3px #1c1d1f,0 3px #1c1d1f,-3px 0 #1c1d1f,3px 0 #1c1d1f,inset 0 -4px #d5d7db}.app0 .btn.pri[disabled]{box-shadow:0 -3px #b9bbc0,0 3px #b9bbc0,-3px 0 #b9bbc0,3px 0 #b9bbc0}.app0 .on.btn{background:var(--pri)}.livev h1,.repv h1,.cnt b{font-family:"Jersey 20",system-ui;font-weight:400;font-size:34px;letter-spacing:0}.scene{margin:0 -28px -22px;min-height:170px}.walk{left:67%;bottom:30px}'''+PIX))
T['rpg']=dict(font='Jersey+20&family=DotGothic16',css='''.app0{--f:"DotGothic16","Hiragino Sans",monospace;--m:"DotGothic16",monospace;--h:"Jersey 20",system-ui;--ink:#f6efda;--bg:#12312f;--sub:#b9c6da;--foc:#fff;--met:#7be08a;--bad:#ffab94;gap:16px;padding:16px;font-size:15px;background-color:#12312f;background-image:linear-gradient(45deg,#174039 25%,transparent 25% 75%,#174039 75%),linear-gradient(45deg,#174039 25%,transparent 25% 75%,#174039 75%);background-size:32px 32px;background-position:0 0,16px 16px;grid-template-columns:262px 258px minmax(0,1fr)}
.side,.runs,.main{background:#1c2748;box-shadow:0 -4px #e8c27f,0 4px #a47641,-4px 0 #e8c27f,4px 0 #a47641,0 -8px #0b1020,0 8px #0b1020,-8px 0 #0b1020,8px 0 #0b1020,inset 0 0 0 4px #10182f}.app0 h1,.app0 h2,.app0 h3,.app0 h4,.app,.btn,.cnt b,.tp,figcaption{font-family:var(--h)}.app{color:#ffd94a;font-size:21px;font-weight:600}.low{color:#f6efda}.nm{font-size:15px;line-height:1.35}.st,.run small{font-size:13.5px}.st,.run small,.sub,.bar p,.save span,.mark,.src,.app0 dt{color:var(--sub)}.run b,.app0 b{font-weight:400;color:#fff}.plan,.run,.tp{position:relative}.plan.on,.run.on,.tp.on{background:#34457a}.app0 .on.focus{background:#ffd94a;color:#2a1712}.app0 .on.focus b,.app0 .on.focus .st,.app0 .on.focus small{color:#2a1712}.on .st,.run.on small{color:#fff}.st.met{color:var(--met)}.st.bad{color:var(--bad)}.focus::before{content:"";position:absolute;left:-8px;top:12px;border:7px solid transparent;border-left:10px solid #ffd94a;border-right:0}
.tp,.rh h2{font-size:21px}.main h1{font-size:36px;font-weight:600;color:#ffd94a}.main h2,.repv h2{font-size:23px;font-weight:600}.btn{font-size:20px;font-weight:500;background:#2d3c6b;color:#fff;border:0;margin:3px;box-shadow:0 -3px #0b1020,0 3px #0b1020,-3px 0 #0b1020,3px 0 #0b1020,inset 0 3px #5a6ea8,inset 0 -3px #1a2445}.btn.pri,.btn.on{background:#ffd94a;color:#2a1712;box-shadow:0 -3px #0b1020,0 3px #0b1020,-3px 0 #0b1020,3px 0 #0b1020,inset 0 3px #fff1b0,inset 0 -3px #d09a1c}.btn.stop{background:#a92c22;box-shadow:0 -3px #0b1020,0 3px #0b1020,-3px 0 #0b1020,3px 0 #0b1020,inset 0 3px #e0604f,inset 0 -3px #741a13}.app0 .btn[disabled]{background:#232f55;color:#a9b6cd;box-shadow:0 -3px #0b1020,0 3px #0b1020,-3px 0 #0b1020,3px 0 #0b1020}
.bar,.md{border-bottom:4px solid #10182f}.md{font-size:15px;line-height:1.5}.md .h{color:#ffd94a}.app0 .md .x b{color:#7fe0ea}.step.now{background:#34457a;box-shadow:inset 0 0 0 2px #ffd94a}.step.now .st{color:#ffd94a}.frame,.bb img{box-shadow:0 0 0 4px #0b1020;margin:4px}.frame{width:auto}figcaption{font-size:21px;font-weight:500;color:#ffd94a}.scene{margin:0 -28px -22px;border-top:4px solid #0b1020;min-height:186px}.walk{left:64%;bottom:14px}
.bug,.ress,.note{background:#26345f;box-shadow:inset 0 0 0 3px #10182f}.bug h3{font-size:22px;font-weight:600;color:var(--bad)}.bug h4{font-weight:500;font-size:20px}.res+.res{border-top:3px solid #10182f}.cnt b{font-size:36px;font-weight:600}.cnt.bad b{color:var(--bad)}.cnt.met b{color:var(--met)}.bug code{font:inherit;color:#7fe0ea}.now .st svg{animation:blink 1s steps(2) infinite}@keyframes blink{50%{transform:translateX(3px)}}'''+PIX)
T['farm']=dict(font='Grandstander:wght@600;700&family=Nunito:wght@400;600;700;800',css='''.app0{--f:Nunito,ui-rounded,system-ui,sans-serif;--m:ui-monospace,"SF Mono",Menlo,monospace;--h:Grandstander,ui-rounded,system-ui;--ink:#33261c;--bg:#fbfef6;--sub:#655447;--foc:#1f6fa3;--cut:#fff;font-size:15px}
.side{background:#cfe8b5;border-right:3px solid #6b4630}.runs{background:#eaf5dc;border-right:3px solid #6b4630}.app0 h1,.app0 h2,.app0 h3,.app,.btn,.cnt b,.tp,figcaption{font-family:var(--h);font-weight:700}.app{font-size:17px;color:#2c5a2e}.low{color:#33261c;font-size:15px;font-weight:600}.nm{font-weight:700;line-height:1.3}.st{color:#51402f;font-size:13px}.run small,.sub,.bar p,.save span,.mark,.src,.app0 dt{color:var(--sub)}.app0 b{font-weight:800}
.plan,.run,.tp{border-radius:14px;border:2.5px solid transparent}.plan.on,.run.on,.tp.on{background:#f7faea;border-color:#a48a6f}.app0 .on.focus{background:#ffe07a;border-color:#6b4630;box-shadow:0 3px 0 #6b4630}.on .st,.run.on small{color:#33261c}.main h1{font-size:27px;color:#2c5a2e}.main h2,.repv h2{font-size:19px}.btn{background:#fff;border:2.5px solid #6b4630;border-radius:13px;box-shadow:0 3px 0 #6b4630;font-size:15px;font-weight:600;padding-top:3px}.btn.pri{background:#2f7434;color:#fff;border-color:#1e4a22;box-shadow:0 3px 0 #1e4a22}.btn.on{background:#ffe99a}.btn.stop{background:#b8321f;color:#fff;border-color:#6e1a0e;box-shadow:0 3px 0 #6e1a0e}.app0 .btn[disabled]{background:#f1f3ea;color:#6a5b4e;border-color:#b9ab9b;box-shadow:none}
.bar,.md{border-bottom:3px dotted #b99f83}.md{line-height:1.62}.md .h{font-weight:700;color:#2c5a2e}.app0 .md .x b{color:#a33a12}.step{border-radius:12px;background:#eef7e2}.step .st{font-size:15px;color:#33261c}.step.now{background:#ffe99a;box-shadow:inset 0 0 0 2.5px #6b4630;font-weight:700}.frame,.bb img{border:3px solid #6b4630;border-radius:14px}figcaption{font-size:16px;font-weight:600}.scene{margin:0 -28px -22px;border-top:3px solid #6b4630;min-height:180px}
.bug{background:#fff;border:3px solid #6b4630;border-radius:20px;box-shadow:0 4px 0 #d9c3a6}.bug h3{font-size:18px;color:#8f2c12}.bug h4{font-weight:800}.ress,.note{background:#fff;border:2.5px solid #b99f83;border-radius:16px}.res+.res{border-top:2px dotted #b99f83}.cnt b{font-size:30px}.cnt.bad b{color:#a33a12}.cnt.met b{color:#2c5a2e}.bug code{font:13px var(--m)}.drops{animation:drip 1.1s linear infinite}@keyframes drip{0%{transform:translateY(-6px);opacity:0}30%{opacity:1}100%{transform:translateY(12px);opacity:.2}}''')
LAMP='''.side .st,.runs .st,.step .st,.res .st{padding:2px 8px 2px 6px;border-radius:3px;border:1.5px solid #10292b;background:#1c4447;color:#dcebe6;width:fit-content;font-size:12px;font-weight:400;--cut:#1c4447}.side .st.met,.runs .st.met,.step .st.met,.res .st.met{background:#a8e6ad;color:#0d2a12;--cut:#a8e6ad}.side .st.bad,.runs .st.bad,.res .st.bad{background:#ffb938;color:#2a1a00;--cut:#ffb938}.side .st.go,.runs .st.go,.step .st.go{background:#ff9df2;color:#2b0626}'''
T['flight']=dict(font='B612:wght@400;700',css='''.app0{--f:B612,Verdana,sans-serif;--m:ui-monospace,"SF Mono",Menlo,monospace;--ink:#17292b;--bg:#f1f4e4;--sub:#4c5d5b;--foc:#c0308f;--cut:#fff;font-size:13.5px}
.side,.runs{color:#f2f7f4;background-color:#2f6f6b;background-image:radial-gradient(circle at 9px 9px,#173c3c 0 1px,#a9c4bd 1.5px 4px,transparent 4.5px),radial-gradient(circle at calc(100% - 9px) 9px,#173c3c 0 1px,#a9c4bd 1.5px 4px,transparent 4.5px),radial-gradient(circle at 9px calc(100% - 9px),#173c3c 0 1px,#a9c4bd 1.5px 4px,transparent 4.5px),radial-gradient(circle at calc(100% - 9px) calc(100% - 9px),#173c3c 0 1px,#a9c4bd 1.5px 4px,transparent 4.5px);padding-top:22px;padding-bottom:22px;border-right:2px solid #10292b}.runs{background-color:#285f5c}.app{border-bottom:1.5px solid #a9c4bd;margin-bottom:5px}.low{border:0}.plan{gap:5px;border-radius:5px}.run,.tp{border-radius:5px}.run{gap:5px}.plan.on,.run.on,.tp.on{background:#1b4a4b;box-shadow:inset 0 0 0 1.5px #7fa39f}.app0 .on.focus{background:#0c2628;box-shadow:inset 0 0 0 3px #f4c62f}.run small{color:#dcebe6;font-size:12px}
.sub,.bar p,.save span,.mark,.src,.app0 dt{color:var(--sub)}.btn{background:#dfe5d6;border:1.5px solid #17292b;border-radius:4px;box-shadow:inset 0 -3px #b5bfae;color:#17292b;font-size:13px}.btn.pri{background:#f4c62f;box-shadow:inset 0 -3px #c0930d;font-weight:700}.btn.on{background:#17333a;color:#fff;box-shadow:none}.app0 .btn[disabled]{background:#c8d3c8;color:#445654;border-color:#6d807d;box-shadow:none}.btn.stop{background:#c22a1c;color:#fff;font-weight:700;box-shadow:inset 0 -3px #8c1a0f,0 0 0 4px #f4c62f}
.main h1{font-size:22px}.main h2,.repv h2{font-size:15px}.planv,.repv{background:repeating-linear-gradient(#f1f4e4 0 27px,#e2e9d2 27px 28px)}.bar,.md{border-bottom:2px solid #17292b}.bar,.save{background:#f1f4e4}.md{font-size:13px;line-height:28px;padding-top:12px;padding-bottom:0}.md .h{font-weight:700}.app0 .md .x b{color:#9c1f78}
.livev{background:#0e1a24;color:#eaf2f5;--sub:#a5bac5}.livev .num{color:#7ee08a;font-family:var(--m);font-size:17px}.step{border-bottom:1px solid #33495a}.step.now{border:1.5px solid #ff8cf0;color:#ff8cf0;border-radius:3px}.find b{color:#ffb938}.frame{border:2px solid #9db4c0;border-radius:6px}figcaption{color:#ff8cf0}.scene{margin:0 -28px -22px;border-top:1px solid #33495a;min-height:190px}
.bug,.ress,.note{background:#fbfcf5;border:1.5px solid #17292b;border-radius:3px}.bug{padding:0}.bug header{padding:8px 8px 8px 16px;background:#17333a;color:#fff;--sub:#d5e2e0}.bug .bb{margin:0;padding:14px 16px}.bug h3{font-size:15px}.bb img{border:1.5px solid #17292b}.res+.res{border-top:1px solid #9fae9b}.bug code{font:12.5px var(--m)}.cnt b{font-family:var(--m);font-size:26px}.fly{animation:fly 9s ease-in-out infinite alternate}@keyframes fly{from{transform:translate(-22px,-4px)}to{transform:translate(26px,4px)}}.step.now .st{animation:lamp 1.6s ease-in-out infinite}@keyframes lamp{50%{background:#ffd0f8}}'''+LAMP)
def skycss(body,mono,head,bs,small,hw,k):
    H=lambda n:round(n*k,1)
    return f'''.app0{{--f:{body};--m:{mono};--h:{head};--ink:#f6f2e6;--bg:#5b6b93;--sub:#c3cee0;--foc:#fff;--met:#83e695;--bad:#ffb09a;gap:14px;padding:14px;font-size:{bs}px;background-color:#53628b;background-image:radial-gradient(#3c4970 1.6px,transparent 2px);background-size:22px 22px;grid-template-columns:262px 258px minmax(0,1fr)}}
.side,.runs,.main{{background:#1f2b52;box-shadow:0 -4px #dfe6ec,0 4px #8a97a8,-4px 0 #dfe6ec,4px 0 #8a97a8,0 -7px #141b36,0 7px #141b36,-7px 0 #141b36,7px 0 #141b36,inset 0 0 0 3px #141b36}}.app0 h1,.app0 h2,.app0 h3,.app0 h4,.app,.btn,.cnt b,.tp,figcaption{{font-family:var(--h);font-weight:{hw}}}.app{{color:#ffd94a;font-size:{H(20)}px}}.low{{color:#f6f2e6}}.nm{{line-height:1.3}}.st,.run small{{font-size:{small}px}}.st,.run small,.sub,.bar p,.save span,.mark,.src,.app0 dt{{color:var(--sub)}}.app0 b{{color:#fff}}.st.met{{color:var(--met)}}.st.bad{{color:var(--bad)}}
.plan,.run,.tp{{position:relative}}.plan.on,.run.on,.tp.on{{background:#43537f}}.on .st,.run.on small{{color:#fff}}.app0 .on.focus{{background:#ffd94a;color:#241a10}}.app0 .on.focus b,.app0 .on.focus .st,.app0 .on.focus small{{color:#241a10}}.focus::before{{content:"";position:absolute;left:-9px;top:12px;border:7px solid transparent;border-left:10px solid #ffd94a;border-right:0}}
.tp,.rh h2{{font-size:{H(20)}px}}.main h1{{font-size:{H(34)}px;color:#ffd94a}}.main h2,.repv h2{{font-size:{H(22)}px}}.btn{{font-size:{H(19)}px;background:#3a4b80;color:#fff;border:0;margin:3px;box-shadow:0 -3px #141b36,0 3px #141b36,-3px 0 #141b36,3px 0 #141b36,inset 0 3px #6f82b8,inset 0 -3px #26345f}}.btn.pri,.btn.on{{background:#ffd94a;color:#241a10;box-shadow:0 -3px #141b36,0 3px #141b36,-3px 0 #141b36,3px 0 #141b36,inset 0 3px #fff1b0,inset 0 -3px #d09a1c}}.btn.stop{{background:#b02d21;box-shadow:0 -3px #141b36,0 3px #141b36,-3px 0 #141b36,3px 0 #141b36,inset 0 3px #e0604f,inset 0 -3px #741a13}}.app0 .btn[disabled]{{background:#2a3761;color:#b3bfd4;box-shadow:0 -3px #141b36,0 3px #141b36,-3px 0 #141b36,3px 0 #141b36}}
.bar,.md{{border-bottom:3px solid #141b36}}.md{{font-size:{round(bs*.97,1)}px;line-height:1.55}}.md .h{{color:#ffd94a;font-weight:700}}.app0 .md .x b{{color:#8fe3ee}}.step .st,.res .st{{font-size:inherit}}.step.now{{background:#43537f;box-shadow:inset 0 0 0 2px #ffd94a}}.step.now .st{{color:#ffd94a}}.frame,.bb img{{box-shadow:0 0 0 4px #141b36;margin:4px}}.bb img{{width:calc(100% - 8px)}}figcaption{{font-size:{H(20)}px;color:#ffd94a}}.scene{{margin:0 -28px -22px;border-top:4px solid #141b36;min-height:190px}}.walk{{left:58%;top:4px}}
.bug,.ress,.note{{background:#2a3866;box-shadow:inset 0 0 0 3px #141b36}}.bug h3{{font-size:{H(21)}px;color:var(--bad)}}.bug h4{{font-size:{H(19)}px}}.res+.res{{border-top:3px solid #141b36}}.cnt b{{font-size:{H(34)}px}}.cnt.bad b{{color:var(--bad)}}.cnt.met b{{color:var(--met)}}.bug code{{font-family:var(--m);font-size:.95em;color:#8fe3ee}}.bob{{animation:bob 2.4s steps(4) infinite alternate}}@keyframes bob{{to{{transform:translateY(9px)}}}}.fa{{animation:flipa .24s linear infinite}}.fb{{display:block;animation:flipb .24s linear infinite;visibility:hidden}}.cl{{animation:cl 60s linear infinite}}@keyframes cl{{to{{transform:translateX(-264px)}}}}'''
SYS='-apple-system,BlinkMacSystemFont,"SF Pro Text",system-ui,sans-serif';MONO='ui-monospace,"SF Mono",Menlo,monospace';J='"Jersey 20",system-ui';B='B612,Verdana,sans-serif';BM=MONO
T['sky1']=dict(font='Jersey+20&family=VT323',css=skycss('VT323,ui-monospace,monospace','VT323,ui-monospace,monospace',J,19,17.5,400,1).replace('--ink','line-height:1.15;--ink',1)+'.md{line-height:1.18}.plan{padding-top:5px;padding-bottom:5px}.grp{gap:1px}')
T['sky2']=dict(font='Jersey+20',css=skycss(SYS,MONO,J,14,13,400,1))
T['sky3']=dict(font='Jersey+20&family=B612:wght@400;700',css=skycss(B,BM,J,13.5,12.5,400,1))
T['sky4']=dict(font='B612:wght@400;700',css=skycss(B,BM,B,13.5,12.5,700,.72))
NAMES={'sky1':'A. Pixel type everywhere, clearer face','sky2':'B. Pixel headings, Mac system text','sky3':'C. Pixel headings, cockpit text','sky4':'D. Pixel art only, cockpit text','quiet':'Quiet Mac, light','dark':'Quiet Mac, dark','rpg':'16-bit RPG, jungle','farm':'Cozy farm','moments':'Quiet Mac with game moments','flight':'Flight deck'}
KEY={'sky1':'SkyA','sky2':'SkyB','sky3':'SkyC','sky4':'SkyD','quiet':'Quiet','dark':'QuietDark','rpg':'Rpg','farm':'Farm','moments':'Moments','flight':'Flight'}
DARK=('dark','rpg','flight')+SKY
def page(t,scr,h,foc=None,cap=None):
    f=T[t]['font'];link=f'<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family={f}&amp;display=swap">' if f else ''
    foc=foc or ('side' if scr=='plan' else 'runs')
    body={'plan':plan,'live':live,'report':report}[scr](t)
    if foc=='main':body=body.replace('class="md"','class="md focus" tabindex="0"')
    d=t in DARK
    chrome=f'''.desk{{padding:36px 40px 44px;background:{"#9aa5b5" if d else "#c3cad3"};min-height:100vh}}.win{{border-radius:14px;overflow:hidden;box-shadow:0 0 0 1px {"#00000080" if d else "#00000030"},0 22px 50px #0b132659}}.tb{{height:32px;display:grid;grid-template-columns:80px 1fr 80px;align-items:center;font:600 13px/1 -apple-system,BlinkMacSystemFont,system-ui,sans-serif;text-align:center;background:{"#2c2e33" if d else "#ececee"};color:{"#dcdde0" if d else "#3b3d42"};border-bottom:1px solid {"#17181b" if d else "#d2d3d7"}}}.tl{{display:flex;gap:8px;padding-left:12px}}.tl i{{width:12px;height:12px;border-radius:50%}}.app0{{min-height:768px}}'''
    css=BASE+'\n'+T[t]['css']+'\n'+chrome+'\n@media (prefers-reduced-motion:reduce){.app0 *,.app0 *::before{animation:none!important}}'
    title=cap or NAMES[t]+': '+{'plan':'test plan','live':'live run','report':'report'}[scr]
    inner=f'<div class="desk"><div class="win"><div class="tb"><span class="tl" aria-hidden="true"><i style="background:#ff5f57"></i><i style="background:#febc2e"></i><i style="background:#28c840"></i></span><span>MonkeyPilot</span></div><div class="app0">{side(t,scr=="live",foc=="side")}{runs(t,scr,foc=="runs")}{body}</div></div></div>'
    return wrap(title,link,css,inner,h)
def wrap(title,link,css,inner,h,w=1360):
    if LOCAL:return f'<!doctype html><html lang="en"><head><meta charset="utf-8"><title>{title}</title>{link}<style>{css}</style></head><body>{inner}</body></html>'
    return f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
{link}
<style>
{css}
</style>
</helmet>
{inner}
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":{w},"height":{h}}}}}'>
class Component extends DCLogic {{
renderVals() {{ return {{}}; }}
}}
</script>
</body>
</html>
'''
def specimen():
    c=[]
    for t,lab,bf,hf,mf,bs,hs,hw in(('sky1','A. Pixel type everywhere',"VT323",'"Jersey 20"',"VT323",20,24,400),('sky2','B. Pixel headings, Mac system text',SYS,'"Jersey 20"',MONO,14,24,400),('sky3','C. Pixel headings, cockpit text',B,'"Jersey 20"',BM,13.5,24,400),('sky4','D. Pixel art only',B,B,BM,13.5,17,700)):
        q=lambda x:x.replace('"',"'")
        c.append(f'''<section style="background:#2a3866;color:#f6f2e6;padding:20px 24px;border:3px solid #141b36;font:{bs}px/1.45 {q(bf)}"><p style="margin:0 0 14px;font:600 13px {q(SYS)};color:#c3cee0">{lab}</p><h2 style="margin:0 0 10px;font:{hw} {hs}px/1.3 {q(hf)};color:#ffb09a">A published ballot can still be edited</h2><p style="margin:0 0 6px"><b style="font-weight:{700 if t!="sky1" else 400};color:#fff">Expected:</b> The page no longer offers to edit the ballot.</p><p style="margin:0 0 6px"><b style="font-weight:{700 if t!="sky1" else 400};color:#fff">Happened:</b> The Edit link is still there, and it opens the form.</p><p style="margin:0;color:#c3cee0">Likely source: <span style="font-family:{q(mf)};color:#8fe3ee">ballot_live/show.ex, line 88</span></p></section>''')
    link='<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Jersey+20&amp;family=VT323&amp;family=B612:wght@400;700&amp;display=swap">'
    return wrap('The same bug in four type styles',link,'body{margin:0}*{box-sizing:border-box}','<div style="width:1360px;padding:36px 40px;background:#1f2b52;display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:20px">'+''.join(c)+'</div>',500)
if __name__=='__main__':
    out=D+('/local' if LOCAL else '/canvas/project');os.makedirs(out,exist_ok=True)
    H=json.load(open(D+'/gen/heights.json')) if os.path.exists(D+'/gen/heights.json') else {}
    for t in T:
        for s in('plan','live','report'):
            n=KEY[t]+s.capitalize();n='Main' if (n=='QuietPlan' and not LOCAL) else n
            open(f'{out}/{n}.{"html" if LOCAL else "dc.html"}','w').write(page(t,s,H.get(KEY[t]+s.capitalize(),880)))
    ext='html' if LOCAL else 'dc.html'
    for n,f,c in(('FocusSide','side','Focus in the sidebar'),('FocusRuns','runs','Focus in the plan column'),('FocusMain','main','Focus in the editor')):open(f'{out}/{n}.{ext}','w').write(page('sky3','plan',880,f,c))
    open(f'{out}/TypeStyles.{ext}','w').write(specimen())
