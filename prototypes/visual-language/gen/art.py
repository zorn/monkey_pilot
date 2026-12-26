"""Original art: a pixel monkey, pixel scenes, and vector monkeys."""
PAL={'D':'#2a1712','B':'#8a5233','b':'#6d3d26','F':'#f0c08d','f':'#d99b68','C':'#5b3a24','c':'#74492c','G':'#f4c62f','L':'#bfeaf2','l':'#7fc4d6','S':'#d8412f','s':'#a92c22','E':'#1b1010','M':'#8f3b2c','W':'#ffffff','Y':'#ffd94a','y':'#d9a21f'}
HEAD=["....DDDDDDDD....","...DccccccccD...","..DcCCCCCCCCcD..","..DGGGGCCGGGGD..",".DDGLlGGGGLlGDD.","DFfGLlGCCGLlGfFD","DFfDGGFBBFGGDfFD",".DDBFFFFFFFFBDD.","..DBFEWFFEWFBD..","..DBFEEFFEEFBD..","..DBFFFffFFFBD..","...DBFMMMMFBD...","....DDFFFFDD....","...DSSSSSSSSD..."]
A=HEAD+["..DBDsSSBBBDBD..","..DBDBFFFFBDBD..","..DFDBFFFFBDFD..","...DDBBBBBBDD...","....DBBDDBBD....","....DFFD.DDD....",".....DD........."]
B=HEAD+["..DBDsSSBBBDBD..","..DBDBFFFFBDBD..","..DFDBFFFFBDFD..","...DDBBBBBBDD...","....DBBDDBBD....","....DDD.DFFD....",".........DD....."]
SIT=HEAD+["..DBDsSSBBBDBD..",".DBBDBFFFFBDYYD.",".DBDDBFFFFBYyD..","..DDBBBBBBBBDD..",".DFFDBBDDBBDFFD.","..DDDDD..DDDDD.."]
SLEEP=[r.replace('EW','ff').replace('EE','DD') for r in SIT]
def paths(g,pal,ox=0,oy=0):
    d={}
    for y,r in enumerate(g):
        x=0
        while x<len(r):
            c=r[x]
            n=x
            while n<len(r) and r[n]==c:n+=1
            if c in pal:d.setdefault(c,[]).append(f"M{x+ox} {y+oy}h{n-x}v1h-{n-x}z")
            x=n
    return ''.join(f'<path fill="{pal[c]}" d="{"".join(p)}"/>' for c,p in d.items())
def px(g,scale,pal=PAL,style='',cls=''):
    w,h=max(map(len,g)),len(g)
    return f'<svg aria-hidden="true" class="{cls}" width="{w*scale}" height="{h*scale}" viewBox="0 0 {w} {h}" shape-rendering="crispEdges" style="display:block;{style}">{paths(g,pal)}</svg>'
def walker(scale):
    w,h=16*scale,21*scale
    return (f'<div class="bob" style="width:{w}px;height:{h}px;position:relative"><div class="fa">{px(A,scale)}</div><div class="fb">{px(B,scale,style="position:absolute;inset:0")}</div></div>')
# ---- pixel scenes: a grid that small stamps are pasted into
class Grid:
    def __init__(s,w,h,c='.'):s.w,s.h=w,h;s.g=[[c]*w for _ in range(h)]
    def r(s,x,y,w,h,c):
        for j in range(max(0,y),min(s.h,y+h)):
            for i in range(max(0,x),min(s.w,x+w)):s.g[j][i]=c
    def disc(s,cx,cy,rx,ry,c):
        for j in range(s.h):
            for i in range(s.w):
                if ((i-cx)/rx)**2+((j-cy)/ry)**2<=1:s.g[j][i]=c
    def stamp(s,x,y,rows):
        for j,r in enumerate(rows):
            for i,c in enumerate(r):
                if c!='.' and 0<=y+j<s.h and 0<=x+i<s.w:s.g[y+j][x+i]=c
    def rows(s):return [''.join(r) for r in s.g]
TORCH_ON=["..o..",".oYo.",".oYo.","oYWYo",".oYo.",".kkk.","..k..","..k..","..k..","..k..",".kkk."]
TORCH_OFF=[".....",".....",".....",".....",".kkk.",".kKk.","..k..","..k..","..k..","..k..",".kkk."]
FLAG_ON=["kaaaaa.","kaaaaaa","kaaaaa.","kaaa...","k......","k......","k......","k......","k......","k......","k......"]
FLAG_OFF=["k......","knnnn..","kn...n.","knnnn..","k......","k......","k......","k......","k......","k......","k......"]
import random
def jungle():
    random.seed(7);g=Grid(178,50,'0')
    for _ in range(26):g.r(random.randrange(178),random.randrange(16),1,1,'w')
    g.disc(150,10,6,6,'m');g.disc(153,8,5,5,'0')
    for x in range(-4,182,13):g.disc(x+random.randrange(5),24+random.randrange(5),10,9,'1')
    for x in range(-4,182,17):
        t=x+random.randrange(6);g.r(t,20,3,22,'2');g.disc(t+1,18+random.randrange(4),9,6,'2')
    for x in (6,62,118,170):
        g.r(x,12,4,30,'t');g.r(x+1,12,1,30,'T')
        for dx,dy in((-9,3),(-5,0),(0,-2),(5,0),(9,3)):g.disc(x+2+dx,12+dy,6,3,'3')
        for dx,dy in((-9,2),(-4,-1),(3,-3)):g.disc(x+2+dx,11+dy,3,1.4,'4')
    g.r(0,38,178,12,'5');g.r(0,38,178,1,'4')
    g.r(0,41,178,6,'p');g.r(0,41,178,1,'P');g.r(0,47,178,1,'q')
    for _ in range(30):g.r(random.randrange(178),43+random.randrange(3),2,1,'q')
    for _ in range(40):
        x=random.randrange(178);g.r(x,37,1,1,'4');g.r(x,48,1,1,'4')
    for x,on in((36,1),(92,1),(148,0)):g.stamp(x,31,TORCH_ON if on else TORCH_OFF)
    return paths(g.rows(),{'0':'#132a3e','w':'#8fb7c4','m':'#fff1c2','1':'#17394a','2':'#1a4a4c','3':'#2f7d4d','4':'#66b356','t':'#5a3b2a','T':'#7a5238','5':'#256a45','p':'#c99a5b','P':'#e8c27f','q':'#a47641','k':'#3a2618','K':'#6d4a30','o':'#ff8a2b','Y':'#ffd94a','W':'#ffffff'})
def meadow(ground,post,flag,none):
    g=Grid(178,34);random.seed(3)
    g.r(0,28,178,1,'g')
    for _ in range(34):g.r(random.randrange(178),27,1,1,'g')
    for _ in range(18):g.r(random.randrange(176),30+random.randrange(3),2,1,'g')
    for x,on in((36,1),(92,1),(148,0)):g.stamp(x,17,FLAG_ON if on else FLAG_OFF)
    return paths(g.rows(),{'g':ground,'k':post,'a':flag,'n':none})
FIRE=["....o....","...oo....","...oYo...","..oYYoo..","..oYWYo..",".oYWWYo..",".kkoYokk.","kKkkkkkKk"]
FIREPAL={'o':'#ff8a2b','Y':'#ffd94a','W':'#fff','k':'#4a2f1e','K':'#7a5238'}
# ---- vector monkey
def head(o='#2f1c14',fur='#8a5233',face='#f3c79a',cap='#5b3a24',gog='#f4c62f',lens='#bfeaf2',hat=False,sw=3,asleep=False):
    eyes=('<path d="M35 58q5 4 10 0M55 58q5 4 10 0" fill="none" stroke="%s" stroke-width="3" stroke-linecap="round"/>'%o) if asleep else f'<circle cx="40" cy="57" r="4.2" fill="{o}"/><circle cx="60" cy="57" r="4.2" fill="{o}"/>'
    top=(f'<path d="M22 38q28-16 56 0l-6-20q-22-14-44 0z" fill="#f2cd62" stroke="{o}" stroke-width="{sw}" stroke-linejoin="round"/><ellipse cx="50" cy="37" rx="45" ry="8.5" fill="#f2cd62" stroke="{o}" stroke-width="{sw}"/><path d="M25 31q25-11 50 0" fill="none" stroke="#c8442f" stroke-width="5"/>' if hat else
     f'<path d="M20 46Q18 12 50 12t30 34Q50 32 20 46z" fill="{cap}" stroke="{o}" stroke-width="{sw}" stroke-linejoin="round"/><path d="M19 37q31-12 62 0" stroke="{o}" stroke-width="5" fill="none"/><circle cx="37" cy="32" r="10.5" fill="{lens}" stroke="{gog}" stroke-width="5"/><circle cx="63" cy="32" r="10.5" fill="{lens}" stroke="{gog}" stroke-width="5"/>')
    return f'''<g stroke-linecap="round"><circle cx="14" cy="55" r="11" fill="{fur}" stroke="{o}" stroke-width="{sw}"/><circle cx="14" cy="55" r="5.5" fill="{face}"/><circle cx="86" cy="55" r="11" fill="{fur}" stroke="{o}" stroke-width="{sw}"/><circle cx="86" cy="55" r="5.5" fill="{face}"/><path d="M19 52C19 26 33 15 50 15s31 11 31 37-13 38-31 38-31-12-31-38z" fill="{fur}" stroke="{o}" stroke-width="{sw}"/><path d="M50 49c-5-7-22-6-22 8 0 8 4 10 4 15 0 8 8 14 18 14s18-6 18-14c0-5 4-7 4-15 0-14-17-15-22-8z" fill="{face}"/>{eyes}<path d="M47 67h6" stroke="{o}" stroke-width="2.6"/><path d="M41 74q9 7 18 0" fill="none" stroke="{o}" stroke-width="3"/>{top}</g>'''
def headsvg(size,**k):return f'<svg aria-hidden="true" width="{size}" height="{size}" viewBox="0 0 100 100" style="display:block">{head(**k)}</svg>'
def glyph(size,color='currentColor',cut='#fff'):
    return f'<svg aria-hidden="true" width="{size}" height="{size}" viewBox="0 0 100 100" style="display:block"><g fill="{color}"><circle cx="15" cy="52" r="14"/><circle cx="85" cy="52" r="14"/><circle cx="50" cy="50" r="36"/></g><path d="M50 48c-5-8-24-7-24 8 0 8 5 10 5 15 0 6 8 11 19 11s19-5 19-11c0-5 5-7 5-15 0-15-19-16-24-8z" fill="{cut}"/><circle cx="39" cy="57" r="4.5" fill="{color}"/><circle cx="61" cy="57" r="4.5" fill="{color}"/><path d="M41 71q9 6 18 0" fill="none" stroke="{color}" stroke-width="4" stroke-linecap="round"/></svg>'
def crop(kind):
    s={'bed':'<ellipse cx="0" cy="0" rx="52" ry="13" fill="#7a5138"/><ellipse cx="0" cy="-3" rx="46" ry="9" fill="#8f6345"/>'}['bed']
    if kind=='grown':
        for x in(-28,0,28):
            s+=f'<g transform="translate({x} -4)"><path d="M0 0V-44" stroke="#3f7f3a" stroke-width="6" stroke-linecap="round"/><path d="M0-42C-26-58-32-40-34-30-20-38-8-38 0-42zM0-42C26-58 32-40 34-30 20-38 8-38 0-42z" fill="#58a04a"/><path d="M0-44C-8-64-20-62-26-56-14-56-6-50 0-44zM0-44C8-64 20-62 26-56 14-56 6-50 0-44z" fill="#79bb5b"/><path d="M-4-34q-6 12 2 18M4-34q8 10 3 18" fill="none" stroke="#f4c62f" stroke-width="6" stroke-linecap="round"/></g>'
    else:
        for x in(-26,0,26):s+=f'<g transform="translate({x} -5)"><path d="M0 0V-12" stroke="#3f7f3a" stroke-width="4" stroke-linecap="round"/><path d="M0-11q-12-8-13 2 8 3 13-2zM0-11q12-8 13 2-8 3-13-2z" fill="#79bb5b"/></g>'
    return s
def farm():
    m=f'''<g transform="translate(486 60)"><path d="M10 96q-30 4-26-26" fill="none" stroke="#2f1c14" stroke-width="10" stroke-linecap="round"/><path d="M10 96q-30 4-26-26" fill="none" stroke="#8a5233" stroke-width="5" stroke-linecap="round"/><path d="M10 78q0-22 22-22t22 22v24H10z" fill="#4c78b5" stroke="#2f1c14" stroke-width="3"/><path d="M14 102v14h13v-10h10v10h13v-14z" fill="#8a5233" stroke="#2f1c14" stroke-width="3" stroke-linejoin="round"/><g class="pour"><path d="M50 72q14 8 22 4" fill="none" stroke="#2f1c14" stroke-width="12" stroke-linecap="round"/><path d="M50 72q14 8 22 4" fill="none" stroke="#8a5233" stroke-width="7" stroke-linecap="round"/><path d="M70 66h24v22H70zM94 74l18-12M74 66q8-14 16 0" fill="#d9e3e6" stroke="#2f1c14" stroke-width="3" stroke-linejoin="round"/></g><g class="drops" stroke="#3b8fc4" stroke-width="3" stroke-linecap="round"><path d="M114 70v7M120 78v7M112 86v7"/></g><g transform="translate(-6 -10) scale(.76)">{head(hat=True)}</g></g>'''
    return f'''<svg aria-hidden="true" viewBox="0 -60 720 250" width="100%" preserveAspectRatio="xMidYMax slice" style="display:block;height:100%"><rect y="-200" width="720" height="390" fill="#cfeaf5"/><circle cx="96" cy="44" r="22" fill="#ffe07a"/><path d="M190 52q8-16 26-10 10-14 26 0 16 0 14 12zM560 36q6-12 20-8 8-10 20 0 12 0 11 9z" fill="#fff"/><path d="M0 112Q130 62 280 104T560 92t160 14v84H0z" fill="#a9d58b"/><g transform="translate(300 54)" stroke="#5b2c20" stroke-width="3" stroke-linejoin="round"><path d="M0 24L30 0l30 24v30H0z" fill="#c8543c"/><path d="M-5 26L30-3l35 29" fill="none" stroke="#5b2c20" stroke-width="6"/><path d="M20 54V30h20v24M20 30l20 24M40 30L20 54" fill="#f7e8d0"/></g><path d="M0 132q200-26 400-10t320-4v72H0z" fill="#7fbd62"/><path d="M0 168q180-10 360-4t360-4v30H0z" fill="#e3c48d"/><g transform="translate(150 150)">{crop('grown')}</g><g transform="translate(372 150)">{crop('grown')}</g><g transform="translate(628 154)">{crop('seed')}</g>{m}</svg>'''
def patch(size):
    return f'<svg aria-hidden="true" width="{size}" height="{size}" viewBox="0 0 140 140" style="display:block"><circle cx="70" cy="70" r="67" fill="#f4c62f"/><circle cx="70" cy="70" r="63" fill="none" stroke="#17333a" stroke-width="2" stroke-dasharray="5 4"/><circle cx="70" cy="70" r="56" fill="#2f6f6b"/><path d="M18 90q52-18 104 0a56 56 0 0 1-104 0z" fill="#e9f0e6"/><path d="M10 58l34 12M130 58L96 70" stroke="#f4c62f" stroke-width="7" stroke-linecap="round"/><path d="M12 68l28 9M128 68l-28 9" stroke="#f4c62f" stroke-width="5" stroke-linecap="round"/><g transform="translate(25 22) scale(.9)">{head()}</g></svg>'
def route():
    M='#ff8cf0'
    def wp(x,y,name,state):
        c={'met':'#7ee08a','now':M}[state]
        t='<path d="M-6 0l4 5 8-9" fill="none" stroke="#0e1a24" stroke-width="3"/>' if state=='met' else ''
        return f'<g transform="translate({x} {y})"><path d="M0-15L15 0 0 15-15 0z" fill="{c if state=="met" else "#0e1a24"}" stroke="{c}" stroke-width="3"/>{t}<text y="38" text-anchor="middle" fill="{c}" font-size="14">{name}</text></g>'
    arcs=''.join(f'<circle cx="452" cy="250" r="{r}" fill="none" stroke="#3b5566" stroke-width="1.5" stroke-dasharray="{d}"/>' for r,d in((90,'0'),(170,'6 6'),(250,'0'),(330,'6 6')))
    ticks=''.join(f'<path d="M452 0v{12 if a%30==0 else 6}" transform="rotate({a} 452 250)" stroke="#9db4c0" stroke-width="2"/>' for a in range(-70,71,10))
    return f'''<svg aria-hidden="true" viewBox="0 0 720 210" width="100%" preserveAspectRatio="xMidYMid meet" style="background:#0e1a24;display:block;height:100%;font-family:B612,sans-serif"><rect width="720" height="210" fill="#0e1a24"/>{arcs}{ticks}<path d="M110 120L340 70" stroke="#7ee08a" stroke-width="3"/><path d="M340 70L600 112" stroke="{M}" stroke-width="3"/>{wp(110,120,'Create a ballot','met')}{wp(340,70,'Edit the ballot','met')}{wp(600,112,'Publish the ballot','now')}<g class="fly"><g transform="translate(470 91) rotate(99)"><path d="M0-22c4 0 5 6 5 12l20 12v6L5 4v12l7 6v4L0 23l-12 3v-4l7-6V4l-20 4V2L-5-10c0-6 1-12 5-12z" fill="#fff" stroke="#0e1a24" stroke-width="2"/></g></g></svg>'''
# ---- the monkey flies: pixel plane, dusk sky, lighthouses
PP=dict(PAL,**{'P':'#ffd23d','p':'#d9981c','H':'#fff0ae','T':'#2f7f86','t':'#1f5960','A':'#c9d3dc','a':'#8593a3','K':'#2a1712','R':'#f6efda'})
def tie(g,ox,oy,phase=0,hang=False):
    import math
    def scarf(x,y,w,h,c):g.r(x+ox,y+oy,w,h,c)
    scarf(23,13,10,1,'S');scarf(20,11,4,3,'S');scarf(20,13,3,1,'s')
    if hang:
        scarf(18,13,3,2,'S');scarf(17,14,3,6,'S');scarf(17,19,3,1,'s');return
    for i in range(12):
        y=11+round(math.sin(phase*2.4-i*.75)*min(i/5,1.6));scarf(19-i,y,1,3 if i<9 else 2,'S');scarf(19-i,y+2 if i<9 else y+1,1,1,'s')
def plane(spin=0,scarf=0,asleep=False,parked=False):
    g=Grid(62,36)
    g.disc(28,20,25,7.5,'K');g.disc(28,20,24,6.5,'P')                 # body
    g.r(2,17,14,5,'P')
    g.disc(28,24,22,2.5,'p');g.r(10,16,34,1,'H')
    g.stamp(1,5,["KKKKK.....","KTTTTK....","KTTTTTK...","KTRRRTTK..","KTRRRTTTK.","KTTTTTTTTK","KTTTTTTTTT","KtttttttTT","KttttttttT","KKKtttttPP"])
    g.r(1,18,11,3,'K');g.r(2,19,9,1,'T')                              # tailplane
    h=HEAD[:13]
    if asleep:h=[r.replace('EW','ff').replace('EE','DD') for r in h]
    g.stamp(20,1,h)
    g.r(19,14,19,1,'K');g.r(18,15,21,1,'T')                           # cockpit rim
    g.stamp(38,7,["A...","AL..","ALl.","ALLl",".ALl",".ALL","..AL"])   # windscreen
    tie(g,0,0,scarf,parked)
    g.r(48,12,6,16,'K');g.r(48,13,5,14,'A');g.r(48,22,5,5,'a');g.r(54,17,3,6,'K');g.r(54,18,2,4,'p') # cowling, hub
    if parked:g.r(56,8,2,24,'K')
    elif spin:g.r(57,6,1,28,'R')
    else:g.r(57,11,1,18,'R');g.r(56,15,1,10,'a')
    g.r(17,21,25,5,'K');g.r(18,22,23,3,'T');g.r(18,22,23,1,'t')        # wing
    g.r(38,26,2,4,'K');g.r(20,26,2,4,'K')
    for x in(37,19):g.r(x,29,5,5,'K');g.r(x+1,30,3,3,'a')
    return g.rows()
def plane2(s):return f'<div class="bob" style="width:{62*s}px;height:{36*s}px;position:relative"><div class="fa">{px(plane(0,0),s,PP)}</div><div class="fb" style="position:absolute;inset:0">{px(plane(1,1),s,PP)}</div></div>'
def parked(s,asleep):
    g=Grid(74,38);g.stamp(5,2,plane(0,0,asleep,True));random.seed(5)
    g.r(0,36,74,2,'5')
    for _ in range(16):g.r(random.randrange(74),35,1,1,'6')
    return px(g.rows(),s,dict(PP,**{'5':'#2f7d4d','6':'#66b356'}))
LH=["....kkk....","...kYYYk...","...kYYYk...","..kkkkkkk..","...wwwww...","...wwwww...","...rrrrr...","...rrrrr...","..wwwwwww..","..wwwwwww..","..rrrrrrr..","..rrrrrrr..","..wwwwwww..",".wwwwwwwww.",".wwwkkkwww.",".wwwkkkwww."]
def sky():
    random.seed(11);g=Grid(264,66,'0')
    for i,(y,c) in enumerate(((14,'1'),(25,'2'),(34,'3'),(42,'4'))):
        g.r(0,y,264,66,c)
        for x in range(0,264,2):g.r(x+i%2,y-1,1,1,c)                   # dithered band edges
    g.disc(212,44,13,13,'u');g.disc(212,44,10,10,'U')
    g.r(0,48,264,18,'s')
    for _ in range(70):g.r(random.randrange(260),49+random.randrange(16),2+random.randrange(5),1,'S')
    for j in range(8):g.r(204-j%3,49+j*2,17+j%2*3,1,'u')
    for x,on in((44,1),(128,1),(222,0)):
        g.disc(x+5,53,17,4,'h');g.disc(x+5,52,16,3.5,'g')
        if on:
            for d in range(1,30):
                for k in range(-(d//6)-1,d//6+2):
                    if (d+k)%2==0:
                        for q in(x+3-d,x+7+d):g.r(q,36+k,1,1,'Y')
        g.stamp(x,34,[r if on else r.replace('Y','n') for r in LH])
    return paths(g.rows(),{'0':'#2b3a78','1':'#4c4f94','2':'#8a62a4','3':'#d57f98','4':'#f6b184','u':'#ffd98a','U':'#fff0c0','s':'#2c4f86','S':'#4a74aa','h':'#1d3b56','g':'#3f8a57','k':'#241a2c','Y':'#ffe45c','n':'#59657f','w':'#f6efda','r':'#c8412f'})
def clouds():
    g=Grid(264,30)
    for x,y,w in((20,8,14),(92,4,18),(180,9,12),(238,5,13)):
        g.disc(x,y+3,w,3,'c');g.disc(x-w*.3,y,w*.45,4,'c');g.disc(x+w*.3,y+1,w*.35,3,'c');g.r(int(x-w*.8),y+5,int(w*1.6),1,'d')
    return paths(g.rows(),{'c':'#f7e6ee','d':'#cfa9c8'})
def flying():
    c=clouds()
    return f'<div class="scene"><svg aria-hidden="true" viewBox="0 -30 264 96" width="100%" height="100%" preserveAspectRatio="xMidYMax slice" shape-rendering="crispEdges" style="display:block;position:absolute;inset:0"><rect y="-60" width="264" height="61" fill="#2b3a78"/>{sky()}<g class="cl">{c}<g transform="translate(264 0)">{c}</g></g></svg><div class="walk">{plane2(3)}</div></div>'
TINY=["k.......","kk..kk..","kakkaak.","kaaaaaak","kaaaaaak",".kkaakk.","...kk..."]
def airfield(w=340,asleep=True,px_at=60):
    random.seed(21);g=Grid(w,78,'0')
    for i,(y,c) in enumerate(((16,'1'),(30,'2'),(42,'3'))):
        g.r(0,y,w,78,c)
        for x in range(i%2,w,2):g.r(x,y-1,1,1,c)
    for x,y,r in((40,12,16),(150,8,20),(270,14,15)):
        g.disc(x,y+3,r,3,'c');g.disc(x-r*.3,y,r*.45,4,'c');g.disc(x+r*.3,y+1,r*.35,3,'c')
    for x in range(-10,w+20,46):g.disc(x,57,34,9,'h')
    g.r(0,54,w,24,'g')
    for _ in range(80):g.r(random.randrange(w),55+random.randrange(22),2,1,'G')
    g.r(0,64,w,9,'r');g.r(0,64,w,1,'R')
    for x in range(6,w,18):g.r(x,68,9,1,'l')
    x=w-92                                                         # hangar
    g.disc(x+26,42,28,15,'k');g.disc(x+26,42,26,13,'a');g.r(x-2,42,57,16,'k');g.r(x,42,53,15,'A');g.r(x+9,44,35,14,'k')
    for i in range(0,53,6):g.r(x+i,42,1,2,'a')
    g.r(w-26,34,1,24,'k')                                          # windsock
    for i,c in enumerate('SSSWWWSSSWW'):g.r(w-25+i,34+i//4,1,5-i//4,c)
    g.stamp(px_at,32,plane(0,0,asleep,True))
    return paths(g.rows(),dict(PP,**{'0':'#5fa8d3','1':'#8cc5e0','2':'#bfe0e6','3':'#ffe6bd','c':'#ffffff','h':'#5c9a72','g':'#3f8a57','G':'#66b356','r':'#5d6478','R':'#7f889c','l':'#f6f2e6','k':'#241a2c','a':'#8593a3','A':'#b9c4cf','S':'#d8412f','W':'#f6f2e6'}))
