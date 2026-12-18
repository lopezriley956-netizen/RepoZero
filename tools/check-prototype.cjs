// PureRep 核心原型黑盒走查，仅使用合成训练数据。
'use strict';
const assert = require('node:assert/strict');
const {join} = require('node:path');
const {pathToFileURL} = require('node:url');
const {chromium} = require('playwright');
const dir = join(__dirname,'..','assets','prototype');
const url = pathToFileURL(join(dir,'index.html')).href;
const images = process.argv.includes('--screenshots');
const issues = [];
let tested = 0;
let smallest = Infinity;
let snapshots = 0;
async function check(browser) {
  const page = await browser.newPage({offline:true,viewport:{width:1280,height:920}});
  page.on('pageerror',error=>issues.push(error.message));
  page.on('request',request=>{if (!request.url().startsWith('file:')) issues.push(request.url());});
  page.on('requestfailed',request=>issues.push(request.url()));
  page.setDefaultTimeout(4200);
  const size = (width,height)=>page.setViewportSize({width,height});
  const q = selector=>page.locator(selector);
  const action = (id, extra='')=>q('[data-action="'+id+'"]'+extra+':visible:not([inert] *)').first();
  const press = (id,extra='')=>action(id,extra).click();
  const set = (id,value)=>press(id,'[data-value="'+value+'"]');
  const tab = name=>press('tab','[data-tab="'+name+'"]');
  const record = ()=>q('.training-row');
  const at = index=>record().nth(index);
  const field = (index,key)=>at(index).locator('[data-field="'+key+'"]');
  const done = ()=>q('.training-row[data-status="done"]').count();
  const waitStatus = (index,phase)=>at(index).locator('.columns').evaluate(el=>el.parentNode.dataset.row)
    .then(id=>q('[data-row="'+id+'"][data-status="'+phase+'"]').waitFor());
  const mark = async index=>{
    await at(index).locator('.check-set').click();
    await waitStatus(index,'done');
  };
  const later = ms=>page.waitForTimeout(ms);
  const dismiss = ()=>press('dismiss');
  const current = async name=>assert.equal(await q('#device').getAttribute('data-page'),name);
  const shot = async (name,whole=false)=>{
    if (!images) return;
    await page.mouse.move(1,1);
    await q('#toast').evaluate(el=>{el.hidden=true;});
    const path = join(dir,name+'.png');
    if (whole) await page.screenshot({path});
    else await q('#device').screenshot({path});
    snapshots++;
  };
  async function scenario(scene) {
    await press('scene','[data-scene="'+scene+'"]');
    await press('confirm-reset');
    await current('home');
  }
  async function start(day) {
    await press('start','[data-day="'+day+'"]');
    await current('work');
  }
  async function cancel() {
    await press('options');
    await press('cancel');
    await press('confirm-cancel');
    await current('home');
  }
  async function finish(choice) {
    await press('finish');
    if (choice) {
      assert(await action('confirm-finish').isDisabled());
      await set('choice',choice);
    }
    await press('confirm-finish');
    await current('summary');
  }
  async function targets(label) {
    const result=await page.evaluate(()=>{
      const visible=Array.from(document.querySelectorAll('button,input,select')).filter(el=>
        el.getBoundingClientRect().width && !el.closest('[inert]'));
      const bad=[];
      let min=Infinity;
      for(const el of visible) {
        const rect=el.getBoundingClientRect();
        min=Math.min(min,rect.width,rect.height);
        const name=el.getAttribute('aria-label') || el.innerText || (el.closest('label')?.innerText);
        if (!name || rect.width<47.99 || rect.height<47.99) bad.push([el.outerHTML.slice(0,120),rect.width,rect.height]);
      }
      for (const el of document.querySelectorAll('#device,#content,.sheet-body,.training-row,.columns,.session-head,.timer,#keypad,.number-grid,.day,.sheet,.day-list,.exercise,input[data-field],.history-card,.choice,.wordmark,.template-row,.guide-content')) {
        if (el.clientWidth && el.scrollWidth>el.clientWidth+1) bad.push([el.className||el.id,el.clientWidth,el.scrollWidth]);
      }
      if (document.documentElement.scrollWidth>innerWidth) bad.push(['document',innerWidth,document.documentElement.scrollWidth]);
      return {bad,min,count:visible.length};
    });
    smallest=Math.min(result.min,smallest);
    tested+=result.count;
    if (result.bad.length) issues.push([label,result.bad.slice(0,4)]);
  }
  async function edit(index,key,text) {
    await field(index,key).fill(text);
    if (await q('#keypad').isVisible()) await press('hide-pad');
  }
  async function assertInView(el,label,allowScroll=false) {
    if (allowScroll) await el.evaluate(node=>node.scrollIntoView({block:'center'}));
    const visible=await el.evaluate(node=>{
      const r=node.getBoundingClientRect();
      const center=document.elementFromPoint(r.left+r.width/2,r.top+r.height/2);
      return node.contains(center);
    });
    if (!visible) issues.push(label+' blocked');
  }
  await page.goto(url);
  await current('home');
  assert.equal(await q('nav button').count(),3);
  assert.equal(await q('.day').count(),3);
  assert.equal(await q('.next-day').getAttribute('data-day'),'push');
  await shot('preview',true);
  await targets('home');
  await scenario('fresh');
  await tab('me');
  assert.equal(await q('.history-card').count(),0);
  await tab('home');
  await press('new');
  assert(await action('repeat').isDisabled());
  await press('free');
  await press('finish');
  assert.equal(await q('[data-action="confirm-finish"]').count(),0);
  await dismiss();
  await press('add-exercise');
  await q('#search').fill('barbell bench');
  await press('pick','[data-ex="bench"]');
  assert.equal(await q('.previous').textContent(),'—');
  assert.equal(await field(0,'weight').inputValue(),'50');
  await edit(0,'reps','-2');
  assert(await action('check-set').isDisabled());
  await field(0,'reps').click();
  await field(0,'reps').selectText();
  await set('digit','7');
  assert.equal(await field(0,'reps').inputValue(),'7');
  await press('fail');
  await action('check-set').dblclick({delay:25});
  await waitStatus(0,'failed');
  assert.equal(await done(),0);
  assert.equal(await q('.timer').count(),0);
  await press('finish');
  assert.equal(await action('confirm-finish').count(),0);
  await press('find-failed');
  await press('retry');
  await waitStatus(0,'done');
  assert.equal(await done(),1);
  await press('pause');
  const clock=()=>q('#clock').textContent();
  const oldTime=await clock();
  await later(1050);
  assert.equal(await clock(),oldTime);
  await press('more');
  assert.notEqual(await clock(),oldTime);
  await press('less');
  assert.equal(await clock(),oldTime);
  await press('pause');
  await page.waitForFunction(value=>document.querySelector('#clock').textContent!==value,oldTime);
  await press('skip');
  assert.equal(await q('#clock').count(),0);
  await press('duration');
  await q('#minutes').fill('12');
  await press('set-duration');
  assert.match(await q('.elapsed').textContent(),/^12:/);
  await finish();
  assert.match(await q('.logged').textContent(),/50 kg × 7/);
  await press('me');
  assert.equal(await q('.history-card').count(),1);
  await press('history');
  assert.match(await q('.logged').textContent(),/50 kg × 7/);
  await press('repeat');
  assert.equal(await field(0,'reps').inputValue(),'7');
  await edit(0,'reps','6');
  await press('minimize');
  await tab('me');
  await press('history');
  assert.match(await q('.logged').textContent(),/50 kg × 7/);
  await press('resume');
  await cancel();
  assert.equal(await q('.resume').count(),0);
  await tab('me');
  assert.equal(await q('.history-card').count(),1);
  console.log('PASS first workout, save failure, timer, history and repeat');

  await scenario('plan');
  await start('push');
  await edit(0,'reps','7');
  await mark(0);
  assert.match(await at(0).locator('.previous').textContent(),/50 kg × 8/);
  await at(1).locator('[data-field="reps"]').click();
  await later(120);
  await shot('training');
  await press('hide-pad');
  await finish();
  await press('home');
  assert.equal(await q('.next-day').getAttribute('data-day'),'pull');
  assert.equal(await q('[data-day="push"]').getAttribute('data-version'),'B');
  await start('pull');
  await mark(0);
  await finish();
  await press('home');
  await start('legs');
  await mark(0);
  await finish();
  await press('home');
  assert.equal(await q('.next-day').getAttribute('data-day'),'push');
  assert.equal(await q('.next-day').getAttribute('data-version'),'B');
  await press('switch-plan');
  await press('use-plan','[data-plan="upperLower"]');
  assert.deepEqual(await q('.day').evaluateAll(items=>items.map(item=>item.dataset.day)),['upper','lower']);
  await start('upper');
  await mark(0);
  await finish();
  await press('home');
  assert.equal(await q('.next-day').getAttribute('data-day'),'lower');
  assert.equal(await q('[data-day="upper"]').getAttribute('data-version'),'B');
  await press('switch-plan');
  await press('use-plan','[data-plan="ppl"]');
  assert.equal(await q('.next-day').getAttribute('data-day'),'push');
  console.log('PASS upper-lower plan switching and rotation');

  await press('switch-plan');
  await press('use-plan','[data-plan="fullBody"]');
  assert.equal(await q('.day').count(),1);
  await tab('plans');
  await press('detail','[data-plan="ppl"]');
  await press('use-plan');
  assert.equal(await q('.next-day').getAttribute('data-version'),'B');
  console.log('PASS plan switching and full A/B rotation');

  // 每份计划独立维护进度，包括两个模板中同名的腿日。
  await tab('plans');
  await press('detail','[data-plan="fourDay"]');
  const fourDays=['chest','back','legs','arms'];
  for (const day of fourDays) {
    const group=q('[data-plan-day="'+day+'"]');
    const rows=group.locator('.template-row b');
    const versionA=await rows.allTextContents();
    assert.equal(versionA.length,3);
    await group.locator('[data-value="B"]').click();
    const versionB=await rows.allTextContents();
    assert.equal(versionB.length,3);
    assert.notDeepEqual(versionB,versionA);
  }
  await press('use-plan');
  assert.deepEqual(await q('.day').evaluateAll(items=>items.map(item=>item.dataset.day)),fourDays);
  await size(390,844);
  await shot('four-day');
  await targets('four-day mobile');
  await size(1280,920);
  for (const day of fourDays) {
    assert.equal(await q('.next-day').getAttribute('data-day'),day);
    await start(day);
    await mark(0);
    await finish();
    await press('home');
  }
  assert.equal(await q('.next-day').getAttribute('data-day'),'chest');
  assert.equal(await q('.next-day').getAttribute('data-version'),'B');
  await press('switch-plan');
  await press('use-plan','[data-plan="ppl"]');
  assert.equal(await q('.next-day').getAttribute('data-day'),'push');
  assert.equal(await q('.next-day').getAttribute('data-version'),'B');
  await press('switch-plan');
  await press('use-plan','[data-plan="fourDay"]');
  await start('back');
  await mark(0);
  await finish('advance');
  await press('home');
  assert.equal(await q('.next-day').getAttribute('data-day'),'legs');
  assert.equal(await q('[data-day="back"]').getAttribute('data-version'),'A');
  await page.reload();
  assert.equal(await q('.next-day').getAttribute('data-day'),'legs');
  await press('switch-plan');
  await press('use-plan','[data-plan="ppl"]');
  assert.equal(await q('.next-day').getAttribute('data-day'),'push');
  console.log('PASS four-day template, A/B contents, progress isolation and manual advance');

  await scenario('plan');
  await press('versions');
  await q('[data-day-id="pull"] [data-value="B"]').click();
  await dismiss();
  await start('pull');
  assert.equal(await q('h1').textContent(),'拉 B');
  await press('item-options');
  await press('replace');
  assert.equal(await q('[data-ex="bench"]').count(),0);
  await press('pick','[data-ex="row"]');
  assert.match(await q('.replacement').textContent(),/仅本次/);
  assert.equal(await field(0,'weight').inputValue(),'35');
  await mark(0);
  await press('minimize');
  await tab('plans');
  await press('detail','[data-plan="ppl"]');
  await q('[data-plan-day="pull"] [data-value="B"]').click();
  assert.equal(await q('[data-plan-day="pull"] .template-row b').first().textContent(),'杠铃俯身划船');
  await press('resume');
  await press('finish');
  await targets('manual choice');
  assert.match(await action('choice','[data-value="keep"]').textContent(),/推 A/);
  assert.match(await action('choice','[data-value="advance"]').textContent(),/腿 A/);
  assert(await action('confirm-finish').isDisabled());
  await shot('choice');
  await set('choice','keep');
  await press('confirm-finish');
  assert.match(await q('.logged h3').textContent(),/坐姿划船/);
  await press('me');
  await press('history');
  assert.match(await q('.logged h3').textContent(),/坐姿划船/);
  await tab('home');
  assert.equal(await q('.next-day').getAttribute('data-day'),'push');
  await start('pull');
  await mark(0);
  await finish('advance');
  await press('home');
  assert.equal(await q('.next-day').getAttribute('data-day'),'legs');
  assert.equal(await q('[data-day="pull"]').getAttribute('data-version'),'B');
  await scenario('plan');
  await press('versions');
  await q('[data-day-id="legs"] [data-value="B"]').click();
  await dismiss();
  await start('legs');
  await mark(0);
  await press('finish');
  assert.match(await q('.sheet-body').innerText(),/两种选择的后续顺序相同/);
  await dismiss();
  await cancel();
  assert.equal(await q('.next-day').getAttribute('data-day'),'push');
  console.log('PASS manual day choices, replacement, template isolation and cancellation');

  await scenario('recovery');
  await press('resume');
  assert.equal(await done(),2);
  assert.equal(await field(0,'weight').inputValue(),'60');
  assert.equal(await field(1,'weight').inputValue(),'62.5');
  assert.equal(await field(1,'reps').inputValue(),'6');
  assert.equal(await at(2).getAttribute('data-status'),'prefill');
  await at(0).scrollIntoViewIfNeeded();
  const box=await at(0).boundingBox();
  await page.mouse.move(box.x+box.width-86,box.y+box.height/2);
  await page.mouse.down();
  await page.mouse.move(box.x+18,box.y+box.height/2,{steps:8});
  await page.mouse.up();
  assert.equal(await done(),1);
  await press('undo');
  assert.equal(await done(),2);
  assert.equal(await field(0,'weight').inputValue(),'60');
  await at(1).locator('.row-options').click();
  await press('delete');
  await press('interrupt');
  await press('resume');
  await press('undo');
  assert.equal(await done(),2);
  assert.equal(await field(1,'weight').inputValue(),'62.5');
  await edit(2,'weight','57.5');
  await at(2).locator('.check-set').click();
  await press('interrupt');
  await later(650);
  await press('resume');
  assert.equal(await done(),2);
  await waitStatus(2,'failed');
  assert.equal(await field(2,'weight').inputValue(),'57.5');
  await press('retry');
  await waitStatus(2,'done');
  await page.reload();
  await press('resume');
  assert.equal(await done(),3);
  await finish();
  await press('me');
  assert.equal(await q('.history-card').count(),2);
  await page.reload();
  await tab('me');
  assert.equal(await q('.history-card').count(),2);
  console.log('PASS swipe, undo, interruption during save, reload and history uniqueness');

  await scenario('plan');
  await start('push');
  await press('item-options');
  await press('replace');
  await press('pick','[data-ex="incline"]');
  await mark(0);
  await press('pause');
  await at(1).locator('[data-field="reps"]').click();
  for (const [width,height] of [[320,568],[390,844],[430,932],[568,320],[768,1024],[1280,920]]) {
    for (const scale of ['100','150','200']) {
      for (const variant of ['light','dark']) {
        await size(1280,920);
        await set('theme',variant);
        await set('lang',variant==='light'?'zh':'en');
        await set('unit',variant==='light'?'kg':'lb');
        await page.selectOption('#scale',scale);
        await size(width,height);
        await later(90);
        const label=[width,height,variant,scale].join('/');
        await targets(label);
        await assertInView(field(1,'reps'),label+' reps',height<500);
        await assertInView(at(1).locator('.check-set'),label+' complete',true);
        for (const id of ['pause','more','less','skip','hide-pad']) await assertInView(action(id),label+' '+id,true);
        await field(1,'reps').click();
      }
    }
  }
  await size(1280,920);
  await set('theme','dark');
  await set('lang','en');
  await set('unit','lb');
  await page.selectOption('#scale','100');
  await press('hide-pad');
  await press('minimize');
  await page.waitForSelector('#toast',{state:'hidden'});
  await shot('resume');
  await targets('minimized');
  await size(390,844);
  await press('tools');
  await targets('demo tools');
  await press('interrupt');
  await press('resume');
  assert.equal(await done(),1);
  await at(1).locator('[data-field="reps"]').click();
  await later(120);
  await shot('keyboard');
  await press('hide-pad');
  await finish();
  await shot('summary');
  await press('me');
  await shot('history');
  await targets('history');
  console.log('Layout checks:', tested, 'smallest target:',smallest,'screenshots:',snapshots,'issues:',issues.length);
  assert.deepEqual(issues.slice(0,12),[]);
}
(async()=>{
  const browser=await chromium.launch({channel:'chrome',headless:true});
  console.log('Chrome',browser.version());
  try { await check(browser); }
  finally { await browser.close(); }
})().catch(error=>{console.error(error);process.exitCode=1});
