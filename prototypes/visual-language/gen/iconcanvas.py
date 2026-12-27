import json,os,re,sys
from icons import *
root=sys.argv[1];P=root+'/project/';os.makedirs(P,exist_ok=True)
NAME={'A':'The pilot','B':'The racer','C':'Head-on','D':'In flight'};cnt=0
def ic(k,px,force=None):
    """The drawing macOS would use at this many pixels."""
    global cnt;cnt+=1
    n=force or (14 if px<=16 else 52 if k=='B' and px>=48 else 26)
    s=svg(OPT[k](n),f'i{cnt}')
    return s.replace('<svg ',f'<svg role="img" aria-label="{NAME[k]} at {px} pixels" width="{px}" height="{px}" style="display:block;flex:none" ',1)
def page(f,title,w,h,body,bg='#223059',ink='#f6f2e6'):
    open(P+f,'w').write(f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Jersey+20&amp;family=B612:wght@400;700&amp;display=swap">
<style>
body{{margin:0}}
</style>
</helmet>
<div style="width:{w}px;height:{h}px;box-sizing:border-box;padding:36px;background:{bg};color:{ink};font:14px/1.4 B612,Verdana,sans-serif;display:flex;flex-direction:column;gap:24px">{body}</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":{w},"height":{h}}}}}'>
class Component extends DCLogic {{
renderVals() {{ return {{}}; }}
}}
</script>
</body>
</html>
''')
# stand-ins for other apps: plain tiles, no real app's icon
def app(px,bg,mark):
    return f'<svg aria-hidden="true" width="{px}" height="{px}" viewBox="0 0 32 32" style="display:block;flex:none"><rect x="3" y="3" width="26" height="26" rx="5.85" fill="{bg}"/>{mark}</svg>'
AP=[('#f4f6f9','<circle cx="16" cy="16" r="8" fill="#3b82d6"/>'),('#2f9e5b','<rect x="9" y="11" width="14" height="10" rx="4" fill="#fff"/>'),('#1f2126','<path d="M10 11l5 5-5 5M17 21h6" stroke="#fff" stroke-width="2" fill="none"/>'),('#e9553f','<path d="M10 10h12v3H10zM10 15h12v3H10zM10 20h8v3h-8z" fill="#fff"/>'),('#8a63d2','<path d="M16 9l7 7-7 7-7-7z" fill="#fff"/>')]
def dock(px,wall,shelf,edge):
    a=[app(px,*x) for x in AP]
    row=a[:1]+[ic('A',px)]+a[1:2]+[ic('B',px)]+a[2:3]+[ic('C',px)]+a[3:4]+[ic('D',px)]+a[4:]
    return f'<div style="background:{wall};padding:26px 0;display:flex;justify-content:center"><div style="display:flex;gap:4px;padding:6px 10px;border-radius:22px;background:{shelf};border:1px solid {edge}">{"".join(row)}</div></div>'
lab=lambda t:f'<div style="font:400 22px/1.2 \'Jersey 20\',system-ui;color:#ffd94a">{t}</div>'
page('Main.dc.html','The four icons in the Dock',1040,650,
  lab('In the Dock at 64 points, left to right: A, B, C, D')+dock(64,'#a9bdd6','#dfe7f1','#f6f9fc')+dock(64,'#171b26','#343947','#4d5364')+
  lab('With a small Dock, at 40 points')+dock(40,'#a9bdd6','#dfe7f1','#f6f9fc'))
for k in 'ABCD':
    cell=lambda px,force=None,show=None,t=None:f'<div style="display:flex;flex-direction:column;align-items:center;gap:8px">{ic(k,show or px,force)}<div>{t or px}</div></div>'
    tiny=svg(OPT[k](14),f'big{k}').replace('<svg ',f'<svg role="img" aria-label="{NAME[k]}, the 16 pixel drawing enlarged" width="128" height="128" style="display:block" ',1)
    page(f'Icon{k}.dc.html',f'{k}. {NAME[k]}',760,640,
      f'<div style="display:flex;justify-content:center">{ic(k,384)}</div><div style="display:flex;gap:26px;align-items:flex-end;justify-content:center">'+''.join(cell(x) for x in(128,64,48,32,16))+
      f'<div style="display:flex;flex-direction:column;align-items:center;gap:8px">{tiny}<div>16, enlarged</div></div></div>','#d3dae4','#1b2340')
b={'Main.dc.html':dict(x=0,y=0,w=1040,h=650,title='In the Dock')}
for i,k in enumerate('ABCD'):b[f'Icon{k}.dc.html']=dict(x=(i%2)*840,y=770+(i//2)*760,w=760,h=640,title=f'{k}. {NAME[k]}')
json.dump(dict(v=3,createdOnFiles=dict(v=1,at='2026-12-27T18:00:00Z'),title='MonkeyPilot app icon',launch=dict(view='canvas'),pages=[],boards=b,order=list(b),notes={},designSystems=[]),open(P+'canvas.json','w'),indent=1)
