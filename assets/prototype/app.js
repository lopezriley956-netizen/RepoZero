'use strict';
const $ = (selector, root = document) => root.querySelector(selector);
const $$ = (selector, root = document) => [...root.querySelectorAll(selector)];
const {library, days, plans, completed, list, weightText, duration, restLeft} = Model;
let data = Model.read();
const pref = {theme:'light', lang:'zh', unit:'kg', scale:'100'};
const ui = {
  page:'home', panel:null, selected:null, record:null, planDetail:null, variants:{}, finishChoice:null,
  active:null, failNext:false, field:null, pad:false, search:'', confirmScene:null, savedScroll:0
};
let notifyTimeout;
let backFocus;
let tapStart;
let storageOK = Model.save(data);
const workout = () => data.session;
const local = (zh,en) => pref.lang === 'zh' ? zh : en;
const localized = pair => local(...pair);
const escape = string => String(string).replace(/[&<>"']/g, c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const exerciseName = id => local(library[id][0],library[id][1]);
const dayName = (day, version) => localized(days[day].name) + ' ' + version;
const nextName = track => dayName(track.next,track.variants[track.next]);
const nameOf = record => record.day ? dayName(record.day,record.version)
  : record.kind === 'repeat' ? local('重复上次','Repeat workout') : local('自由训练','Free workout');
const countText = count => local(count+' 组',count+(count === 1 ? ' set' : ' sets'));
const itemText = count => local(count+' 个动作',count+(count === 1 ? ' exercise' : ' exercises'));
const rowText = row => weightText(row,pref.unit) + ' ' + pref.unit + ' × ' + row.reps;
const pad2 = n => String(n).padStart(2,'0');
const timeText = seconds => [seconds >= 3600 ? pad2(Math.floor(seconds/3600)) : '',pad2(Math.floor(seconds/60)%60),pad2(seconds%60)].filter(Boolean).join(':');
const stamp = date => new Intl.DateTimeFormat(local('zh-CN','en-US'),{month:'short',day:'numeric',hour:'2-digit',minute:'2-digit',hour12:false}).format(new Date(date));
const button = (action, content, cls='', extra='') => `<button type="button" data-action="${action}" class="${cls}" ${extra}>${content}</button>`;
const titleAttr = text => `aria-label="${escape(text)}" title="${escape(text)}"`;
const iconButton = (action, shape, title, extra='', cls='icon-btn') => button(action,icon(shape),cls,titleAttr(title)+' '+extra);
const art = id => `<img class="art" src="art/${id}.svg" alt="">`;
const currentItem = id => workout()?.items.find(item=>item.id===id);
const rowById = id => workout() && list(workout()).find(row=>row.id===id);
const persist = () => { storageOK = Model.save(data); };
const announce = text => { $('#announce').textContent = text; };
const doneCount = () => countText(completed(workout()));
function toast(text) {
  announce(text);
  const el = $('#toast');
  el.textContent = text;
  el.hidden = false;
  clearTimeout(notifyTimeout);
  notifyTimeout = setTimeout(()=>{ el.hidden=true; },2400);
}
function segment(name, choices, selected, label) {
  return `<div role="group" aria-label="${label}" class="seg">${Object.entries(choices).map(([value,text])=>
    button(name,text,'',`data-value="${value}" aria-pressed="${selected===value}"`)).join('')}</div>`;
}

function toolbar(scaleId='scale') {
  return segment('theme',{light:icon('sun')+'浅色',dark:icon('moon')+'深色'},pref.theme,'外观')+
    segment('lang',{zh:'中文',en:'EN'},pref.lang,'界面语言')+
    segment('unit',{kg:'kg',lb:'lb'},pref.unit,'重量单位')+
    `<label class="size">Aa<select id="${scaleId}" aria-label="界面字号">${['100','150','200'].map(value=>
      `<option ${pref.scale===value?'selected':''} value="${value}">${value}%</option>`).join('')}</select>${icon('down')}</label>`;
}
function guide() {
  const scenes = [
    ['plan','计划训练','切换 A/B，临时替换同肌群动作。','stack'],
    ['fresh','首次训练','从加号开始，完成一组并回看历史。','plus'],
    ['recovery','中断恢复','找回两组记录，再试试删组和撤销。','history']
  ];
  return `<div class="guide-content" lang="zh-CN">
    <div class="guide-title"><h2>体验场景</h2>${iconButton('reset','reset','重置当前场景')}</div>
    <div class="scenes">${scenes.map(([id,name,detail,shape])=>button('scene',
      icon(shape)+'<span><b>'+name+'</b><small>'+detail+'</small></span><i></i>',
      'scene',`data-scene="${id}" aria-pressed="${data.scene===id}"`)).join('')}</div>
    <div class="simulation">
      <h3>异常模拟</h3>
      ${button('fail',icon('alert')+'下次勾选保存失败<i></i>','switch',`role="switch" aria-checked="${ui.failNext}"`)}
      ${button('interrupt',icon('interrupt')+'模拟训练中断'+icon('next'),'run-test',workout()?'':'disabled')}
    </div>
    <p class="privacy">${storageOK?'仅含模拟数据，刷新可在此标签页恢复。':'此环境未开放标签页存储，刷新会重置。'}<br>切换场景前会提示重置。</p>
  </div>`;
}
function renderControls() {
  $('#settings').innerHTML = '<div class="desktop-settings">'+toolbar()+'</div>'+
    button('tools',icon('tools')+'演示','mobile-tools');
  $('#guide').innerHTML = guide();
}
function pageHeading(title, action='', prior='') {
  return `<div class="page-top">${prior}<h1>${title}</h1>${action}</div>`;
}
function header() {
  const back = iconButton('back','back',local('返回','Back'));
  switch (ui.page) {
    case 'home': return pageHeading(local('训练','Train'),iconButton('new','plus',local('开始新训练','Start a workout'),'','icon-btn primary-icon'));
    case 'plans': return pageHeading(local('计划','Plans'));
    case 'me': return pageHeading(local('我的','Me'));
    case 'detail': return pageHeading(local('计划详情','Plan details'),'',back);
    case 'history': return pageHeading(local('训练详情','Workout details'),'',back);
    case 'summary': return pageHeading(local('训练总结','Summary'),button('home',local('完成','Done'),'text-button'));
    case 'work': return `<div class="session-head">
      ${iconButton('minimize','down',local('最小化训练','Minimize workout'))}
      <div><h1>${nameOf(workout())}</h1>
        ${button('duration',icon('clock')+'<b class="elapsed num">'+timeText(duration(workout()))+'</b>'+icon('edit'),'elapsed-button',titleAttr(local('修正训练时长','Adjust duration')))}
      </div>
      ${iconButton('options','more',local('训练选项','Workout options'))}
      ${button('finish',local('结束','Finish'),'end')}
    </div>`;
  }
}
function footer() {
  if (['work','summary'].includes(ui.page)) return '';
  const nav = [['home','train',local('训练','Train')],['plans','plans',local('计划','Plans')],['me','me',local('我的','Me')]];
  const tab = ({history:'me',detail:'plans'})[ui.page] || ui.page;
  const current = workout();
  const resume = current ? button('resume',icon('play')+
    `<span><b>${current.interrupted?local('恢复训练','Recover workout'):local('继续训练','Resume workout')}</b><small>${nameOf(current)} · ${doneCount()}</small></span>
    <strong class="elapsed num">${timeText(duration(current))}</strong>${icon('next')}`,'resume') : '';
  return resume+`<nav aria-label="${local('主导航','Main navigation')}">${nav.map(([id,shape,text])=>
    button('tab',icon(shape)+'<span>'+text+'</span>','tab',`data-tab="${id}" ${id===tab?'aria-current="page"':''}`)).join('')}</nav>`;
}
function home() {
  const plan = plans[data.plan];
  if (!plan) return `<div class="empty-home">
    <img src="../brand/purerep-brand.svg" alt="PureRep" width="72" height="72">
    <h2>${local('从一组开始','Start with one set')}</h2>
    <p>${local('还没有计划。点右上角的加号，或直接开始自由训练。','No plan yet. Tap the plus above or start a free workout.')}</p>
    ${button('free',icon('plus')+local('自由训练','Free workout'),'primary wide')}
    ${button('plans',local('浏览计划','Browse plans')+icon('arrow'),'text-button')}
  </div>`;
  const track = data.tracks[data.plan];
  return `<div class="plan-line">
    ${button('switch-plan',localized(plan.name)+icon('down'),'plan-choice',titleAttr(local('切换计划','Switch plan')))}
    ${button('versions','A/B'+icon('swap'),'ab',titleAttr(local('选择 A/B 版本','Choose A/B versions')))}
  </div>
  <div class="day-list ${plan.days.length===4?'four-day':''}">${plan.days.map(day=>{
    const spec = days[day];
    const version = ui.variants[day] || track.variants[day];
    const next = day===track.next && version===track.variants[day];
    return button('start',`<span class="day-main">
      <span class="day-title"><strong>${localized(spec.name)}</strong><b>${version}</b></span>
      <span class="muscles">${localized(spec.muscles)}</span>
      ${next ? '<em>'+icon('play')+local('下一次','Up next')+'</em>' :
        version!==track.variants[day] ? '<em>'+local('手动选择','Manual')+'</em>' : ''}
      </span>${art(spec.art)}${icon('next')}`,'day'+(next?' next-day':''),`data-day="${day}" data-version="${version}"`);
  }).join('')}</div>
  ${ui.variants[track.next] && ui.variants[track.next]!==track.variants[track.next] ?
    '<p class="note">'+local('原计划为 ','Scheduled: ')+nextName(track)+local('，结束时选择是否调整。','. Choose how to update the plan at the end.')+'</p>':''}`;
}
function planCards() {
  return Object.entries(plans).map(([id,plan])=>{
    const active = data.plan===id;
    return button('detail',`<span class="plan-logo">${icon('stack')}</span>
      <span class="flex"><b>${localized(plan.name)}</b><small>${active?local('当前计划','Active plan'):local('内置计划','Built-in')} · ${local('下一次 ','Up next ')}${nextName(data.tracks[id])}</small></span>
      ${icon('next')}`,'panel list-button'+(active?' active-plan':''),`data-plan="${id}"`);
  }).join('');
}
function planDetails() {
  const plan = plans[ui.planDetail];
  const versions = ui.detailVersions || {};
  return `<h2 class="subheading">${localized(plan.name)}</h2>
    ${plan.days.map(day=>{
      const spec = days[day];
      const version = versions[day] || data.tracks[ui.planDetail].variants[day];
      return `<section class="panel template" data-plan-day="${day}">
        <div class="apart"><h3>${localized(spec.name)}</h3>${segment('detail-version',{A:'A',B:'B'},version,localized(spec.name))}</div>
        ${spec[version].map(id=>'<div class="apart template-row"><b>'+exerciseName(id)+'</b><small>'+countText(3)+' × '+library[id][7]+'</small></div>').join('')}
      </section>`;
    }).join('')}
    ${button('use-plan',data.plan===ui.planDetail? local('回到训练','Back to training'):local('使用此计划','Use this plan'),'primary wide',`data-plan="${ui.planDetail}"`)}`;
}
function me() {
  return `<div class="apart subheading"><h2>${local('训练历史','History')}</h2><small>${local(data.history.length+' 次',data.history.length+' total')}</small></div>`+
    (data.history.length ? data.history.map(record=>button('history',
      `<span class="flex"><small>${stamp(record.start)}</small><b>${nameOf(record)}</b>
        <span class="stats">${timeText(record.seconds)} · ${itemText(record.items.length)} · ${countText(completed(record))}</span></span>${icon('next')}`,
      'panel list-button history-card',`data-record="${record.id}"`)).join('') :
    `<div class="empty">${icon('history')}<h3>${local('还没有训练记录','No workouts yet')}</h3>
      <p>${local('结束训练后，已完成的组会显示在这里。','Your completed sets will appear here after a workout.')}</p>
      ${button('home',local('去训练','Go to training'),'primary')}</div>`);
}
function summary() {
  const record = data.history.find(item=>item.id===ui.record);
  const celebration = ui.page==='summary';
  return `<div class="summary">
    ${celebration ? '<span class="medal">'+icon('check')+'</span>':''}
    <h2>${nameOf(record)}${celebration ? local(' · 已完成',' · Complete'):''}</h2><p>${stamp(record.start)}</p>
    <div class="totals">
      <span><b class="num">${timeText(record.seconds)}</b>${local('时长','Time')}</span>
      <span><b class="num">${record.items.length}</b>${local('动作','Exercises')}</span>
      <span><b class="num">${completed(record)}</b>${local('完成组数','Sets')}</span>
    </div></div>
    ${record.after && celebration ? '<p class="info-line">'+icon('stack')+local('下一次 ','Up next ')+nextName(record.after)+'</p>':''}
    ${record.items.map(item=>`<section class="panel logged"><h3>${exerciseName(item.ex)}</h3>
      ${item.sets.map((row,i)=>`<div class="apart"><span>${local('第 '+(i+1)+' 组','Set '+(i+1))}</span><b class="num">${escape(rowText(row))}</b>${icon('check')}</div>`).join('')}</section>`).join('')}
    ${celebration ? button('me',local('查看训练历史','View history')+icon('arrow'),'primary wide')
      : button('repeat',local('重复这次训练','Repeat workout'),'primary wide',`data-record="${record.id}"`)}`;
}

function noteFor(row) {
  if (!Model.validWeight(row.weight)) return local('请输入非负重量','Enter a non-negative weight');
  if (!Model.validReps(row.reps)) return local('次数需为正整数','Enter a positive whole rep count');
  return ({
    failed:local('未保存，输入已保留','Not saved. Your entries are intact.'),
    saving:local('保存中…','Saving…'), edited:local('已修改，待勾选','Edited, not checked')
  })[row.status] || '';
}
function rowMarkup(row,i) {
  const checked = row.status==='done';
  const busy = row.status==='saving';
  const failed = row.status==='failed';
  const label = local('第 '+(i+1)+' 组','Set '+(i+1));
  const checkText = checked ? local('修改','Edit ') : failed ? local('重试','Retry ') : local('完成','Complete ');
  const input = field => {
    const weight = field==='weight';
    const text = weight ? local('重量','Weight')+' ('+pref.unit+')' : local('次数','Reps');
    const value = weight ? weightText(row,pref.unit) : row.reps;
    const invalid = !(weight?Model.validWeight(row.weight):Model.validReps(row.reps));
    return `<label class="input-box"><span>${text}</span>
      <input type="text" autocomplete="off" data-field="${field}" value="${escape(value)}"
        inputmode="none" aria-label="${label} ${text}" aria-invalid="${invalid}" aria-describedby="feedback-${row.id}"
        ${busy||checked?'readonly':''}></label>`;
  };
  return `<div class="training-row" data-status="${row.status}" data-row="${row.id}">
    <div class="columns">
      ${button('row-options','<span class="num">'+(i+1)+'</span>'+icon('down'),'row-options',titleAttr(label+local('选项',' options'))+(busy?' disabled':''))}
      <span class="previous num" data-before="${local('上次 ','Previous ')}">${row.previous?escape(rowText(row.previous)):'—'}</span>
      ${input('weight')}${input('reps')}
      ${button('check-set','<span>'+(checked?icon('check'):busy?icon('clock'):failed?icon('reset'):'')+'</span>',
        'check-set',titleAttr(checkText+label)+` aria-pressed="${checked}" ${busy||!Model.valid(row)?'disabled':''}`)}
    </div>
    <div id="feedback-${row.id}" class="row-message" role="status">${noteFor(row)}${failed ? button('retry',local('重试','Retry'),'text-button') : ''}</div>
  </div>`;
}
function itemMarkup(item) {
  const id = item.ex;
  const rest = item.rest ? timeText(item.rest) : local('关闭','Off');
  const done = item.sets.filter(row=>row.status==='done').length;
  const prefill = item.sets.some(row=>row.status==='prefill');
  return `<section class="panel exercise" data-item="${item.id}">
    <div class="apart exercise-heading">
      <h2>${exerciseName(id)}</h2>${iconButton('item-options','more',exerciseName(id)+local('选项',' options'))}
    </div>
    ${item.replaced ? '<p class="replacement">'+icon('swap')+local('仅本次替换了','Replaced for this session only · ')+exerciseName(item.replaced)+'</p>':''}
    <div class="apart item-tools">
      ${button('rest-options',icon('clock')+local('休息 ','Rest ')+rest,'rest-option')}
      <small>${done+' / '+countText(item.sets.length)}</small>
    </div>
    <div class="columns labels" aria-hidden="true"><span>${local('组','Set')}</span><span>${local('上次','Previous')}</span>
      <span>${local('重量','Weight')} (${pref.unit})</span><span>${local('次数','Reps')}</span><span>${icon('check')}</span></div>
    ${item.sets.map(rowMarkup).join('')}
    <div class="apart exercise-bottom"><small>${prefill? local('预填未计入完成','Prefills are unchecked'):''}</small>
      ${button('add-set',icon('plus')+local('加一组','Add set'),'text-button')}</div>
  </section>`;
}
function sessionMarkup() {
  const current = workout();
  const custom = current.custom ? `<p class="info-line">${icon('swap')}${local('原定 ','Scheduled: ')+nextName(data.tracks[current.plan])+local('，结束时选择是否调整进度。','. Choose whether to update at the end.')}</p>` : '';
  return custom + (current.items.length ? current.items.map(itemMarkup).join('') :
    '<div class="empty">'+icon('train')+'<h2>'+local('选择第一个动作','Add your first exercise')+'</h2><p>'+
    local('选好动作后，按本次表现修改重量和次数。','Choose an exercise, then adjust weight and reps.')+'</p></div>')+
    button('add-exercise',icon('plus')+local('添加动作','Add exercise'),'primary wide');
}
function utility() {
  const current = workout();
  $('#utilities').innerHTML = current?.undo.length && ui.page==='work' ?
    `<div class="undo-bar"><span>${local('已删除第 '+(current.undo.at(-1).pos+1)+' 组','Removed set '+(current.undo.at(-1).pos+1))}</span>
      ${button('undo',icon('undo')+local('撤销','Undo'),'text-button')}</div>` : '';
}
function restMarkup() {
  const rest = workout()?.rest;
  const host = $('#rest');
  if (!rest || ui.page!=='work') { host.innerHTML=''; return; }
  const left = restLeft(rest);
  const paused = rest.paused;
  if (left===0) {
    host.innerHTML = `<div class="apart timer finished"><b>${local('休息结束','Rest complete')}</b>${button('skip',local('知道了','Done'),'text-button')}</div>`;
    return;
  }
  host.innerHTML = `<div class="timer">
    <div class="timer-time">
      <small>${paused?local('已暂停','Paused'):local('组间休息','Rest')}</small>
      <b class="num" id="clock" role="timer">${timeText(left)}</b>
    </div>
    <div class="timer-buttons">
      ${button('less','−15','',titleAttr(local('减少 15 秒','Subtract 15 seconds')))}
      ${button('more','+15','',titleAttr(local('增加 15 秒','Add 15 seconds')))}
      ${iconButton('pause',paused?'play':'pause',paused?local('继续休息','Resume rest'):local('暂停休息','Pause rest'),'','primary')}
      ${iconButton('skip','skip',local('跳过休息','Skip rest'))}
    </div>
  </div>`;
}
function tick() {
  const current = workout();
  if (!current) return;
  const elapsed = timeText(duration(current));
  for (const el of $$('.elapsed')) if (el.textContent!==elapsed) el.textContent=elapsed;
  if (!current.rest || current.rest.paused || !$('#clock')) return;
  const left = restLeft(current.rest);
  if (left) $('#clock').textContent = timeText(left);
  else {
    restMarkup();
    announce(local('休息结束','Rest complete'));
  }
}
function changeRest(action) {
  const rest = workout()?.rest;
  if (!rest) return;
  const left = restLeft(rest);
  if (action==='skip') workout().rest=null;
  else if (action==='pause') {
    rest.paused = !rest.paused;
    if (rest.paused) rest.left=left;
    else rest.until=Date.now()+left*1000;
  } else {
    const updated = Math.min(5999,Math.max(0,left+(action==='less'?-15:15)));
    rest.left=updated;
    rest.until=Date.now()+updated*1000;
  }
  persist();
  restMarkup();
  revealField();
}
function render(keepScroll=true) {
  const y = keepScroll ? $('#content').scrollTop : 0;
  document.body.dataset.scale=pref.scale;
  $('#device').dataset.theme=pref.theme;
  $('#device').lang=local('zh-CN','en');
  $('#device').dataset.page=ui.page;
  $('#app-head').innerHTML=header();
  const pages = {home, plans:planCards, me, detail:planDetails, history:summary, summary, work:sessionMarkup};
  $('#content').innerHTML=pages[ui.page]();
  $('#bottom').innerHTML=footer();
  renderControls();
  utility();
  restMarkup();
  drawPad();
  $('#content').scrollTop=y;
  if (!keepScroll) $('#content').focus({preventScroll:true});
}
function go(page, scroll=0) {
  dismiss();
  hidePad();
  $('#toast').hidden=true;
  ui.page=page;
  persist();
  render(false);
  $('#content').scrollTop=scroll;
  announce($('h1').textContent);
}
function choosePlan(id) {
  if (workout() && id!==data.plan) return showPanel('already');
  data.plan=id;
  ui.variants={};
  go('home');
}
function begin(kind, day, version, record) {
  if (workout()) return showPanel('already');
  if (kind==='repeat' && !record) return;
  Model.makeSession(data,kind,day,version,record);
  ui.variants={};
  ui.savedScroll=0;
  go('work');
}
function minimize(interrupted=false) {
  if (!workout()) return;
  if (ui.page==='work') ui.savedScroll=$('#content').scrollTop;
  if (interrupted) {
    // 取可序列化快照并断开旧回调，复现刷新时的恢复状态。
    data=Model.restore(structuredClone(data));
    ui.failNext=false;
    ui.savedScroll=0;
  }
  go('home');
  toast(interrupted?local('已模拟中断，可恢复训练','Simulated interruption. Recover below.'):local('已最小化，训练仍在计时','Minimized. Time keeps running.'));
}
function resume() {
  if (!workout()) return;
  workout().interrupted=false;
  go('work',ui.savedScroll);
  const failed = $('[data-status="failed"]');
  if (failed) failed.scrollIntoView({block:'center'});
}

function exerciseOptions(replacing) {
  const original = replacing && currentItem(ui.selected).ex;
  const entries = Object.entries(library).filter(([id,info])=>
    (!original || (id!==original && info[2]===library[original][2])) &&
    info.slice(0,6).join(' ').toLowerCase().includes(ui.search.trim().toLowerCase()));
  return entries.map(([id,info])=>button('pick',art(info[9])+
    `<span class="flex"><b>${exerciseName(id)}</b><small>${local(info[2],info[3])} · ${local(info[4],info[5])}</small></span>${icon('plus')}`,
    'list-button pick',`data-ex="${id}"`)).join('') || '<p class="note">'+local('没有匹配动作，试试其他名称。','No matches. Try another name.')+'</p>';
}
function finishPanel() {
  const current = workout();
  const rows = list(current);
  const count = completed(current);
  const unconfirmed = rows.some(row=>['failed','saving'].includes(row.status));
  const title = local('结束训练','Finish workout');
  const back = button('dismiss',local('返回训练','Back to workout'),'primary wide');
  if (unconfirmed) return [title,'<p>'+local('有组尚未保存，请返回重试或删除该组。','Some sets are unsaved. Retry or remove them first.')+'</p>'+button('find-failed',local('查看未保存的组','Show unsaved set'),'primary wide')];
  if (!count) return [title,'<p>'+local('还没有完成组。勾选一组后可结束并保存，也可以取消本次训练。','Check at least one set before finishing, or discard this workout.')+'</p>'+back+button('cancel',local('取消训练','Discard workout'),'danger-link wide')];
  let body = '<p>'+local('将记录 '+count+' 组。','Saving '+countText(count)+'. ')+
    (rows.length>count?local('未勾选的 '+(rows.length-count)+' 组不会写入历史。',countText(rows.length-count)+' unchecked will be excluded.'):'')+'</p>';
  if (current.custom) {
    const original=data.tracks[current.plan];
    const updated=Model.advance(data,current);
    body+='<h3>'+local('要调整计划进度吗？','Update your plan?')+'</h3>'+
      `<p>${local('原定 ','Scheduled ')}${nextName(original)} · ${local('本次 ','Trained ')}${nameOf(current)}</p>`;
    const same = original.next===updated.next && original.variants[current.day]===updated.variants[current.day];
    if (same) body+='<p class="info-line">'+local('本次正好接回原计划，两种选择的后续顺序相同。','Both options lead to the same rotation this time.')+'</p>';
    for (const [value,track,label] of [['keep',original,local('保留原进度','Keep original order')],['advance',updated,local('按本次调整','Follow this workout')]]) {
      const desc=(value==='keep'?local('按原安排，','As scheduled · '):local('从本次顺延，','From today’s session · '))+
        local('下次 ','next ')+nextName(track)+(track.next===current.day?'':local('。下次练',' · Next ')+localized(days[current.day].name)+local('用 ',' session uses ')+track.variants[current.day]);
      body+=button('choice',`<span><b>${label}</b><small>${desc}</small></span><i>${ui.finishChoice===value?icon('check'):''}</i>`,
        'choice',`data-value="${value}" aria-pressed="${ui.finishChoice===value}"`);
    }
  } else if (current.plan) body+='<p class="info-line">'+icon('stack')+local('下一次 ','Up next ')+nextName(Model.advance(data,current))+'</p>';
  return [title,body + button('confirm-finish',local('保存并结束','Save and finish'),'primary wide',current.custom&&!ui.finishChoice?'disabled':'')+
    button('dismiss',local('继续训练','Keep training'),'text-button wide')];
}
function panelView(name) {
  const item = currentItem(ui.selected);
  const close = button('dismiss',local('返回','Back'),'text-button wide');
  const option = (id,shape,label,note='',extra='') => button(id,icon(shape)+
    '<span class="flex"><b>'+label+'</b>'+(note?'<small>'+note+'</small>':'')+'</span>'+icon('next'),'list-button',extra);
  switch (name) {
    case 'tools': return ['演示设置','<div class="tool-options" lang="zh-CN">'+toolbar('mobile-scale')+'</div>'+guide()];
    case 'reset': return ['重置演示数据？','<p>本标签页的模拟历史和未结束训练会被新场景替换。</p>'+button('confirm-reset','重置并载入','primary wide')+button('dismiss','返回','text-button wide')];
    case 'new': return [local('开始训练','Start training'),
      option('free','plus',local('自由训练','Free workout'),local('自主选择动作','Choose your exercises'))+
      option('repeat','history',local('重复上次训练','Repeat last workout'),
        data.history.length?nameOf(data.history[0])+' · '+stamp(data.history[0].start):local('还没有训练记录','No history yet'),data.history.length?'':'disabled')];
    case 'already': return [local('还有训练未结束','Workout in progress'),
      '<p>'+nameOf(workout())+' · '+doneCount()+'</p>'+button('resume',workout().interrupted?local('恢复训练','Recover workout'):local('继续训练','Resume workout'),'primary wide')+close];
    case 'switch-plan': return [local('切换计划','Switch plan'),
      Object.entries(plans).map(([id,plan])=>option('use-plan',id===data.plan?'check':'stack',localized(plan.name),
        local('下一次 ','Up next ')+nextName(data.tracks[id]),`data-plan="${id}"`)).join('')+
        option('no-plan','close',local('暂不使用计划','Train without a plan'),local('保留各计划的进度','Progress is preserved'))];
    case 'versions': return [local('选择训练版本','Choose a version'),
      '<p>'+local('手选版本只影响本次，结束时决定是否调整计划。','Choose whether to update the plan when you finish.')+'</p>'+
      plans[data.plan].days.map(day=>{
        const selected=ui.variants[day]||data.tracks[data.plan].variants[day];
        return `<div class="version" data-day-id="${day}"><div class="apart"><b>${localized(days[day].name)}</b>
          ${segment('version',{A:'A',B:'B'},selected,localized(days[day].name))}</div>
          <small>${days[day][selected].map(exerciseName).join(' · ')}</small></div>`;
      }).join('')+button('dismiss',local('完成','Done'),'primary wide')];
    case 'options': return [local('训练选项','Workout options'),
      option('minimize','down',local('最小化训练','Minimize workout'),local('训练保持计时，可随时继续','Keep time running and resume later'))+
      option('duration','clock',local('修正训练时长','Adjust duration'))+
      button('cancel',icon('bin')+local('取消训练','Discard workout'),'danger-link wide')];
    case 'duration': return [local('修正训练时长','Adjust duration'),
      '<p>'+local('调整已训练的时间，休息倒计时保持不变。','Rest time stays unchanged.')+'</p>'+
      `<label class="duration-field">${local('已练分钟数','Elapsed minutes')}<input type="number" id="minutes" step="1" min="0" max="1439" value="${Math.floor(duration(workout())/60)}"></label>
      <div id="duration-error" class="danger-link" role="status"></div>`+button('set-duration',local('确认修改','Apply'),'primary wide')];
    case 'cancel': return [local('取消这次训练？','Discard this workout?'),
      '<p>'+local('本次已完成 '+doneCount()+'。取消后将丢弃本次记录，计划进度不变。','This will discard '+doneCount()+' without changing plan progress.')+'</p>'+
      button('dismiss',local('继续训练','Keep training'),'primary wide')+
      button('confirm-cancel',local('确认丢弃','Discard workout'),'danger-link wide')];
    case 'finish': return finishPanel();
    case 'add': case 'replace': {
      const replace=name==='replace';
      return [replace?local('仅本次替换','Replace for today'):local('添加动作','Add exercise'),
        (replace?'<p>'+local('同肌群替换，原计划保留','Same muscle group. The template keeps ')+exerciseName(item.ex)+local('。','.')+'</p>':'')+
        '<label class="search">'+icon('search')+`<input id="search" autocomplete="off" value="${escape(ui.search)}" placeholder="${local('搜索动作、肌群或器械','Search exercises, muscles or equipment')}" aria-label="${local('搜索动作','Search exercises')}"></label>`+
        '<div id="results">'+exerciseOptions(replace)+'</div>'];
    }
    case 'item': {
      const lock = item.sets.some(row=>row.status!=='prefill') || workout().undo.some(step=>step.item===item.id);
      return [exerciseName(item.ex),option('replace','swap',local('仅本次替换','Replace for today'),
        lock?local('已编辑或删除过组，保留原动作。可另加动作。','Sets changed. Add an exercise instead.'):local('同肌群动作，计划不变','Same muscle group, plan unchanged'),lock?'disabled':'')+
        option('rest-options','clock',local('组间休息','Rest between sets'),item.rest?timeText(item.rest):local('关闭','Off'))+
        option('add-exercise','plus',local('添加其他动作','Add another exercise'))];
    }
    case 'rest': return [local('组间休息','Rest between sets'),
      '<p>'+exerciseName(item.ex)+local('，下次勾选时生效。',' · Applies from the next set.')+'</p>'+
      [0,60,75,90,120,180].map(seconds=>button('set-rest',
        (seconds?timeText(seconds):local('关闭','Off'))+(seconds===item.rest?icon('check'):''),
        'list-button',`data-value="${seconds}" aria-pressed="${seconds===item.rest}"`)).join('')];
    case 'row': return [local('组操作','Set options'),
      '<p>'+exerciseName(item.ex)+' · '+escape(rowText(rowById(ui.active)))+'</p>'+
      button('delete',icon('bin')+local('删除这组','Delete set'),'danger-link wide')+close];
    case 'edit': return [local('修改已完成组？','Edit completed set?'),
      '<p>'+local('这组会恢复为待勾选，修改后请重新勾选。','Check the set again after editing it.')+'</p>'+
      button('uncheck',local('重新编辑','Edit set'),'primary wide')+close];
  }
}
function showPanel(name, keepScroll=false) {
  if (!ui.panel) backFocus=document.activeElement;
  const previousY=keepScroll ? $('.sheet-body')?.scrollTop || 0 : 0;
  hidePad();
  ui.panel=name;
  const [title,body]=panelView(name);
  const layer=$('#layer');
  layer.hidden=false;
  $('.device-inner').inert=true;
  layer.innerHTML=`<section class="sheet" role="dialog" aria-modal="true" aria-labelledby="sheet-title" data-panel="${name}">
    <div class="sheet-top"><h2 id="sheet-title">${title}</h2>
      ${iconButton('dismiss','close',local('关闭','Close'))}</div>
    <div class="sheet-body">${body}</div>
  </section>`;
  $('.sheet-body').scrollTop=previousY;
  $('.sheet-top button').focus({preventScroll:true});
}
function dismiss() {
  if (!ui.panel) return;
  ui.panel=null;
  $('#layer').hidden=true;
  $('#layer').innerHTML='';
  $('.device-inner').inert=false;
  if (backFocus?.isConnected) backFocus.focus({preventScroll:true});
  backFocus=null;
}

function fieldNode() {
  return ui.field && $(`[data-row="${ui.field.id}"] [data-field="${ui.field.field}"]`);
}
function revealField() {
  const field=fieldNode();
  if (!field || !ui.pad) return;
  const root=$('#content');
  const box=field.closest('.training-row').getBoundingClientRect();
  const rect=root.getBoundingClientRect();
  const target=box.height<rect.height-12?box:field.getBoundingClientRect();
  if (target.bottom>rect.bottom-6 || target.top<rect.top+6)
    root.scrollTop+=target.top-rect.top-(rect.height-target.height)/2;
}
function hidePad() {
  ui.pad=false;
  ui.field=null;
  $('#keypad').hidden=true;
  $('#keypad').innerHTML='';
  $('#device').classList.remove('has-pad');
  if (document.activeElement?.matches('[data-field]')) document.activeElement.blur();
}
function drawPad() {
  if (!ui.pad || !fieldNode()) return hidePad();
  const pad=$('#keypad');
  const isWeight=ui.field.field==='weight';
  pad.hidden=false;
  $('#device').classList.add('has-pad');
  pad.innerHTML=`<div class="key-tools">
     <b>${isWeight?local('重量','Weight')+' · '+pref.unit:local('次数','Reps')}</b>
     ${button('decrease',isWeight?'−2.5':'−1')}${button('increase',isWeight?'+2.5':'+1')}
     ${button('hide-pad',local('收起','Hide')+icon('down'),'text-button')}
    </div>
    <div class="number-grid">${['1','2','3','4','5','6','7','8','9','.','0','erase'].map(value=>
      button('digit',value==='erase'?icon('erase'):value,'num',
        `data-value="${value}" ${value==='.'&&!isWeight?'disabled':''} ${value==='erase'?titleAttr(local('退格','Backspace')):''}`)).join('')}</div>`;
  requestAnimationFrame(revealField);
}
function changeInput(field) {
  const root=field.closest('.training-row');
  const row=rowById(root.dataset.row);
  if (!row || field.readOnly) return;
  row[field.dataset.field]=field.value;
  if (field.dataset.field==='weight') row.unit=pref.unit;
  row.status='edited';
  root.dataset.status='edited';
  $('.check-set',root).disabled=!Model.valid(row);
  $('.check-set',root).innerHTML='<span></span>';
  const number=$('.row-options span',root).textContent;
  const label=local('完成第 '+number+' 组','Complete Set '+number);
  $('.check-set',root).setAttribute('aria-label',label);
  $('.check-set',root).title=label;
  field.setAttribute('aria-invalid',String(field.dataset.field==='weight'?!Model.validWeight(field.value):!Model.validReps(field.value)));
  $('.row-message',root).textContent=noteFor(row);
  const panel=root.closest('.exercise');
  if (!$('[data-status="prefill"]',panel)) $('.exercise-bottom small',panel).textContent='';
  persist();
  revealField();
}
function enterNumber(action,value) {
  const field=fieldNode();
  if (!field || field.readOnly) return;
  let text=field.value;
  if (action==='digit') {
    const start=field.selectionStart;
    const end=field.selectionEnd;
    const from=value==='erase' && start===end ? Math.max(0,start-1):start;
    field.setRangeText(value==='erase'?'':value,from,end,'end');
  } else {
    const step=field.dataset.field==='weight'?2.5:1;
    const original=Number(text.replace(',','.')) || 0;
    field.value=String(Math.max(0,Number((original+(action==='decrease'?-step:step)).toFixed(4))));
  }
  field.focus({preventScroll:true});
  changeInput(field);
}
function syncItem(item) {
  const el=$(`[data-item="${item.id}"]`);
  if (!el) return;
  const focused=fieldNode();
  const selection=focused && [focused.selectionStart,focused.selectionEnd];
  const active=focused && document.activeElement===focused;
  const y=$('#content').scrollTop;
  el.outerHTML=itemMarkup(item);
  $('#content').scrollTop=y;
  if (focused && !focused.isConnected && fieldNode()) {
    if (active) fieldNode().focus({preventScroll:true});
    fieldNode().setSelectionRange(...selection);
  }
  revealField();
}
function mark(item,row) {
  if (!row || row.status==='saving' || !Model.valid(row)) return;
  if (row.status==='done') return showPanel('edit');
  const current=workout();
  const fail=ui.failNext;
  ui.failNext=false;
  hidePad();
  row.status='saving';
  persist();
  syncItem(item);
  renderControls();
  // 异步完成只更新同一场训练里的同一组。中断恢复后的旧响应不会污染新快照。
  setTimeout(()=>{
    if (current!==workout() || !item.sets.includes(row) || row.status!=='saving') return;
    row.status=fail?'failed':'done';
    if (!fail) Model.rest(current,item,row);
    persist();
    if (ui.page==='work') {
      syncItem(item);
      restMarkup();
      if (ui.panel==='finish') showPanel('finish',true);
      if (fail && !ui.pad && !ui.panel) $(`[data-row="${row.id}"]`)?.scrollIntoView({block:'nearest'});
      revealField();
    } else $('#bottom').innerHTML=footer();
    announce(fail?local('未保存，请重试','Not saved. Retry.'):local('已完成 ','Completed ')+doneCount());
  },520);
}
function removeSet(item,id) {
  const pos=item.sets.findIndex(row=>row.id===id);
  if (pos<0 || item.sets[pos].status==='saving') return;
  hidePad();
  const [row]=item.sets.splice(pos,1);
  workout().undo.push({item:item.id,row,pos});
  if (workout().rest?.row===row.id) workout().rest=null;
  dismiss();
  persist();
  syncItem(item);
  utility();
  restMarkup();
  announce(local('已删组，可撤销','Set removed. Undo available.'));
}
function undo() {
  const change=workout().undo.pop();
  if (!change) return;
  const item=currentItem(change.item);
  item.sets.splice(change.pos,0,change.row);
  persist();
  hidePad();
  syncItem(item);
  utility();
  $(`[data-row="${change.row.id}"]`).scrollIntoView({block:'nearest'});
  announce(local('已恢复原组','Set restored'));
}
function resetScene() {
  data=Model.example(ui.confirmScene);
  ui.variants={};
  ui.failNext=false;
  ui.savedScroll=0;
  go('home');
}
function applyPreference(action,value) {
  const panel=ui.panel;
  const y=$('.sheet-body')?.scrollTop;
  pref[action]=value;
  render();
  if (panel) {
    showPanel(panel);
    $('.sheet-body').scrollTop=y;
  }
  revealField();
}

document.addEventListener('click',event=>{
  const trigger=event.target.closest('button[data-action]');
  if (event.target===$('#layer')) return dismiss();
  if (!trigger || trigger.disabled) return;
  const {action,value,plan,day,version,record,tab,scene,ex}=trigger.dataset;
  const current=workout();
  const el=trigger.closest('[data-item]');
  const row=trigger.closest('[data-row]');
  if (el) ui.selected=el.dataset.item;
  if (row) ui.active=row.dataset.row;
  const item=currentItem(ui.selected);
  const selected=rowById(ui.active);
  switch (action) {
    case 'theme': case 'lang': case 'unit': return applyPreference(action,value);
    case 'scene': case 'reset':
      ui.confirmScene=scene || data.scene;
      return showPanel('reset');
    case 'confirm-reset': return resetScene();
    case 'fail':
      ui.failNext=!ui.failNext;
      renderControls();
      if (ui.panel==='tools') showPanel('tools',true);
      return;
    case 'interrupt': return minimize(true);
    case 'tools': case 'switch-plan': case 'versions': case 'options':
    case 'new': case 'duration': case 'cancel': return showPanel(action);
    case 'version':
      ui.variants[trigger.closest('[data-day-id]').dataset.dayId]=value;
      render();
      return showPanel('versions',true);
    case 'detail-version':
      ui.detailVersions[trigger.closest('[data-plan-day]').dataset.planDay]=value;
      return render();
    case 'tab': return go(tab);
    case 'home': case 'me': case 'plans': return go(action);
    case 'back': return go(ui.page==='history'?'me':'plans');
    case 'detail': ui.planDetail=plan;ui.detailVersions={};return go('detail');
    case 'history': ui.record=record;return go('history');
    case 'use-plan': return choosePlan(plan);
    case 'no-plan': return choosePlan(null);
    case 'start': return begin('plan',day,version);
    case 'free': return begin('free');
    case 'repeat': return begin('repeat',null,null,record ? data.history.find(entry=>entry.id===record):data.history[0]);
    case 'dismiss': return dismiss();
    case 'minimize': return minimize();
    case 'resume': return resume();
    case 'confirm-cancel':
      data.session=null;
      ui.failNext=false;
      go('home');
      return toast(local('已取消，计划进度不变','Discarded. Plan unchanged.'));
    case 'set-duration': {
      const field=$('#minutes');
      const minutes=Number(field.value);
      if (!field.value || !Number.isInteger(minutes) || minutes<0 || minutes>1439) {
        $('#duration-error').textContent=local('请输入 0 到 1439 之间的整数','Enter 0 to 1439 whole minutes');
        return;
      }
      current.start=Date.now()-minutes*60000;
      persist();
      dismiss();
      return tick();
    }
    case 'item-options': return showPanel('item');
    case 'row-options': return showPanel('row');
    case 'delete': return removeSet(item,ui.active);
    case 'undo': return undo();
    case 'add-exercise': case 'replace':
      ui.search='';
      return showPanel(action==='replace'?'replace':'add');
    case 'pick': {
      const replace=ui.panel==='replace';
      const added=Model.newItem(data,ex,replace?item.sets.length:1);
      if (replace) {
        added.replaced=item.replaced || item.ex;
        if (added.replaced===ex) delete added.replaced;
        current.items.splice(current.items.indexOf(item),1,added);
      } else current.items.push(added);
      dismiss();
      persist();
      render();
      return $(`[data-item="${added.id}"]`).scrollIntoView({block:'start'});
    }
    case 'rest-options': return showPanel('rest');
    case 'set-rest': item.rest=Number(value);persist();dismiss();return syncItem(item);
    case 'add-set': {
      hidePad();
      const last=item.sets.at(-1);
      const added=Model.newSet(data,item.ex,item.sets.length,last && Model.valid(last)?last:null);
      item.sets.push(added);
      persist();
      syncItem(item);
      return $(`[data-row="${added.id}"]`).scrollIntoView({block:'nearest'});
    }
    case 'check-set': case 'retry': return mark(item,selected);
    case 'uncheck':
      selected.status='edited';
      if (current.rest?.row===selected.id) current.rest=null;
      persist();
      dismiss();
      syncItem(item);
      return restMarkup();
    case 'hide-pad': return hidePad();
    case 'digit': case 'decrease': case 'increase': return enterNumber(action,value);
    case 'less': case 'more': case 'pause': case 'skip': return changeRest(action);
    case 'finish': ui.finishChoice=null;return showPanel('finish');
    case 'find-failed':
      dismiss();
      return $('[data-status="failed"],[data-status="saving"]')?.scrollIntoView({block:'center'});
    case 'choice': ui.finishChoice=value;return showPanel('finish',true);
    case 'confirm-finish': {
      const result=Model.finish(data,ui.finishChoice);
      if (!result) return showPanel('finish');
      ui.record=result.id;
      ui.failNext=false;
      go('summary');
      return;
    }
  }
});

function openPad(field) {
  if (field.readOnly || ui.panel) return;
  const id=field.closest('[data-row]').dataset.row;
  const same=ui.pad && ui.field?.id===id && ui.field?.field===field.dataset.field;
  ui.field={id,field:field.dataset.field};
  ui.pad=true;
  if (!same) {
    drawPad();
    field.select();
    revealField();
  }
}
document.addEventListener('focusin',event=>{
  if (event.target.matches('[data-field]')) openPad(event.target);
});
document.addEventListener('click',event=>{
  if (event.target.matches('[data-field]')) openPad(event.target);
});
document.addEventListener('input',event=>{
  if (event.target.matches('[data-field]')) changeInput(event.target);
  if (event.target.id==='search') {
    ui.search=event.target.value;
    $('#results').innerHTML=exerciseOptions(ui.panel==='replace');
  }
});
document.addEventListener('change',event=>{
  if (event.target.matches('#scale,#mobile-scale')) applyPreference('scale',event.target.value);
});
document.addEventListener('keydown',event=>{
  if (event.key==='Escape') {
    if (ui.panel) dismiss();
    else if (ui.pad) hidePad();
    else if (ui.page==='work') minimize();
    else if (ui.page==='detail') go('plans');
    else if (ui.page==='history') go('me');
  }
  if (event.key==='Tab' && ui.panel) {
    const focusable=$$('button:not(:disabled),input,select',$('#layer'));
    const first=focusable[0], last=focusable.at(-1);
    if (event.shiftKey && document.activeElement===first) {event.preventDefault();last.focus();}
    if (!event.shiftKey && document.activeElement===last) {event.preventDefault();first.focus();}
  }
  if (event.key==='Enter' && event.target.matches('[data-field]')) {
    event.preventDefault();
    const row=event.target.closest('.training-row');
    if (event.target.dataset.field==='weight') $('[data-field="reps"]',row).focus();
    else { hidePad(); $('.check-set',row).focus(); }
  }
});
$('#keypad').addEventListener('pointerdown',e=>e.preventDefault());
$('#content').addEventListener('pointerdown',e=>{
  const el=e.target.closest('[data-row]');
  if (!el || (e.pointerType==='mouse' && e.button!==0)) return;
  tapStart={x:e.clientX,y:e.clientY,row:el.dataset.row,item:el.closest('[data-item]').dataset.item,id:e.pointerId};
});
document.addEventListener('pointercancel',()=>{tapStart=null;});
document.addEventListener('pointerup',event=>{
  if (!tapStart || event.pointerId!==tapStart.id) return;
  const {x,y,item,row}=tapStart;
  tapStart=null;
  if (x-event.clientX>64 && Math.abs(y-event.clientY)<32 && currentItem(item)) {
    removeSet(currentItem(item),row);
  }
});
window.addEventListener('resize',revealField);
render(false);
setInterval(tick,200);
