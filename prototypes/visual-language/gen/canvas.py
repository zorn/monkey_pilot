import json,shutil,datetime
from build import *
H=json.load(open('heights.json'));P=D+'/canvas/project/'
order=[('quiet','Quiet'),('dark','QuietDark'),('rpg','Rpg'),('farm','Farm'),('moments','Moments'),('flight','Flight')]
b={};notes={};o=[]
S={'Plan':'test plan','Live':'live run','Report':'report'}
def add(f,**k):b[f]=k;o.append(f)
def title(i,y,text,pg):notes[i]=dict(x=0,y=y-240,text=text,kind='title1',maxW=4240,page=pg)
def rows(keys,pg,y=0):
    for t,k in keys:
        title('t-'+k.lower(),y,NAMES[t],pg)
        for i,s in enumerate(S):add((k+s if k+s!='QuietPlan' else 'Main')+'.dc.html',x=i*1440,y=y,w=1360,h=H[k+s],title=f'{NAMES[t]}: {S[s]}',page=pg)
        y+=H[k+'Report']+440
    return y
R2=[('sky1','SkyA'),('sky2','SkyB'),('sky3','SkyC'),('sky4','SkyD')]
def B(f,**k):add(f+'.dc.html',**k)
TX=(('Plain','Plain, as it is now'),('Rivets','1. Riveted panels'),('Clouds','2. Night clouds'),('Chart','3. Flight chart'),('Dusk','4. Dusk dither (chosen)'),('Canvas','5. Wing canvas'),('Leaves','6. Jungle leaves'))
title('t8-empty',0,'Six quiet textures, where there is the most room','texture')
for i,(f,n) in enumerate(TX):B('TexEmpty'+f,x=i*1440,y=0,w=1360,h=880,title=n,page='texture')
title('t8-edit',1320,'The same six behind a lot of text','texture')
for i,(f,n) in enumerate(TX):B('TexEdit'+f,x=i*1440,y=1320,w=1360,h=880,title=n,page='texture')
title('t8-more',2640,'How strong, and how it looks behind cards','texture')
B('TexStrength',x=0,y=2640,w=1500,h=1978,title='Three strengths of each',page='texture');B('TexReport',x=1580,y=2640,w=1360,h=H['FlyReport'],title='Flight chart, fainter, on a report',page='texture')
title('t7-ed',0,'The Markdown editor. Press Play and type in it','forms')
for i,(f,n) in enumerate((('Editor1','1. Colored text (chosen)'),('Editor2','2. Step gutter'),('Editor3','3. Shaded rows'),('EditorLeave','Leaving with an unsaved edit'))):B(f,x=i*1440,y=0,w=1360,h=880,title=n,page='forms')
title('t7-look',1320,'Three ways to draw a field','forms');B('FieldLooks',x=0,y=1320,w=1500,h=590,title='Field styles (1. Sunken chosen)',page='forms')
title('t7-app',2350,'Forms, with the sunken fields','forms')
for i,(f,n,h) in enumerate((('FormAddApp','Add target app',898),('FormAddError','Add target app, no AI tool, with a mistake',959),('FormStartRun','Start a run',880),('FormStartBlocked','Start a run, address in use',880))):B(f,x=i*1440,y=2350,w=1360,h=h,title=n,page='forms')
for i,(f,n) in enumerate((('FormAiTool','Set up your AI tool'),('FormSettings','Settings'),('FormCleanUp','Clean up disk space'))):B(f,x=i*1440,y=3420,w=1360,h=880,title=n,page='forms')
title('t6-fly',0,'Play it: takeoff, steps, landing','sheets');B('Flight',x=0,y=0,w=1392,h=560,title='The whole flight',page='sheets')
title('t5-race',2274,'Yellow racer variations','sheets');B('Racers',x=0,y=2274,w=1360,h=720,title='Six yellow racers',page='sheets')
title('t5-place',3434,'What it flies over','sheets');B('Places',x=0,y=3434,w=2110,h=1353,title='Twelve places',page='sheets')
title('t4-monkey',5227,'Earlier: pilots and planes','sheets');B('Monkeys',x=0,y=5227,w=1360,h=720,title='Six pilots',page='sheets');B('Planes',x=1440,y=5227,w=1360,h=720,title='Six planes',page='sheets')
title('t3-core',0,'Flying, third round: single borders and one button set','third')
for i,s in enumerate(S):B('Fly'+s,x=i*1440,y=0,w=1360,h=H['Fly'+s],title=S[s].capitalize(),page='third')
y3=H['FlyReport']+440
B('FocusMain3',x=len(S)*1440,y=0,w=1360,h=880,title='Focus in the editor',page='third')
B('FlyStopped',x=(len(S)+1)*1440,y=0,w=1360,h=H['FlyStopped'],title='Report of a run stopped early',page='third')
title('t3-sel',y3,'Four ways to show selected and focused','third')
for i,n in enumerate(('1. Yellow frame','2. Corner brackets (chosen)','3. Solid yellow','4. Teal with a cream frame')):B(f'Select{i+1}',x=i*1180,y=y3,w=1100,h=640,title=n,page='third')
y3+=640+440
title('t3-empty',y3,'Emptier windows','third')
for i,(f,n) in enumerate((('EmptyFirst','First launch, demo removed'),('EmptyDemo','First launch'),('EmptyPlans','A new target app, no plans yet'),('EmptyRuns','A plan that never ran'),('EmptyNone','Nothing selected'))):B(f,x=i*1440,y=y3,w=1360,h=H[f],title=n,page='third')
y3+=max(H['EmptyFirst'],H['EmptyDemo'])+440
title('t3-btn',y3,'One set of buttons','third');B('Buttons',x=0,y=y3,w=1360,h=400,title='Buttons and their states',page='third')
title('t-type',0,'The same bug in four type styles','flying');add('TypeStyles.dc.html',x=0,y=0,w=1360,h=500,title='Four type styles',page='flying')
y=rows(R2,'flying',940)
title('t-focus',y,'Selected and focused: gray-blue is selected, yellow has the focus','flying')
for i,(f,n) in enumerate((('FocusSide','Focus in the sidebar'),('FocusRuns','Focus in the plan column'),('FocusMain','Focus in the editor'))):add(f+'.dc.html',x=i*1440,y=y,w=1360,h=880,title=n,page='flying')
rows(order,'directions')
title('t-side',0,'Live runs side by side','live')
for i,(t,k) in enumerate(order+R2[2:3]):
    f=f'Compare{k}.dc.html';shutil.copy(P+k+'Live.dc.html',P+f)
    add(f,x=i%3*1440,y=i//3*1000,w=1360,h=H[k+'Live'],title=NAMES[t],page='live')
json.dump(dict(v=3,createdOnFiles=dict(v=1,at='2026-12-26T17:36:27Z'),title='MonkeyPilot visual language',launch=dict(view='canvas',page='third'),pages=[dict(id='texture',name='Texture'),dict(id='forms',name='Forms and editor'),dict(id='sheets',name='Monkey, plane, and places'),dict(id='third',name='Flying, third round'),dict(id='flying',name='Flying, type styles'),dict(id='directions',name='First five directions'),dict(id='live',name='Live runs side by side')],boards=b,order=o,notes=notes,designSystems=[]),open(P+'canvas.json','w'),indent=1)
