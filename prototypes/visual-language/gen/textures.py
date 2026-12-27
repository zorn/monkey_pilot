"""Six quiet pixel textures. Each is one SVG tile of see-through white and black, so it works on every blue."""
import math,random
C=3 # one art pixel, the same size as the plane and the borders
def tile(w,h,layers):
    """layers: {(color, opacity): set of (x, y)}"""
    p=''
    for (col,a),cells in layers.items():
        d='';rows={}
        for x,y in cells:rows.setdefault(y%h,set()).add(x%w)
        for y in sorted(rows):
            xs=sorted(rows[y]);s=q=xs[0]
            for x in xs[1:]+[None]:
                if x!=q+1 if x is not None else True:
                    d+=f'M{s} {y}h{q-s+1}v1h-{q-s+1}z';s=x
                q=x
        p+=f"%3Cpath fill='{col}' fill-opacity='{round(a,4)}' d='{d}'/%3E"
    return f"url(\"data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='{w*C}' height='{h*C}' viewBox='0 0 {w} {h}' shape-rendering='crispEdges'%3E{p}%3C/svg%3E\")"
W,K='white','black'
def rivets(k):
    w,h=136,144;dark=set();lite=set();dot=set();shade=set()
    for r in(0,1):
        y=r*72
        for x in range(w):dark.add((x,y));lite.add((x,y+1))
        sx=30+r*68
        for yy in range(y+2,y+72):dark.add((sx,yy));lite.add((sx+1,yy))
        for x in range(4,w,8):
            for yy in(y+4,y+68):
                if abs(x-sx)>3:dot|={(x,yy),(x+1,yy)};shade|={(x,yy+1),(x+1,yy+1)}
    return tile(w,h,{(K,.20*k):dark,(W,.045*k):lite,(W,.10*k):dot,(K,.22*k):shade})
def clouds(k):
    w,h=170,150;R=random.Random(4);body=set();top=set();star=set();low=set()
    for cx,cy,s in((34,34,1.0),(118,62,1.35),(52,112,1.2),(146,128,.75)):
        cl=set()
        for dx,dy,rx,ry in((-13,0,9,5),(-4,-4,10,8),(7,-2,9,6),(16,1,8,4)):
            for x in range(int(-rx*s)-1,int(rx*s)+2):
                for y in range(int(-ry*s)-1,int(ry*s)+2):
                    if (x/(rx*s))**2+(y/(ry*s))**2<=1 and dy*s+y<=3*s:cl.add((math.floor(cx+dx*s+.5)+x,math.floor(cy+dy*s+.5)+y))
        body|=cl;top|={(x,y) for x,y in cl if (x,y-1) not in cl}
        b=max(y for _,y in cl);low|={(x,y) for x,y in cl if y>b-3 and (x+y)%2==0}
    wb={(x%w,y%h) for x,y in body}
    while len(star)<20:
        p=(R.randrange(w),R.randrange(h))
        if all((p[0]+i,p[1]+j) not in wb for i in range(-3,4) for j in range(-3,4)):star.add(p)
    return tile(w,h,{(W,.035*k):body,(W,.04*k):top,(K,.09*k):low,(W,.17*k):star})
def chart(k):
    w=h=160;R=random.Random(11);wave=[]
    for _ in range(9):
        a,b=R.randint(-3,3),R.randint(-3,3)
        if a or b:wave.append((a,b,R.random()*6.28,1/(1+math.hypot(a,b))))
    f=lambda x,y:sum(m*math.sin(6.2832*(a*x+b*y)/w+p) for a,b,p,m in wave)
    F=[[math.floor(f(x,y)*3.6) for x in range(w)] for y in range(h)];thin=set();thick=set()
    for y in range(h):
        for x in range(w):
            v=F[y][x];o=[F[y][(x+1)%w],F[(y+1)%h][x]]
            if any(q!=v for q in o):(thick if max(v,*o)%4==0 else thin).add((x,y))
    grid={(x,y) for x in range(w) for y in range(h) if (x%80==0 and y%4<2) or (y%80==0 and x%4<2)}
    return tile(w,h,{(W,.040*k):thin,(W,.085*k):thick,(W,.06*k):grid-thin-thick})
BAY=[[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]]
def dusk(k,H=200): # tinted, because white turns the blue gray
    s=4;L=[set() for _ in range(s)]
    for y in range(H):
        t=(y/H)**1.35*s
        for x in range(4):
            v=t-(BAY[y%4][x]+.5)/16
            for i in range(s):
                if v>=i:L[i].add((x,y))
    return tile(4,H,{('%236a7dff',.055*k+i*1e-4):L[i] for i in range(s) if L[i]})
def canvas(k):
    w=h=96;R=random.Random(2);over={(x,y) for x in range(w) for y in range(h) if (x%4<2)==(y%4<2)};slub=set();dk=set()
    for _ in range(22):
        x,y,n=R.randrange(w),R.randrange(h),R.randint(3,8)
        (slub if R.random()<.6 else dk).update(((x+i)%w,y) if n%2 else (x,(y+i)%h) for i in range(n))
    return tile(w,h,{(W,.022*k):over,(W,.030*k):slub,(K,.07*k):dk})
def leaves(k):
    w,h=150,150;R=random.Random(9);body=set();rib=set();edge=set()
    for cx,cy,L,ang in((28,30,30,.6),(84,22,24,2.4),(126,58,32,1.1),(58,78,34,-.5),(112,112,30,2.7),(24,122,28,1.9),(76,134,22,.1)):
        ca,sa=math.cos(ang),math.sin(ang);lf=set();rb=set()
        for x in range(cx-L-2,cx+L+3):
            for y in range(cy-L-2,cy+L+3):
                u=((x-cx)*ca+(y-cy)*sa)/L;v=(-(x-cx)*sa+(y-cy)*ca)/L
                if abs(u)>1:continue
                wd=.40*(1-u*u)**.8*(1-.25*u)
                if abs(v)>wd:continue
                if abs(v)>wd*.55 and (u*L+abs(v)*L*.9)%8<1.6:continue # the splits of a banana leaf
                lf.add((x,y))
                if abs(v)*L<.75 or (abs(v)<wd*.8 and (u*L-abs(v)*L*.9)%8<1):rb.add((x,y))
        lf={(x%w,y%h) for x,y in lf}-body;body|=lf;rib|={(x%w,y%h) for x,y in rb}&lf
    return tile(w,h,{(W,.032*k):body-rib,(W,.075*k):rib})
ALL=[('Rivets',rivets,'1. Riveted panels'),('Clouds',clouds,'2. Night clouds'),('Chart',chart,'3. Flight chart'),('Dusk',dusk,'4. Dusk dither'),('Canvas',canvas,'5. Wing canvas'),('Leaves',leaves,'6. Jungle leaves')]
def css(name,f,k=1.0,quiet=.5):
    """Columns get the full texture. The writing area gets half, and cards and fields stay plain."""
    pos='0 100% repeat-x' if name=='Dusk' else '0 0'
    r=lambda sel,col,k:f'.app0 {sel}{{background:{f(k)} {pos} {col}}}'
    return r('.side','#18224a',k)+r('.runs','#1d2851',k)+r('.main','#223059',k)+r('.ed','#1d2851',k*quiet)+'.app0 .main .main{background:none}'
