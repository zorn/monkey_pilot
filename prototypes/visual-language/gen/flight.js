function startFlight(root,opt,ART){
  const cv=root.querySelector('canvas'),W=opt.w,H=opt.h,OY=H-100,c=cv.getContext('2d');cv.width=W;cv.height=H;c.imageSmoothingEnabled=false;
  const calm=matchMedia('(prefers-reduced-motion:reduce)').matches;
  const bake=a=>{const k=document.createElement('canvas');k.width=a.w;k.height=a.h;const x=k.getContext('2d');for(const p of a.p){x.fillStyle=p[0];x.fill(new Path2D(p[1]))}return k};
  const S={};for(const k in ART)S[k]=bake(ART[k]);
  const box=(x,y,w,h,f)=>{c.fillStyle=f;c.fillRect(Math.round(x),Math.round(y),w,h)};
  const put=(s,x,y)=>c.drawImage(s,Math.round(x),Math.round(y));
  const BASE=200,GY=47,FY=14,X1=opt.corner?W-68:Math.round(W*.2),RUN=600,COAST=160,ROLL=170,FAST=95,N=opt.steps||10;
  let ph,pt,t=0,sx,v,y,y0,pieces,land,lights,bits,steps,tour=opt.tour,wait,cloud=0,raf,last=0,rud=0,kicks=[],rest=2,quiet=!!opt.quiet,X0=X1;
  const G=opt.corner?H-2-ART.body0.h-OY:GY;
  const TOUR=[2.5,1.2,6.5,1,4.5,8,1.4,1.4,5.5,3];
  const go=p=>{ph=p;pt=0;sync()};
  function reset(){sx=BASE;v=0;y=GY;pieces=[0];land=null;lights=[];bits=[];steps=0;wait=0;if(tour)quiet=false;go('wait')}
  function start(){quiet=false;reset();go('goggles')}
  // One finished step sends in one lighthouse. No finished step, no lighthouse.
  function stepDone(){
    if((ph!=='fly'&&ph!=='roll')||steps>=N)return;
    steps++;wait=0;
    const lastX=lights.length?lights[lights.length-1].x:-1e9,shore=pieces.length?pieces[pieces.length-1]+RUN+COAST+34:-1e9;
    lights.push({x:Math.max(sx+W+30,lastX+74,shore),on:false});sync();
  }
  function finish(){if(ph!=='fly')return;land=Math.ceil(sx)+W+10+COAST;pieces=pieces.filter(p=>p+RUN+COAST>sx).concat(land);y0=y;go('land')}
  // A run stopped early lands the same way, but nobody cheers.
  function stopEarly(){if(ph!=='fly')return;quiet=true;finish()}
  function sync(){const q=k=>root.querySelector(k),r=q('[data-run]'),n=q('[data-step]'),f=q('[data-finish]'),e=q('[data-stop]'),s=q('[data-say]');
    if(r)r.disabled=!(tour||ph==='wait'||ph==='done');if(n)n.disabled=!(ph==='fly'||ph==='roll')||steps>=N;if(f)f.disabled=ph!=='fly';if(e)e.disabled=ph!=='fly';
    if(s)s.textContent=(tour?'Demo. ':'')+(ph==='wait'?'Waiting for a run':ph==='goggles'?'Starting':ph==='land'?'Coming in to land':ph==='done'?(quiet?'The run stopped early':'The run is finished'):steps>=N?'All '+N+' steps finished':'Working on step '+(steps+1)+' of '+N)}
  const ease=q=>q<0?0:q>1?1:q*q*(3-2*q);
  // The end of the landing, alone in the corner of a report. The ground slides in under the plane.
  function corner(){
    if(ph==='done'){y=G;X0=X1;v=0;if(!opt.once&&pt>8)go('gone')}
    if(ph==='gone'&&pt>.7){sx=0;go('land')}
    if(ph==='land'){
      y=G-(H+6)*(1-ease(pt/2.1))-(pt>2.1&&pt<2.32?1:0);X0=X1-Math.round(20*(1-ease(pt/3)));v=90*(1-ease((pt-1.9)/1.6));
      if(pt>3.6)go('done');
    }
  }
  function step(dt){
    t+=dt;pt+=dt;if(opt.corner)corner();
    if(tour){
      if(ph==='wait'&&pt>1.6)start();
      if(ph==='fly'&&steps<N){wait+=dt;if(wait>TOUR[steps%TOUR.length])stepDone()}
      if(ph==='done'&&pt>6)reset();
    }
    if(ph==='goggles'&&pt>1.3)go('roll');
    if(ph==='roll'){v=Math.min(62,v+34*dt);y=GY+(FY-GY)*ease((pt-1.7)/2.1);if(pt>3.8)go('fly')}
    if(opt.takeoff&&ph==='fly'&&steps<opt.finished&&pt>1.5+steps*3)stepDone();
    if(ph==='fly'){
      const dark=lights.some(l=>!l.on),overLand=pieces.some(p=>p+RUN+COAST>sx);
      v+=((dark||overLand?58:opt.speed)-v)*dt*1.4;                       // hurry to a new lighthouse, then idle
      y=FY+Math.sin(pt*1.3)*3*Math.min(1,pt/2);
      if(steps>=N&&!dark){wait+=dt;if(wait>2.2)finish()}
    }
    if(ph==='land'&&!opt.corner){
      const d=land+BASE-sx;
      v=d>ROLL?v+(FAST-v)*dt*1.3:Math.min(v,Math.max(5,FAST*Math.sqrt(d/ROLL)));
      y=y0+(GY-y0)*ease(1-(d-ROLL+20)/430);
      if(d<=.6){sx=BASE;pieces=[0];land=null;lights=[];v=0;y=GY;go('done')}
    }
    if(!quiet&&ph==='done'&&pt>1.1&&pt<3.2&&Math.random()<dt*42)bits.push({x:X0+27+(Math.random()-.5)*16,y:y+OY+4,vx:(Math.random()-.5)*70,vy:-55-Math.random()*45,l:2.6,g:95,c:['#ffd94a','#ff8a7a','#8fe3ee','#9af0a9','#ffffff'][Math.floor(Math.random()*5)]});
    // The tail rests, then twitches once or a few times, never on a beat.
    if(kicks.length){kicks[0][1]-=dt;rud=kicks[0][0];if(kicks[0][1]<=0)kicks.shift()}
    else{rud=0;rest-=dt;if(rest<=0){let side=Math.random()<.5?1:2;for(let i=1+Math.floor(Math.random()*Math.random()*4);i>0;i--){kicks.push([side,.14+Math.random()*.45]);if(Math.random()<.6)kicks.push([0,.08+Math.random()*.35]);if(Math.random()<.7)side=3-side}rest=1.2+Math.random()*Math.random()*9}}
    sx+=v*dt;cloud+=(v*.25+1.5)*dt;
    for(const l of lights)if(!l.on&&l.x-sx<W*.74){l.on=true;for(let i=0;i<10;i++)bits.push({x:l.x-sx,y:70+OY,vx:Math.cos(i*.63)*24-v,vy:Math.sin(i*.63)*24,l:.55,c:'#fff0ae',g:0})}
    lights=lights.filter(l=>l.x-sx>-40);
    for(const b of bits){b.l-=dt;b.vy+=(b.g||0)*dt;b.x+=b.vx*dt;b.y+=b.vy*dt}bits=bits.filter(b=>b.l>0);
  }
  function plane(){
    const X=X0,Y=Math.round(y)+OY,air=ph==='roll'||ph==='fly'||ph==='land',spin=air||ph==='goggles'||(ph==='done'&&pt<.5);
    const hop=!quiet&&ph==='done'&&pt>1.1&&pt<3.2?Math.round(Math.abs(Math.sin((pt-1.1)*7.5))*4):0;
    const face=air?'side':ph==='goggles'?(pt<.35?'up':'down'):ph==='done'&&pt<.8?'down':'up';
    if(hop)box(X+25,Y+21-hop,6,hop+1,'#8a5233');
    put(S[face],X+20,Y+9-hop);
    put(S['body'+(air?rud:0)],X,Y);
    if(spin)put(S[Math.floor(t*16)%2?'propA':'propB'],X+55,Y+10);else box(X+56,Y+16,2,24,'#2a1712');
    const r='#d8412f',d='#a32c22',w=(a,b,k,h,f)=>box(X+a,Y+b-hop,k,h,f);
    w(23,21,10,1,r);w(20,19,4,3,r);w(20,21,3,1,d);
    if(air||ph==='goggles'){const n=air?8:6,sp=air?11:5;for(let i=0;i<n;i++){const o=Math.round(Math.sin(t*sp-i*.85)*Math.min(i/3,1.7)+(air?0:i*.4)),h=i>n-3?2:3;box(X+19-i,Y+19+o,1,h,r);box(X+19-i,Y+18+o+h,1,1,d)}}
    else{w(18,21,3,2,r);box(X+17,Y+22-hop,3,5+hop,r);box(X+17,Y+26,3,1,d)}
  }
  function draw(){
    if(opt.corner){
      c.clearRect(0,0,W,H);if(ph==='gone')return;
      const L=ph==='land'?Math.max(W-74,Math.round(W-sx)):W-74,o=Math.floor(sx);
      box(L,H-2,W-L,2,'#2f7d4d');for(const k of [3,9,10,19,24,33,41,42,50,58,66,71]){const q=((k-o)%74+74)%74+W-74;if(q>=L)box(q,H-3,1,1,'#66b356')}
      plane();for(const b of bits)box(b.x,b.y,2,2,b.c);return;
    }
    put(S.sky,W-330,OY);
    for(const k of [[40,14],[150,26],[262,10],[370,20]]){const cx=((k[0]-cloud)%400+400)%400-30;put(S.cloud,cx,k[1]+OY)}
    box(0,82+OY,W,18,'#2c4f86');for(let i=-(Math.floor(sx)%110);i<W;i+=110)put(S.sea,i,82+OY);
    for(const l of lights)put(S[l.on?'lightOn':'lightOff'],l.x-sx-26,66+OY);
    for(const p of pieces)if(p-COAST-sx<W&&p+RUN+COAST>sx)put(S.field,p-COAST-Math.floor(sx),50+OY);
    plane();
    for(const b of bits)box(b.x,b.y,b.g?2:1,b.g?2:1,b.c);
  }
  function frame(n){const dt=Math.min(.05,(n-last)/1000||0);last=n;step(dt);draw();raf=requestAnimationFrame(frame)}
  reset();if(opt.corner){tour=false;ph=opt.land?'gone':'done';pt=opt.land?0:5;y=G}if(opt.takeoff)start();if(opt.fly){sx=900;pieces=[];y=FY;v=opt.speed;lights=opt.fly.map(a=>({x:sx+a,on:true}));steps=lights.length;tour=false;go('fly')}
  const own=f=>()=>{tour=false;f();sync()},on=[['[data-run]',own(start)],['[data-stop]',own(stopEarly)],['[data-step]',own(stepDone)],['[data-finish]',own(finish)]].map(([q,f])=>[root.querySelector(q),f]).filter(a=>a[0]);
  if(calm){if(opt.corner){ph='done';pt=5;y=G}draw();return{stop(){}}}
  for(const [e,f] of on)e.addEventListener('click',f);
  raf=requestAnimationFrame(frame);
  return{stop(){cancelAnimationFrame(raf);for(const [e,f] of on)e.removeEventListener('click',f)},peek:()=>({ph,steps,lights:lights.map(l=>[Math.round(l.x-sx),l.on]),v:Math.round(v),rud}),run(s){for(let i=0;i<s*60;i++)step(1/60);draw()},step:stepDone}
}
