import build as b
from build import *
b.SKY=b.SKY+('r3',);b.DARK=b.DARK+('r3',)
_ic=b.ic
def ic3(k,t):
    if t=='r3' and k=='run':return px(TINY,2,{'a':'#ffd94a','k':'#141b36'},'flex:none;margin-top:3px')
    return _ic(k,t)
b.ic=ic3;ic=ic3
O='#111833'
BR=','.join(f'linear-gradient(#ffd94a 0 0) {x} {y}/{z} no-repeat' for x in('0','100%') for y in('0','100%') for z in('14px 3px','3px 14px'))
def selcss(n):
    dark='.app0 .on.focus,.app0 .on.focus b,.app0 .on.focus .st,.app0 .on.focus small{color:#241a10}'
    lite='.app0 .on.focus,.app0 .on.focus b,.app0 .on.focus .st,.app0 .on.focus small{color:#fff}.app0 .on .st.bad{color:#ffb9a6!important}.app0 .on .st.met{color:#9af0a9!important}.app0 .on .st.go{color:#ffd94a!important}'
    def br(c):
        return ','.join(f'linear-gradient({c} 0 0) {x} {y}/{s} no-repeat' for x in('0','100%') for y in('0','100%') for s in('14px 3px','3px 14px'))
    return ({1:'.app0 .on{background:#2a3866;box-shadow:inset 0 0 0 3px #6678ab}.app0 .on.focus{background:#34457a;box-shadow:inset 0 0 0 3px #ffd94a}',
     2:f'.app0 .on{{background:{br("#8193c2")},#2a3866}}.app0 .on.focus{{background:{br("#ffd94a")},#3a4b80}}',
     3:'.app0 .on{background:#43537f}.app0 .on.focus{background:#ffd94a}'+dark,
     4:'.app0 .on{box-shadow:inset 0 0 0 3px #3f8e97;background:#1f3b5a}.app0 .on.focus{background:#1d6871;box-shadow:inset 0 0 0 3px #f6f2e6}'}[n]+('' if n==3 else lite)+('.app0 .on.focus .st.bad{color:#ffdcd2!important}' if n==4 else '')).replace('.app0 .on','.app0 :is(.plan,.run,.tp,.app).on')
def bt(face,hi,lo,tx):return f'--face:{face};--hi:{hi};--lo:{lo};color:{tx}'
BTN=f'''.app0 .btn{{{bt('#43558c','#7488c0','#2a3762','#fff')};font:400 19px/1 "Jersey 20",system-ui;background:var(--face);border:0;border-radius:0;height:38px;min-height:38px;padding:0 16px 3px;margin:3px;box-shadow:0 -3px {O},0 3px {O},-3px 0 {O},3px 0 {O},inset 0 3px var(--hi),inset 0 -5px var(--lo)}}.app0 .btn.pri{{{bt('#ffd94a','#fff1b0','#cf981a','#241a10')}}}.app0 .btn.stop{{{bt('#c23a2c','#ee7d6d','#7d1e14','#fff')}}}.app0 .btn:hover,.app0 .btn.hov{{filter:brightness(1.1)}}
.app0 .btn:active:not([disabled]),.app0 .btn.down,.app0 .tabs .btn.on{{padding:4px 16px 0;box-shadow:0 -3px {O},0 3px {O},-3px 0 {O},3px 0 {O},inset 0 5px var(--lo)}}.app0 .tabs .btn.on{{--face:#1b264b;--lo:{O};color:#ffd94a}}.app0 .btn[disabled]{{{bt('#2b3763','#3d4b7c','#1f2a50','#b4bfd6')};cursor:default}}.app0 .btn,.app0 .md{{position:relative}}.app0 .btn.foc,.app0 .btn:focus-visible,.app0 .md:focus-visible,.app0 .md.focus{{outline:0}}.app0 .btn.foc::after,.app0 .btn:focus-visible::after{{content:"";position:absolute;inset:-10px;pointer-events:none;background:{BR}}}.app0 .md.focus::after,.app0 .md:focus-visible::after{{content:"";position:absolute;inset:6px;pointer-events:none;background:{BR}}}'''
FR=f'''.app0{{gap:0;padding:0;background:#223059;grid-template-columns:250px 250px minmax(0,1fr)}}.app0.two{{grid-template-columns:250px minmax(0,1fr)}}.app0 .side,.app0 .runs,.app0 .main{{box-shadow:none}}.side{{background:#18224a;border-right:3px solid {O}}}.runs{{background:#1d2851;border-right:3px solid {O}}}.main{{background:#223059}}.focus::before{{display:none!important}}.app{{padding:8px 10px}}.step.now{{background:#34457a;box-shadow:none}}.bug,.ress,.note,.card{{background:#2b3a6b;box-shadow:none;border:3px solid {O}}}
.narrow{{max-width:700px;display:flex;flex-direction:column;gap:12px}}.lead{{font-size:15.5px}}.narrow ol{{padding-left:20px;display:flex;flex-direction:column;gap:5px}}.card{{display:flex;align-items:center;gap:20px;padding:12px 14px 12px 16px}}.card div{{margin-right:auto}}.card h2{{font-size:20px!important;margin:0 0 3px!important}}.card small{{color:var(--sub);font-size:12.5px;display:block;margin-top:3px}}.gs{{display:flex;align-items:center;justify-content:space-between}}.cls{{background:none;border:0;color:inherit;font:600 16px/1 system-ui;width:26px;height:26px;margin:-4px -4px -4px 0;cursor:pointer}}.air{{margin:auto -28px -22px;border-top:3px solid {O};position:relative;height:234px;overflow:hidden}}.air svg{{position:absolute;right:0;bottom:0}}.none{{padding:9px 10px;color:var(--sub)}}.mid{{align-items:center;justify-content:center;text-align:center}}'''
def css3(n=2):return skycss(B,MONO,J,13.5,12.5,400,1)+BTN+FR+selcss(n)
FONT='Jersey+20&family=B612:wght@400;700'
T['r3']=dict(font=FONT,css=css3());NAMES['r3']='16-bit, flying';KEY['r3']='Fly'
t='r3'
_side,_runs=b.side,b.runs
def shell(inner,title,h=880,two=False,n=2):
    link=f'<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family={FONT}&amp;display=swap">'.replace('&family','&amp;family')
    chrome='.desk{padding:36px 40px 44px;background:#9aa5b5;min-height:100vh}.win{border-radius:14px;overflow:hidden;box-shadow:0 0 0 1px #00000080,0 22px 50px #0b132659}.tb{height:32px;display:grid;grid-template-columns:80px 1fr 80px;align-items:center;font:600 13px/1 -apple-system,BlinkMacSystemFont,system-ui,sans-serif;text-align:center;background:#2c2e33;color:#dcdde0;border-bottom:1px solid #17181b}.tl{display:flex;gap:8px;padding-left:12px}.tl i{width:12px;height:12px;border-radius:50%}.app0{min-height:768px}'
    return wrap(title,link,BASE+css3(n)+chrome+'@media (prefers-reduced-motion:reduce){.app0 *{animation:none!important}}',f'<div class="desk"><div class="win"><div class="tb"><span class="tl" aria-hidden="true"><i style="background:#ff5f57"></i><i style="background:#febc2e"></i><i style="background:#28c840"></i></span><span>MonkeyPilot</span></div><div class="app0{" two" if two else ""}">{inner}</div></div></div>',h)
def side3(sel,flick=(),demo=True,gs=False):
    def pl(n,s=None):
        o=' on focus" aria-current="page' if n==sel else ''
        return f'<a href="#" class="plan{o}"><span class="nm">{n}</span>{st(*s,t) if s else ""}</a>'
    out=''
    if gs:out+=f'<div class="gs app{" on focus" if sel=="Getting started" else ""}"><a href="#">Getting started</a><button class="cls" aria-label="Dismiss Getting started">×</button></div>'
    if flick is not None:out+='<div class="grp"><a href="#" class="app">Flick</a>'+''.join(pl(*p) for p in flick)+pl('New test plan')+'</div>'
    if demo:out+='<div class="grp"><a href="#" class="app">Remember the Bananas</a>'+pl('Add and finish a to-do',('bad','1 of 3 not met, 2 bugs'))+pl('Organize to-dos into lists',('met','All met'))+pl('Finish a to-do on a specific date',('never','Never run'))+'</div>'
    return f'<nav class="side" aria-label="Sidebar">{out}<a href="#" class="app low">Add target app</a><div class="foot"><a href="#" class="app low">Settings</a></div></nav>'
FL=[('Draft, edit, and publish a ballot',('bad','1 of 3 not met, 2 bugs')),('Vote on a ballot',('met','All met')),('Close a ballot and share the results',('never','Never run'))]
def card(h,p,btn,small='',dis=False,pri=False):return f'<div class="card"><div><h2>{h}</h2><p>{p}</p>{f"<small>{small}</small>" if small else ""}</div><button class="btn{" pri" if pri else ""}"{" disabled" if dis else ""}>{btn}</button></div>'
def air(h=234,**k):return f'<div class="air" style="height:{h}px"><svg aria-hidden="true" width="1030" height="236" viewBox="0 0 343 78" shape-rendering="crispEdges">{airfield(343,**k)}</svg></div>'
INTRO='<h1>Find the bugs before your users do</h1><p class="lead">MonkeyPilot walks your app before each release and reports what broke.</p><ol><li>You write a test plan in plain English, or have AI draft one.</li><li>MonkeyPilot follows the plan in your running app.</li><li>You get a report with bugs, screenshots, and a video.</li></ol>'
AI=card('Set up your AI tool','MonkeyPilot uses it to walk your app and write the report.','Set up')
def started(demo):
    if demo:c=card('See a sample report','From a run against Remember the Bananas, a to-do app with bugs planted in it. Nothing to set up.','Read report',pri=True)+AI+card('Run the demo yourself','Watch MonkeyPilot test Remember the Bananas.','Try the demo','Set up your AI tool first.',True)
    else:c=card('Restore the demo','Remember the Bananas is a sample to-do app with bugs planted in it. It comes with finished reports to read.','Restore Remember the Bananas')+AI.replace('class="btn"','class="btn pri"')
    c+=card('Test your own app','Pick an app in a Git repo on this computer.','Add target app','Set up your AI tool first.',True)
    return side3('Getting started',None,demo,True)+f'<main class="main"><div class="narrow"{' style="gap:8px"' if demo else ''}>{INTRO}{c}</div>{air(158 if demo else 234,asleep=False)}</main>'
def newplan():
    d=lambda h,p:card(h,p,'Draft plan')
    return side3('New test plan')+f'<main class="main"><div class="narrow"><h1>New test plan</h1><p>A test plan describes one crucial flow in your app, with steps and what to expect. MonkeyPilot follows it on every run.</p><h2>Suggested from the repo</h2><p class="sub">Pick a flow, and your AI tool drafts the plan. You review it before the first run.</p>{d("Draft, edit, and publish a ballot","An organizer prepares a ballot and opens it for voting.")}{d("Vote on a ballot","A voter ranks the answers and submits.")}{d("Close a ballot and share the results","An organizer ends voting and shows who won.")}<div><button class="btn">Suggest others</button></div><div style="height:0;border-top:3px solid {O};margin:4px 0"></div>{card("Write your own","Start from an outline and fill it in.","Write plan")}</div></main>'
MD2='''# Finish a to-do on a specific date

Someone can record that they finished a to-do on an earlier day.

## Before you start

- No existing data is needed.

## 1. A to-do can be finished on a chosen date

- Add a to-do called "Buy bananas."
  - **Expect:** it appears in the open list.
- Mark it finished on December 1.
  - **Expect:** it says "Finished December 1."

## 2. The finished to-do is kept

- Reload the page.
  - **Expect:** "Buy bananas" is still in the finished list.'''
def neverrun():
    old=b.MD;b.MD=MD2;m=b.plan(t).replace('in Flick each','in Remember the Bananas each');b.MD=old
    r=f'<section class="runs" aria-label="Runs"><a href="#" class="tp on"><svg aria-hidden="true" width="16" height="16" viewBox="0 0 16 16"><path d="M3 1.5h7l3 3v10H3zM5.5 7h5M5.5 10h5" fill="none" stroke="currentColor" stroke-width="1.5"/></svg>Test plan</a><div class="rh"><h2>Runs</h2><button class="btn pri">Run</button></div><p class="none">No runs yet.</p><div class="idle">{parked(3,True)}</div></section>'
    return side3('Finish a to-do on a specific date',FL)+r+m
def nothing():return side3(None,FL)+f'<main class="main"><div class="main mid" style="flex:1"><h1>Nothing selected</h1><p class="sub">Pick a test plan, or add a target app.</p></div>{air(236)}</main>'
def pair(n):
    a=f'<div class="app0" style="grid-template-columns:250px 250px;min-height:0">'
    x=a+_side(t,False,True)+_runs(t,'plan',False)+'</div>';y=a+_side(t,False,False)+_runs(t,'report',True)+'</div>'
    import re
    x,y=[re.sub(r'<div class="idle">.*?</div></section>','</section>',q,flags=re.S) for q in(x,y)]
    cap=lambda s:f'<p style="margin:0 0 10px;font:600 14px -apple-system,system-ui,sans-serif;color:#1c2233">{s}</p>'
    link=f'<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family={FONT}&amp;display=swap">'
    return wrap(SEL[n],link,BASE+css3(n)+'.app0 .foot,.app0 .low{display:none}',f'<div style="background:#c5ccd6;padding:24px 30px 30px;display:flex;gap:40px;min-height:100vh"><div>{cap("Focus in the sidebar")}{x}</div><div>{cap("Focus in the plan column")}{y}</div></div>',640,1100)
SEL={1:'1. Yellow frame',2:'2. Corner brackets',3:'3. Solid yellow',4:'4. Teal with a cream frame'}
def buttons():
    L=lambda s:f'<span style="color:#c3cee0">{s}</span>'
    row=lambda n,use,c,l:f'<div>{f"<b>{n}</b><br>{L(use)}"}</div>'+''.join(f'<div><button class="btn {c} {x}"{" disabled" if x=="dis" else ""}>{l}</button></div>' for x in('','hov','down','foc','dis'))
    link=f'<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family={FONT}&amp;display=swap">'
    g=''.join(f'<div>{L(x)}</div>' for x in('','Ready','Pointer over it','Pressed','Keyboard focus','Not available'))
    g+=row('Main','One per screen, for the next step','pri','Run')+row('Standard','Everything else','','Copy as Markdown')+row('Stop or erase','Only the button that does it','stop','Stop')
    g+=f'<div><b>Switch</b><br>{L("The current choice stays pressed in")}</div><div style="grid-column:span 5"><div class="tabs" style="margin:0"><button class="btn on" aria-pressed="true">Report</button><button class="btn" aria-pressed="false">Test plan used</button></div></div>'
    return wrap('One set of buttons',link,BASE+css3(),f'<div class="app0" style="display:grid;grid-template-columns:230px repeat(5,1fr);gap:26px 16px;padding:34px 36px;align-items:center;align-content:start;width:1360px;min-height:0">{g}</div>',370)
out=D+('/local' if LOCAL else '/canvas/project');ext='html' if LOCAL else 'dc.html'
H=json.load(open(D+'/gen/heights.json'))
def w(n,s):open(f'{out}/{n}.{ext}','w').write(s)
for s in('plan','live','report'):
    foc='side' if s=='plan' else 'runs';n='Fly'+s.capitalize()
    body={'plan':b.plan,'live':b.live,'report':b.report}[s](t)
    w(n,shell(_side(t,s=='live',foc=='side')+_runs(t,s,foc=='runs')+body,NAMES[t]+': '+s,H.get(n,880)))
for n in SEL:w(f'Select{n}',pair(n))
w('Buttons',buttons())
for n,f,ti,two in(('EmptyFirst',lambda:started(False),'First launch, demo removed',1),('EmptyDemo',lambda:started(True),'First launch',1),('EmptyPlans',newplan,'A new target app, no plans yet',1),('EmptyRuns',neverrun,'A plan that never ran',0),('EmptyNone',nothing,'Nothing selected',1)):w(n,shell(f(),ti,H.get(n,880),bool(two)))
