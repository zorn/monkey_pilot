function wireForms(main){
  const root=main.closest('.app0')||main,all=q=>[...root.querySelectorAll(q)];
  all('[data-v]').forEach(e=>{e.value=e.dataset.v});all('[data-on]').forEach(e=>{e.checked=true});
  all('[data-saves] input').forEach(e=>{const tag=e.closest('.row').querySelector('.saved');let k;e.addEventListener('input',()=>{tag.textContent='';clearTimeout(k);k=setTimeout(()=>{tag.textContent='Saved'},500)})});
  const picks=all('[data-mb]');if(picks.length){const out=root.querySelector('[data-picked]'),rm=root.querySelector('[data-remove]');const tell=()=>{const on=picks.filter(e=>e.checked),mb=on.reduce((n,e)=>n+ +e.dataset.mb,0);out.textContent=on.length?on.length+(on.length===1?' run, ':' runs, ')+mb+' MB':'No runs selected';rm.disabled=!on.length;picks.forEach(e=>e.closest('.pick').classList.toggle('sel',e.checked))};
    picks.forEach(e=>e.addEventListener('change',tell));root.querySelector('[data-clear]').addEventListener('click',()=>{picks.forEach(e=>{e.checked=false});tell()});root.querySelector('[data-old]').addEventListener('click',()=>{picks.forEach(e=>{e.checked=e.dataset.old==='1'});tell()});tell()}
  const ta=root.querySelector('[data-editor]');if(!ta)return;
  const hl=root.querySelector('.hl'),q=k=>root.querySelector('[data-'+k+']'),esc=s=>s.replace(/&/g,'&amp;').replace(/</g,'&lt;');
  let saved=PLAN_SAVED,wasSaved=false;ta.value=PLAN_EDIT;
  const status=root.querySelector('.plan .st'),never=all('.plan .st').find(e=>/Never run/.test(e.textContent));
  function paint(){
    const text=ta.value,old=saved.split('\n'),cur=text.slice(0,ta.selectionStart).split('\n').length-1,focus=document.activeElement===ta;
    let sec=false,step=0,exp=0;
    hl.innerHTML=text.split('\n').map((l,i)=>{
      let c='',g='',h=esc(l);
      if(/^#{1,6} /.test(l)){c='h'+(l[1]==='#'?' h2l':' h1l');sec=/^## \d+\./.test(l)||(sec&&!/^## /.test(l));h=h.replace(/^(#+)/,'<i>$1</i>')}
      else if(/^\s+- \*\*Expect:\*\*/.test(l)){c='x';if(sec){exp++;g='flag'}h=h.replace('**Expect:**','<i>**</i><b>Expect:</b><i>**</i>').replace(/^(\s+)-/,'$1<i>-</i>')}
      else if(/^- /.test(l)){if(sec){step++;g=String(step)}h=h.replace(/^-/,'<i>-</i>')}
      h=h.replace(/`([^`]+)`/g,'<i>`</i><code>$1</code><i>`</i>');
      if(l.trim()&&!old.includes(l))c+=' chg';if(focus&&i===cur)c+=' cur';
      return '<div class="ln '+c+'"'+(g?' data-g="'+(g==='flag'?'':g)+'"':'')+(g==='flag'?' data-f=""':'')+'>'+(h||' ')+'</div>'}).join('');
    const dirty=text!==saved;
    q('note').textContent=dirty?'Unsaved changes':'No unsaved changes';q('note').classList.toggle('dirty',dirty);
    const cn=q('count');if(cn)cn.textContent=step+(step===1?' step, ':' steps, ')+exp+(exp===1?' expected result':' expected results');
    q('cancel').disabled=q('save').disabled=!dirty;q('save').classList.toggle('pri',dirty);
    q('runbtn').disabled=dirty;const w=q('why');w.hidden=!(dirty||wasSaved);w.textContent=dirty?'Save or cancel your edit to run this plan.':'You edited this plan, so it needs a rerun. These runs are from before your edit.';
    if(wasSaved&&!dirty&&status&&never){status.className=never.className;status.innerHTML=never.innerHTML.replace('Never run','Needs a rerun')}
  }
  ta.addEventListener('input',paint);['keyup','click','focus','blur'].forEach(e=>ta.addEventListener(e,paint));
  ta.addEventListener('keydown',e=>{                                    // Enter carries the list on; Enter on an empty bullet ends it
    if(e.key!=='Enter'||e.shiftKey||e.isComposing||ta.selectionStart!==ta.selectionEnd)return;
    const p=ta.selectionStart,s=ta.value.lastIndexOf('\n',p-1)+1,m=/^(\s*- )(.*)$/.exec(ta.value.slice(s,p));if(!m)return;
    e.preventDefault();if(!m[2]){ta.setSelectionRange(s,p);document.execCommand('delete')}else document.execCommand('insertText',false,'\n'+m[1]);paint()});
  q('save').addEventListener('click',()=>{saved=ta.value;wasSaved=true;paint()});q('cancel').addEventListener('click',()=>{ta.value=saved;paint()});
  if(ta.dataset.at){const p=ta.value.indexOf(ta.dataset.at)+ta.dataset.at.length;ta.setSelectionRange(p,p)}
  paint();
}
