import art
from racer import *
def _p2(s):return f'<div class="bob" style="width:{66*s}px;height:{44*s}px;position:relative;margin-top:{-8*s}px"><div class="fa">{px(racer(spin=0),s,P2)}</div><div class="fb" style="position:absolute;inset:0">{px(racer(spin=1),s,P2)}</div></div>'
art.plane2=_p2
import round4 as q
from round4 import *
from racer import *
def pl(h,still=False,cls=''):
    if still:return f'<g class="{cls}">{paths(racer(head=h,still=True),P2)}</g>'
    return f'<g class="{cls}"><g class="fa">{paths(racer(head=h,spin=0),P2)}</g><g class="fb">{paths(racer(head=h,spin=1),P2)}</g></g>'
G=tground()
CSS='''body{margin:0}*{box-sizing:border-box}
.fa{animation:fa .2s step-end infinite}.fb{opacity:0;animation:fb .2s step-end infinite}@keyframes fa{50%{opacity:0}}@keyframes fb{50%{opacity:1}}
.gnd{transform:translateX(-345px);animation:gnd 13s linear infinite}.fly{transform:translate(70px,14px);animation:fly 13s linear infinite}
.p0,.p1{opacity:0}.p0{animation:p0 13s step-end infinite}.p1{animation:p1 13s step-end infinite}.p2{animation:p2 13s step-end infinite}
@keyframes gnd{0%,28%{transform:translateX(0);animation-timing-function:cubic-bezier(.6,0,.9,.7)}48%{transform:translateX(-75px)}100%{transform:translateX(-345px)}}
@keyframes fly{0%,48%{transform:translate(70px,47px);animation-timing-function:cubic-bezier(.4,0,.4,1)}66%{transform:translate(70px,14px);animation-timing-function:ease-in-out}78%{transform:translate(70px,18px);animation-timing-function:ease-in-out}90%,100%{transform:translate(70px,14px)}}
@keyframes p0{0%{opacity:1}13%,100%{opacity:0}}@keyframes p1{0%{opacity:0}13%{opacity:1}24%,100%{opacity:0}}@keyframes p2{0%{opacity:0}24%,100%{opacity:1}}
@media (prefers-reduced-motion:reduce){*{animation:none!important}}'''
cap=lambda n:f'<figcaption style="padding:9px 14px 10px;font:400 21px/1.2 {J.replace(chr(34),chr(39))};color:#fff;border-top:3px solid {O}">{n}</figcaption>'
FG=f'margin:0;border:3px solid {O};background:#2b3a6b;overflow:hidden'
def still(h,parked,gx,y):return f'<svg aria-hidden="true" width="100%" viewBox="61 16 80 79" shape-rendering="crispEdges" style="display:block">{tsky(330)}<g transform="translate({gx} 0)">{G}</g><g transform="translate(70 {y})">{paths(racer(head=h,spin=0,still=parked),P2)}</g></svg>'
anim=f'<svg role="img" aria-label="The monkey pulls its goggles down, turns to face ahead, rolls down the runway, and takes off over the sea" width="100%" viewBox="0 0 330 100" shape-rendering="crispEdges" style="display:block">{tsky(330)}<g class="gnd">{G}</g><g class="fly">{pl(UP,True,"p0")}{pl(DOWN,False,"p1")}{pl(SIDE,False,"p2")}</g></svg>'
FR5=[('1. Waiting',UP,True,0,47),('2. Run pressed',DOWN,False,0,47),('3. Rolling',SIDE,False,-40,47),('4. Takeoff',SIDE,False,-120,32),('5. Flying the plan',SIDE,False,-345,14)]
link=f'<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family={FONT}&amp;display=swap">'
w('Takeoff',wrap('Takeoff',link,CSS,f'<div style="width:1392px;min-height:100vh;padding:36px;background:#223059"><figure style="{FG}">{anim}{cap("The takeoff, on a loop here. In the app it plays once, when a run starts")}</figure><div style="display:grid;grid-template-columns:repeat(5,minmax(0,1fr));gap:20px;margin-top:20px">'+''.join(f'<figure style="{FG}">{still(h,p,gx,y)}{cap(n)}</figure>' for n,h,p,gx,y in FR5)+'</div></div>',834,1392))
w('Racers',sheet('Six yellow racers',[(n,pic(racer(n),5),'#6fa9e6') for n in RACERS],3,1360,720))
def sc(p):
    return f'<svg aria-hidden="true" width="660" height="252" viewBox="0 0 220 84" shape-rendering="crispEdges" style="display:block">{(place2 if p in MORE else place)(p)}<g>{paths(racer(),P2,106,1)}</g></svg>'
w('Places',sheet('Twelve places to fly over',[(p,sc(p),'#223059') for p in PLACES+MORE],3,2110,1353))
