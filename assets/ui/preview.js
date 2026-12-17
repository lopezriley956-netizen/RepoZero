'use strict';

const $ = (selector, scope = document) => scope.querySelector(selector);
const $$ = (selector, scope = document) => [...scope.querySelectorAll(selector)];
const icon = name => '<svg class="icon" aria-hidden="true"><use href="#i-' + name + '"/></svg>';
const themes = ['light','dark'];
const sample = (theme, content, extra = '') =>
  '<section class="sample ' + extra + '" data-theme="' + theme + '">' + content + '</section>';
const choose = (zh, en) => state.lang === 'zh' ? zh : en;
const initial = () => ({
  lang: 'zh', unit: 'kg', scale: '100', visible: 'light', long: false,
  weight: '50', weightUnit: 'kg', reps: '8', phase: 'prefill',
  day: 'push', retried: false, failOnce: false, activeField: 'reps', activeTheme: 'light'
});
let state = initial();
let pending;
let hideToast;
let timer = {seconds: 90, total: 120, running: false, deadline: 0};

function announce(text) {
  $('#announce').textContent = text;
}

function toast(text) {
  announce(text);
  $('#toast').textContent = text;
  $('#toast').hidden = false;
  clearTimeout(hideToast);
  hideToast = setTimeout(() => { $('#toast').hidden = true; }, 1800);
}

// 单位切换只改变预览显示。保留最后一次手工录入的原始字符串，避免来回换算丢失精度。
function validWeight(text) {
  return /^\d+(?:[.,]\d+)?$/.test(text) && Number.isFinite(Number(text.replace(',', '.')));
}
function validReps(text) {
  return /^\d+$/.test(text) && Number.isSafeInteger(Number(text)) && Number(text) > 0;
}
function showWeight(text, from) {
  if (from === state.unit || !validWeight(text)) return text;
  const n = Number(text.replace(',', '.'));
  const value = from === 'kg' ? n * 2.2046226218 : n / 2.2046226218;
  if (value > 0 && value < .05) return value.toPrecision(2);
  return String(Number(value.toFixed(1)));
}
function historyValue() {
  return showWeight('50', 'kg') + ' ' + state.unit + ' × 8';
}

function exercise(theme) {
  const pair = theme === 'light' ? ['sun', '浅色'] : ['moon', '深色'];
  return sample(theme, `
    <div class="theme-tag" lang="zh-CN">${icon(pair[0])}${pair[1]}</div>
    <div class="sheet">
      <div class="exercise-head">
        <span class="mark">${icon('barbell')}</span>
        <h3 class="exercise-title"></h3>
        <div class="sets-progress"><b></b><div><i></i><i></i></div></div>
      </div>
      <div class="table-head row" aria-hidden="true">
        <span class="set-heading"></span><span class="prev-heading"></span>
        <span class="weight-heading"></span><span class="reps-heading"></span><span class="done-heading"></span>
      </div>
      <div class="row fixed completed">
        <strong class="index">1</strong><span class="history"></span>
        <b class="weight-number num"></b><b class="reps-number num">8</b>
        <span class="checked">${icon('check')}</span>
      </div>
      <div class="row editable">
        <strong class="index">2</strong><span class="history"></span>
        ${['weight','reps'].map(field => `
          <label class="field ${field}">
            <span></span>
            <input type="text" data-field="${field}" inputmode="${field === 'weight' ? 'decimal' : 'numeric'}"
              autocomplete="off" spellcheck="false" aria-describedby="${theme}-feedback">
          </label>`).join('')}
        <button type="button" class="complete" data-action="complete" aria-describedby="${theme}-feedback"><span></span></button>
      </div>
      <div class="feedback" id="${theme}-feedback"></div>
    </div>
    <section class="rest">
      <div class="dial" aria-hidden="true">
        <svg viewBox="0 0 52 52">
          <circle cx="26" cy="26" r="23"/>
          <circle class="progress" cx="26" cy="26" r="23" pathLength="100"/>
        </svg>${icon('clock')}
      </div>
      <div class="time">
        <span class="rest-label"></span>
        <b class="num countdown" role="timer"></b>
      </div>
      <div class="timer-actions">
        <button data-action="less">−15</button>
        <button data-action="more">+15</button>
        <button data-action="play"></button>
        <button data-action="skip">${icon('skip')}</button>
      </div>
    </section>
  `, 'workout');
}

function days(theme) {
  return sample(theme, `
    <div class="day-list" role="group">
      ${['push','pull'].map(day => `
        <button class="day" data-day="${day}">
          <span><b></b><small></small></span>
          <span class="day-label"></span>
        </button>`).join('')}
    </div>
    <div class="button-pair">
      <button class="solid" data-action="select"></button>
      <button class="off" disabled>${icon('lock')}<span></span></button>
    </div>
    <div class="failure"><span></span><button data-action="retry"></button></div>
  `, 'components');
}

function foundations(theme) {
  const names = {
    page: '背景', surface: '卡片', ink: '正文', secondary: '辅助',
    selected: '选中', accent: '强调', action: '操作', danger: '错误'
  };
  const style = getComputedStyle($('.workout[data-theme="' + theme + '"]'));
  return sample(theme, `
    <div class="palette">
      ${Object.entries(names).map(([token, name]) => {
        const color = style.getPropertyValue('--' + token).trim();
        return `<button class="swatch" data-color="${color}" aria-label="复制${name}色 ${color}">
          <i style="background: ${color}"></i><span>${name}<b>${color}</b></span></button>`;
      }).join('')}
    </div>
    <div class="ramp">
      <div><span class="clock-sample num">01:30</span><small>36 / 700</small></div>
      <div><span class="title-sample">杠铃卧推</span><small>24 / 700</small></div>
      <div><span class="value-sample num">50 kg × 8</span><small>18 / 600</small></div>
      <div><span>本次记录</span><small>16 / 400</small></div>
      <div><span class="label-sample">调整次数</span><small>15 / 600</small></div>
      <div><span class="caption-sample">上次记录</span><small>13 / 500</small></div>
    </div>
  `, 'foundations');
}

function message() {
  switch (state.phase) {
    case 'invalid': {
      const errors = [];
      if (!validWeight(state.weight)) errors.push(choose('重量需为非负数字', 'Enter a non-negative weight'));
      if (!validReps(state.reps)) errors.push(choose('次数需为正整数', 'Enter a whole rep count above zero'));
      return ['alert', errors.join(choose('，', '. '))];
    }
    case 'failed': return ['alert', choose('未保存，已保留输入', 'Not saved. Your changes are here.')];
    case 'saving': return ['clock', choose('保存中…', 'Saving…')];
    case 'done': return ['ring', choose('第 2 组已完成', 'Set 2 complete')];
    case 'edited': return ['edit', choose('第 2 组已修改，待勾选', 'Set 2 edited. Check to finish.')];
    default: return ['info', choose('第 2 组已预填，待勾选', 'Set 2 prefilled. Check to finish.')];
  }
}

function drawRows() {
  $('#fail-once').setAttribute('aria-pressed', String(state.failOnce));
  const done = state.phase === 'done';
  const busy = state.phase === 'saving';
  const failed = state.phase === 'failed';
  const [indicator, feedback] = message();
  for (const card of $$('.workout')) {
    card.lang = state.lang === 'zh' ? 'zh-CN' : 'en';
    card.dataset.phase = state.phase;
    $('.exercise-title', card).textContent = state.long
      ? choose('上斜哑铃交替卧推（中立握，顶峰停顿两秒）', 'Alternating Incline Dumbbell Bench Press with Neutral Grip and a Two-Second Pause')
      : choose('杠铃卧推', 'Barbell Bench Press');
    const count = done ? 2 : 1;
    $('.sets-progress b', card).textContent = count + choose(' / 2 组', ' / 2 sets');
    $('.set-heading', card).textContent = choose('组', 'Set');
    $('.prev-heading', card).textContent = choose('上次', 'Previous');
    $('.weight-heading', card).textContent = choose('重量', 'Weight') + ' (' + state.unit + ')';
    $('.reps-heading', card).textContent = choose('次数', 'Reps');
    $('.done-heading', card).textContent = choose('完成', 'Done');
    for (const item of $$('.history', card)) {
      item.textContent = historyValue();
      item.dataset.prefix = choose('上次 ', 'Previous ');
    }
    $('.fixed', card).setAttribute('role', 'group');
    $('.fixed', card).setAttribute('aria-label', choose('第 1 组已完成，上次及本次均为 ', 'Set 1 complete. Previous and current: ') + historyValue());
    $('.weight-number', card).textContent = showWeight('50', 'kg');
    $('.weight-number', card).dataset.prefix = choose('重量 ', 'Weight ');
    $('.weight-number', card).dataset.unit = ' ' + state.unit;
    $('.reps-number', card).dataset.prefix = choose('次数 ', 'Reps ');
    $('.editable', card).classList.toggle('completed', done);
    for (const input of $$('input', card)) {
      const isWeight = input.dataset.field === 'weight';
      const value = isWeight ? showWeight(state.weight, state.weightUnit) : state.reps;
      if (input.value !== value) input.value = value;
      const label = isWeight ? $('.weight-heading', card).textContent : $('.reps-heading', card).textContent;
      input.previousElementSibling.textContent = label;
      input.setAttribute('aria-label', choose('第 2 组', 'Set 2 ') + label);
      input.readOnly = busy || done;
      input.setAttribute('aria-invalid', String(isWeight ? !validWeight(state.weight) : !validReps(state.reps)));
    }
    const button = $('.complete', card);
    const action = done ? choose('重新编辑第 2 组', 'Edit set 2 again')
      : busy ? choose('正在保存第 2 组', 'Saving set 2')
      : failed ? choose('重试保存第 2 组', 'Retry saving set 2') : choose('完成第 2 组', 'Complete set 2');
    button.disabled = busy || state.phase === 'invalid';
    button.title = action;
    button.setAttribute('aria-label', action);
    button.setAttribute('aria-pressed', String(done));
    $('span', button).innerHTML = busy ? icon('clock') : failed ? icon('reset') : done ? icon('check') : '';
    const note = $('.feedback', card);
    note.innerHTML = icon(indicator) + '<span>' + feedback + '</span>';
    if (failed) note.insertAdjacentHTML('beforeend', '<button data-action="retry-set">' + choose('重试','Retry') + '</button>');
    if (done) note.insertAdjacentHTML('beforeend', '<button data-action="reopen">' + choose('修改','Edit') + '</button>');
    if (state.phase === 'invalid') {
      for (const field of $$('input[aria-invalid="true"]', card)) field.setAttribute('aria-errormessage', note.id);
    }
    for (const field of $$('input[aria-invalid="false"]', card)) field.removeAttribute('aria-errormessage');
  }
  selectControl('preset', state.phase);
  showPadTitle();
}

function timerLabel() {
  if (timer.seconds === 0) return choose('休息结束','Rest over');
  return timer.running ? choose('组间休息','Rest timer') : choose('休息已暂停','Rest paused');
}
function drawTimer() {
  const minutes = String(Math.floor(timer.seconds / 60)).padStart(2, '0');
  const seconds = String(timer.seconds % 60).padStart(2, '0');
  const finished = timer.seconds === 0;
  for (const rest of $$('.rest')) {
    const label = timerLabel();
    rest.setAttribute('aria-label', label);
    $('.rest-label', rest).textContent = label;
    $('.countdown', rest).textContent = minutes + ':' + seconds;
    $('.progress', rest).style.strokeDasharray = (100 * timer.seconds / timer.total) + ' 100';
    const play = $('[data-action="play"]', rest);
    play.innerHTML = icon(timer.running ? 'pause' : finished ? 'reset' : 'play');
    const titles = {
      more: choose('增加 15 秒', 'Add 15 seconds'),
      less: choose('减少 15 秒', 'Subtract 15 seconds'),
      play: timer.running ? choose('暂停休息','Pause rest') : finished
        ? choose('重新开始 90 秒','Restart 90 seconds') : choose('继续休息','Resume rest'),
      skip: choose('跳过休息', 'Skip rest')
    };
    for (const button of $$('button', rest)) {
      const action = button.dataset.action;
      button.title = titles[action];
      button.setAttribute('aria-label', titles[action]);
      button.disabled = (finished && ['skip','less'].includes(action)) ||
        (action === 'more' && timer.seconds >= 5999);
    }
  }
}
function tick() {
  if (!timer.running) return;
  const remaining = Math.max(0, Math.ceil((timer.deadline - performance.now()) / 1000));
  if (remaining === timer.seconds) return;
  timer.seconds = remaining;
  if (!remaining) {
    timer.running = false;
    announce(timerLabel());
  }
  drawTimer();
}
function adjustTimer(action) {
  tick();
  if (action === 'play') {
    if (!timer.seconds) { timer.seconds = 90; timer.total = 90; }
    timer.running = !timer.running;
  } else if (action === 'skip') {
    timer.seconds = 0;
  } else {
    timer.seconds = Math.max(0, Math.min(5999, timer.seconds + (action === 'more' ? 15 : -15)));
    timer.total = Math.max(timer.total, timer.seconds);
  }
  if (!timer.seconds) timer.running = false;
  timer.deadline = performance.now() + timer.seconds * 1000;
  drawTimer();
  announce(timerLabel() + ' ' + $('.countdown').textContent);
}

function drawDays() {
  for (const group of $$('.components')) {
    group.lang = state.lang === 'zh' ? 'zh-CN' : 'en';
    $('.day-list', group).setAttribute('aria-label', choose('选择训练日','Select a workout'));
    for (const item of $$('.day', group)) {
      const push = item.dataset.day === 'push';
      const selected = item.dataset.day === state.day;
      item.setAttribute('aria-pressed', String(selected));
      $('b', item).textContent = push ? choose('推 · A','Push · A') : choose('拉 · A','Pull · A');
      $('small', item).textContent = push ? choose('胸、肩、肱三头肌','Chest, shoulders, triceps') : choose('背、肱二头肌','Back, biceps');
      $('.day-label', item).innerHTML = (push ? choose('下一次','Up next') : '') + (selected ? icon('ring') : '');
    }
    $('.solid', group).innerHTML = choose('开始训练', 'Start workout') + icon('arrow');
    $('.off span', group).textContent = choose('暂无上次训练','No last workout');
    const error = $('.failure', group);
    error.classList.toggle('success', state.retried);
    $('span', error).innerHTML = state.retried ? icon('ring') + choose('已保存','Saved')
      : icon('alert') + choose('未保存，输入已保留','Not saved. Changes kept.');
    $('button', error).textContent = state.retried ? choose('重置示例','Reset example') : choose('重试','Retry');
  }
}
function selectControl(name, value) {
  for (const button of $$('[data-control="' + name + '"] button')) {
    button.setAttribute('aria-pressed', String(button.dataset.value === value));
  }
}
function draw() {
  for (const key of ['lang', 'unit', 'visible']) selectControl(key, state[key]);
  document.body.dataset.visible = state.visible;
  document.body.dataset.scale = state.scale;
  $('#scale').value = state.scale;
  $('#long').setAttribute('aria-pressed', String(state.long));
  drawRows();
  drawDays();
  drawTimer();
}
function preset(phase) {
  clearTimeout(pending);
  state.phase = phase;
  state.weight = '50';
  state.weightUnit = 'kg';
  state.reps = phase === 'prefill' ? '8' : phase === 'invalid' ? '-1' : '7';
  if (['saving', 'done'].includes(phase)) togglePad(false);
  drawRows();
  announce(message()[1]);
}
function modify(input) {
  if (input.readOnly) return;
  if (input.dataset.field === 'weight') {
    state.weight = input.value;
    state.weightUnit = state.unit;
  } else {
    state.reps = input.value;
  }
  state.phase = validWeight(state.weight) && validReps(state.reps) ? 'edited' : 'invalid';
  drawRows();
}
function complete() {
  if (state.phase === 'saving' || state.phase === 'invalid') return;
  if (state.phase === 'done') {
    state.phase = 'edited';
    drawRows();
    announce(message()[1]);
    return;
  }
  togglePad(false);
  state.phase = 'saving';
  const shouldFail = state.failOnce;
  state.failOnce = false;
  drawRows();
  announce(message()[1]);
  // 短延时仅展示禁用与反馈，不写存储，也不推断真实计时器的启动条件。
  pending = setTimeout(() => {
    state.phase = shouldFail ? 'failed' : 'done';
    drawRows();
    announce(message()[1]);
  }, 800);
}

const pad = $('#pad');
function activeInput() {
  const preferred = $('.workout[data-theme="' + state.activeTheme + '"]');
  const target = preferred.offsetWidth ? preferred : $('.workout[data-theme="' + state.visible + '"]');
  return $('input[data-field="' + state.activeField + '"]', target);
}
function showPadTitle() {
  if (pad.hidden) return;
  const input = activeInput();
  $('#pad-title').textContent = input.getAttribute('aria-label') + '  ' + input.value;
  $('[data-key="."]').disabled = state.activeField !== 'weight';
}
function revealEditingRow(field) {
  const panel = field.closest('.workout');
  const row = $('.editable', panel).getBoundingClientRect();
  const rest = $('.rest', panel).getBoundingClientRect();
  const available = pad.getBoundingClientRect().top;
  // 能放下计时操作时一同展示，极小窗口优先保证焦点字段可见。
  if (rest.bottom - row.top <= available - 16) {
    window.scrollBy(0, row.top - 8);
  } else if (row.height <= available - 16) {
    window.scrollBy(0, row.top - 8);
  } else {
    field.scrollIntoView({block:'center'});
  }
}
function togglePad(open) {
  if (open && ['done','saving'].includes(state.phase)) {
    toast('请先选择可编辑的训练行状态');
    return;
  }
  pad.hidden = !open;
  $('#keyboard').setAttribute('aria-pressed', String(open));
  document.documentElement.style.setProperty('--pad-height', open ? pad.offsetHeight + 'px' : '0px');
  for (const field of $$('input')) {
    field.inputMode = open ? 'none' : field.dataset.field === 'weight' ? 'decimal' : 'numeric';
  }
  if (open) {
    const field = activeInput();
    field.focus({preventScroll: true});
    field.select();
    showPadTitle();
    requestAnimationFrame(() => revealEditingRow(field));
  }
}
function enterKey(key) {
  const input = activeInput();
  if (input.readOnly) return;
  const start = input.selectionStart;
  const end = input.selectionEnd;
  const beginning = key === 'erase' && end === start ? Math.max(0, start - 1) : start;
  input.setRangeText(key === 'erase' ? '' : key, beginning, end, 'end');
  input.focus({preventScroll:true});
  modify(input);
  input.scrollIntoView({block:'nearest'});
}

$('#pair').innerHTML = themes.map(exercise).join('');
$('#actions').innerHTML = themes.map(days).join('');
$('#foundations').innerHTML = themes.map(foundations).join('');
$('.keys').innerHTML = ['1','2','3','4','5','6','7','8','9','.','0','erase'].map(key =>
  key === 'erase' ? '<button data-key="erase" aria-label="删除一位">' + icon('erase') + '</button>'
    : '<button data-key="' + key + '">' + key + '</button>').join('');
draw();
setInterval(tick, 200);

document.addEventListener('input', event => {
  if (event.target.matches('input[data-field]')) modify(event.target);
});
document.addEventListener('focusin', event => {
  const field = event.target;
  if (!field.matches('input[data-field]')) return;
  state.activeTheme = field.closest('.sample').dataset.theme;
  state.activeField = field.dataset.field;
  showPadTitle();
  if (!pad.hidden) {
    field.select();
    field.scrollIntoView({block: 'nearest'});
  }
});
$('#scale').addEventListener('change', event => {
  state.scale = event.target.value;
  draw();
});
$('#reset').addEventListener('click', () => {
  clearTimeout(pending);
  togglePad(false);
  state = initial();
  timer = {seconds: 90, total: 120, running: false, deadline: 0};
  draw();
  toast('已重置全部示例');
});
$('#keyboard').addEventListener('click', () => togglePad(pad.hidden));
$('#fail-once').addEventListener('click', () => {
  state.failOnce = !state.failOnce;
  $('#fail-once').setAttribute('aria-pressed', String(state.failOnce));
  announce(state.failOnce ? '下次勾选将模拟保存失败' : '已取消模拟失败');
});
$('#hide-pad').addEventListener('click', () => {
  togglePad(false);
  activeInput().focus({preventScroll:true});
});
$('#long').addEventListener('click', () => {
  state.long = !state.long;
  draw();
});
document.addEventListener('keydown', event => {
  if (event.key === 'Escape' && !pad.hidden) togglePad(false);
  if (event.target.matches('input') && event.key === 'Enter') {
    const card = event.target.closest('.workout');
    if (event.target.dataset.field === 'weight') $('.reps input', card).focus();
    else if (!$('.complete', card).disabled) $('.complete', card).focus();
    else announce(message()[1]);
  }
});
$('.keys').addEventListener('pointerdown', e => e.preventDefault());
document.addEventListener('click', async event => {
  const button = event.target.closest('button');
  if (!button || button.disabled) return;
  const {value, key, day, action, color} = button.dataset;
  const control = button.closest('[data-control]')?.dataset.control;
  if (control === 'preset') return preset(value);
  if (control) {
    state[control] = value;
    if (control === 'visible') state.activeTheme = value;
    draw();
    return;
  }
  if (key) return enterKey(key);
  if (day) {
    state.day = day;
    drawDays();
    return;
  }
  if (color) {
    try {
      await navigator.clipboard.writeText(color);
      toast('已复制 ' + color);
    } catch {
      toast('请手动复制 ' + color);
    }
    return;
  }
  if (['complete', 'retry-set', 'reopen'].includes(action)) return complete();
  if (action === 'retry') {
    state.retried = !state.retried;
    drawDays();
    announce($('.failure span').textContent);
  }
  if (action === 'select') {
    const selected = $('.day[aria-pressed="true"] b').textContent;
    toast(choose('已选 ' + selected + '，仅演示按钮反馈', selected + ' selected. Button preview only.'));
  }
  if (['less', 'more', 'play', 'skip'].includes(action)) adjustTimer(action);
});
window.addEventListener('resize', () => {
  if (pad.hidden) return;
  document.documentElement.style.setProperty('--pad-height', pad.offsetHeight + 'px');
  showPadTitle();
});
