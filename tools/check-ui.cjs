// 本地 UI 样例检查。使用开发环境的 Playwright，预览本身不依赖 Node。
'use strict';
const { chromium } = require('playwright');
const assert = require('node:assert/strict');
const { join } = require('node:path');
const { pathToFileURL } = require('node:url');
const dir = join(__dirname, '..', 'assets', 'ui');
const source = pathToFileURL(join(dir, 'preview.html')).href;
const exportPng = process.argv.includes('--screenshots');
const results = { layouts: 0, controls: 0, minWidth: Infinity, minHeight: Infinity, padCases: 0 };
const list = (page, selector) => page.locator(selector + ':visible');
const preset = (page, value) => page.click('[data-control="preset"] [data-value="' + value + '"]');
const change = (page, name, value) => page.click('[data-control="' + name + '"] [data-value="' + value + '"]');
const screen = (page, width, height) => page.setViewportSize({width, height});

async function checkLayouts(page) {
  const issues = [];
  for (const [width, height] of [[320,640],[390,844],[430,900],[768,1024],[960,760],[1344,920]]) {
    await screen(page, width, height);
    const report = await page.evaluate(() => {
      const $ = selector => document.querySelector(selector);
      const press = (name, value) => $('[data-control="' + name + '"] [data-value="' + value + '"]').click();
      const problems = [];
      let layouts = 0, controls = 0, minWidth = Infinity, minHeight = Infinity;
      for (const lang of ['zh','en']) for (const unit of ['kg','lb']) {
        press('lang',lang);
        press('unit',unit);
        for (const scale of ['100','150','200']) for (const long of [false,true]) {
          $('#scale').value = scale;
          $('#scale').dispatchEvent(new Event('change'));
          if ($('#long').getAttribute('aria-pressed') !== String(long)) $('#long').click();
          for (const theme of ['light','dark']) {
            press('visible',theme);
            const sample = $('.workout[data-theme="' + theme + '"]');
            const key = [innerWidth,lang,unit,scale,long,theme].join('/');
            const require = (ok, what) => { if (!ok) problems.push([key,what]); };
            require(sample.offsetWidth > 0, 'sample hidden');
            require(document.documentElement.scrollWidth <= innerWidth, 'horizontal scrolling');
            require(sample.querySelector('.weight input').value === (unit === 'kg' ? '50' : '110.2'), 'unit');
            require(sample.querySelector('.exercise-title').textContent.length >= (long ? 15 : 4), 'name');
            require(parseFloat(getComputedStyle(sample.querySelector('.reps input')).fontSize) === 18 * Number(scale) / 100, 'scale');
            const elements = document.querySelectorAll('button,input,select,.countdown,.exercise-title,.history,.row,.rest,.day,.sheet,.failure');
            for (const el of elements) {
              const box = el.getBoundingClientRect();
              if (!box.width || el.closest('[data-theme]')?.dataset.theme === (theme === 'light' ? 'dark' : 'light')) continue;
              const label = el.getAttribute('aria-label') || el.className || el.innerText;
              require(el.scrollWidth <= el.clientWidth + 1, 'overflow ' + label);
              if (!el.matches('button,input,select')) continue;
              minWidth = Math.min(minWidth,box.width);
              minHeight = Math.min(minHeight,box.height);
              require(box.width >= 48 && box.height >= 48, 'target ' + label);
              require(Boolean(el.innerText.trim() || el.getAttribute('aria-label')), 'name ' + el.outerHTML.slice(0,100));
              controls++;
            }
            layouts++;
          }
        }
      }
      return {layouts, controls, minWidth, minHeight, problems};
    });
    issues.push(...report.problems);
    results.layouts += report.layouts;
    results.controls += report.controls;
    results.minWidth = Math.min(results.minWidth, report.minWidth);
    results.minHeight = Math.min(results.minHeight, report.minHeight);
    await page.click('#reset');
  }
  assert.deepEqual(issues.slice(0,8), []);
}

// 在实际元素上找不透明的底色。透明度、渐变或叠层变化需要另外取样。
async function checkContrast(page) {
  const records = await page.evaluate(() => {
    function luminance(color) {
      const [r,g,b] = color.match(/[\d.]+/g).map(Number).map(c => c / 255)
        .map(c => c <= .04045 ? c / 12.92 : ((c + .055) / 1.055) ** 2.4);
      return .2126 * r + .7152 * g + .0722 * b;
    }
    function ratio(a,b) {
      const x = luminance(a), y = luminance(b);
      return (Math.max(x,y) + .05) / (Math.min(x,y) + .05);
    }
    const rows = [];
    for (const theme of ['light','dark']) {
      const find = key => document.querySelector('[data-theme="' + theme + '"] ' + key);
      const capture = (label, key, property = 'color', minimum = 4.5) => {
        const el = find(key);
        let parent = el;
        while (getComputedStyle(parent).backgroundColor === 'rgba(0, 0, 0, 0)') parent = parent.parentElement;
        const fg = getComputedStyle(el)[property];
        const bg = getComputedStyle(parent).backgroundColor;
        rows.push({theme,label,fg,bg,ratio:ratio(fg,bg),minimum});
      };
      const load = name => document.querySelector('[data-control="preset"] [data-value="' + name + '"]').click();
      load('prefill');
      capture('正文','.exercise-title');
      capture('列名','.table-head');
      capture('上次记录（已完成）','.fixed .history');
      capture('已完成数字','.fixed .weight-number');
      capture('预填数字','.weight input');
      capture('输入边线','.weight input','borderTopColor',3);
      capture('未勾选圈','.complete span','borderTopColor',3);
      capture('完成勾','.checked','color',3);
      capture('下一次','.day-label');
      capture('主按钮','.solid');
      capture('禁用','.off');
      capture('错误提示','.failure');
      capture('休息数字','.countdown');
      capture('播放图形','[data-action="play"]','color',3);
      capture('休息增减','[data-action="more"]');
      capture('计时标签','.rest-label');
      load('invalid');
      capture('错误数字','.reps input');
      capture('字段提示','.feedback');
      load('edited');
      capture('编辑数字','.weight input');
      load('done');
      capture('完成反馈','.feedback');
    }
    return rows;
  });
  for (const item of records) assert(item.ratio >= item.minimum, JSON.stringify(item));
  console.table(records.slice(0,records.length/2).map((item,i) => ({
    element:item.label, light:item.ratio.toFixed(2), dark:records[i+records.length/2].ratio.toFixed(2)
  })));
  await page.click('#reset');
}

async function checkActions(page) {
  await screen(page,1344,920);
  const edit = page.locator('[data-theme="light"] .reps input');
  const kg = page.locator('[data-theme="light"] .weight input');
  const mark = page.locator('[data-theme="light"] .complete');
  const status = name => page.waitForSelector('.workout[data-phase="' + name + '"]');
  await edit.fill('7');
  assert.equal(await page.locator('[data-theme="dark"] .reps input').inputValue(),'7');
  assert.equal(await mark.getAttribute('aria-pressed'),'false');
  await page.click('#fail-once');
  await mark.dblclick({delay:30});
  await status('saving');
  assert(await mark.isDisabled());
  await status('failed');
  assert.equal(await edit.inputValue(),'7');
  assert.equal(await mark.getAttribute('aria-pressed'),'false');
  await page.click('[data-theme="dark"] [data-action="retry-set"]');
  await status('done');
  for (const theme of ['light','dark']) {
    const row = page.locator('[data-theme="' + theme + '"] .editable');
    assert.equal(await row.locator('.history').textContent(),'50 kg × 8');
    assert.equal(await row.locator('.reps input').inputValue(),'7');
    assert.equal(await row.locator('.complete').getAttribute('aria-pressed'),'true');
    assert.equal(await row.locator('.reps input').getAttribute('readonly'),'');
  }
  await page.click('[data-action="reopen"]');
  for (const bad of ['','-1','3.1','abc']) {
    await edit.fill(bad);
    assert.equal(await edit.getAttribute('aria-invalid'),'true');
    assert(await mark.isDisabled());
    assert.equal(await edit.inputValue(), bad);
  }
  await edit.fill('7');
  await kg.fill('-10');
  assert.equal(await kg.getAttribute('aria-invalid'),'true');
  assert(await mark.isDisabled());
  await kg.fill('52.75');
  await change(page,'unit','lb');
  assert.equal(await kg.inputValue(),'116.3');
  await change(page,'unit','kg');
  assert.equal(await kg.inputValue(),'52.75');
  assert.equal(await edit.inputValue(),'7');
  await mark.click();
  await status('saving');
  await page.click('#reset');
  await page.waitForTimeout(950);
  await status('prefill');
  assert.equal(await edit.inputValue(),'8');
  const timer = page.locator('.rest').first();
  const action = name => timer.locator('[data-action="' + name + '"]').click();
  const time = () => timer.locator('.countdown').textContent();
  await action('more');
  assert.equal(await time(),'01:45');
  await action('less');
  assert.equal(await time(),'01:30');
  await action('play');
  await page.waitForFunction(() => document.querySelector('.countdown').textContent !== '01:30');
  await action('play');
  const paused = await time();
  await page.waitForTimeout(1100);
  assert.equal(await time(),paused);
  await action('skip');
  assert.equal(await time(),'00:00');
  assert(await timer.locator('[data-action="skip"]').isDisabled());
  await action('play');
  assert.equal(await time(),'01:30');
  const pull = page.locator('[data-day="pull"]').first();
  await pull.scrollIntoViewIfNeeded();
  const box = await pull.boundingBox();
  await page.mouse.click(box.x + box.width - 2, box.y + box.height / 2);
  assert.equal(await pull.getAttribute('aria-pressed'),'true');
  assert.equal(await page.locator('[data-day="push"]').first().getAttribute('aria-pressed'),'false');
  assert(await page.locator('.off').first().isDisabled());
  await page.click('#reset');
}

async function checkKeyboard(page) {
  for (const [width,height] of [[320,640],[390,844]]) for (const scale of ['100','200']) {
    for (const theme of ['light','dark']) {
      await screen(page,width,height);
      await page.click('#reset');
      await change(page,'visible',theme);
      await change(page,'lang',theme === 'dark' ? 'en' : 'zh');
      await change(page,'unit',theme === 'dark' ? 'lb' : 'kg');
      await page.selectOption('#scale',scale);
      await page.click('#long');
      await page.click('#keyboard');
      await page.waitForFunction(() => document.activeElement.matches('.reps input'));
      await page.click('[data-key="7"]');
      assert.equal(await list(page,'.reps input').inputValue(),'7');
      const top = (await page.locator('#pad').boundingBox()).y;
      const targets = ['.reps input','.weight input','.complete','[data-action="play"]','[data-action="skip"]'];
      for (const key of targets) {
        const el = list(page,key);
        const visible = async () => {
          const box = await el.boundingBox();
          return box.y >= 0 && box.y + box.height <= top;
        };
        if (scale === '200' && !await visible()) {
          await el.evaluate(node=>node.scrollIntoView({block:'center'}));
        }
        assert(await visible(), [key,width,height,scale,theme].join(' '));
        assert(await el.evaluate(node => {
          const r = node.getBoundingClientRect();
          return node.contains(document.elementFromPoint(r.left + r.width/2, r.top + r.height/2));
        }));
      }
      assert(await page.evaluate(() => [...document.querySelectorAll('#pad button')].every(b => b.offsetWidth >= 48 && b.offsetHeight >= 48)));
      results.padCases++;
      await page.keyboard.press('Escape');
      assert(await page.locator('#pad').isHidden());
    }
  }
  await page.click('#reset');
}

async function screenshots(page) {
  const save = name => page.screenshot({path:join(dir,name + '.png')});
  await screen(page,1280,874);
  await page.reload();
  await page.mouse.move(0,0);
  await save('preview');
  await screen(page,320,640);
  await change(page,'lang','en');
  await change(page,'unit','lb');
  await change(page,'visible','dark');
  await page.click('#keyboard');
  await page.click('[data-key="7"]');
  await page.mouse.move(0,0);
  await save('keyboard');
  await page.keyboard.press('Escape');
  await screen(page,390,844);
  await page.selectOption('#scale','200');
  await page.click('#long');
  await list(page,'.editable').evaluate(el=>el.scrollIntoView({block:'start'}));
  await page.mouse.move(0,0);
  await save('large-type');
  await screen(page,1280,874);
  await page.reload();
  await preset(page,'failed');
  await page.mouse.move(0,0);
  await page.evaluate(()=>scrollTo(0,0));
  await save('retry');
}

(async () => {
  const browser = await chromium.launch({channel:'chrome',headless:true});
  try {
    const page = await browser.newPage({offline:true,viewport:{width:1344,height:920}});
    page.setDefaultTimeout(5000);
    console.log('Chrome',browser.version());
    const errors = [];
    page.on('pageerror', e=>errors.push(String(e)));
    page.on('request', request=>{if(!request.url().startsWith('file:')) errors.push(request.url());});
    await page.goto(source);
    await checkContrast(page);
    await checkLayouts(page);
    await checkActions(page);
    await checkKeyboard(page);
    if (exportPng) await screenshots(page);
    assert.deepEqual(errors,[]);
    console.log('PASS', results);
  } finally {
    await browser.close();
  }
})().catch(err=>{console.error(err);process.exitCode=1});
