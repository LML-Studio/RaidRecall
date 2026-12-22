// Concept 01. Fictional weekly fixture, fully offline. This file never connects to WoW.
'use strict';
const $ = s => document.querySelector(s);
const esc = s => String(s).replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;');
const app = $('#app'), modal = $('#modal');
const raids = ['Barrow Deeps','Hyjal Summit','Onyxia’s Lair'];
const dates = ['Wed 16','Thu 17','Fri 18'];
const guests = [
  ['Iria Reed','Ranged DPS','Hunter','Barrow Deeps','Dec 09'],
  ['Tor Vale','Tank','Warrior','Hyjal Summit','Dec 10'],
  ['Aster Pine','Healer','Priest','Hyjal Summit','Dec 10'],
  ['Sela Stone','Restoration Shaman','Healer','Onyxia’s Lair','Dec 11'],
  ['Sela Storm','Restoration Shaman','Healer','Hyjal Summit','Dec 10'],
];
const people = 'Alba Arlo Brin Briar Cora Daro Elin Faro Gail Glen Hali Iver Jora Kest Lark Lune Mara Nila Oren Pike Quin Remy Runa Sora Taro Una Vera Wren York Zia Aven Beryl Cleo Dune Eira Fern Gale Hale Ines Jules'.split(' ');
const houses = ['Ash','Briar','Cape','Dawn','Ever','Frost','Glen'];
const icon = {
  tank:'M12 2 21 6V12Q21 18 12 22Q3 18 3 12V6ZM12 5V19',
  heal:'M9 3H15V9H21V15H15V21H9V15H3V9H9Z',
  dps:'M4 20 9 15M5 12 12 19M8 14 16 4 21 3 20 8 10 16',
  check:'M4 12 10 18 21 5',
  gear:'M3 7H9M14 7H21M3 17H13M18 17H21M10 4V10H14V4ZM13 14V20H17V14Z',
  arrow:'M4 12H20M13 5 20 12 13 19',
  back:'M19 12H4M11 5 4 12 11 19',
  close:'M5 5 19 19M5 19 19 5',
  horn:'M4 9 18 3V19L4 14ZM8 16 9 21H5L4 14M21 8V14',
  wing:'M2 5Q13 5 20 19L10 14 14 20 6 15Z',
};
function glyph(id) {
  return `<svg class="glyph ${id}" viewBox="0 0 24 24" aria-hidden="true"><path d="${icon[id]}" /></svg>`;
}
function button(action,id,body,cls='',extra='') {
  return `<button class="${cls}" data-act="${action}" data-id="${id}" ${extra}>${body}</button>`;
}
function seed() {
  const teams = [
    [0,'A','19:00',10,10,2,[]],
    [0,'B','19:00',10,8,0,[0]],
    [0,'C','20:30',10,9,1,[]],
    [0,'D','20:30',10,6,0,[1,2]],
    [1,'A','19:30',20,18,5,[]],
    [1,'B','19:30',20,16,0,[1,2]],
    [2,'A','20:00',40,37,0,[3]]
  ].map(([raid,letter,time,cap,here,count,needs],id)=>{
    const seats = Array.from({length:cap},(_,i)=>{
      const need = needs[i-cap+needs.length];
      const role = need===undefined ? (i<cap/10-(needs.includes(1)?1:0)?'Tank':i<cap/10*3-(needs.includes(1)?1:0)-(needs.includes(2)||needs.includes(3)?1:0)?'Healer':'DPS') : guests[need][1];
      return {key:i, name:need===undefined?people[i]+' '+houses[id]:'',role,need,here:i<here};
    });
    const bench = Array.from({length:count},(_,i)=>({key:cap+i,name:['Fen','Lux','Rin','Tess','Orla'][i]+' '+houses[id],here:false,role:'DPS'}));
    return {raid,id,letter,time,cap,seats,bench,drafts:{}};
  });
  return {teams,layout:'standards',motion:false,sound:false,dense:false,solid:false,outreach:{'6-39-3':'Fri 18 · 18:42 · Onyxia A'},contacts:{3:'Fri 18 · 18:42 · Onyxia A'},page:'week',team:0};
}
const key='RaidRecall.study01.2026-12-16.v1';
function validTeam(t,i) {
  const source=state.teams[i];
  if(!t || ['id','letter','time','cap','raid'].some(k=>source[k]!==t[k]) ||
      !Array.isArray(t.seats)||!Array.isArray(t.bench)||t.seats.length!==source.cap||
      t.bench.length!==source.bench.length||!t.drafts||typeof t.drafts!=='object')return false;
  const all=[...source.seats,...source.bench], stored=[...t.seats,...t.bench];
  return new Set(stored.map(p=>p.key)).size===all.length && stored.every(p=>{
    const original=all[p.key];
    return Number.isInteger(p.key)&&original&&p.role===original.role&&p.need===original.need&&
      typeof p.here==='boolean'&&(p.name===original.name||
      (original.need!==undefined&&guests.some(g=>g[0]===p.name&&g[1]===p.role)));
  });
}
let state=seed(), saved=true, snapshot=null;
try {
  snapshot=localStorage.getItem(key);
  const prior=JSON.parse(snapshot);
  if (prior && prior.teams?.length===7 && prior.teams.every(validTeam)
      && prior.contacts && prior.teams[prior.team] && ['week','roster','recruit','bench','guests','repeat'].includes(prior.page)) {
    if(typeof prior.contacts==='object'&&(!prior.outreach||typeof prior.outreach==='object'))state={...state,...prior};
  }
} catch { saved=false; }
if(!['ledger','standards'].includes(state.layout))state.layout='standards';
const current=()=>state.teams[state.team];
const open=t=>t.seats.filter(slot=>!slot.name);
const here=t=>t.seats.filter(slot=>slot.here&&slot.name).length;
const title=t=>raids[t.raid]+' '+t.letter;
const timing=t=>dates[t.raid]+' · '+t.time;
const count=t=>t.cap-open(t).length;
const roleGlyph=r=>glyph(r==='Tank'?'tank':r==='Healer'||r==='Restoration Shaman'?'heal':'dps');
const pages={week:'Raid week',repeat:'Upcoming',roster:'Roster',recruit:'Recruitment',bench:'Bench',guests:'Trusted PUGs'};
let picked=null, pending=null, activeNeed=state.teams[state.team].activeNeed??null, timer, audio, lastFocus;
function persist(){
  try {
    if(outdated()) return;
    const data=JSON.stringify(state);
    localStorage.setItem(key,data);
    snapshot=data;
    saved=true;
  } catch { saved=false; }
}
function outdated(){
  if(!saved)return false;
  try{
    if(localStorage.getItem(key)===snapshot)return false;
  }catch {saved=false;return false;}
  // Never replay an intent against a different snapshot.
  pending=null;
  if(modal.open)modal.close();
  modal.innerHTML='<h2 id="question">Newer plan found</h2><p>Another tab changed the demo. Your last action was stopped. Reload the updated plan to continue.</p>'+button('refresh','','Reload plan','primary');
  modal.showModal();
  return true;
}
function clearNotice(){
  clearTimeout(timer);
  $('#status').textContent='';
}
function info(message){
  const el=$('#status');
  clearTimeout(timer);
  el.textContent=message;
  timer=setTimeout(()=>{el.textContent='';},3400);
}
function tone(){
  if (!state.sound || !window.AudioContext) return;
  try {
    audio ||= new AudioContext();
    const t=audio.currentTime;
    for(const [freq,delay] of [[440,0],[660,.09]]){
      const osc=audio.createOscillator(), gain=audio.createGain();
      osc.frequency.value=freq;
      gain.gain.setValueAtTime(.001,t+delay);
      gain.gain.linearRampToValueAtTime(.055,t+delay+.018);
      gain.gain.exponentialRampToValueAtTime(.001,t+delay+.38);
      osc.connect(gain).connect(audio.destination);
      osc.start(t+delay); osc.stop(t+delay+.4);
    }
  } catch { info('Sound preview unavailable.'); }
}
function seal(){return `<span class="seal" aria-hidden="true">${glyph('check')}</span>`;}
function summary(t) {
  const needs=open(t);
  return needs.length?needs.map(n=>n.role).join(' + '):'Full';
}
function teamRow(t) {
  const full=!open(t).length;
  return button('team',t.id,`<b>${t.letter}</b><span class="numbers">${count(t)}<small>/${t.cap}</small></span>
    <span class="teamdata"><span class="rowstate ${full?'good':'want'}">${full?seal():''}${summary(t)}</span>${t.raid===0?`<small>${t.time} · ${here(t)} present</small>`:''}</span><span class="chev">›</span>`,'teamrow',
    `aria-label="${title(t)}, ${count(t)} of ${t.cap}, ${summary(t)}, open roster"`);
}
function detail(teams) {
  if(teams.length===4)return '';
  const names=teams.map(t=>`<div><b>${t.letter}</b> ${t.time}<span>${here(t)} present · ${t.bench.length} bench</span></div>`).join('');
  const t=teams[0], vacancy=open(t)[0];
  const contacts=guests.filter((g,i)=>vacancy&&state.outreach[[t.id,vacancy.key,i].join('-')]);
  const label=contacts.length===1?contacts[0][0]:contacts.length+' contacts';
  const trail=teams.length===1?(vacancy?
    button('jump',t.id+'-'+open(t)[0].key,`<b>${label}</b> · Resume search ${glyph('arrow')}`,'follow'):
    `<span class="good">${seal()} Roster complete</span>`):'';
  return `<div class="railinfo">${names}${trail}</div>`;
}
function banner(raid) {
  const teams=state.teams.filter(t=>t.raid===raid);
  const needs=teams.reduce((n,t)=>n+open(t).length,0);
  const reserves=teams.reduce((n,t)=>n+t.bench.length,0);
  const cap=teams[0].cap;
  return `<article class="standard r${raid}">
    <header class="vista"><span class="date">${dates[raid]}</span><h2>${raids[raid]}</h2>
    <span class="sub">${teams.length} × ${cap} players</span></header>
    <div class="teams">${teams.map(teamRow).join('')}</div>
    ${detail(teams)}<div class="standardFoot"><small>${reserves} reserves</small>
    ${button('vacancy',raid,needs?`${needs} open ${needs===1?'seat':'seats'} ${glyph('arrow')}`:reserves?'Review bench':'Check attendance','textLink')}</div>
    <span class="jewel" aria-hidden="true"></span></article>`;
}
function ledger(){
  return `<div class="ledger"><div class="line columns"><span>Raid & team</span><span>Server time</span><span>Planned</span><span>Present</span><span>Bench</span><span>Open roles</span><span></span></div>
    ${state.teams.map(t=>button('team',t.id,`<span class="teamname r${t.raid}"><i></i>${title(t)}</span><span>${timing(t)}</span>
    <b>${count(t)}/${t.cap}</b><span>${here(t)} here</span><span>${t.bench.length} bench</span><span class="${open(t).length?'want':'good'}">${summary(t)}</span>${glyph('arrow')}`,'line')).join('')}</div>`;
}
function week(){
  const n=state.teams.reduce((sum,t)=>sum+open(t).length,0);
  return `<div class="headline"><div><div class="kicker">Dec 14 – 20 &nbsp; / &nbsp; Server time</div><h1>Raid week</h1></div>
    <p>3 raids <em>◆</em> 7 teams <em>◆</em> <strong>${n} open ${n===1?'seat':'seats'}</strong></p></div>
    ${state.layout==='standards'?`<div class="standards">${raids.map((_,i)=>banner(i)).join('')}</div>`:ledger()}
    <div class="actionbar"><span>${n?'Select a team to check attendance or arrange groups.':'All seven lineups are full. Attendance remains separate.'}</span>
    ${button('allNeeds','',n?'Review open seats '+glyph('arrow'):'Review rosters '+glyph('arrow'),'primary')}</div>`;
}
function switcher(){
  return `<div class="switcher">${raids.map((r,i)=>`<div class="switchgroup r${i}"><span class="teamname"><i></i>${r}</span>
    ${state.teams.filter(t=>t.raid===i).map(t=>button('switch',t.id,t.letter,'',`aria-label="${title(t)}" aria-pressed="${state.team===t.id}"`)).join('')}</div>`).join('')}</div>`;
}
function teamHead(t) {
  return `<div class="headline"><div><div class="kicker">Dec 14 – 20 &nbsp; / &nbsp; ${timing(t)} &nbsp; / &nbsp; Team ${t.letter}</div>
    <h1>${raids[t.raid]}</h1></div><div class="teamstats">
    <strong>${count(t)}/${t.cap} planned</strong><span>${here(t)} present</span><span>${t.bench.length} bench</span></div></div>`;
}
function seatLabel(s) {
  return `${roleGlyph(s.role)}<span>${esc(s.name||s.role)}</span>${s.here?glyph('check'):''}`;
}
function roster(t) {
  const n=open(t).length;
  const grouped=[];
  const next=t.seats.findIndex(s=>s.name&&!s.here);
  for(let i=0;i<t.cap;i+=5){
    grouped.push(`<section><h3>Group ${i/5+1}</h3>${t.seats.slice(i,i+5).map((s,j)=>
      button(s.name?'person':'need',s.name?i+j:s.key,seatLabel(s),'seat '+(!s.name?'empty':picked===i+j?'selected':''),s.name?
        `draggable="true" aria-label="${esc(s.name)}, ${s.role}, ${s.here?'present':'planned'}, details"`:`aria-label="Recruit ${s.role}"`)).join('')}</section>`);
  }
  return `<div class="context"><span>${picked===null?'Select a name to check in. Drag a name onto another to swap.':'Choose another name to exchange places in the plan.'}</span>
    <div class="choices">${next>=0&&picked===null?button('personNext',next,'Next check-in','textLink'):''}${picked!==null?button('cancelSwap','','Cancel swap','secondary'):n?button('tab','recruit',`Recruit · ${n} open`,'primary'):button('tab','bench','Review bench','secondary')}</div></div>
    <div class="groups">${grouped.join('')}</div><div class="actionbar"><span>${glyph('check')} Present &nbsp; · &nbsp; Unmarked names are planned only</span><span>Plan only · No live moves</span></div>`;
}

function recruit(t) {
  const needs=open(t), seat=needs.find(s=>s.key===activeNeed)||needs[0];
  if(!seat) {
    const filled=t.seats.filter(s=>s.need!==undefined);
    return `<div class="complete">${seal()}<h2>Roster full</h2><p>Recruitment closed for ${title(t)}.</p>
      ${filled.map(s=>button('reopen',s.key,'Reopen · '+s.role,'secondary')).join('')}
      ${button('tab','roster','Check attendance','primary')}</div>`;
  }
  activeNeed=seat.key;
  if(t.activeNeed!==activeNeed){ t.activeNeed=activeNeed;persist(); }
  const filled=t.seats.filter(s=>s.need!==undefined&&s.name);
  const matching=guests.map((g,i)=>[g,i]).filter(([g])=>g[1]===seat.role);
  return `<div class="context"><span>Open seats</span><div class="choices">${needs.map(s=>button('need',s.key,s.role,'secondary',`aria-pressed="${s.key===seat.key}"`)).join('')}</div></div>
    <div class="split">
      <section><div class="kicker">Saved search · Team ${t.letter}</div><h2>${seat.role}</h2>
        <p>${t.bench.filter(s=>s.role===seat.role).length} matching reserves · ${matching.length} trusted ${matching.length===1?'guest':'guests'}</p>
        <div class="quote">${esc(draft(t,seat))}</div>
        ${button('draft',seat.key,'Review announcement '+glyph('arrow'),'primary')}
        <p class="note">Draft only. Choose one destination on review.</p></section>
      <section><div class="kicker">Trusted PUGs · Private</div>
      ${matching.map(([g,i])=>`<div class="contact"><h3>${g[0]}</h3><span>${g[2]} · ${g[3]} · ${g[4]}</span>
        <p class="${state.contacts[i]?'want':''}">Last contacted · ${esc(state.contacts[i]||'No record')}</p><div class="choices">
        ${button('whisper',i,state.contacts[i]?'Review contact':'Preview whisper','secondary')}
        ${button('confirm',i,'Assign seat','textLink')}</div></div>`).join('')}</section>
    </div>${filled.map(s=>button('reopen',s.key,'Reopen · '+s.role,'secondary')).join('')}`;
}
function draft(t,s) {
  return t.drafts[s.key]??`${title(t)} · ${timing(t)} server time. Looking for 1 ${s.role}. Whisper for details.`;
}
function bench(t) {
  return `<div class="headline small"><h2>Bench rotation</h2><span>${count(t)+t.bench.length} sign-ups · ${t.cap} seats</span></div>
  ${!t.bench.length?`<div class="complete"><h3>No reserves for this team</h3>${button('switch',4,'View Hyjal A · 5 reserves','secondary')}</div>`:
  `<p>Priority goes to a matching role that sat out last time. The leader decides.</p>
  <div class="bench">${t.bench.map((s,i)=>`<div class="benchrow"><b>${esc(s.name)}</b><span>${s.role}</span><span>${s.key<t.cap?'Moved to bench':s.key===t.cap?'Sat out last run':s.key===t.cap+1?'Volunteered':'No recent rotation'}</span>
  ${button('rotate',i,s.key<t.cap?'Compare again':'Compare seats','secondary')}</div>`).join('')}</div>
  <div class="actionbar"><span>Preview only · No attendance credit for a plan change.</span>${button('tab','roster','View roster','textLink')}</div>`}`;
}
function directory(t) {
  return `<div class="headline small"><h2>Trusted PUGs</h2><span>Private · Previous appearances</span></div>
  <div class="bench">${guests.map(([name,role,klass,raid,date],i)=>{
    const matches=state.teams.filter(team=>open(team).some(s=>s.role===role));
    return `<div class="benchrow directory"><div><b>${name}</b><small>${role}</small></div><div>${raid}<small>${date} · Played</small></div>
      <div>Last contacted<small>${esc(state.contacts[i]||'No record')}</small></div>
      <div>${matches.map(team=>button('guestSeat',team.id+'-'+i,raids[team.raid].split(' ')[0]+' '+team.letter,'textLink')).join('')||'No matching need'}</div></div>`;
  }).join('')}</div><p class="note">Select a matching team to review its open seat. Previous participation does not imply availability.</p>`;
}
function render(focus='') {
  const t=current(), home=state.page==='week';
  document.body.className=[state.motion?'still':'',state.dense?'dense':'',state.solid?'solid':''].join(' ');
  for (const b of document.querySelectorAll('.lab [data-act=direction]')) b.setAttribute('aria-pressed',b.dataset.id===state.layout);
  app.innerHTML=`<div class="shell"><header class="brand">
    ${button('tab','week','<img src="horn.svg" width="62" height="62" alt=""><span>Raid Recall<small>Roster &amp; Recruitment</small></span>','wordmark','aria-label="Raid Recall home"')}
    <nav aria-label="Planner">${Object.entries(pages).map(([id,label])=>button('tab',id,label,'',id===state.page?'aria-current="page"':'')).join('')}</nav>
    ${button('settings','',glyph('gear'),'settings','aria-label="Display and sound" title="Display and sound"')}
    </header>
    <div class="body">${home?week():state.page==='repeat'?repeatView():state.page==='guests'?directory(t):switcher()+teamHead(t)+({roster,recruit,bench})[state.page](t)}</div></div>
    <footer><span>${saved?'Demo changes saved on this device':'Storage unavailable · Keep this tab open'}</span><span>Offline simulation · No messages or invites</span></footer>`;
  if(focus) $(focus)?.focus({preventScroll:true});
}
function go(page,id=state.team,need=null) {
  clearNotice();
  picked=null;
  state.team=id;
  state.page=page;
  activeNeed=need??current().activeNeed??null;
  persist();
  render('[data-act=tab][aria-current]');
  if(page==='roster') $('[data-act=personNext]')?.focus({preventScroll:true});
  if(!matchMedia('(min-width: 880px)').matches) app.scrollIntoView();
}
function ask(heading,body,label,fn) {
  lastFocus=document.activeElement;
  pending=fn;
  modal.innerHTML=`<div class="kicker">Raid Recall · Simulation</div><h2 id="question">${heading}</h2>${body}
    <div class="actions">${button('cancel','','Cancel','secondary','autofocus') }${button('accept','',label,'primary')}</div>`;
  modal.showModal();
}
function dismiss() {
  pending=null;
  if(modal.open) modal.close();
  lastFocus?.focus();
}
function swap(a,b) {
  const t=current(), s=t.seats;
  if(!s[a]?.name||!s[b]?.name||a===b) return;
  [s[a],s[b]]=[s[b],s[a]];
  picked=null;
  persist(); render(`[data-act=person][data-id="${b}"]`); info('Seats exchanged in the plan only.');
}
function person(i) {
  if(picked!==null) {
    if(picked!==i) swap(picked,i);
    else {picked=null;render();}
    return;
  }
  const t=current(),s=t.seats[i];
  ask(esc(s.name),`<p>${title(t)} · ${s.role} · ${s.here?'Present':'Planned'}</p>
    ${button('swap',i,'Swap with another seat','textLink')}`,s.here?'Clear check-in':'Mark present',()=>{
    s.here=!s.here; persist(); render(`[data-act=person][data-id="${i}"]`);
    info(s.here?'Marked present.':'Check-in cleared.');
  });
}
function showDraft(id) {
  const t=current(), s=open(t).find(x=>x.key===id);
  if(!s) return;
  ask('Review announcement',`<p>${title(t)} · ${s.role}</p><label>Example destination
    <select><option value="">Choose a channel</option><option>Looking for Group</option><option>Guild</option>
    <option>General — Stormwind City</option><option disabled>Guild Recruitment — unavailable</option></select></label>
    <label>Sample draft · Use fictional details only<textarea maxlength="220" rows="4">${esc(draft(t,s))}</textarea></label>
    <p class="note" id="delivery">No channel selected. Nothing will be posted.</p>`,'Save draft',()=>{
      const msg=$('dialog textarea').value.trim();
      if(msg) t.drafts[id]=msg;
      persist();render('[data-act=draft]');info(msg?'Draft saved. Nothing sent.':'Blank edit discarded. Original retained.');
    });
  $('dialog select').onchange=e=>$('#delivery').textContent=e.target.value?'Preview for '+e.target.value+' · Recheck the channel in game.':'No channel selected. Nothing will be posted.';
}
function btnGuest(i){
  const focus=$(`[data-act=whisper][data-id="${i}"]`);
  focus?.focus();
  focus?.closest('.contact').classList.add('linked');
}
function selectedSlot(i){
  return open(current()).find(s=>s.key===activeNeed&&guests[i]?.[1]===s.role);
}
function contact(i) {
  const t=current(),s=selectedSlot(i);
  if(!s)return;
  const token=[t.id,s.key,i].join('-');
  const own=state.outreach[token];
  const name=guests[i][0], last=state.contacts[i];
  ask(name,`<p>${title(t)} · ${s.role}</p><div class="quote">Hi ${name}! Can you join ${title(t)} on ${timing(t)} as ${s.role}?</div>
    <p class="want">${last?'Last contacted · '+esc(last)+'. Check for a reply first.':'No prior contact recorded.'}</p>
    ${own&&own!==last?'<p>This seat · '+esc(own)+'</p>':''}
    <p class="note">Private sample only. No whisper or invitation will be sent.</p>`,own?'Return to search':'Log mock contact',()=>{
    if(!state.outreach[token]&&selectedSlot(i)){
      state.outreach[token]=state.contacts[i]='Demo · '+new Date().toLocaleTimeString('en-GB',{hour:'2-digit',minute:'2-digit'})+' · '+title(t);
      persist();render(`[data-act=whisper][data-id="${i}"]`);info('Contact recorded for this demo only.');
    }
  });
}
function assign(i){
  const t=current(),s=selectedSlot(i);
  if(!s)return;
  const name=guests[i][0], conflict=state.teams.find(x=>x.raid===t.raid&&x.seats.some(v=>v.name===name));
  if(conflict){info('Already planned for '+title(conflict)+'. Check the other team.');return;}
  ask('Confirm '+name+'?',`<p>${title(t)} · ${s.role}</p><p>Close this search and clear its draft. This changes the plan only. Attendance stays separate.</p>`,'Confirm seat',()=>{
    if(!selectedSlot(i))return;
    s.name=name; s.here=false; delete t.drafts[s.key];
    go('recruit');
    if(!open(t).length) {
      if(!state.motion&&!matchMedia('(prefers-reduced-motion: reduce)').matches){
        const seal=$('.complete .seal');
        seal?.classList.add('stamp');
        const stop=()=>seal?.classList.remove('stamp');
        seal?.addEventListener('animationend',stop,{once:true});
        seal?.addEventListener('animationcancel',stop,{once:true});
      }
      tone();
    }
    info('Seat filled. No invitation sent.');
  });
}
function reopen(key) {
  const t=current(),s=t.seats.find(x=>x.key===key&&x.need!==undefined);
  if(!s?.name) return;
  ask('Reopen '+s.role+'?',`<p>Remove ${esc(s.name)} from ${title(t)} and clear this check-in. The private contact record stays.</p>`,'Reopen seat',()=>{
    s.name='';s.here=false;go('recruit',t.id,key);
  });
}
function rotate(i) {
  const t=current(),s=t.bench[i];
  const candidates=t.seats.map((p,id)=>[p,id]).filter(([p])=>p.role===s.role&&p.name&&!p.here&&p.need===undefined);
  if(!candidates.length){info('No unconfirmed '+s.role+' seat. Keep the current plan.');return;}
  ask('Rotate '+esc(s.name)+' in?',`<p>${title(t)} · ${s.role}</p>
    <label>Move an unchecked player to the bench<select>${candidates.map(([p,id])=>`<option value="${id}">${esc(p.name)}</option>`).join('')}</select></label>
    <p class="note">Plan only. Both players keep their attendance history.</p>`,'Swap in plan',()=>{
    const id=Number($('dialog select').value);
    [t.seats[id],t.bench[i]]=[s,t.seats[id]];
    persist();render(`[data-act=rotate][data-id="${i}"]`);info('Planned lineup changed. Attendance unchanged.');
  });
}

function options(){
  ask('Display & sound',Object.entries({dense:'Compact spacing',solid:'Opaque panels',motion:'Reduce motion',sound:'Chime when the last seat fills'}).map(([k,v])=>`<label class="toggle"><input type="checkbox" name="${k}" ${state[k]?'checked':''}>${v}</label>`).join('')+
   button('listen','','Preview chime','textLink')+'<p class="note">This browser demo has no game key binding.</p>','Apply',()=>{
    modal.querySelectorAll('input').forEach(el=>state[el.name]=el.checked);
    persist();render('[data-act=settings]');
  });
}
function needsList(raid){
  const list=state.teams.filter(t=>raid===null||t.raid===raid).flatMap(t=>open(t).map(s=>button('jump',t.id+'-'+s.key,`<span>${title(t)}</span><b>${s.role}</b>${glyph('arrow')}`,'option')));
  if(!list.length) {
    if(raid===null)return go('roster');
    const teams=state.teams.filter(t=>t.raid===raid);
    const team=teams.find(t=>t.bench.length);
    return team?go('bench',team.id):go('roster',teams[0].id);
  }
  ask('Open seats',list.join(''),'Back to week',()=>{});
  modal.querySelector('[data-act=cancel]').hidden=true;
  modal.querySelector('.option').focus();
}
const actions={
  weekPick:i=>{series().offset=i;go('repeat');},
  prepareWeek:i=>prepareWeek(i),pool:()=>editPool(),exception:()=>editPool(true),batch:()=>reviewBatch(),reminder:i=>reminder(i),
  direction:(_,id)=>{ state.layout=id;go('week'); },
  reset:()=>ask('Reset this study?','<p>Discard all demo drafts, attendance changes and display choices on this device.</p>','Reset demo',()=>{state=seed();go('week');}),
  tab:(_,id)=>go(id),
  team:i=>go('roster',i), switch:i=>go(state.page,i),
  vacancy:needsList, allNeeds:()=>needsList(null),
  jump:(_,id)=>{const [team,seat]=id.split('-').map(Number);dismiss();go('recruit',team,seat);},
  guestSeat:(_,id)=>{const [team,guest]=id.split('-').map(Number);go('recruit',team,open(state.teams[team]).find(s=>s.role===guests[guest][1]).key);btnGuest(guest);},
  need:i=>go('recruit',state.team,i),personNext:person,person,rotate,reopen,whisper:contact,confirm:assign,draft:showDraft,
  swap:i=>{dismiss();picked=i;render(`[data-act=person][data-id="${i}"]`);},
  cancelSwap:()=>{const i=picked;picked=null;render(`[data-act=person][data-id="${i}"]`);},
  cancel:dismiss,
  accept:()=>{const fn=pending;dismiss();fn?.();},
  listen:()=>{const s=state.sound;state.sound=true;tone();state.sound=s;},
  settings:options
};
document.addEventListener('click',e=>{
  const b=e.target.closest('button');
  if(!b||b.disabled||e.detail>1) return;
  const {act,id}=b.dataset;
  if(act==='refresh'){location.reload();return;}
  if(outdated())return;
  actions[act]?.(Number(id),id);
});
modal.oncancel=e=>{e.preventDefault();if(!outdated())dismiss();};
document.addEventListener('keydown',e=>{
  if(modal.open||e.key!=='Escape'||e.repeat||outdated())return;
  if(picked!==null) actions.cancelSwap();
  else if(state.page!=='week')go('week');
});
let drag=null;
app.ondragstart=e=>{
  const b=e.target.closest('[draggable]');
  if(!b)return;
  drag={team:state.team,seat:Number(b.dataset.id)};
  e.dataTransfer.setData('text/plain','seat');
};
app.ondragover=e=>{if(drag&&e.target.closest('[draggable]'))e.preventDefault();};
app.ondrop=e=>{
  const b=e.target.closest('[draggable]');
  if(!b||drag?.team!==state.team||outdated())return;
  e.preventDefault();swap(drag.seat,Number(b.dataset.id));drag=null;
};
app.ondragend=()=>{drag=null;};
document.addEventListener('DOMContentLoaded',()=>render(),{once:true});
