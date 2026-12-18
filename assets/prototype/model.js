/* PureRep 01-03 · 合成数据与状态。无网络、无真实训练库。 */
'use strict';
const Model = (() => {
  const library = {
    bench: ['杠铃卧推', 'Barbell Bench Press', '胸部', 'Chest', '杠铃', 'Barbell', 50, 8, 90, 'push'],
    dbPress: ['哑铃卧推', 'Dumbbell Bench Press', '胸部', 'Chest', '哑铃', 'Dumbbell', 20, 10, 90, 'push'],
    incline: ['上斜哑铃交替卧推（中立握，顶峰停顿两秒）', 'Alternating Incline Dumbbell Bench Press with Neutral Grip and a Two-Second Pause', '胸部', 'Chest', '哑铃', 'Dumbbell', 15, 10, 75, 'push'],
    inclineBar: ['上斜杠铃卧推', 'Incline Barbell Bench Press', '胸部', 'Chest', '杠铃', 'Barbell', 35, 10, 90, 'push'],
    fly: ['绳索夹胸', 'Cable Fly', '胸部', 'Chest', '绳索', 'Cable', 10, 12, 60, 'push'],
    pecDeck: ['蝴蝶机夹胸', 'Pec Deck Fly', '胸部', 'Chest', '器械', 'Machine', 20, 12, 60, 'push'],
    chestPress: ['坐姿推胸', 'Machine Chest Press', '胸部', 'Chest', '器械', 'Machine', 30, 10, 75, 'push'],
    press: ['站姿推举', 'Overhead Press', '肩部', 'Shoulders', '杠铃', 'Barbell', 25, 8, 75, 'push'],
    raise: ['哑铃侧平举', 'Lateral Raise', '肩部', 'Shoulders', '哑铃', 'Dumbbell', 5, 12, 60, 'push'],
    rope: ['绳索下压', 'Rope Pushdown', '肱三头肌', 'Triceps', '绳索', 'Cable', 12.5, 12, 60, 'push'],
    extension: ['哑铃臂屈伸', 'Dumbbell Triceps Extension', '肱三头肌', 'Triceps', '哑铃', 'Dumbbell', 10, 10, 60, 'push'],
    pulldown: ['高位下拉', 'Lat Pulldown', '背部', 'Back', '绳索', 'Cable', 40, 10, 90, 'pull'],
    row: ['坐姿划船', 'Seated Row', '背部', 'Back', '器械', 'Machine', 35, 10, 75, 'pull'],
    bentRow: ['杠铃俯身划船', 'Bent-Over Row', '背部', 'Back', '杠铃', 'Barbell', 35, 8, 90, 'pull'],
    straightPull: ['直臂下压', 'Straight-Arm Pulldown', '背部', 'Back', '绳索', 'Cable', 15, 12, 60, 'pull'],
    oneRow: ['单臂哑铃划船', 'One-Arm Dumbbell Row', '背部', 'Back', '哑铃', 'Dumbbell', 15, 10, 75, 'pull'],
    narrowPull: ['窄握下拉', 'Close-Grip Pulldown', '背部', 'Back', '绳索', 'Cable', 35, 10, 75, 'pull'],
    curl: ['哑铃弯举', 'Dumbbell Curl', '肱二头肌', 'Biceps', '哑铃', 'Dumbbell', 10, 10, 60, 'pull'],
    hammer: ['锤式弯举', 'Hammer Curl', '肱二头肌', 'Biceps', '哑铃', 'Dumbbell', 8, 12, 60, 'pull'],
    squat: ['杠铃深蹲', 'Barbell Squat', '股四头肌', 'Quadriceps', '杠铃', 'Barbell', 60, 8, 120, 'legs'],
    legPress: ['腿举', 'Leg Press', '股四头肌', 'Quadriceps', '器械', 'Machine', 80, 10, 90, 'legs'],
    splitSquat: ['保加利亚分腿蹲', 'Bulgarian Split Squat', '股四头肌', 'Quadriceps', '哑铃', 'Dumbbell', 12.5, 10, 75, 'legs'],
    hip: ['杠铃臀推', 'Barbell Hip Thrust', '臀部', 'Glutes', '杠铃', 'Barbell', 45, 10, 90, 'legs'],
    bridge: ['臀桥', 'Glute Bridge', '臀部', 'Glutes', '自重', 'Bodyweight', 0, 12, 60, 'legs'],
    deadlift: ['罗马尼亚硬拉', 'Romanian Deadlift', '大腿后侧', 'Hamstrings', '杠铃', 'Barbell', 50, 8, 90, 'legs'],
    legCurl: ['俯卧腿弯举', 'Lying Leg Curl', '大腿后侧', 'Hamstrings', '器械', 'Machine', 25, 12, 60, 'legs']
  };
  const days = {
    push: {name:['推','Push'], muscles:['胸、肩、肱三头肌','Chest, shoulders, triceps'], art:'push',
      A:['bench','press','rope'], B:['dbPress','raise','extension']},
    pull: {name:['拉','Pull'], muscles:['背、肱二头肌','Back, biceps'], art:'pull',
      A:['pulldown','row','curl'], B:['bentRow','pulldown','hammer']},
    legs: {name:['腿','Legs'], muscles:['股四头肌、臀、大腿后侧','Quads, glutes, hamstrings'], art:'legs',
      A:['squat','hip','legCurl'], B:['legPress','bridge','deadlift']},
    chest: {name:['胸','Chest'], muscles:['胸大肌、胸上部','Chest, upper chest'], art:'push',
      A:['bench','inclineBar','fly'], B:['dbPress','chestPress','pecDeck']},
    back: {name:['背','Back'], muscles:['背阔肌、上背部','Lats, upper back'], art:'pull',
      A:['pulldown','row','straightPull'], B:['bentRow','narrowPull','oneRow']},
    arms: {name:['肩臂','Shoulders & arms'], muscles:['肩、肱二头肌、肱三头肌','Delts, biceps, triceps'], art:'arms',
      A:['press','curl','rope'], B:['raise','hammer','extension']},
    upper: {name:['上肢','Upper body'], muscles:['胸、背、肩、手臂','Chest, back, shoulders, arms'], art:'push',
      A:['bench','row','press'], B:['dbPress','pulldown','raise']},
    lower: {name:['下肢','Lower body'], muscles:['股四头肌、臀、大腿后侧','Quads, glutes, hamstrings'], art:'legs',
      A:['squat','deadlift','legCurl'], B:['legPress','hip','splitSquat']},
    full: {name:['全身','Full body'], muscles:['腿、胸、背','Legs, chest, back'], art:'push',
      A:['squat','bench','row'], B:['legPress','dbPress','pulldown']}
  };
  const plans = {
    upperLower: {name:['上下肢二分化','Upper • Lower'], days:['upper','lower']},
    ppl: {name:['推拉腿三分化','Push • Pull • Legs'], days:['push','pull','legs']},
    fourDay: {name:['四分化训练','Four-day split'], days:['chest','back','legs','arms']},
    fullBody: {name:['全身 A/B','Full body A/B'], days:['full']}
  };
  const key = () => Math.random().toString(36).slice(2,12);
  const dataKey = 'purerep.prototype.01-03.v1';
  const other = version => version === 'A' ? 'B' : 'A';
  const progress = plan => ({next:plans[plan].days[0], variants:Object.fromEntries(plans[plan].days.map(id=>[id,'A']))});
  const list = workout => workout.items.flatMap(item=>item.sets);
  const completed = workout => list(workout).filter(set=>set.status === 'done').length;
  const duration = session => Math.max(0, Math.floor((Date.now()-session.start)/1000));
  const restLeft = timer => !timer ? 0 : timer.paused ? timer.left : Math.max(0,Math.ceil((timer.until-Date.now())/1000));
  const lastSet = (store, ex, pos) => {
    for (const old of store.history) {
      const rows = old.items.filter(item=>item.ex === ex).flatMap(item=>item.sets);
      if (rows.length) return rows[pos] || rows.at(-1);
    }
    return null;
  };
  const valueOf = row => ({weight:row.weight,unit:row.unit,reps:row.reps});
  function newSet(store, ex, pos, copy) {
    const previous = lastSet(store, ex, pos);
    const original = copy || previous || {weight:String(library[ex][6]),unit:'kg',reps:String(library[ex][7])};
    return {id:key(),previous:previous ? valueOf(previous) : null,...valueOf(original),status:'prefill'};
  }
  function newItem(store, ex, count = 3, copy = null) {
    return {ex,id:key(),rest:library[ex][8],
      sets:Array.from({length:count},(_,i)=>newSet(store,ex,i,copy?.sets[i]))};
  }
  function makeSession(store, kind, day = null, version = null, record = null) {
    if (store.session) return false;
    const plan = day ? store.plan : null;
    const track = store.tracks[plan];
    const custom = Boolean(day && (day !== track.next || version !== track.variants[day]));
    const items = day ? days[day][version].map(id=>newItem(store,id))
      : record ? record.items.map(item=>newItem(store,item.ex,item.sets.length,item)) : [];
    store.session = {id:key(),kind,plan,day,version,custom,items,start:Date.now(),undo:[],rest:null,interrupted:false};
    return true;
  }
  function example(scene = 'plan') {
    const store = {scene,plan:scene === 'fresh' ? null : 'ppl',
      tracks:Object.fromEntries(Object.keys(plans).map(id=>[id,progress(id)])),history:[],session:null};
    if (scene !== 'fresh') {
      const daysAgo = new Date();
      daysAgo.setDate(daysAgo.getDate()-4);
      daysAgo.setHours(18,30,0,0);
      const items = ['bench','press','rope'].map(ex=>newItem(store,ex));
      for (const row of list({items})) row.status = 'done';
      store.history.push({id:key(),kind:'plan',day:'push',version:'A',plan:'ppl',items,start:daysAgo.getTime(),seconds:2460});
    }
    if (scene === 'recovery') {
      makeSession(store,'plan','push','A');
      const current = store.session;
      current.interrupted = true;
      current.start -= 782000;
      const [first,second] = current.items[0].sets;
      Object.assign(first,{weight:'60',reps:'8',status:'done'});
      Object.assign(second,{weight:'62.5',reps:'6',status:'done'});
    }
    return store;
  }
  function restore(data) {
    // 已打开的原型刷新时补入新增计划，保留其他模板进度和未结束训练。
    for (const id of Object.keys(plans)) data.tracks[id] ??= progress(id);
    if (data?.session) {
      data.session.interrupted = true;
      // 只恢复可证实完成的组。中断时的待写入值保留并标为待重试。
      for (const row of list(data.session)) if (row.status === 'saving') row.status = 'failed';
    }
    return data;
  }
  function read() {
    try {
      const saved = JSON.parse(sessionStorage.getItem(dataKey));
      if (saved?.tracks && plans[saved.plan || 'ppl'] && Array.isArray(saved.history)) return restore(saved);
    } catch { /* 禁用标签页存储时仍可在当前页面模拟中断。 */ }
    return example();
  }
  function save(store) {
    try {
      sessionStorage.setItem(dataKey,JSON.stringify(store));
      return true;
    } catch { return false; }
  }
  function advance(store, session) {
    const next = structuredClone(store.tracks[session.plan]);
    const order = plans[session.plan].days;
    next.next = order[(order.indexOf(session.day)+1)%order.length];
    next.variants[session.day] = other(session.version);
    return next;
  }
  function finish(store, choice) {
    const session = store.session;
    if (!session || !completed(session) || (session.custom && !['keep','advance'].includes(choice))) return null;
    if (list(session).some(row=>['failed','saving'].includes(row.status))) return null;
    const items = session.items.map(item=>({
      ex:item.ex,sets:item.sets.filter(row=>row.status === 'done').map(row=>({...valueOf(row),status:'done'}))
    })).filter(item=>item.sets.length);
    const {id,kind,day,version,plan,start} = session;
    const result = {id,kind,day,version,plan,start,items,seconds:duration(session),
      progressChoice:session.custom ? choice : null};
    if (plan && (!session.custom || choice === 'advance')) store.tracks[plan] = advance(store,session);
    if (plan) result.after = structuredClone(store.tracks[plan]);
    store.history.unshift(result);
    store.session = null;
    return result;
  }
  function weightText(row, unit) {
    if (row.unit === unit || !validWeight(row.weight)) return row.weight;
    const weight = Number(row.weight.replace(',','.'));
    const scaled = row.unit === 'kg' ? weight * 2.2046226218 : weight / 2.2046226218;
    return String(Number(scaled.toFixed(1)));
  }
  const validWeight = text => /^\d+(?:[.,]\d+)?$/.test(text) && Number.isFinite(Number(text.replace(',','.')));
  const validReps = text => /^\d+$/.test(text) && Number.isSafeInteger(Number(text)) && Number(text)>0;
  const valid = row => validWeight(row.weight) && validReps(row.reps);
  function rest(session, item, row) {
    session.rest = item.rest ? {row:row.id,until:Date.now()+item.rest*1000,paused:false,total:item.rest} : null;
  }
  return {library,days,plans,other,list,completed,duration,restLeft,newSet,newItem,makeSession,
    example,restore,read,save,advance,finish,weightText,validWeight,validReps,valid,rest};
})();
