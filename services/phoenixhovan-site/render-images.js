#!/usr/bin/env node
/*
 * render-images.js: draws share.png, apple-touch-icon.png and favicon.png
 * from images.html, so they can be redrawn whenever the card changes.
 *
 *   node services/phoenixhovan-site/render-images.js
 *
 * Needs Playwright with Chromium (as scripts/brand/render-media.js does) and
 * the internet, for the font from Google Fonts. The deploy step draws the
 * same three files with Cloudflare's browser from this same images.html.
 *
 * (c) 2026 Bassam S Faraj Jr. All rights reserved.
 */
const path = require('path');
const { chromium } = require('playwright');

// [element, file, transparent background]
const SHOTS = [
  ['#share', 'share.png', false],
  ['#touch', 'apple-touch-icon.png', false],
  ['#fav', 'favicon.png', true],
];

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1200, height: 1000 }, deviceScaleFactor: 1 });
  await page.goto('file://' + path.join(__dirname, 'images.html'));
  await page.waitForSelector('html.ready', { timeout: 20000 });
  for (const [selector, file, clear] of SHOTS) {
    await page.locator(selector).screenshot({ path: path.join(__dirname, file), omitBackground: clear });
    console.log('wrote', path.join('services/phoenixhovan-site', file));
  }
  await browser.close();
})().catch((err) => {
  console.error(err);
  process.exit(1);
});
