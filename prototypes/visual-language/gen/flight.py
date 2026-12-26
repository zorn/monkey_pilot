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
    """The airfield with a coast at each end. Far land comes first, and the shoreline sweeps to the front."""
    random.seed(3);W=920;g=Grid(W,50);sm=lambda q:0 if q<0 else 1 if q>1 else q*q*(3-2*q)
    for x in range(W):
        e=min(x,W-1-x);u=min(1,e/150)
        top=32-round(sm(e/80)*4);hill=round(sm((e-14)/110)*(4+2.6*math.sin(x/31)+1.5*math.sin(x/12.5)))
        g.r(x,top-hill,1,hill+1,'m')
        shore=50 if e>=150 else 32+round(18*u**1.7+math.sin(e/6.5)*.9*min(1,e/25)*(1-u*.4))
        g.r(x,top,1,max(1,shore-top),'g')
        if e<176:
            band=round(1+7*u) if e<150 else round(8*(1-(e-150)/26))
            for y in range(max(top+1,shore-band),min(50,shore)):
                if y>=shore-band+1 or x%2:g.r(x,y,1,1,'b' if y<shore-1 else 'B')
        if e<150 and shore<50:
            if (x//3)%4:g.r(x,shore,1,1,'c')
            g.r(x,shore+1,1,2,'q')
            if (x//4)%5<2:g.r(x,shore+4,1,1,'q')
    for _ in range(230):
        x=random.randrange(120,W-120);y=random.choice((29,30,31,46,47,48))
        if g.g[y][x]=='g' and g.g[y][x+1]=='g':g.r(x,y,2,1,'h')
    for y in range(33,45):
        k=round((y-33)*1.3);a=176+k;g.r(a,y,W-2*a,1,'A' if y==33 else 'a')
    for x0,d in((190,1),(W-190,-1)):                       # threshold bars
        for y in(35,37,40,42):g.r(x0+round((y-33)*1.3)*d-(8 if d<0 else 0),y,9,1,'w')
    for x in range(222,W-222,18):g.r(x,39,9,1,'w')
    for x in range(182,W-182,22):g.r(x,32,1,1,'Y')
    for x,n in((112,4),(131,6),(152,5),(W-118,5),(W-140,6),(W-156,4)):  # shrubs soften the edge of the field
        g.disc(x,29,n,3,'n2'[0]);g.disc(x-1,28,n-2,2,'h')
    o=368;poly(g,[(o,29),(o,12),(o+8,4),(o+28,4),(o+36,12),(o+36,29)],'k');g.r(o+3,13,30,15,'H');g.r(o+8,16,20,13,'k');g.r(o+1,10,34,2,'V')
    g.r(526,8,1,21,'k')
    for j in range(12):g.r(527+j,8+j//5,1,5-j//4,'Vw'[j//3%2])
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
    g=Grid(330,100);bands(g,(0,22,40,56,68));g.disc(270,78,14,14,'u');g.disc(270,78,11,11,'U');A['sky']=pack(g.rows(),SKY)
    g=Grid(30,12);cl(g,((15,4,13),));A['cloud']=pack(g.rows(),SKY)
    random.seed(2);g=Grid(110,18)
    for _ in range(34):g.r(random.randrange(104),2+random.randrange(15),2+random.randrange(5),1,'S')
    A['sea']=pack(g.rows(),GP);A['field']=pack(field(),dict(GP,m='#4a6b78',B='#c79f68',q='#5f9fb5',n='#2f6d49',c='#eaf4f2'));A['lightOn']=pack(light(1),GP);A['lightOff']=pack(light(0),GP)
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
