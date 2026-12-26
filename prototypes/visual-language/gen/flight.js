function startFlight(root,opt,ART){
  const cv=root.querySelector('canvas'),W=opt.w,H=opt.h,OY=H-100,c=cv.getContext('2d');cv.width=W;cv.height=H;c.imageSmoothingEnabled=false;
  const calm=matchMedia('(prefers-reduced-motion:reduce)').matches;
  const bake=a=>{const k=document.createElement('canvas');k.width=a.w;k.height=a.h;const x=k.getContext('2d');for(const p of a.p){x.fillStyle=p[0];x.fill(new Path2D(p[1]))}return k};
  const S={};for(const k in ART)S[k]=bake(ART[k]);
  const box=(x,y,w,h,f)=>{c.fillStyle=f;c.fillRect(Math.round(x),Math.round(y),w,h)};
  const put=(s,x,y)=>c.drawImage(s,Math.round(x),Math.round(y));
  const BASE=200,GY=47,FY=12,LOW=33,X0=Math.round(W*.2),GAP=Math.round(W/3),RUN=600;
  let ph,pt,t=0,sx,v,x,y,vy,pieces,land,bans,bits,got,tour=opt.tour,tourN=0,lit,cloud=0,raf,last=0;
  const go=p=>{ph=p;pt=0;sync()};
  function reset(){sx=BASE;v=0;x=X0;y=GY;vy=0;pieces=[0];land=null;bans=[];bits=[];got=0;lit=0;tourN=0;go('wait')}
  function start(){reset();go('goggles')}
  function finish(){if(ph!=='fly')return;land=Math.ceil(sx)+W+10;pieces=pieces.filter(p=>p+RUN>sx).concat(land);go('land')}
  function drop(bx,by){if(ph!=='fly'||bans.length>11)return false;bans.push({x:sx+bx,y:Math.max(8,Math.min(LOW+34,by)),a:0});return true}
  function sync(){const r=root.querySelector('[data-run]'),f=root.querySelector('[data-finish]'),s=root.querySelector('[data-say]');
    if(r)r.disabled=!(ph==='wait'||ph==='done');if(f)f.disabled=ph!=='fly';
    if(s)s.textContent={wait:'Waiting for a run',goggles:'Goggles down',roll:'Taking off',fly:'Click the sky to drop a banana',land:'Coming in to land',done:'The run is finished'}[ph]}
  const ease=q=>q<0?0:q>1?1:q*q*(3-2*q);
  function step(dt){
    t+=dt;pt+=dt;
    if(tour){
      if(ph==='wait'&&pt>1.6)start();
      if(ph==='fly'){const at=[.8,1.7,2.6,5,5.8,6.6],b=[[.85,60],[.9,24],[.95,58],[.8,16],[.9,38],[.97,62]];if(tourN<6&&pt>at[tourN]){drop(b[tourN][0]*W,b[tourN][1]);tourN++}if(pt>12)finish()}
      if(ph==='done'&&pt>6)reset();
    }
    if(ph==='goggles'&&pt>1.3)go('roll');
    if(ph==='roll'){v=Math.min(62,v+34*dt);y=GY+(FY+4-GY)*ease((pt-1.7)/1.9);if(pt>3.6){vy=0;go('fly')}}
    if(ph==='fly'){
      v+=(opt.speed-v)*dt*1.5;if(opt.lit==null)lit=Math.min(2,Math.floor(pt/3.5));
      const nose=x+56;let aim=null;for(const b of bans)if(!aim||b.x<aim.x)aim=b;
      let ty=FY+4+Math.sin(t*1.7)*4,tx=X0;
      if(aim){ty=aim.y-24;const s=aim.x-sx;if(s<nose)tx=s-28;else if(s-nose<70)tx=X0+6}
      ty=Math.max(-3,Math.min(LOW,ty));tx=Math.max(2,Math.min(W-70,tx));
      vy+=((ty-y)*14-vy*6)*dt;vy=Math.max(-75,Math.min(75,vy));y+=vy*dt;x+=Math.max(-70,Math.min(45,(tx-x)*3))*dt;
      for(const b of bans){b.a+=dt;const s=b.x-sx;if(s>x+2&&s<x+60&&b.y>y+4&&b.y<y+42){b.hit=1;got++;for(let i=0;i<7;i++)bits.push({x:s,y:b.y,vx:Math.cos(i*.9)*26,vy:Math.sin(i*.9)*26,l:.45,c:'#fff0ae',g:0});bits.push({x:s-3,y:b.y-4,vx:0,vy:-26,l:.6,ban:1,g:0})}}
      bans=bans.filter(b=>!b.hit&&b.x-sx>-8);
    }
    if(ph==='land'){
      const d=land+BASE-sx;bans=[];x+=(X0-x)*dt*2.5;
      v=d>200?v+(110-v)*dt*2:Math.min(v,Math.max(5,110*Math.sqrt(d/200)));
      const q=ease(1-(d-190)/(W+20));if(pt<dt*1.5)vy=y;y=vy+(GY-vy)*q;
      if(d<=.6){sx=BASE;pieces=[0];land=null;v=0;x=X0;y=GY;vy=0;go('done')}
    }
    if(ph==='done'&&pt>1.1&&pt<3.2&&Math.random()<dt*42)bits.push({x:x+27+(Math.random()-.5)*16,y:y+OY+4,vx:(Math.random()-.5)*70,vy:-55-Math.random()*45,l:2.6,g:95,c:['#ffd94a','#ff8a7a','#8fe3ee','#9af0a9','#ffffff'][Math.floor(Math.random()*5)]});
    sx+=v*dt;cloud+=(v*.25+1.5)*dt;
    for(const b of bits){b.l-=dt;b.vy+=(b.g||0)*dt;b.x+=b.vx*dt;b.y+=b.vy*dt}bits=bits.filter(b=>b.l>0);
  }
  function plane(){
    const X=Math.round(x),Y=Math.round(y)+OY,air=ph==='roll'||ph==='fly'||ph==='land',spin=air||ph==='goggles'||(ph==='done'&&pt<.5);
    const hop=ph==='done'&&pt>1.1&&pt<3.2?Math.round(Math.abs(Math.sin((pt-1.1)*7.5))*4):0;
    const face=air?'side':ph==='goggles'?(pt<.35?'up':'down'):ph==='done'&&pt<.8?'down':'up';
    if(hop)box(X+25,Y+21-hop,6,hop+1,'#8a5233');
    put(S[face],X+20,Y+9-hop);
    const sw=air?[0,1,0,2][Math.floor(t*3.2)%4]:0;
    put(S['body'+sw],X,Y);
    if(spin)put(S[Math.floor(t*16)%2?'propA':'propB'],X+55,Y+10);else box(X+56,Y+16,2,24,'#2a1712');
    const r='#d8412f',d='#a32c22',w=(a,b,k,h,f)=>box(X+a,Y+b-hop,k,h,f);
    w(23,21,10,1,r);w(20,19,4,3,r);w(20,21,3,1,d);
    if(air||ph==='goggles'){const n=air?14:9,sp=air?11:5;for(let i=0;i<n;i++){const o=Math.round(Math.sin(t*sp-i*.72)*Math.min(i/4.5,2.2)+(air?0:i*.35)),h=i>n-4?2:3;box(X+19-i,Y+19+o,1,h,r);box(X+19-i,Y+18+o+h,1,1,d)}}
    else{w(18,21,3,2,r);box(X+17,Y+22-hop,3,6+hop,r);box(X+17,Y+27,3,1,d)}
    if(ph==='done'&&pt>1.1)put(S.banana,X+36,Y+4-hop);
  }
  function draw(){
    put(S.sky,W-330,OY);
    for(const k of [[40,14],[150,26],[262,10],[370,20]]){const cx=((k[0]-cloud)%400+400)%400-30;put(S.cloud,cx,k[1]+OY)}
    box(0,82+OY,W,18,'#2c4f86');const o=-(Math.floor(sx)%110);for(let i=o;i<W;i+=110)put(S.sea,i,82+OY);
    const free=a=>pieces.every(p=>a<p-26||a>p+RUN+26);
    for(let k=Math.floor((sx-60)/GAP);k*GAP<sx+W+60;k++){const a=k*GAP+20;if(free(a))put(S[((k%3)+3)%3<(opt.lit==null?lit:opt.lit)?'lightOn':'lightOff'],a-sx-26,66+OY)}
    for(const p of pieces)if(p-sx<W&&p+RUN>sx)put(S.field,p-26-Math.floor(sx),50+OY);
    for(const b of bans)put(S.banana,b.x-sx-4,b.y+OY-4+Math.sin(t*4+b.x)*1.4);
    plane();
    for(const b of bits)if(b.ban)put(S.banana,b.x,b.y+OY);else box(b.x,b.g?b.y:b.y+OY,b.g?2:1,b.g?2:1,b.c);
    if(got){put(S.banana,6,6);const s=String(got);[...s].forEach((n,i)=>{DIG[+n].forEach((row,j)=>{for(let q=0;q<3;q++)if(row&(4>>q)){box(19+i*5+q,8+j,1,1,'#fff')}})})}
  }
  const DIG=[[7,5,5,5,7],[2,6,2,2,7],[7,1,7,4,7],[7,1,3,1,7],[5,5,7,1,1],[7,4,7,1,7],[7,4,7,5,7],[7,1,1,2,2],[7,5,7,5,7],[7,5,7,1,7]];
  function frame(n){const dt=Math.min(.05,(n-last)/1000||0);last=n;step(dt);draw();raf=requestAnimationFrame(frame)}
  const own=()=>{tour=false};
  const click=e=>{own();const r=cv.getBoundingClientRect();drop((e.clientX-r.left)/r.width*W,(e.clientY-r.top)/r.height*H-OY)};
  const key=e=>{if(e.key===' '||e.key==='Enter'){e.preventDefault();own();drop(W*(.75+Math.random()*.2),12+Math.random()*50)}};
  const br=root.querySelector('[data-run]'),bf=root.querySelector('[data-finish]');
  const onRun=()=>{own();start()},onFin=()=>{own();finish()};
  reset();if(opt.fly){sx=900;pieces=[];y=FY+4;v=opt.speed;got=0;go('fly')}
  if(calm){draw();return{stop(){},peek:()=>({ph,got})}}
  cv.addEventListener('click',click);cv.addEventListener('keydown',key);if(br)br.addEventListener('click',onRun);if(bf)bf.addEventListener('click',onFin);
  raf=requestAnimationFrame(frame);
  return{stop(){cancelAnimationFrame(raf);cv.removeEventListener('click',click);cv.removeEventListener('keydown',key);if(br)br.removeEventListener('click',onRun);if(bf)bf.removeEventListener('click',onFin)},peek:()=>({ph,got,n:bans.length,x,y}),run(s){for(let i=0;i<s*60;i++)step(1/60);draw()},own,start,finish,drop}
}
