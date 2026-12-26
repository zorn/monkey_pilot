import art
from sheets import *
SIDE=["...DDDDDDD......","..DccccccccD....",".DcCCCCCCCCCD...",".DCCCCCCCCCCCD..",".DCCDDDGGGGGGD..",".DGGFFFGLLLlGD..",".DBDFfFGLLLLGD..",".DBDDDDGGGGGGD..",".DBBBBBBFFFFFDD.","..DBBBBFFFFFFFFD","..DBBBBFFFFMMMDD","...DBBBFFFFFFFD.","....DDDDDFFFDD.."]
assert all(len(r)==16 for r in SIDE)
UP,DOWN=HEADS['Goggles up'],HEADS['Goggles down']
def racer(v='Teal trim',head=SIDE,spin=0,still=False,bare=False):
    keep=art.tie
    if bare:art.tie=lambda *a,**k:None
    g=Grid(66,44);g.stamp(0,8,plane(spin,spin,False,still));art.tie=keep
    for y in range(9,22):
        for x in range(20,36):g.g[y][x]='.'
    if not bare:g.stamp(20,9,head);tie(g,0,8,spin,still)
    def sw(m,x0=0,x1=99):
        for r in g.g:
            for x in range(x0,min(x1,len(r))):r[x]=m.get(r[x],r[x])
    if v=='Red trim, number 7':
        sw({'T':'V','t':'v'});g.r(43,25,5,7,'R');g.r(44,24,3,9,'R');g.r(44,26,3,1,'K');g.r(46,27,1,1,'K');g.r(45,28,1,3,'K')
    if v=='Bumblebee':
        for y in range(20,38):
            for x in(12,13,14,40,41,42,46,47):
                if g.g[y][x] in 'PpH':g.g[y][x]='K'
        sw({'T':'Q','t':'q'})
    if v=='Two wings':
        for x in(17,39):g.r(x,6,1,17,'K')
        g.r(13,2,31,5,'K');g.r(14,3,29,3,'P');g.r(14,3,29,1,'H');g.r(14,5,29,1,'p');g.r(14,3,4,3,'T');g.r(39,3,4,3,'T')
    if v=='Checkered tail':
        for y in range(13,24):
            for x in range(1,11):
                if g.g[y][x] in 'TtR':g.g[y][x]='KR'[(x//2+y//2)%2]
        sw({'A':'V','a':'v'},47,54)
    if v=='Long nose, covered wheels':
        for x in(37,19):
            g.r(x-2,36,10,7,'.');g.disc(x+2.5,39.5,5.5,3.4,'K');g.disc(x+2.5,39.5,4.5,2.4,'T');g.r(x+1,34,2,3,'K')
        g.g=[r[:46]+[r[45]]*8+r[46:] for r in g.g];g.w+=8
    return g.rows()
RACERS=['Teal trim','Red trim, number 7','Bumblebee','Two wings','Checkered tail','Long nose, covered wheels']
MORE=['Desert camp','Snowy village','Wind farm at sunrise','Stormy harbor','Autumn lake','Edge of space']
def place2(k):
    random.seed(9);W,HH=220,84;g=Grid(W,HH)
    if k=='Desert camp':
        bands(g,(0,20,36,48));g.disc(140,50,11,11,'u')
        for a,b,t in((0,40,44),(58,92,38),(120,168,47),(196,220,41)):g.r(a,t,b-a,40,'m');g.r(a+3,t-3,b-a-6,4,'m');g.r(a,t+7,b-a,2,'M')
        g.r(0,62,W,22,'s')
        for _ in range(45):g.r(random.randrange(W),64+random.randrange(19),3+random.randrange(5),1,'S')
        for x in(8,70,146,206):g.r(x,54,3,14,'g');g.r(x-4,57,2,5,'g');g.r(x-4,61,5,2,'g');g.r(x+5,55,2,5,'g');g.r(x+2,59,5,2,'g')
        for i,x in enumerate(ST):
            l=i<2;poly(g,[(x-13,72),(x,55),(x+13,72)],'t' if l else 'n');poly(g,[(x-5,72),(x,61),(x+5,72)],'Y' if l else 'k')
            g.r(x+15,71,7,2,'k')
            if l:poly(g,[(x+15,71),(x+18,63),(x+22,71)],'O');g.r(x+18,68,2,3,'Y')
        pal={'0':'#4a2f6b','1':'#94406f','2':'#d9655f','3':'#f4a15d','u':'#ffe0a0','m':'#a34a4c','M':'#873a45','s':'#d98d54','S':'#eab077','g':'#2f6b4f','t':'#f3e3c0','n':'#8d6a63','k':'#3a1f2c','Y':'#ffe45c','O':'#ff7a2b'}
    if k=='Snowy village':
        bands(g,(0,26,44))
        for a in range(-20,W+40,46):g.disc(a,72,38,22,'m')
        g.r(0,64,W,20,'s')
        for x in range(4,W,15):poly(g,[(x-5,66),(x,52+x%5),(x+5,66)],'t');g.r(x,54+x%5,1,2,'w')
        for i,x in enumerate(ST):
            l=i<2;g.r(x-10,57,21,14,'b');poly(g,[(x-13,58),(x,45),(x+14,58)],'w');g.r(x+5,44,4,8,'k')
            for a in(-7,3):g.r(x+a,61,5,5,'Y' if l else 'k')
            g.r(x-1,64,3,7,'k')
            if l:g.disc(x+8,40,3,2,'q');g.disc(x+11,35,4,2.5,'q')
        for _ in range(110):g.r(random.randrange(W),random.randrange(HH),1,1,'w')
        pal={'0':'#1b2a55','1':'#34497f','2':'#6478ad','m':'#8ea3cc','s':'#e8f0fa','t':'#24505a','w':'#ffffff','b':'#8a4a3c','k':'#2b1d2c','Y':'#ffe45c','q':'#c3cee6'}
    if k=='Wind farm at sunrise':
        bands(g,(0,18,34,46));g.disc(70,58,13,13,'u')
        for a in range(-10,W+50,60):g.disc(a,74,46,18,'h')
        for a in range(20,W+50,60):g.disc(a,84,48,18,'g')
        for i,x in enumerate(ST):
            l=i<2;g.r(x,42,2,36,'w' if l else 'n')
            for t in((-90,30,150) if l else (90,-30,210)):
                for d in range(1,15):
                    q=math.radians(t);g.r(round(x+.5+d*math.cos(q)),round(42+d*math.sin(q)),2,2,'w' if l else 'n')
            if l:
                for t in range(0,360,12):
                    if t%60<36:g.r(round(x+17*math.cos(math.radians(t))),round(42+17*math.sin(math.radians(t))),1,1,'w')
            g.disc(x+.5,42,2,2,'r' if l else 'n')
        pal={'0':'#5b7fc7','1':'#9aa8dc','2':'#f1b5b5','3':'#ffd9a0','u':'#fff3c4','h':'#6f9d7a','g':'#3f7a55','w':'#ffffff','n':'#66738f','r':'#d8412f'}
    if k=='Stormy harbor':
        bands(g,(0,20,40));cl(g,((20,6,26),(80,3,30),(150,7,28),(208,4,24)))
        poly(g,[(196,12),(202,12),(197,26),(203,26),(190,46),(194,30),(189,30)],'Y');g.r(0,60,W,24,'s')
        for y in(62,68,75):
            for x in range(-(y%7),W,14):g.r(x,y,6,1,'S');g.r(x+2,y-1,3,1,'S')
        for i,x in enumerate(ST):
            l=i<2;poly(g,[(x-15,63),(x+16,63),(x+11,72),(x-11,72)],'r' if l else 'n');g.r(x-15,63,31,1,'w');g.r(x-7,55,11,8,'w' if l else 'N');g.r(x-5,57,3,3,'Y' if l else 'k');g.r(x,57,3,3,'Y' if l else 'k');g.r(x+7,46,1,17,'k');g.disc(x+7,45,2,2,'Y' if l else 'k')
        for _ in range(95):
            x,y=random.randrange(W),random.randrange(HH);g.r(x,y,1,2,'q');g.r(x-1,y+2,1,2,'q')
        pal={'0':'#27324f','1':'#3b4a6b','2':'#5a6b8a','c':'#1c253f','d':'#141b31','s':'#1f4560','S':'#3e7391','Y':'#ffe45c','r':'#d8412f','w':'#f2efe4','n':'#4a5570','N':'#7a869e','k':'#18162a','q':'#7f93b5'}
    if k=='Autumn lake':
        bands(g,(0,24,42));cl(g,((26,8,14),(200,14,15)))
        for a in range(-10,W+30,40):g.disc(a,62,30,16,'m')
        for x in range(0,W+8,9):g.disc(x,58+x%4,6,6,'OPV'[x//9%3])
        g.r(0,64,W,20,'s')
        for x in range(0,W,9):g.r(x,66+x%3,6,1,'OPV'[x//9%3])
        for _ in range(40):g.r(random.randrange(W),68+random.randrange(15),4,1,'S')
        for i,x in enumerate(ST):
            l=i<2;g.r(x-13,70,27,2,'k');g.r(x-11,72,2,5,'k');g.r(x+10,72,2,5,'k');g.r(x-8,58,17,12,'b');poly(g,[(x-12,59),(x,49),(x+13,59)],'k');g.r(x-5,61,4,5,'Y' if l else 'n');g.r(x+3,61,4,5,'Y' if l else 'n')
            if l:g.r(x-5,75,3,1,'Y');g.r(x+3,77,3,1,'Y');g.r(x-3,79,3,1,'Y')
        pal={'0':'#5aa7d6','1':'#9bd0e6','2':'#f6e3bd','c':'#ffffff','d':'#d5e4ea','m':'#8f9c86','O':'#e2762f','P':'#f0b03a','V':'#b8412f','s':'#2d6b86','S':'#4e8fa8','k':'#3a2230','b':'#a8683f','Y':'#ffe45c','n':'#5b4048'}
    if k=='Edge of space':
        g.r(0,0,W,HH,'0')
        for _ in range(95):g.r(random.randrange(W),random.randrange(62),1,1,'wq'[random.randrange(2)])
        g.disc(24,18,8,8,'q');g.disc(27,16,7,7,'0')
        g.disc(110,184,210,122,'1');g.disc(110,186,208,121,'2');g.disc(110,190,206,120,'3')
        for a,b,c in((30,80,20),(90,78,16),(160,80,24)):g.disc(a,b,c,3,'g')
        for i,x in enumerate(ST):
            l=i<2;c='I' if l else 'n';g.r(x-15,48,10,8,c);g.r(x+6,48,10,8,c);g.r(x-5,51,11,2,'a')
            for a in(-12,-9,9,12):g.r(x+a,48,1,8,'0')
            g.r(x-3,46,7,12,'W' if l else 'n');g.r(x,41,1,5,'a');g.disc(x,40,1.8,1.8,'Y' if l else 'n')
            if l:
                for e in(5,8):
                    for t in range(200,341,20):g.r(round(x+e*math.cos(math.radians(t))),round(40+e*math.sin(math.radians(t))),1,1,'Y')
        pal={'0':'#0d1230','1':'#5fb0f0','2':'#3f86d6','3':'#2b62b0','g':'#4f9b6a','w':'#ffffff','q':'#8f9cc8','I':'#4aa3e0','W':'#f2efe4','a':'#a9b5c9','n':'#4d5878','Y':'#ffe45c'}
    return paths(g.rows(),pal)
# takeoff: the sky stays put, the ground slides, and the plane changes pose
SKY={'0':'#2b3a78','1':'#4c4f94','2':'#8a62a4','3':'#d57f98','4':'#f6b184','c':'#f7e6ee','d':'#cfa9c8','u':'#ffd98a','U':'#fff0c0'}
def tsky(w):
    g=Grid(w,100);bands(g,(0,22,40,56,68));g.disc(w-60,78,14,14,'u');g.disc(w-60,78,11,11,'U');cl(g,((40,14,18),(150,24,14),(270,12,17)));return paths(g.rows(),SKY)
def tground():
    random.seed(3);g=Grid(700,100);g.r(0,78,320,22,'g');poly(g,[(318,78),(332,78),(346,100),(318,100)],'b');g.r(334,82,366,18,'s')
    for _ in range(80):g.r(random.randrange(318),random.choice((79,80,81,96,97,98)),2,1,'h')
    for _ in range(110):g.r(348+random.randrange(350),84+random.randrange(15),2+random.randrange(5),1,'S')
    g.r(0,83,312,12,'a');g.r(0,83,312,1,'A')
    for x in range(6,306,18):g.r(x,89,9,1,'w')
    for x in range(4,312,22):g.r(x,82,1,1,'Y')
    poly(g,[(8,79),(8,62),(16,54),(36,54),(44,62),(44,79)],'k');g.r(11,63,30,15,'H');g.r(16,66,20,13,'k');g.r(9,60,34,2,'V')
    g.r(160,58,1,21,'k')
    for j in range(12):g.r(161+j,58+j//5,1,5-j//4,'Vw'[j//3%2])
    for x in(400,510,620):
        g.disc(x,87,16,4,'j');g.disc(x,86,15,3.5,'g');g.stamp(x-5,68,[r.replace('Y','n') for r in LH])
    return paths(g.rows(),{'g':'#3f8a57','h':'#5dac6b','j':'#1d3b56','b':'#e0bd86','s':'#2c4f86','S':'#4a74aa','a':'#4b4f68','A':'#6a6f8a','w':'#f6efda','Y':'#ffe45c','k':'#241a2c','H':'#8593a3','V':'#d8412f','r':'#c8412f','n':'#59657f'})
