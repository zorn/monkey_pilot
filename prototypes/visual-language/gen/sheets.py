from art import *
import random,math
P2=dict(PP,**{'N':'#22386b','V':'#d8412f','v':'#9c271d','X':'#ff8d7d','Q':'#e9eef5','q':'#a9b7cb','I':'#4aa3c7','i':'#2b7596','J':'#8adfe9','O':'#ff8a2b','Z':'#6d4a30'})
HEADS={
'Goggles up':HEAD[:13],
'Goggles down':["....DDDDDDDD....","...DccccccccD...","..DcCCCCCCCCcD..","..DCCCCCCCCCCD..",".DDCCCCCCCCCCDD.","DFfCBBBBBBBBCfFD","DFfDGGGGGGGGDfFD",".DDGLLlGGLLlGDD.","..DGLllGGLllGD..","..DBGGGFFGGGBD..","..DBFFFffFFFBD..","...DBFMMMMFBD...","....DDFFFFDD...."],
'Captain':["..DDDDDDDDDDDD..",".DWWWWWWWWWWWWD.",".DWWWWWYYWWWWWD.","..DNNNNYYNNNND..","..DNNNNNNNNNND..","DFfDDDDDDDDDDfFD","DFfDBBFBBFBBDfFD"]+HEAD[7:13],
'Headset':["......DDDD......","....DDAAAADD....","...DAABBBBAAD...","..DABBBBBBBBAD..",".DDABBBBBBBBADD.","DAADBBBBBBBBDAAD","DAaDBBFBBFBBDaAD","DAABFFFFFFFFBAAD","..DBFEWFFEWFBD..","..ABFEEFFEEFBD..","..DAFFFffFFFBD..","...DAADMMMFBD...","....DDFFFFDD...."],
'Bare head, big eyes':["....DDDDDDDD....","..DDBBBBBBBBDD..",".DBBBBBBBBBBBBD.",".DBBBBBBBBBBBBD.",".DBBFFFBBFFFBBD.","DFBFFFFFFFFFFBFD","DFBFDWFFFFDWFBFD","DFBFDDFFFFDDFBFD",".DBFFFFDDFFFFBD.",".DBBFFFFFFFFBBD.","..DBBFDFFDFBBD..","...DBBFDDFBBD...","....DDDDDDDD...."],
'Side view, eyes ahead':["...DDDDDDD......","..DccccccccD....",".DcCCCCCCCCCD...",".DCCCCCCGGGGGD..",".DCCCCCGLLlLGD..",".DCCDDDCGLLLGD..",".DBDFFFDBGGGD...",".DBDFfFDFFFFD...",".DBBDDDBFWEFFDD.","..DBBBBFFEEFFFFD","..DBBBBFFFFFFFDD","...DBBBFFFFMMMD.","....DDDDDFFFDD.."]}
def poly(g,pts,c):
    for y in range(g.h):
        xs=[]
        for (x1,y1),(x2,y2) in zip(pts,pts[1:]+pts[:1]):
            if (y1<=y+.5)!=(y2<=y+.5):xs.append(x1+(y+.5-y1)*(x2-x1)/(y2-y1))
        xs.sort()
        for a,b in zip(xs[::2],xs[1::2]):g.r(round(a),y,round(b)-round(a),1,c)
def outline(g):
    o=[r[:] for r in g.g]
    for y in range(g.h):
        for x in range(g.w):
            if g.g[y][x]=='.' and any(0<=x+a<g.w and 0<=y+b<g.h and g.g[y+b][x+a]!='.' for a,b in((1,0),(-1,0),(0,1),(0,-1))):o[y][x]='K'
    g.g=o
def craft(kind,head='Goggles up'):
    g=Grid(66,44);h=HEADS[head];hx,hy=21,9
    if kind=='Yellow racer':
        g.stamp(0,8,plane());g.r(20,9,16,13,'.')
        for y,row in enumerate(plane()):                      # keep the tail and scarf, swap the head
            for x,c in enumerate(row):
                if 20<=x<36 and 1<=y<14:g.g[y+8][x]='.'
        g.stamp(20,9,h);tie(g,0,8);return g.rows()
    if kind=='Red biplane':
        poly(g,[(2,15),(9,15),(15,24),(2,24)],'V');g.disc(28,28,25,6.5,'V');g.disc(28,31,20,2.5,'v');g.r(12,24,30,1,'X');g.r(49,22,5,12,'A');g.r(54,26,3,4,'p')
        g.r(17,34,25,3,'V');g.r(17,36,25,1,'v');outline(g)
        for x in(18,40):g.r(x,7,1,27,'K')
        g.stamp(hx,hy+1,h);g.r(14,3,31,4,'K');g.r(15,4,29,2,'V');g.r(15,4,29,1,'X');g.r(58,17,1,20,'R')
        for x in(22,36):g.r(x,37,1,2,'K');g.r(x-2,39,5,4,'K');g.r(x-1,40,3,2,'a')
    if kind=='Seaplane':
        poly(g,[(2,12),(9,12),(16,23),(2,23)],'I');g.disc(28,26,25,6.5,'Q');g.disc(28,29,21,2.5,'q');g.r(6,25,45,2,'I');g.r(49,20,5,12,'A');g.r(54,24,3,4,'p');g.r(17,29,25,3,'I');g.r(17,31,25,1,'i')
        g.disc(31,40,22,2.6,'Q');g.r(12,41,38,1,'q');outline(g)
        for x in(22,40):g.r(x,33,1,5,'K')
        g.stamp(hx,hy-1,h);g.r(58,15,1,20,'R')
    if kind=='Banana plane':
        for y in range(g.h):
            for x in range(g.w):
                if ((x-29)/28)**2+((y-9)/27)**2<=1 and ((x-29)/30)**2+((y-3)/20)**2>1:g.g[y][x]='P' if ((x-29)/28)**2+((y-9)/24)**2<=1 else 'p'
        for x in range(8,50):
            y=next((j for j in range(g.h) if g.g[j][x]=='P'),None)
            if y:g.g[y+2][x]='H'
        g.r(1,8,4,6,'Z');g.r(54,9,4,5,'Z');g.r(18,29,24,3,'T');g.r(18,31,24,1,'t');outline(g);g.stamp(hx-1,hy+2,h);g.r(60,2,1,19,'R');g.r(58,11,2,2,'K')
        for x in(23,36):g.r(x,37,1,2,'K');g.r(x-2,39,5,4,'K');g.r(x-1,40,3,2,'a')
    if kind=='Paper plane':
        poly(g,[(2,16),(64,25),(14,31)],'Q');poly(g,[(14,31),(64,25),(22,41)],'q');poly(g,[(2,16),(64,25),(12,24)],'R')
        for y,a,b in((26,18,34),(28,18,28)):g.r(a,y,b-a,1,'q')
        outline(g);g.stamp(hx-3,hy+1,h)
    if kind=='Pocket jet':
        poly(g,[(4,12),(11,12),(22,24),(6,24)],'i');g.disc(32,27,26,6.5,'I');poly(g,[(50,22),(65,28),(50,32)],'I');g.r(10,27,48,2,'Q');poly(g,[(24,30),(42,30),(26,39),(18,39)],'i');g.r(4,23,4,8,'a');outline(g)
        g.stamp(hx+4,hy+1,h);poly(g,[(3,24),(-1,27),(3,30)],'O');g.r(1,26,3,2,'Y');g.r(41,16,1,6,'J');g.r(42,18,1,4,'J')
    return g.rows()
KINDS=['Yellow racer','Red biplane','Seaplane','Banana plane','Paper plane','Pocket jet']
ST=(34,104,178)
def bands(g,ys):
    for i,y in enumerate(ys):
        c=str(i);g.r(0,y,g.w,g.h,c)
        if i:
            for x in range(i%2,g.w,2):g.r(x,y-1,1,1,c)
def cl(g,pts,c='c',d='d'):
    for x,y,w in pts:
        g.disc(x,y+3,w,3,c);g.disc(x-w*.3,y,w*.45,4,c);g.disc(x+w*.3,y+1,w*.35,3,c);g.r(int(x-w*.8),y+5,int(w*1.6),1,d)
def place(k):
    random.seed(4);W,HH=220,84;g=Grid(W,HH)
    if k=='Lighthouses at dusk':
        bands(g,(0,18,32,44,54));g.disc(196,58,12,12,'u');g.disc(196,58,9,9,'U');g.r(0,62,W,22,'s')
        for _ in range(60):g.r(random.randrange(W),63+random.randrange(20),2+random.randrange(5),1,'S')
        for i,x in enumerate(ST):
            g.disc(x,67,16,4,'h');g.disc(x,66,15,3.5,'g')
            if i<2:
                for e in range(1,24):
                    for q in range(-(e//6)-1,e//6+2):
                        if (e+q)%2==0:g.r(x-2-e,50+q,1,1,'Y');g.r(x+2+e,50+q,1,1,'Y')
            g.stamp(x-5,48,[r if i<2 else r.replace('Y','n') for r in LH])
        cl(g,((22,10,14),(200,16,13)));pal={'0':'#2b3a78','1':'#4c4f94','2':'#8a62a4','3':'#d57f98','4':'#f6b184','u':'#ffd98a','U':'#fff0c0','s':'#2c4f86','S':'#4a74aa','h':'#1d3b56','g':'#3f8a57','k':'#241a2c','Y':'#ffe45c','n':'#59657f','w':'#f6efda','r':'#c8412f','c':'#f7e6ee','d':'#cfa9c8'}
    if k=='City at night':
        bands(g,(0,24,44))
        for _ in range(40):g.r(random.randrange(W),random.randrange(34),1,1,'w')
        x=0
        while x<W:
            w=random.randrange(9,17);t=random.randrange(38,52);g.r(x,t,w,60,'b');x+=w
        x=0
        while x<W:
            w=random.randrange(12,20);t=random.randrange(56,66);g.r(x,t,w,40,'B');g.r(x,t,w,1,'e')
            for a in range(x+2,x+w-2,3):
                for y in range(t+3,HH,4):
                    if random.random()<.45:g.r(a,y,1,2,'y')
            x+=w
        for i,x in enumerate(ST):
            g.r(x-8,46,17,40,'B');g.r(x-8,46,17,1,'e');g.r(x,36,1,10,'e')
            for a in range(x-6,x+7,3):
                for y in range(49,HH,4):
                    if i<2 or random.random()<.12:g.r(a,y,1,2,'Y' if i<2 else 'y')
            g.disc(x,34,2.5,2.5,'O' if i<2 else 'n')
        pal={'0':'#131a40','1':'#22296b','2':'#46408f','w':'#a9b8e0','b':'#1d2458','B':'#0f1434','e':'#3a457f','y':'#8a7a3c','Y':'#ffe45c','O':'#ff6a4d','n':'#55607f'}
    if k=='Mountain dawn':
        bands(g,(0,16,30,42))
        for a,h,c in((0,38,'m'),(52,30,'m'),(110,40,'m'),(160,28,'m'),(214,36,'m')):poly(g,[(a-48,HH),(a,h),(a+48,HH)],c)
        for i,x in enumerate(ST):
            poly(g,[(x-42,HH+8),(x,44),(x+42,HH+8)],'M');poly(g,[(x-9,53),(x,44),(x+9,53),(x+5,52),(x+2,56),(x-2,52),(x-5,56)],'W')
            g.r(x,33,1,12,'k')
            for j,l in enumerate((6,7,6,4)):g.r(x+1,33+j,l if i<2 else 0,1,'F')
            if i==2:g.r(x+1,33,5,1,'n');g.r(x+1,36,5,1,'n');g.r(x+5,33,1,4,'n')
        for x in range(0,W,7):poly(g,[(x-5,HH),(x,70+x%4),(x+5,HH)],'t')
        pal={'0':'#6d8fd0','1':'#a9b2e0','2':'#f0bfc6','3':'#ffdcb0','m':'#8f9bc9','M':'#525f92','W':'#ffffff','k':'#241a2c','F':'#d8412f','n':'#3b4470','t':'#2b4d55'}
    if k=='Farmland at noon':
        bands(g,(0,22,40));cl(g,((30,8,15),(196,12,17),(150,26,10)))
        for x in range(-10,W+30,50):g.disc(x,60,40,10,'h')
        g.r(0,58,W,30,'g')
        for x in range(0,W,36):poly(g,[(x,60),(x+30,60),(x+20,HH),(x-22,HH)],'fF'[x//36%2])
        for y in(64,69,75,81):
            for x in range(0,W,3):g.r(x,y,1,1,'G')
        for i,x in enumerate(ST):
            g.r(x-8,52,17,13,'R');poly(g,[(x-10,53),(x,43),(x+11,53)],'k');g.r(x-3,57,7,8,'Y' if i<2 else 'k');g.r(x+12,42,1,23,'k')
            for j in range(9 if i<2 else 3):g.r(x+13+(j if i<2 else 0),42+(j//4 if i<2 else j*2),1,4-j//3 if i<2 else 2,'SW'[j//2%2])
        pal={'0':'#5fb0e2','1':'#8fcdee','2':'#c9ecf2','c':'#ffffff','d':'#c4deec','h':'#6fae6a','g':'#4f9b52','f':'#e2c65c','F':'#79b957','G':'#3f8548','R':'#c8503c','k':'#3a2230','Y':'#ffe45c','S':'#d8412f','W':'#ffffff'}
    if k=='Balloons above the clouds':
        bands(g,(0,22,42,56))
        for i,x in enumerate(ST):
            c='OPT'[i] if i<2 else 'n';g.disc(x,48,11,12,c);g.disc(x,48,5,12,'W' if i<2 else 'N');g.disc(x,48,1.6,12,c);g.r(x-5,60,1,5,'k');g.r(x+5,60,1,5,'k');g.r(x-4,65,9,5,'b')
            if i<2:g.r(x-1,60,3,3,'Y')
        for x in range(0,W+20,24):cl(g,((x,72+x%3*2,20),),'c','d')
        g.r(0,80,W,4,'c');pal={'0':'#3f7fd0','1':'#6fa9e6','2':'#a9d2f2','3':'#ffe3cf','O':'#ff7a45','P':'#ffd23d','T':'#2f7f86','n':'#8393ad','N':'#a9b5c9','W':'#ffffff','k':'#4a2f1e','b':'#8a5a35','Y':'#ff9d2b','c':'#ffffff','d':'#cfe0f2'}
    if k=='Northern lights':
        bands(g,(0,30,48))
        for _ in range(50):g.r(random.randrange(W),random.randrange(44),1,1,'w')
        for x in range(W):
            for o,c,l in((10,'a',15),(20,'A',9)):
                y=int(o+6*math.sin(x/17+o)+3*math.sin(x/7));
                for j in range(l):
                    if (x+j)%2==0 or j<3:g.r(x,y+j,1,1,c)
        for x in range(-10,W+40,44):poly(g,[(x-34,70),(x,50+x%5*2),(x+34,70)],'i')
        g.r(0,66,W,20,'I')
        for _ in range(40):g.r(random.randrange(W),68+random.randrange(15),3,1,'q')
        for i,x in enumerate(ST):
            poly(g,[(x-5,70),(x,42),(x+6,70)],'k');poly(g,[(x-3,70),(x,48),(x+4,70)],'I')
            for y in range(48,70,5):g.r(x-(y-42)//6,y,(y-42)//3+1,1,'k')
            g.disc(x,40,2.5,2.5,'Y' if i<2 else 'n')
            if i<2:
                for r in(6,9):
                    for t in range(0,360,20):
                        if abs(math.sin(math.radians(t)))<.75:g.r(round(x+r*math.cos(math.radians(t))),round(40+r*math.sin(math.radians(t))),1,1,'Y')
        pal={'0':'#0d1b3d','1':'#173059','2':'#27508a','w':'#c8d8f2','a':'#4fd6a0','A':'#8f7be0','i':'#8fb0d8','I':'#e6f0fa','q':'#b9cde4','k':'#1a2440','Y':'#ffe45c','n':'#5c6a88'}
    return paths(g.rows(),pal)
PLACES=['Lighthouses at dusk','City at night','Mountain dawn','Farmland at noon','Balloons above the clouds','Northern lights']
