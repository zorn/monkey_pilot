"""Builds docs/visual-language: the agreed wireframes, dressed in the visual language.
python3 land.py <wireframe frames folder> <output folder>. Run round9.py --local first, because this takes the scenery from it."""
import sys,re,json,os,shutil,glob,html
ARGS=sys.argv[1:];sys.argv=sys.argv[:1]+['--local']
HERE=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
import textures as tx
from art import px
from flight import ART
SRC,OUT=ARGS;os.makedirs(OUT+'/art',exist_ok=True);os.makedirs(OUT+'/shots',exist_ok=True)
# ---- art files
def svg(name,s):
    s=re.sub(r' (aria-hidden="true"|class="[^"]*"|style="[^"]*")','',s,count=3)
    if 'xmlns=' not in s:s=s.replace('<svg ','<svg xmlns="http://www.w3.org/2000/svg" ',1)
    open(f'{OUT}/art/{name}.svg','w').write(s+'\n')
D='#0b1020'
for n,g,c in(('met',["......kk",".....kak","kk..kak.","kakkak..",".kaak...","..kk...."],'#7be08a'),('problem',["kk..kk","kakkak",".kaak.",".kaak.","kakkak","kk..kk"],'#ff9a80'),('stopped',["kkkkkk","kaaaak","kaaaak","kaaaak","kaaaak","kkkkkk"],'#c8d3e0'),('now',["k.......","kk..kk..","kakkaak.","kaaaaaak","kaaaaaak",".kkaakk.","...kk..."],'#ffd94a')):svg(n,px(g,2,{'a':c,'k':D}))
svg('never',px(["kkkkkk","k....k","k....k","k....k","k....k","kkkkkk"],2,{'k':'#9fb2c8'}))
svg('mistake',px(["r.....r","rr...rr",".rrrrr.","..rrr..",".rrrrr.","rr...rr","r.....r"],2,{'r':'#ffb09a'}))
svg('warn',px(["....kk....","...kyyk...","...kyyk...","..kykkyk..","..kykkyk..",".kyykkyyk.",".kyyyyyyk.","kyyykkyyyk","kyyyyyyyyk","kkkkkkkkkk"],3,{'k':'#111833','y':'#ffd94a'}))
svg('stop',px(["..kkkkkk..",".krrrrrrk.","krrwrrwrrk","krrwwwwrrk","krrrwwrrrk","krrrwwrrrk","krrwwwwrrk","krrwrrwrrk",".krrrrrrk.","..kkkkkk.."],3,{'k':'#111833','r':'#d8412f','w':'#fff'}))
svg('info',px(["..kkkkkk..",".kbbbbbbk.","kbbbwwbbbk","kbbbbbbbbk","kbbbwwbbbk","kbbbwwbbbk","kbbbwwbbbk","kbbbwwbbbk",".kbbbbbbk.","..kkkkkk.."],3,{'k':'#111833','b':'#3f86d6','w':'#fff'}))
svg('tick',"<svg width='16' height='16' viewBox='0 0 16 16' shape-rendering='crispEdges'><path fill='#ffd94a' d='M1 7h3v3h-3zM4 10h3v3h-3zM7 7h3v3h-3zM10 4h3v3h-3zM12 2h3v3h-3z'/></svg>")
svg('pointer',px(["k.........","kk........","kWk.......","kWWk......","kWWWk.....","kWWWWk....","kWWWWWk...","kWWWkkk...","kWkWk.....","kk.kWk....","....kk...."],3,{'k':D,'W':'#ffd94a'}))
def tile(name,k):svg(name,tx.dusk(k)[len('url("data:image/svg+xml,'):-2].replace('%3C','<').replace('%3E','>').replace('%23','#').replace("'",'"'))
tile('dusk',1);tile('dusk-half',.5)
def lift(page,mark,name):
    s=open(f'{HERE}/local/{page}.html').read();i=s.index('<svg',s.index(mark));svg(name,s[i:s.index('</svg>',i)+6])
lift('FlyPlan','<div class="idle">','parked');lift('EmptyFirst','<div class="air"','airfield')
for a,b in(('pub_crop','flick-published'),('home_crop','flick-home'),('draft_crop','flick-draft-close'),('draft','flick-draft')):shutil.copy(f'{HERE}/shots/{a}.png',f'{OUT}/shots/{b}.png')
shutil.copy(HERE+'/landed/runtime.js',OUT+'/runtime.js');shutil.copy(HERE+'/landed/look.built.css',OUT+'/look.css')
open(OUT+'/flight.js','w').write('// The plane: takeoff, one lighthouse for each finished step, and the landing.\n'+open('flight.js').read()+'\n// The pixel art, as paths by color.\nconst FLIGHT_ART='+ART+'\n')
# ---- each style of the wireframes becomes a class
B='font: inherit; box-sizing: border-box; min-height: 44px; ';E='white-space: nowrap; cursor: pointer; display: inline-flex; align-items: center; justify-content: center; text-decoration: none'
def short(s):
    s=s.replace(B,'BTN ').replace(E,'~').replace(E.replace('pointer','not-allowed'),'~').replace('display: flex; ','df ').replace('flex-direction: column','col').replace('align-items: center','aic').replace('font: 14px/1.45 system-ui, sans-serif','FONT')
    return s.strip().rstrip(';')
A='color: #222; text-decoration: none; ';R='padding: 7px 10px; border-radius: 4px;'
SHOT='box-sizing: border-box; border: 1px solid #888; background: #ececec; color: #444; font: inherit; df aic; justify-content: center; text-align: center; padding: 10px; '
RUN='font: inherit; color: #222; text-align: left; border: 0; border-radius: 4px; padding: 9px 10px; cursor: pointer; '
M={A+'display: block; margin-left: 14px; '+R.rstrip(';'):'plan',A+'display: block; margin-left: 14px; '+R+' background: #dcdcdc; font-weight: 600':'plan on',
 A+'display: block; padding: 8px 10px; border-radius: 4px':'low',A+'display: block; padding: 8px 10px; border-radius: 4px; background: #dcdcdc; font-weight: 600':'low on',
 A+'display: block; padding: 6px 10px; border-radius: 4px; font-weight: 700':'target',A+'display: block; padding: 6px 10px; border-radius: 4px; font-weight: 700; background: #dcdcdc':'target on',
 A+'flex: 1; padding: 9px 10px; font-weight: 600':'',A+'padding: 9px 14px; font-size: 16px':'cls',
 'font: inherit; min-height: 44px; border: 0; background: none; color: #222; text-decoration: underline; cursor: pointer; padding: 0':'link',
 RUN+'font-weight: 600; background: {{planItemBg}}; df aic; gap: 10px':'tp',RUN+'background: {{nowBg}}':'run',RUN+'background: {{r.bg}}':'run',
 SHOT+'flex: 0 1 210px; aspect-ratio: 16 / 10; cursor: pointer':'shot',SHOT+'aspect-ratio: 16 / 10':'shot','aspect-ratio: 16 / 10; box-sizing: border-box; border: 1px solid #888; background: #ececec; color: #444; df aic; justify-content: center; text-align: center; padding: 12px':'shot',
 'df col; gap: 2px':'group','flex: 1 1 300px':'','df flex-wrap: wrap; gap: 4px 16px':'row','margin-top: auto; border-top: 1px solid #bbb; padding-top: 10px; df col':'foot','flex: 1':'','flex: 1 1 260px':'','flex: 1 1 240px':'','flex: 1 1 200px':'',
 'df flex-wrap: wrap; gap: 10px':'acts','max-width: 560px; df col; gap: 14px':'stack page','max-width: 600px; df col; gap: 14px':'stack page','max-width: 620px; df col; gap: 14px':'stack page','max-width: 680px; df col; gap: 12px':'stack page tight','max-width: 680px; df col; gap: 14px':'stack page tight','max-width: 680px; df col; gap: 16px':'stack page','max-width: 720px; df col; gap: 14px':'stack page',
 'df col; gap: 14px':'stack','df col; gap: 16px':'stack','df col; gap: 12px':'stack report','df col; gap: 10px':'stack tight','df align-items: flex-start; gap: 12px':'top start','padding: 4px 0; df gap: 10px':'line','border: 2px solid #222; padding: 8px 10px; df gap: 10px':'line now',
 'border: 2px solid #222; padding: 12px 16px':'message','df flex-wrap: wrap; aic; gap: 10px 14px; border: 1px solid #888; padding: 12px 16px':'note','df flex-wrap: wrap; aic; gap: 12px':'folder',
 'position: fixed; inset: 0; background: rgba(0,0,0,0.35); df aic; justify-content: center; padding: 16px':'veil','position: absolute; inset: 0; background: rgba(0,0,0,0.35); df aic; justify-content: center; padding: 16px':'veil',
 'width: 460px; box-sizing: border-box; background: #fff; border: 2px solid #222; padding: 22px 24px; df col; gap: 14px':'dialog','width: 440px; box-sizing: border-box; background: #fff; border: 2px solid #222; padding: 20px 22px':'dialog','df justify-content: flex-end; gap: 10px':'acts end',
 'min-height: 100vh; box-sizing: border-box; df flex-wrap: wrap; background: #fff; color: #222; FONT':'app two','position: relative; height: 100vh; min-height: 600px; box-sizing: border-box; df background: #fff; color: #222; FONT':'app','width: 760px; height: 760px; box-sizing: border-box; padding: 28px; background: #fff; color: #222; FONT':'app labels',
 'df flex-wrap: wrap; gap: 12px':'acts','df gap: 12px':'acts','df gap: 8px':'tabbar','df flex-wrap: wrap; gap: 12px; margin-top: 6px':'acts','df flex-wrap: wrap; aic; gap: 16px':'acts',
 'df aic; gap: 12px; border-top: 1px solid #bbb; margin-top: 6px; padding: 12px 0 0 10px':'rh','border-radius: 4px; padding: 9px 10px; background: #dcdcdc':'run on','padding: 18px 24px 14px; border-bottom: 1px solid #888; df align-items: flex-start; gap: 20px':'bar','df aic; gap: 12px; border-top: 1px solid #888; padding: 10px 18px':'save','flex: 1; min-height: 0; box-sizing: border-box; padding: 24px 28px; overflow: auto':'pane',
 'df flex-wrap: wrap; gap: 8px 28px':'counts','border: 1px solid #888; padding: 14px 16px; df col; gap: 10px':'bug','df flex-wrap: wrap; aic; gap: 8px 14px':'bug-head','df flex-wrap: wrap; gap: 14px 18px':'bug-body','df aic; gap: 14px; border-top: 1px solid #ccc; min-height: 46px':'result','df gap: 14px; border-top: 1px solid #ccc; padding: 7px 0':'',
 'df flex-wrap: wrap; gap: 20px':'live','flex: 1 1 220px; df col; gap: 6px':'live-steps','flex: 2 1 340px; df col; gap: 10px':'','df flex-wrap: wrap; gap: 16px':'pair','df flex-wrap: wrap; aic; gap: 12px 20px; border: 1px solid #888; padding: 14px 18px':'card','flex: 0 0 270px; box-sizing: border-box; background: #f3f3f3; padding: 7px 12px':'plan',
 'border-top: 1px solid #bbb; margin-top: 6px; padding-top: 16px':'cut','border-top: 1px solid #bbb; margin-top: 8px; padding-top: 18px':'cut','df gap: 14px; border-top: 1px solid #ccc; padding: 9px 0':'','df flex-wrap: wrap; gap: 0 24px':'folder','border-top: 1px solid #888':'picks','position: sticky; bottom: 0; background: #fff; border-top: 1px solid #888; padding: 12px 0; df aic; gap: 12px':'sticky',
 'df aic; background: #dcdcdc; border-radius: 4px':'gs on','df aic':'gs','df flex-wrap: wrap; aic; gap: 10px 16px; border: 1px solid #888; background: #f3f3f3; padding: 10px 14px':'message','df align-items: flex-start; gap: 12px; border: 1px solid #bbb; padding: 14px 18px; color: #707070':'option','df align-items: flex-start; gap: 12px; border: 1px solid #222; padding: 14px 18px; color: #222':'option','border: 1px solid #888; padding: 14px 18px':'line now',
 'font: inherit; box-sizing: border-box; width: 100%; height: 38px; padding: 0 10px; border: 1px solid #888; background: #fff; color: #222':'','width: 18px; height: 18px; margin: 0':'','width: 18px; height: 18px; margin: 2px 0 0':'','flex: 0 0 140px; padding-top: 9px':'','df aic; gap: 14px; min-height: 54px; border-bottom: 1px solid #ccc; cursor: pointer':'pick','df gap: 16px; border-top: 1px solid #ccc; padding: 9px 0':'','df aic; gap: 24px; padding: 8px 0; border-top: 1px solid #ccc':'',
 'flex: 999 1 560px; min-width: 0; box-sizing: border-box; padding: 32px 36px':'main','flex: 1; min-width: 0; df col':'main split','flex: 0 0 250px; box-sizing: border-box; border-right: 1px solid #888; padding: 16px 12px; overflow: auto; df col; gap: 8px':'runs',
 'margin: 4px 0 0; padding-left: 20px':'','margin: 6px 0 12px; padding-left: 22px; df col; gap: 6px':'steps-list','list-style: none; margin: 0; padding: 0':'checks','margin: 0; font-size: 16px':'lead','border-top: 1px solid #888; padding-top: 18px; margin-top: 6px; df col; gap: 12px':'section',
 'display: block; font-size: 12px; font-weight: 400; color: #555':'st','display: block':'st','display: block; font-size: 12px; color: #555':'small','display: block; margin-top: 3px; font-size: 13px; color: #555':'help','display: block; margin-top: 4px':'','flex: 1; color: #555':'state','flex: 0 0 110px; color: #555':'quiet','color: #555':'quiet','flex: 0 0 70px':'','flex: 0 0 70px; text-align: right':'','border: 3px solid #222; background: #fff; color: #222; padding: 8px 18px':'overlay',
 'margin: 10px 0 0; font-size: 13px; color: #555':'source','margin: 4px 0 0; font-size: 13px; color: #555':'small','margin: 0; padding: 0 10px; font-size: 13px; color: #555':'why','margin: 0; padding: 0 10px; color: #555':'why'}
for n in('0 0 250px','1 1 250px'):M[f'flex: {n}; box-sizing: border-box; background: #f3f3f3; border-right: 1px solid #888; padding: 16px 12px; df col; gap: 18px']='side'
def cls(tag,st):
    s=short(st)
    if s.startswith('BTN'):return 'tab' if 'Bg}}' in s else 'btn'
    if s in M:return M[s]
    if tag in('h1','h3','b'):return ''
    if tag=='h2':return 'gap' if 'margin-top: 1' in s else ''
    if tag=='p':return 'quiet' if '#555' in s else ''
    if tag=='pre':return 'copy colored' if '16px 18px' in s else 'output'
    if tag=='textarea':return ''
    raise SystemExit(f'no class for <{tag}> {s}')
SHOTS={'A published ballot can still be edited':('flick-published',"The published ballot page, still showing an Edit Ballot link"),'"Recieve" is misspelled on the home page':('flick-home','The home page introduction, with Recieve misspelled'),'A finished to-do comes back after a reload':('bananas-open-close','Buy bananas is back in the open list'),'The counter says "1 items left"':('bananas-open-close','The counter below the list says 1 items left'),'The finished date is saved one day early':('bananas-early-close','The to-do says Finished November 30')}
CLOSE={'flick-draft-close':[4.8,80.7,27.6,15.2]}
RECT=json.load(open(HERE+'/shots/bananas.json')) if os.path.exists(HERE+'/shots/bananas.json') else {}
def dress(f):
    name=os.path.basename(f)[:-8];s=open(f).read()
    title=re.search(r'<title>(.*?)</title>',s)[1];t=s[s.index('</helmet>')+9:s.index('</x-dc>')];js=re.search(r'<script[^>]*data-dc-script[^>]*>(.*?)</script>',s,re.S)[1].strip()
    demo=name.startswith('Demo') and name!='Demo'
    t=re.sub(r' hint-placeholder-\w+="[^"]*"','',t)
    def tag(m):
        st=re.search(r' style="([^"]*)"',m[2])
        if not st:return m[0]
        c=cls(m[1],st[1]);return f'<{m[1]}'+(f' class="{c}"' if c else '')+m[2].replace(st[0],'')+'>'
    t=re.sub(r'<(\w[\w-]*)((?: [^<>]*?)?)>',tag,t)
    assert 'style=' not in t,(name,re.search(r'.{60}style=.{80}',t)[0])
    def sub(a,b,n=None,need=True):
        nonlocal t
        k=t.count(a)
        if need and (k==0 or n and k!=n):raise SystemExit(f'{name}: {k} of {a[:90]}')
        t=t.replace(a,b)
    t=t.replace('.dc.html','.html').replace('(wireframe only)','(prototype only)').replace(' >','>').replace('stroke="#222"','stroke="currentColor"')
    # buttons that lead, and buttons that stop or erase
    pri=['Reset and run','Start run','Read report','Create target app','Use Claude Code','Try again']+(['Set up'] if name=='MainNoDemo' else [])
    for x in pri:t=re.sub(r'class="btn"((?: (?!disabled)[^<>]*)?)>'+x+'<',lambda m:f'class="btn pri"{m[1]}>{x}<',t)
    t=re.sub(r'class="btn"( type="button" onClick="\{\{(?:newRun|save|askSave|checkAgain)\}\}")',r'class="btn pri"\1',t)
    t=re.sub(r'class="btn"( type="button" onClick="\{\{(?:stopRun|cancelRun|remove)\}\}")',r'class="btn stop"\1',t)
    i=t.find('role="alertdialog"')
    if i>0:t=t[:i]+re.sub(r'class="btn"((?: type="button"| href="[^"]*")?)>(Remove|Delete)',r'class="btn stop"\1>\2',t[i:])
    t=re.sub(r'class="link"([^>]*)>&lsaquo; ',r'class="btn"\1>&lsaquo; ',t)
    t=re.sub(r'class="link"([^>]*>[^<]*\(prototype only\))',r'class="link skip"\1',t)
    t=re.sub(r'<a href="DraftReady.html">',r'<a class="link skip" href="DraftReady.html">',t)
    # fields sit in a frame that can show the focus
    t=re.sub(r'(<input id="[fs]-[^>]*>)',r'<span class="fld">\1</span>',t)
    t=re.sub(r'<div>(<span class="fld"><input id="s-)',r'<div class="short">\1',t)
    t=t.replace('</button></div>\n<div class="cut"><a class="btn pri"','</button><a class="btn pri"')
    t=re.sub(r'<div>(<button class="btn" type="button"(?: disabled)?>Test commands</button>)(\s*</div>\s*<div[^>]*>\s*)?(<(?:a|button) class="btn(?: pri)?")',r'<div class="acts">\1\3',t)
    t=re.sub(r'<div>(\s*<button class="btn" type="button"[^>]*>(?:Clean up disk space|Select all older))',r'<div class="acts">\1',t)
    t=re.sub(r'<div class="message">\s*<p>(<b>.*?</b>)(.*?)</p>',lambda m:f'<div class="message"><div><h2>{m[1][3:-4]}</h2><p>{m[2].strip()}</p></div>',t,flags=re.S)
    if '{{onPlan}}' in t:
        t=t.replace('<div class="message"><b>Something is already running at localhost:4010</b><p>MonkeyPilot only stops what it started. Stop the other app, then check again.</p>','<div class="message stopped"><div><h2>Something is already running at localhost:4010</h2><p>MonkeyPilot only stops what it started. Stop the other app, then check again.</p></div>')
        t,k=re.subn(r'<div class="message"><b>(This erases.*?)</b><p>(.*?)</p><p><b>(.*?)</b> (.*?)</p></div>',lambda m:f'<div class="message warn"><div><h2>{m[1]}</h2><p>{m[2].replace("mix ecto.reset","<code>mix ecto.reset</code>")}</p></div></div>\n<div class="message warn"><div><h2>{m[3]}</h2><p>{m[4]}</p></div></div>',t,flags=re.S);assert k==(0 if demo else 1),(name,k)
        # the editor
        t,k=re.subn(r'<textarea([^>]*)></textarea>',r'<div class="editor"><div class="page-of-text"><div class="sheet"><div class="colored" aria-hidden="true" data-keep=""></div><textarea\1 data-saved="{{saved}}"></textarea></div></div></div>',t);assert k==1
        sub('<span class="state">{{note}}</span>','<span class="state" role="status">{{note}}</span><span class="count" data-keep=""></span>',1)
        t,k=re.subn(r'<pre class="copy colored">\{\{run.plan\}\}</pre>','<div class="copy colored" data-text="{{run.plan}}" data-keep=""></div>',t);assert k==1
        # the report
        t,k=re.subn(r'<div>\s*<h1>\{\{run.headline\}\}</h1><p class="quiet">(.*?)</p></div>',r'<header class="top"><div><h1>{{run.headline}}</h1><p class="quiet">\1</p></div><div class="landing" data-flight="report" data-key="{{run.when}}" data-keep=""></div></header>',t);assert k==1
        t,k=re.subn(r'<button class="shot"([^>]*)>Screenshot when it went wrong</button>',r'<div><button class="shot"\1 aria-label="Screenshot when it went wrong"><img src="{{g.shot}}" alt="{{g.shotText}}"></button></div>',t);assert k==1
        sub('Likely source: {{g.source}}','Likely source: <code>{{g.source}}</code>',1)
        t=t.replace('<b>{{x.is}}</b>','<span class="st">{{x.is}}</span>').replace('<div>\n<sc-for list="{{run.results}}"','<div class="results">\n<sc-for list="{{run.results}}"').replace('<div>\n<sc-for list="{{run.details}}"','<div class="details">\n<sc-for list="{{run.details}}"')
        t=re.sub(r'<div>(\s*<sc-for list="\{\{run\.(results|details)\}\}")',lambda m:f'<div class="{m[2]}">{m[1]}',t)
        # the live run
        live='bananas-lists' if name=='DemoLists' else 'bananas-early' if name=='DemoDate' else 'bananas-open' if demo else 'flick-draft'
        app='Remember the Bananas' if demo else 'Flick'
        ptr='' if name in('DemoPlan','DemoReport','DemoDate') else f'<span class="pointer" data-at="{live}"></span>'
        t,k=re.subn(r'<div class="shot">Latest screenshot of [^<]*</div>\s*<p><b>(.*?)</b></p>',lambda m:f'<div class="shot"><img src="shots/{live}.png" alt="Latest screenshot of {app}">{ptr}</div><p class="caption"><b>{m[1]}</b></p>',t);assert k==1
        t=re.sub(r'(<div class="line[^"]*"><span>.*?</span>)<b>(.*?)</b>',r'\1<span class="st">\2</span>',t)
        t=re.sub(r'(<li><span>.*?</span>)<b>(.*?)</b>',r'\1<span class="st">\2</span>',t)
        for state,scene in(('isReady','ready'),('isLive','live')):
            i=t.index('<sc-if value="{{'+state+'}}"');depth=0
            for m in re.finditer(r'<(/?)sc-if',t[i:]):
                depth+=-1 if m[1] else 1
                if not depth:break
            j=i+m.start();t=t[:j]+f'<div class="scene" data-flight="{scene}" data-key="{scene}" data-keep=""></div>'+t[j:]
        # the screenshot viewer
        a,z=('flick-draft-close','flick-published') if not demo else ('bananas-lists','bananas-both') if name=='DemoLists' else ('bananas-dates','bananas-early') if name=='DemoDate' else ('bananas-open-close','bananas-done')
        i=t.index('<div class="pair">');q=t[i:];ov=re.search(r'<span class="overlay">.*?</span>',q)[0]
        q=q.replace(ov,f'<span class="target-mark" data-at="{a}"></span><span class="pointer" data-at="{a}"></span>',1)
        q=re.sub(r'<div class="shot">(\s*<sc-if)',f'<div class="shot"><img src="shots/{a}.png" alt="Screenshot before the click">\\1',q,count=1)
        q=re.sub(r'\s*<sc-if value="\{\{raw\}\}"><span>Screenshot, exactly as captured</span></sc-if>','',q,count=1)
        q=q.replace('<div class="shot">Screenshot, exactly as captured</div>',f'<div class="shot"><img src="shots/{z}.png" alt="Screenshot after the click"></div>',1);t=t[:i]+q
        x,y,w,h={**RECT,**CLOSE}.get(a,[25,85.4,9.1,5])
        t=t.replace(f'<span class="target-mark" data-at="{a}"></span>',f'<span class="target-mark" style="left:{x}%;top:{y}%;width:{w}%;height:{h}%"></span>')
        for k in {a,live}:
            x,y,w,h={**RECT,**CLOSE}.get(k,[25,85.4,9.1,5]);t=t.replace(f'<span class="pointer" data-at="{k}"></span>',f'<span class="pointer" style="left:{round(x+min(w,9)*.6,1)}%;top:{round(y+h*.5,1)}%"></span>')
        # the parked plane, whenever the plane isn't somewhere else
        i=t.index('</nav>',t.index('class="runs"'));IDLE='<img class="idle" src="art/parked.svg" alt="" width="222" height="114">'
        t=t[:i]+f'<sc-if value="{{{{onPlan}}}}">{IDLE}</sc-if><sc-if value="{{{{starting}}}}">{IDLE}</sc-if><sc-if value="{{{{isFailed}}}}">{IDLE}</sc-if>'+t[i:]
        t=t.replace('<h2 class="gap">2. ','<h2>2. ').replace('class="link" type="button" onClick="{{openShot}}"','class="link" type="button" onClick="{{openShot}}"')
        # data
        def raw(var):
            nonlocal js
            k=js.index(f'const {var} = ')+len(f'const {var} = ');v,n=json.JSONDecoder().raw_decode(js[k:])
            for r in(v.values() if isinstance(v,dict) else v):
                for g in r.get('bugs',[]):g['shot'],g['shotText']=(lambda p:(f'shots/{p[0]}.png',p[1]))(SHOTS[g['title']])
                for c in r.get('counts',[]):
                    if c['n']==1 and c['l']=='bugs':c['l']='bug'
            js=js[:k]+json.dumps(v,ensure_ascii=False)+js[k+n:]
        for v in('DONE','RUNS'):raw(v)
        js=js.replace('text: s.text, dirty','text: s.text, saved: s.saved, dirty',1)
        for x in(", on = '#dcdcdc'"," nowBg: onNow ? on : 'transparent',",", planItemBg: inRuns ? 'transparent' : on"," bg: s.view === 'run' && s.sel === i ? on : 'transparent',","reportBg: s.tab === 'report' ? on : '#fff', planBg: s.tab === 'plan' ? on : '#fff',\n"):
            assert js.count(x)==1,(name,x);js=js.replace(x,'')
    if name.startswith('Main'):
        i=t.rindex('</main>');t=t[:i]+'<div class="airfield"></div>'+t[i:]
    t=re.sub(r'<div>(\s*<sc-for list="\{\{apps\}\}")',r'<div class="use">\1',t)
    if name=='StatusLabels':t=t.replace(' class="checks"','').replace('class="small"','class="st"')
    if name=='Drafting':t=t.replace('<b>Now:</b>','<span><b>Now:</b>').replace('is published</div>','is published</span></div>')
    t=re.sub(r'<p>\s*<sc-if','<p><sc-if',t);t=re.sub(r'\n\s*\n+','\n',t).strip()
    page=f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width">
<title>{title}</title>
<link rel="stylesheet" href="look.css">
<script src="flight.js"></script>
<script src="runtime.js"></script>
</head>
<body>
<div class="desk"><div class="win">
<div class="tb"><span class="lights" aria-hidden="true"><i></i><i></i><i></i></span><span>MonkeyPilot</span></div>
<div id="screen"></div>
</div></div>
<template>
{t}
</template>
<script type="text/plain" data-logic>
{js}
</script>
</body>
</html>
'''
    open(f'{OUT}/{name}.html','w').write(page);return name,title
done=[dress(f) for f in sorted(glob.glob(SRC+'/*.dc.html'))];print(len(done),'screens')

names=dict(re.findall(r'<li><a href="frames/([^"]+)\.dc\.html">(.*?)</a>',open(SRC+'/../index.html').read()))
secs=re.findall(r'<h2>(.*?)</h2>(.*?)(?=<h2>|</body>)',open(SRC+'/../index.html').read(),re.S);body=''
for h,x in secs:
    li=re.findall(r'<li><a href="frames/([^"]+)\.dc\.html">(.*?)</a>',x)
    if li:body+=f'<h2>{h}</h2>\n<ul>\n'+''.join(f'<li><a href="{a}.html">{b}</a></li>\n' for a,b in li)+'</ul>\n'
print('not in the index:',{n for n,_ in done}-set(names))
open(OUT+'/index.html','w').write(f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width">
<title>MonkeyPilot's visual language</title>
<link rel="stylesheet" href="look.css">
</head>
<body class="contents">
<h1>MonkeyPilot's visual language</h1>
<p>Every screen of the wireframe prototype, in the look we chose. The screens link to each other, so you can start anywhere and click through.</p>
{body}</body>
</html>
''')
