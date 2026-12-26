import art
SC='<div class="scene" data-flight=""><canvas class="flc" role="button" tabindex="0" aria-label="Drop a banana for the monkey" style="position:absolute;inset:0;width:100%;height:100%;image-rendering:pixelated;cursor:pointer;display:block"></canvas></div>'
art.flying=lambda:SC
import round5
from round5 import *
import build3 as r3
_side,_runs=r3._side,r3._runs
from flight import *
FOC='.flc:focus{outline:0}.flc:focus-visible{outline:3px solid #ffd94a;outline-offset:-8px}'
r3.FR+=FOC
live=shell(_side(t,True,False)+_runs(t,'live',True)+b.live(t),NAMES[t]+': live',H.get('FlyLive',880))
assert live.count('data-flight=""')==1,live.count('data-flight=""')
w('FlyLive',arm(live,dict(w=260,h=92,speed=20,fly=True,lit=2,tour=False)))
say='<p data-say="" style="margin:0;font-size:16px;color:#fff" aria-live="polite">Waiting for a run</p>'
body=f'<div data-flight="" style="padding:36px;background:#223059;width:1392px;height:560px"><div style="border:3px solid {O}"><canvas class="flc" role="button" tabindex="0" aria-label="Drop a banana for the monkey" style="width:100%;aspect-ratio:330/100;image-rendering:pixelated;cursor:pointer;display:block"></canvas></div><div style="display:flex;gap:16px;align-items:center;margin-top:22px"><button class="btn pri" data-run="">Run</button><button class="btn" data-finish="" disabled="">Finish the run</button>{say}</div></div>'
pg=shell('@@',"The whole flight",560)
i=pg.index('<div class="desk">');j=pg.index('@@')
end=pg.index('</div></div></div>',j)+18
pg=pg[:i]+f'<div class="app0" style="display:block;min-height:0;width:1392px">{body}</div>'+pg[end:]
pg=pg.replace('"width":1360','"width":1392')
w('Flight',arm(pg,dict(w=330,h=100,speed=30,tour=True)))
