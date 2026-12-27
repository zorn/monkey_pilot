"""PROTOTYPE for issue 47: app icon options. python3 icons.py OUT writes one SVG per option and size class.
The tile is 26 of 32 units, as in Apple's template, so a 26 px drawing is crisp at 32, 64, 128 ... 1024. 16 px gets its own 14 px drawing."""
import sys,os
from racer import *
PAL_I=dict(P2,**{'0':'#2b3a78','1':'#4c4f94','2':'#8a62a4','3':'#d57f98','4':'#f6b184','u':'#ffd98a','U':'#fff0c0','w':'#f7e6ee','z':'#cfa9c8','W':'#ffffff','j':'#fff1c2'})
def sky(n,ys,sun=None):
    g=Grid(n,n,'0')
    for i,y in enumerate(ys):
        c=str(i+1);g.r(0,y,n,n,c)
        for x in range(i%2,n,2):g.r(x,y-1,1,1,c)
    if sun:
        x,y,r=sun;g.disc(x,y,r,r,'u');g.disc(x,y,r-1.5,r-1.5,'U')
    return g
def face26(g,cy=0,down=False):
    d=lambda x,y,a,b,c:g.disc(x,y+cy,a,b,c)
    r=lambda x,y,w,h,c:g.r(x,y+cy,w,h,c)
    for x in(3.5,21.5):d(x,14,3.4,3.9,'D');d(x,14,2.4,2.9,'B');d(x,14,1.3,1.8,'F')
    d(12.5,12.5,9.4,10.9,'D');d(12.5,12.5,8.4,9.9,'B')
    for y in range(0,11):                                   # leather cap
        for x in range(26):
            if ((x-12.5)/8.4)**2+((y-12.5)/9.9)**2<=1 and 0<=y+cy<g.h:g.g[y+cy][x]='C'
    r(9,3,7,1,'c');r(7,4,4,1,'c')
    d(8.5,14.5,2.6,3.2,'F');d(16.5,14.5,2.6,3.2,'F');d(12.5,18.6,6.6,3.3,'F');r(9,21,8,1,'f')
    gy=12.5 if down else 7.5
    r(4,int(gy),18,2,'D')
    for x in(8,17):
        d(x,gy,4.6,4.1,'D');d(x,gy,3.7,3.2,'G');d(x,gy,2.5,2.1,'L')
        r(int(x)-1,int(gy)+2,4,1,'l');r(int(x)-1,int(gy)-1,2,1,'W')
    r(12,int(gy),2,1,'G')
    if not down:
        for x in(8,16):r(x,13,2,3,'E');r(x,13,1,1,'W')
    r(12,16,2,1,'D');r(8,18,1,1,'M');r(17,18,1,1,'M');r(9,19,8,1,'M')
def A(n):
    if n==14:
        g=sky(14,(4,8,11));g.stamp(0,1,["...DDDDDDDD...","..DCCCCCCCCD..",".DGGGGCCGGGGD.",".DGLLGGGGLLGD.","DDGLLGCCGLLGDD","DBDGGFBBFGGDBD","DFBFEFBBFEFBFD","DDBFEFBBFEFBDD","..DFFFDDFFFD..","..DFFFFFFFFD..","...DFMMMMFD...","...SSSSSSSS...","..SSSSSSSSSs.."]);return g
    g=sky(26,(7,14,20))
    g.disc(12.5,27,10,5,'D');g.disc(12.5,27,9,4.2,'B')
    face26(g,1);g.r(5,23,16,3,'S');g.r(5,25,16,1,'s');g.r(4,24,1,2,'S');g.r(21,24,1,2,'S');g.r(5,22,2,1,'S');g.r(19,22,2,1,'S')
    return g
def B(n):
    if n==14:
        g=sky(14,(3,7,10));g.stamp(0,2,["K....DDDD.....","TK..DCCCCD....","TTKSDBGLGD....","TTSSDFFFFD..R.","PPPPPPPPPPPKR.","PPPPPPPPPPPAK.","PPTTTTTTPPPAKR","pppppppppppKR.",".KKKKKKKKKK.R.","...KK...KK...."]);return g
    if n==26:
        g=sky(26,(6,13,19),(20,18,5))
        g.stamp(0,5,["KKK.......DDDDDD..........","KTTK.....DCCCCCCD.........","KTTTK...DCCCCCCCCD........","KTTTTK..DCCDGGGGGD........","KTTTTTKSDBBDGLLlGD........","KTTTTTTSSBBBFGGGFD.....R..","KKPPPPSSSSDBFFFFFD.LL..R..","KPHHHHHHHSSSSSSDDDDLLKKKR.","KPPPPPPPPPPPPPPPPPPPPKAAKR","KPPPPPPPPPPPPPPPPPPPPKAAKR","KpPPPKKKKKKKKKKKKPPPPKAAKR",".KpppKTTTTTTTTTTKPPPpKaaKR","..KKpKttttttttttKpppKKaaK.","....KKKKKKKKKKKKKKKKK.KKR.",".......KK......KK......R..","......KaaK....KaaK.....R..","......KaaK....KaaK........",".......KK......KK........."]);return g
    g=sky(52,(12,25,37),(40,36,9))
    for x,y,w in((8,44,10),(44,8,9),(34,47,8)):
        g.disc(x,y+2,w,2.4,'w');g.disc(x-w*.3,y,w*.45,3,'w');g.r(int(x-w*.8),y+4,int(w*1.6),1,'z')
    rows=racer(head=DOWN and SIDE,spin=1);cut=set(range(13,17))|set(range(41,46))
    g.stamp(1,3,[''.join(c for i,c in enumerate(r) if i not in cut) for r in rows]);return g
def C(n):
    if n==14:
        g=sky(14,(4,8,11));g.stamp(0,0,["....DDDDDD....","...DCCCCCCD...","..DGGGCCGGGD..",".DDGLLGGLLGDD.",".DBDGGFFGGDBD.","..DBFFDDFFBD..","...KKPPPPKK...","TKKPPKKKKPPKKT","PPPPKTTTRKPPPP","ppKPKTVRTKPKpp","KKKPKRTTTKPKKK","...KPPKKPPK...","...KKPPPPKK...","..KK.KKKK.KK.."]);return g
    g=sky(26,(7,14,20))
    if n==26:
        g.r(0,13,26,5,'K');g.r(0,14,26,3,'P');g.r(0,14,26,1,'H');g.r(0,16,26,1,'p');g.r(0,14,4,3,'T');g.r(22,14,4,3,'T');g.r(0,16,4,1,'t');g.r(22,16,4,1,'t')
        for x in(2,21):g.r(x,17,3,7,'K');g.r(x+1,19,1,4,'a')
        g.stamp(5,0,HEADS['Goggles down'][:12]);g.r(5,11,16,2,'S')
        g.disc(12.5,18,7.9,7.9,'K');g.disc(12.5,18,6.9,6.9,'p');g.disc(12.5,17.4,6.6,6.4,'P');g.r(9,12,8,1,'H')
        g.disc(12.5,18,4.4,4.4,'K');g.disc(12.5,18,3.5,3.5,'T')
        for k in range(-7,8):                                # propeller, on the diagonal
            x=12+k;y=round(17.5-k*.7);g.r(x,y,2,2,'R')
        g.disc(12.5,18,1.9,1.9,'K');g.r(12,17,2,2,'V')
    return g
def D(n):
    if n==14:
        g=sky(14,(4,8,11));g.stamp(0,1,["....DDDDDD....","...DCCCCCCD...","..DCCCCCCCCD..","..DCCKGGGGGD..","..DCDDGLLLGD..","..DBFDGLLlGD..","..DBBDGGGGGDD.","..DBBBFFFFFFD.",".SSDBFFFMMMD..","SSSSDDDDDDD...","sSSSSSSSS.....","KKKKKKKKKKKKKK","PPPPPPPPPPPPPP"]);return g
    g=sky(26,(7,14,20))
    d=g.disc;r=g.r
    r(0,17,9,4,'S');r(0,20,8,1,'s');r(0,15,4,3,'S');r(0,18,3,1,'s')
    d(12.5,11,9.9,10.4,'D');d(12.5,11,8.9,9.4,'B')
    for y in range(0,13):
        for x in range(26):
            if ((x-12.5)/8.9)**2+((y-11)/9.4)**2<=1 and (y<9 or x<11):g.g[y][x]='C'
    r(9,3,6,1,'c');r(7,4,4,1,'c')
    d(19,15.5,5.9,4.9,'D');d(19,15.5,4.9,3.9,'F');d(15.5,15,4.5,4.5,'F');r(15,18,7,1,'f')
    r(23,13,2,2,'D');r(18,17,5,1,'M');r(17,16,1,1,'M')
    r(4,8,12,2,'D');d(17.5,9,5.4,4.9,'D');d(17.5,9,4.4,3.9,'G');d(17.7,9,3,2.6,'L');r(16,10,5,1,'l');r(16,7,2,1,'W');r(16,8,1,1,'W')
    d(8.5,13.5,3.2,3.6,'D');d(8.5,13.5,2.2,2.6,'B');d(8.7,13.7,1.2,1.5,'f')
    r(5,19,15,3,'S');r(5,21,15,1,'s')
    r(0,21,26,5,'K');r(0,22,26,4,'P');r(0,22,26,1,'H');r(0,25,26,1,'p');r(3,21,18,1,'T')
    g.stamp(23,18,["A..","AL.","ALL"])
    return g
OPT={'A':A,'B':B,'C':C,'D':D}
def svg(g,ident):
    n=g.w;box=16 if n==14 else 32;tile=14 if n==14 else 26;m=(box-tile)/2;s=tile/n;q=tile*.225
    # shape-rendering stays off the clip, so the corner is smooth and the art is not
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {box} {box}"><clipPath id="{ident}"><rect x="{m:g}" y="{m:g}" width="{tile}" height="{tile}" rx="{q:g}"/></clipPath>'
            f'<g clip-path="url(#{ident})"><g transform="translate({m:g} {m:g}) scale({s:g})" shape-rendering="crispEdges">{paths(g.rows(),PAL_I)}</g></g></svg>')
if __name__=='__main__':
    out=sys.argv[1];os.makedirs(out,exist_ok=True)
    for k,f in OPT.items():
        for n in((14,26,52) if k=='B' else (14,26)):
            g=f(n);bad={c for r in g.rows() for c in r}-set(PAL_I)
            assert not bad,(k,n,bad)
            open(f'{out}/{k}{n}.svg','w').write(svg(g,f'{k}{n}'))
