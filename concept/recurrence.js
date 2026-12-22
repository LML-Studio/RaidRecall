// Recurrence study. A template is a pool of people, never a copy of their responses.
'use strict';
const futureLabels=['Dec 21 – 27','Dec 28 – Jan 3','Jan 4 – 10','Jan 11 – 17'];
const futureDays=[['Dec 23','Dec 24','Dec 25'],['Dec 30','Dec 31','Jan 1'],['Jan 6','Jan 7','Jan 8'],['Jan 13','Jan 14','Jan 15']];
const regulars = seed().teams.map(t=>[...t.seats,...t.bench].filter(p=>p.name));
const validTime = value => typeof value==='string' && /^([01]\d|2[0-3]):[0-5]\d$/.test(value);
const validPools=(a,prepared=false)=>Array.isArray(a)&&a.length===7&&a.every((v,i)=>
  v&&validTime(v.time)&&Array.isArray(v.members)&&v.members.every(id=>regulars[i].some(p=>p.key===id))&&
  (!prepared||v.replies&&typeof v.replies==='object'&&Object.values(v.replies).every(s=>['Asked','Available','Declined'].includes(s))));
function series() {
  const s=state.series;
  if(!s||!validPools(s.templates)||!Number.isInteger(s.offset)||!futureLabels[s.offset]||
    !Array.isArray(s.weeks)||s.weeks.length!==4||!s.weeks.every(w=>w===null||validPools(w,true))) {
    state.series={offset:0,templates:state.teams.map(t=>({
      time:t.time, members:regulars[t.id].map(p=>p.key)
    })),weeks:futureLabels.map(()=>null)};
  }
  return state.series;
}
function future(){
  const plan=series();
  return plan.weeks[plan.offset];
}
function selectedMembers(t,source){
  return regulars[t.id].filter(p=>source.members.includes(p.key));
}
function repeatView(){
  const t=current(), plan=series(), week=future(), n=plan.offset;
  const pool=plan.templates[t.id], source=week?week[t.id]:pool;
  const names=selectedMembers(t,source), reserves=names.filter(p=>p.key>=t.cap).length;
  const active=week||plan.templates;
  const poolTotal=active.reduce((sum,item,i)=>sum+selectedMembers(state.teams[i],item).length,0);
  const label=futureDays[n][t.raid];
  const queued=names.filter(p=>!source.replies?.[p.key]);
  const available=names.filter(p=>source.replies?.[p.key]==='Available').length;
  const answered=names.filter(p=>['Available','Declined'].includes(source.replies?.[p.key])).length;
  return `<div class="headline"><div><div class="kicker">Repeat raids · Server time</div><h1>Upcoming weeks</h1></div>
    <div class="choices">${futureLabels.map((l,i)=>button('weekPick',i,l,'secondary',`aria-pressed="${n===i}"`)).join('')}</div></div>
    <div class="context"><span><strong>${week?'Week prepared':'Standing player pools'}</strong> &nbsp; · &nbsp; 7 teams &nbsp; · &nbsp; ${poolTotal} names</span>
    ${week?button('pool',t.id,'Edit future defaults','secondary'):button('prepareWeek',n,'Prepare all 7 teams '+glyph('arrow'),'primary')}</div>
    ${switcher()}
    <div class="headline small"><h2>${title(t)}</h2><span>${label} · ${esc(source.time)} &nbsp; / &nbsp; ${t.cap} seats</span></div>
    <div class="context">
    <span>${names.length-reserves} regulars · ${reserves} reserves · <strong>${answered?available+' available · '+answered+' replied':'No replies yet'}</strong></span>
    ${week?'<div class="choices">'+button('exception',t.id,'Adjust this week','secondary')+(queued.length?button('batch',t.id,`Review reminders · ${queued.length}`,'primary'):names.length?'All requests reviewed':'No recipients')+'</div>':button('pool',t.id,'Edit player pool','secondary')}</div>
    <div class="poollist">${names.map(p=>{
      const record=source.replies?.[p.key];
      const line=`${roleGlyph(p.role)} <span>${p.name}<small>${p.key>=t.cap?'Reserve':p.role}</small></span>
      <small class="${record==='Available'?'good':''}">${week?esc(record||'Review'):p.key>=t.cap?'Standby':'Regular'}</small>`;
      return week?button('reminder',p.key,line,'poolname'):`<div class="poolname">${line}</div>`;
    }).join('')||'<p>No regulars selected. Edit the player pool or adjust this week.</p>'}</div>
    <div class="actionbar"><span>${week?'Sample replies only. Availability does not check anyone in.':'Only times and regular pools carry forward. No attendance or messages.'}</span>${button('tab','week','Back to raid week','textLink')}</div>`;
}
function editPool(once=false){
  const t=current(), plan=series(), pool=once?future()[t.id]:plan.templates[t.id];
  ask(title(t)+' · Regulars',`<p>${once?'Change only this date. Existing replies stay tied to the original time, so the time locks after outreach.':'Defaults apply to weeks you have not prepared yet. Existing weeks keep their own lists.'}</p>
  <label>Start time · Server time<input type="time" value="${esc(pool.time)}" ${once&&Object.keys(pool.replies).length?'disabled':''} required></label>
  <div class="poolEdit">${regulars[t.id].map(p=>`<label class="toggle"><input type="checkbox" value="${p.key}" ${pool.members.includes(p.key)?'checked':''}>${p.name} · ${p.key>=t.cap?'Reserve':p.role}</label>`).join('')}</div>`,'Save pool',()=>{
    const time=$('dialog [type=time]').value;
    if(!validTime(time)){info('Invalid time. Pool unchanged.');return;}
    pool.time=time;
    pool.members=Array.from(modal.querySelectorAll('[type=checkbox]:checked'),el=>Number(el.value));
    go('repeat'); info(once?'This week updated. Other dates unchanged.':'Defaults saved for unprepared weeks.');
  });
  const clock=$('dialog [type=time]'), save=$('dialog [data-act=accept]');
  clock.oninput=()=>{save.disabled=!validTime(clock.value);};
}
function prepareWeek(n){
  const plan=series();
  if(future()||plan.offset!==n)return;
  ask('Prepare '+futureLabels[n]+'?',`<p>Copy the start times and regular player pools into seven independent teams.</p>
    <p>All replies start empty. No attendance, drafts, messages or invitations carry forward.</p>`,'Prepare week',()=>{
    if(future()||plan.offset!==n)return;
    plan.weeks[n]=plan.templates.map(pool=>({time:pool.time,members:[...pool.members],replies:{}}));
    go('repeat');info('Seven teams prepared. No messages sent.');
  });
}
function reviewBatch(){
  const t=current(), plan=series(), week=future(), n=plan.offset;
  if(!week)return;
  const data=week[t.id];
  const names=selectedMembers(t,data).filter(p=>!data.replies[p.key]);
  if(!names.length)return;
  ask('Review '+names.length+' reminders',`<p>${title(t)} · ${futureDays[n][t.raid]} · ${esc(data.time)} server time</p>
    <p>Only unasked regulars and reserves. Clear a name to skip it.</p>
    <div class="poolEdit">${names.map(p=>`<label class="toggle"><input type="checkbox" value="${p.key}" checked>${p.name} · ${p.key>=t.cap?'Reserve':p.role}</label>`).join('')}</div>
    <p class="note">Simulation only. Marks selected names as Asked without sending reminders or inviting anyone.</p>`,'Simulate requests',()=>{
    if(future()!==week||current()!==t)return;
    let total=0;
    for(const field of modal.querySelectorAll('[type=checkbox]:checked')){
      const id=Number(field.value);
      if(names.some(p=>p.key===id)&&!data.replies[id]){data.replies[id]='Asked';total++;}
    }
    persist();render();
    ($('[data-act=batch]')||$('[data-act=exception]'))?.focus();
    info(total+' marked as Asked. Nothing sent.');
  });
}
function reminder(id) {
  const t=current(),plan=series(),week=future(),n=plan.offset;
  if(!week)return;
  const data=week[t.id], person=selectedMembers(t,data).find(p=>p.key===id);
  if(!person)return;
  const last=data.replies[id],when=futureDays[n][t.raid]+' at '+data.time;
  const choices=['Asked','Available','Declined'];
  if(last==='Asked')choices.push('Undo request');
  ask(person.name,`<p>${title(t)} · ${esc(when)} · ${person.key>=t.cap?'Reserve':person.role}</p>
    <div class="quote">Hi ${person.name}! Are you free for ${title(t)} on ${esc(when)} server time${person.key>=t.cap?' as a reserve':''}?</div>
    <p class="note">${last?'Already reviewed for this team. Update the reply only.':'Offline preview. Record a sample request or reply. Nothing will be sent.'}</p>
    <label>Sample status<select>${choices.map(c=>`<option ${last===c?'selected':''}>${c}</option>`).join('')}</select></label>`,'Save status',()=>{
    if(future()!==week||current()!==t)return;
    const next=$('dialog select').value;
    if(next==='Undo request'&&last==='Asked'){
      delete data.replies[id];
      persist(); render(`[data-act=reminder][data-id="${id}"]`);
      info('Request cleared. Review this person again. Nothing sent.');
      return;
    }
    data.replies[id]=next;
    persist();render(`[data-act=reminder][data-id="${id}"]`);info('Status saved for '+title(t)+'. No invitation sent.');
  });
}
