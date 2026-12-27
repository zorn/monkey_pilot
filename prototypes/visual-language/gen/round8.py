import round7,re
from round7 import *
from round7 import _side,_runs
import build3 as r3,textures as tx
# decided: the plain margin of editor 1, with the step count, also behind the dialog
editor('Editor1','','Editor',count=True);editor('EditorLeave','','Leaving with an unsaved edit',True,True)
BASE_FR=r3.FR
for n,f,ti in [('Plain',None,'Plain')]+tx.ALL:
    r3.FR=BASE_FR;c=tx.css(n,f) if f else ''
    def put(page):return page.replace('</style>',c+'</style>',1)
    _w=round7.w
    def tw(name,page):_w(name,put(page))
    round7.w=tw
    editor('TexEdit'+n,'','Editor, '+ti,count=True);round7.w=_w
    w('TexEmpty'+n,put(shell(nothing(),'Nothing selected, '+ti,880,True)))
# the suggestion on a report: the chart, fainter
w('TexReport',open(f'{r3.out}/FlyReport.{r3.ext}').read().replace('</style>',tx.css('Chart',tx.chart,.6)+'</style>',1))
# one swatch per texture at three strengths
def swatch(n,f,ti):
    cells=''.join(f'<div style="height:300px;border:3px solid {O};background:{html.escape(f(k,98) if n=='Dusk' else f(k))} {"0 100% repeat-x" if n=="Dusk" else "0 0"} #223059;padding:18px 20px"><b>{l}</b><br><span style="color:var(--sub)">Today, 4:52 PM. v1.4 candidate</span></div>' for l,k in(('Fainter',.6),('As drawn',1),('Stronger',1.7)))
    return f'<h2 style="font-size:25px;color:#ffd94a;margin:0;align-self:center">{ti[3:]}</h2>{cells}'
link=f'<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family={r3.FONT}&amp;display=swap">'
w('TexStrength',wrap('Three strengths',link,BASE+css3(),'<div class="app0" style="display:grid;grid-template-columns:170px repeat(3,minmax(0,1fr));gap:22px;padding:34px 36px;width:1500px;min-height:0;align-content:start">'+''.join(swatch(*x) for x in tx.ALL)+'</div>',1978,1500))
# decided: dusk on every current screen. The editor text gets half strength, and cards, fields, and buttons stay plain
CURRENT='FlyPlan FlyLive FlyReport FocusMain3 EmptyFirst EmptyDemo EmptyPlans EmptyRuns EmptyNone Editor1 EditorLeave FormAddApp FormAddError FormStartRun FormStartBlocked FormAiTool FormSettings FormCleanUp'.split()
DUSK=tx.css('Dusk',tx.dusk)+f'.app0 .md{{background:{tx.dusk(.5)} 0 100% repeat-x #1d2851}}'
for n in CURRENT:
    p=open(f'{r3.out}/{n}.{r3.ext}').read();assert p.count('</style>')==1,n
    w(n,p.replace('</style>',DUSK+'</style>'))
