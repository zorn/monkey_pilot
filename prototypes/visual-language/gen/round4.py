import build3 as r
from build3 import *
import build as b
_side,_runs=r._side,r._runs
from sheets import *
TAB=f'''.repv .top{{align-items:flex-end;margin-bottom:-11px}}.repv .top .arr{{margin-bottom:-3px}}.tabbar{{display:flex;gap:6px;margin:0 -28px 4px;padding:0 28px;border-bottom:3px solid {O}}}.tab{{font:400 19px/1 "Jersey 20",system-ui;color:#c3cee0;background:#18224a;border:3px solid {O};border-bottom:0;padding:9px 18px 9px;margin:0 0 0;cursor:pointer}}.tab.on{{background:#223059;color:#ffd94a;padding-top:12px;padding-bottom:12px;margin-bottom:-3px;position:relative}}.tab:not(.on){{align-self:flex-end}}.tab:hover{{color:#fff}}.tab.on:hover{{color:#ffd94a}}.tab{{position:relative}}.tab:focus-visible{{outline:0}}.tab:focus-visible::after{{content:"";position:absolute;inset:3px;background:{r.BR}}}'''
r.FR+=TAB
BAR='<div class="tabbar" role="tablist"><button class="tab on" role="tab" aria-selected="true">Report</button><button class="tab" role="tab" aria-selected="false">Test plan used</button></div>'
def rep():
    x=b.report(t);old='<div class="tabs"><button class="btn on" aria-pressed="true">Report</button><button class="btn" aria-pressed="false">Test plan used</button></div>'
    assert old in x;return x.replace(old,'<div style="height:14px"></div>').replace('</header><div class="cnts">','</header>'+BAR+'<div class="cnts">',1)
w('FlyReport',shell(_side(t,False,False)+_runs(t,'report',True)+rep(),NAMES[t]+': report',H['FlyReport']))
import re
x=buttons();i=x.index('<div><b>Switch</b>');j=x.index('</div></div>',i)+12
x=x[:i]+f'<div><b>Tabs, not buttons</b><br><span style="color:#c3cee0">Switch views. The current one joins the page</span></div><div style="grid-column:span 5">{BAR.replace('class="tabbar"','class="tabbar" style="margin:0;padding:0 12px"')}</div>'+x[j:]
w('Buttons',x.replace('width:1360px;min-height:0">','width:1360px;min-height:0" >'))
def sheet(title,cells,cols,W,HH):
    link=f'<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family={FONT}&amp;display=swap">'
    c=''.join(f'<figure style="margin:0;border:3px solid {O};background:#2b3a6b"><div style="background:{bg};display:flex;align-items:center;justify-content:center;overflow:hidden">{art}</div><figcaption style="padding:9px 14px 10px;font:400 21px/1.2 {J.replace(chr(34),chr(39))};color:#fff;border-top:3px solid {O}">{n}</figcaption></figure>' for n,art,bg in cells)
    return wrap(title,link,'body{margin:0}*{box-sizing:border-box}',f'<div style="width:{W}px;min-height:100vh;padding:36px;background:#223059;display:grid;grid-template-columns:repeat({cols},minmax(0,1fr));gap:20px;align-content:start">{c}</div>',HH,W)
pic=lambda g,s:f'<div style="padding:20px 0 16px">{px(g,s,P2)}</div>'
w('FocusMain3',shell(_side(t,False,False)+_runs(t,'plan',False)+b.plan(t).replace('class="md"','class="md focus" tabindex="0"'),'Focus in the editor'))
w('Monkeys',sheet('Six monkeys',[(n,pic(craft('Yellow racer',n),5),'#6fa9e6') for n in HEADS],3,1360,650))
w('Planes',sheet('Six planes',[(n,pic(craft(n),5),'#6fa9e6') for n in KINDS],3,1360,650))
def scene6(p,k):
    return f'<svg aria-hidden="true" width="660" height="252" viewBox="0 0 220 84" shape-rendering="crispEdges" style="display:block">{place(p)}<g class="bob">{paths(craft(k),P2,106,1)}</g></svg>'
w('Places',sheet('Six places to fly over',[(p,scene6(p,'Yellow racer'),'#223059') for p in PLACES],2,1424,1050))
