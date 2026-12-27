import round8,re,json
from round8 import *
import build3 as r3
# decided: cards one step lighter, so they still look raised where the dusk is brightest
CARDS='.bug,.ress,.note,.card,.opt,.msg,.picks,.dlg{background:#374a85!important}.opt:has(:checked),.pick.sel{background:#465a9c!important}'
KEEP=json.loads(ART);KEEP={k:v for k,v in KEEP.items() if k[:4] in('body','prop','up','down','side')}
def corner(page,quiet,h=49):
    import flight
    page,n=re.subn(r'<div class="arr">.*?</svg></div>',f'<div class="arr" data-flight="" style="width:190px;height:{h*2}px;margin-top:-22px;flex:none"><canvas class="flc" role="img" aria-label="The monkey lands its plane" style="width:190px;height:{h*2}px;image-rendering:pixelated;display:block"></canvas></div>',page,count=1,flags=re.S);assert n==1
    page=page.replace('.top .arr{margin-bottom:-3px}','.top .arr{margin-bottom:-3px}.top{gap:12px!important}')
    old=flight.ART;flight.ART=json.dumps(KEEP,separators=(',',':'))
    try:return flight.arm(page,dict(w=95,h=h,corner=True,quiet=quiet))
    finally:flight.ART=old
rd=lambda n:open(f'{r3.out}/{n}.{r3.ext}').read()
for n in CURRENT:w(n,rd(n).replace('</style>',CARDS+'</style>',1))
rep=rd('FlyReport')
# a run the user stopped, with the words from the agreed wireframes
def sub(p,a,b):assert a in p,a;return p.replace(a,b,1)
s=rep;WHEN='Today, 5:20 PM';RES='Stopped, 1 of 3 not reached, 1 bug'
stop=re.search(r'<span class="st stop">.*?</svg>',s,re.S)[0]
i=s.index('<nav');j=s.index('<section class="runs"')
s=s[:i]+re.sub(r'<span class="st bad">.*?</svg><span>.*?</span></span>',stop+f'<span>{RES}</span></span>',s[i:j],count=1,flags=re.S)+s[j:]
s=sub(s,'<a href="#" class="run on focus" aria-current="page">' if 'class="run on focus" aria-current' in s else '<a href="#" class="run on focus">',f'<a href="#" class="run on focus"><b>{WHEN}</b>{stop}<span>{RES}</span></span><small>v1.4 candidate, 3f9c2ab</small></a><a href="#" class="run">')
s=sub(s,'<h1>2 bugs. 1 of 3 expected results not met.</h1><p class="sub">Today, 4:52 PM.',f'<h1>You stopped this run. 1 bug. 1 of 3 expected results not reached.</h1><p class="sub">{WHEN}.')
i=s.index('<div class="cnts">');j=s.index('<h2>Bugs</h2>')
s=s[:i]+'<div class="cnts"><div class="cnt bad"><b>1</b> <span>bug</span></div><div class="cnt met"><b>2</b> <span>met</span></div><div class="cnt never"><b>0</b> <span>not met</span></div><div class="cnt never"><b>1</b> <span>not reached</span></div></div>'+s[j:]
s=re.sub(r'<article class="bug">.*?</article>','',s,count=1,flags=re.S)
s,n=re.subn(r'<span class="st bad">((?!</a>).)*?<span>Not met</span></span><a href="#">Screenshots</a>',lambda m:stop+'<span>Not reached</span></span><span></span>',s,flags=re.S);assert n==1,n
i=s.index('<h2>Suggestions</h2>');j=s.index('<h2>Run details</h2>');s=s[:i]+'<h2>Suggestions</h2><p>None.</p><h2>Plan corrections</h2><p>None.</p>'+s[j:]
s=sub(s,'0:58, about $0.38 of usage','0:41, about $0.21 of usage').replace('"height":1739',f'"height":{H.get("FlyStopped",1200)}')
s=s.replace('</style>','.app0 .res{grid-template-columns:minmax(0,1fr) 112px 78px}</style>',1)
w('FlyStopped',corner(s,True,70));w('FlyReport',corner(rep,False))
