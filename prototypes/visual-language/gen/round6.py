import art
SC='<div class="scene" data-flight=""><canvas class="flc" role="img" aria-label="The monkey flies its plane over the sea. A lighthouse lights up for each finished step" style="position:absolute;inset:0;width:100%;height:100%;image-rendering:pixelated;display:block"></canvas></div>'
art.flying=lambda:SC
import round5
from round5 import *
import build3 as r3
_side,_runs=r3._side,r3._runs
from flight import *
live=shell(_side(t,True,False)+_runs(t,'live',True)+b.live(t),NAMES[t]+': live',H.get('FlyLive',880))
assert live.count('data-flight=""')==1,live.count('data-flight=""')
w('FlyLive',arm(live,dict(w=260,h=92,speed=5,fly=[52,168],steps=3,tour=False)))
say='<p data-say="" style="margin:0;font-size:16px;color:#fff" aria-live="polite">Waiting for a run</p>'
body=f'<div data-flight="" style="padding:36px;background:#223059;width:1392px;height:560px"><div style="border:3px solid {O}"><canvas class="flc" role="img" aria-label="The monkey flies its plane over the sea. A lighthouse lights up for each finished step" style="width:100%;aspect-ratio:330/100;image-rendering:pixelated;display:block"></canvas></div><div style="display:flex;gap:16px;align-items:center;margin-top:22px"><button class="btn pri" data-run="">Run</button><button class="btn" data-step="" disabled="">Finish a step</button><button class="btn" data-finish="" disabled="">Finish the run</button><button class="btn stop" data-stop="" disabled="">Stop</button>{say}</div></div>'
pg=shell('@@',"The whole flight",560)
i=pg.index('<div class="desk">');j=pg.index('@@')
end=pg.index('</div></div></div>',j)+18
pg=pg[:i]+f'<div class="app0" style="display:block;min-height:0;width:1392px">{body}</div>'+pg[end:]
pg=pg.replace('"width":1360','"width":1392')
w('Flight',arm(pg,dict(w=330,h=100,speed=14,steps=10,tour=True)))
import os
for f in(out+'/Takeoff.'+ext,):
    if os.path.exists(f):os.remove(f)
