// 在已有 Playwright 和 Chrome 的环境中运行。构建应用时直接使用已导出的图片。
'use strict';
const { chromium } = require('playwright');
const { readFileSync } = require('node:fs');
const { resolve } = require('node:path');
const { pathToFileURL } = require('node:url');

async function exportIcons() {
  const root = resolve(__dirname, '..');
  const ios = 'ios/Runner/Assets.xcassets';
  const android = 'android/app/src/main/res';
  const browser = await chromium.launch({ channel: 'chrome', headless: true });
  try {
    const page = await browser.newPage({ offline: true, deviceScaleFactor: 1 });
    await page.goto(pathToFileURL(resolve(root, 'assets/brand/purerep-brand.svg')).href);

    async function render(file, size, square = false) {
      await page.setViewportSize({ width: size, height: size });
      await page.locator('svg').evaluate((svg, { size, square }) => {
        svg.setAttribute('width', size);
        svg.setAttribute('height', size);
        // iOS 自行裁切桌面图标，整张底板必须不透明。
        if (square) svg.querySelector('rect').setAttribute('rx', '0');
      }, { size, square });
      await page.screenshot({ path: resolve(root, file), omitBackground: !square });
    }

    await render('assets/brand/purerep-brand.png', 352);
    for (const [density, size] of Object.entries({
      mdpi: 48, hdpi: 72, xhdpi: 96, xxhdpi: 144, xxxhdpi: 192,
    })) {
      await render(`${android}/mipmap-${density}/ic_launcher.png`, size);
    }
    for (const scale of [1, 2, 3]) {
      const suffix = scale === 1 ? '' : `@${scale}x`;
      await render(`${ios}/LaunchImage.imageset/LaunchImage${suffix}.png`, 88 * scale);
    }
    const catalog = `${ios}/AppIcon.appiconset`;
    const icons = JSON.parse(readFileSync(resolve(root, catalog, 'Contents.json'), 'utf8'));
    const rendered = new Set();
    for (const { filename, size, scale } of icons.images) {
      if (rendered.has(filename)) continue;
      await render(`${catalog}/${filename}`, parseFloat(size) * parseFloat(scale), true);
      rendered.add(filename);
    }
  } finally {
    await browser.close();
  }
}

exportIcons().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
