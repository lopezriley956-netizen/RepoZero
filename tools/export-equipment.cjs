// 与 01-03 共用器械源稿，按 4 倍输出透明位图，应用离线直接加载。
'use strict';
const { chromium } = require('playwright');
const { resolve } = require('node:path');
const { pathToFileURL } = require('node:url');
const { mkdirSync } = require('node:fs');

async function exportEquipment() {
  const root = resolve(__dirname, '..', 'assets');
  const folder = resolve(root, 'equipment');
  mkdirSync(folder, { recursive: true });
  const browser = await chromium.launch({ channel: 'chrome', headless: true });
  try {
    const page = await browser.newPage({
      offline: true, viewport: { width: 160, height: 112 }, deviceScaleFactor: 4,
    });
    for (const name of ['push', 'pull', 'legs', 'arms']) {
      await page.goto(pathToFileURL(resolve(root, 'prototype/art', name + '.svg')).href);
      await page.locator('svg').screenshot({
        omitBackground: true, path: resolve(folder, name + '.png'),
      });
    }
  } finally {
    await browser.close();
  }
}

exportEquipment().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
