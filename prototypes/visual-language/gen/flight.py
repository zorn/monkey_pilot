import re,json
from racer import *
def pack(rows,pal,w=None):
    return {'w':w or max(map(len,rows)),'h':len(rows),'p':re.findall(r'<path fill="(.*?)" d="(.*?)"/>',paths(rows,pal))}
def bodies():
    out={}
    for k in(0,1,2):
        r=[list(x) for x in racer(bare=True)]
        for y in range(len(r)):
            for x in range(20,36):
                if y<21:r[y][x]='.'
            for x in range(57,len(r[y])):r[y][x]='.'
            if r[y][56]=='a':r[y][56]='.'
        if k:                                   # the rudder swings toward you (light) or away (dark)
            for y in range(13,22):
                r[y][2:5]=r[y][1:4];r[y][1]='.'
                for x in(3,4,5):
                    if r[y][x] in 'Tt':r[y][x]='j' if k==1 else 't'
                if r[y][6] in 'TtR':r[y][6]='t'
        out[f'body{k}']=pack([''.join(x) for x in r],dict(P2,j='#58b3bb'))
    return out
def field():
    random.seed(3);g=Grid(652,50);poly(g,[(14,28),(638,28),(652,50),(0,50)],'b');g.r(26,28,600,22,'g')
    for _ in range(150):g.r(28+random.randrange(594),random.choice((29,30,31,46,47,48)),2,1,'h')
    g.r(40,33,572,12,'a');g.r(40,33,572,1,'A')
    for x in range(48,606,18):g.r(x,39,9,1,'w')
    for x in range(44,612,22):g.r(x,32,1,1,'Y')
    o=234;poly(g,[(o,29),(o,12),(o+8,4),(o+28,4),(o+36,12),(o+36,29)],'k');g.r(o+3,13,30,15,'H');g.r(o+8,16,20,13,'k');g.r(o+1,10,34,2,'V')
    g.r(392,8,1,21,'k')
    for j in range(12):g.r(393+j,8+j//5,1,5-j//4,'Vw'[j//3%2])
    return g.rows()
GP={'g':'#3f8a57','h':'#5dac6b','j':'#1d3b56','b':'#e0bd86','s':'#2c4f86','S':'#4a74aa','a':'#4b4f68','A':'#6a6f8a','w':'#f6efda','Y':'#ffe45c','k':'#241a2c','H':'#8593a3','V':'#d8412f','r':'#c8412f','n':'#59657f','c':'#f7e6ee','d':'#cfa9c8'}
def light(on):
    g=Grid(52,30);g.disc(26,20,16,4,'j');g.disc(26,19,15,3.5,'g')
    if on:
        for e in range(1,24):
            for q in range(-(e//6)-1,e//6+2):
                if (e+q)%2==0:g.r(24-e,4+q,1,1,'Y');g.r(28+e,4+q,1,1,'Y')
    g.stamp(21,1,[r if on else r.replace('Y','n') for r in LH]);return g.rows()
def art_js():
    A=bodies()
    for n,h in(('up',UP),('down',DOWN),('side',SIDE)):A[n]=pack(h,P2)
    g=Grid(4,32);g.r(2,9,1,18,'R');g.r(1,13,1,10,'a');A['propA']=pack(g.rows(),P2)
    g=Grid(4,32);g.r(2,4,1,28,'R');A['propB']=pack(g.rows(),P2)
    A['banana']=pack(["......Z.",".....KYK",".....KYK","....KYHK","KKKKYYHK","KYYYYYpK",".KppppK.","..KKKK.."],P2)
    g=Grid(330,100);bands(g,(0,22,40,56,68));g.disc(270,78,14,14,'u');g.disc(270,78,11,11,'U');A['sky']=pack(g.rows(),SKY)
    g=Grid(30,12);cl(g,((15,4,13),));A['cloud']=pack(g.rows(),SKY)
    random.seed(2);g=Grid(110,18)
    for _ in range(34):g.r(random.randrange(104),2+random.randrange(15),2+random.randrange(5),1,'S')
    A['sea']=pack(g.rows(),GP);A['field']=pack(field(),GP);A['lightOn']=pack(light(1),GP);A['lightOff']=pack(light(0),GP)
    return json.dumps(A,separators=(',',':'))
ENGINE=open('flight.js').read();ART=art_js()
def arm(page,opt):
    """Give a wrapped page a running flight scene. The page holds one [data-flight] element."""
    o=json.dumps(opt)
    js=ENGINE+'\nconst FLIGHT_ART='+ART+';\n'
    if 'class Component extends DCLogic' in page:
        page=page.replace('data-flight=""','ref="{{ stage }}"',1)
        return page.replace('class Component extends DCLogic {\nrenderVals() { return {}; }\n}',js+'class Component extends DCLogic {\nstage = { current: null };\ncomponentDidMount() { this.flight = startFlight(this.stage.current, '+o+', FLIGHT_ART); }\ncomponentWillUnmount() { if (this.flight) this.flight.stop(); }\nrenderVals() { return { stage: this.stage }; }\n}')
    return page.replace('</body>','<script>'+js+'window.flight=startFlight(document.querySelector("[data-flight]"),'+o+',FLIGHT_ART)</script></body>')
