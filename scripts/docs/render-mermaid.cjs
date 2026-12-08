// © 2026 Bassam S Faraj Jr. All rights reserved.
//
// Renders every ```mermaid block in a Markdown file to a PNG, using Mermaid and Chromium.
//
//   npm install mermaid@11 playwright      (once, anywhere; then point NODE_PATH at it)
//   npx playwright install chromium        (once, if Chromium is not installed)
//   NODE_PATH=/path/to/node_modules node scripts/docs/render-mermaid.cjs BLUEPRINTS.md deliverables/diagrams
//
// Writes diagram-1.png, diagram-2.png, ... in the output folder, in the order the blocks appear.
// Nothing is sent anywhere: rendering happens in a local browser.

const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const [mdPath, outDir] = process.argv.slice(2);
if (!mdPath || !outDir) {
  console.error('usage: render-mermaid.cjs FILE.md OUTPUT_FOLDER');
  process.exit(2);
}

const md = fs.readFileSync(mdPath, 'utf8');
const blocks = [...md.matchAll(/```mermaid\n([\s\S]*?)```/g)].map((m) => m[1]);
if (blocks.length === 0) {
  console.error(`no mermaid blocks found in ${mdPath}`);
  process.exit(1);
}
fs.mkdirSync(outDir, { recursive: true });
const mermaidJs = fs.readFileSync(require.resolve('mermaid/dist/mermaid.min.js'), 'utf8');

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ deviceScaleFactor: 2, viewport: { width: 1600, height: 1000 } });
  await page.setContent('<!doctype html><html><body style="margin:0;padding:24px;background:#fff"><div id="stage"></div></body></html>');
  await page.addScriptTag({ content: mermaidJs });
  for (let i = 0; i < blocks.length; i++) {
    await page.evaluate(async ([code, id]) => {
      mermaid.initialize({ startOnLoad: false, theme: 'neutral', securityLevel: 'strict', flowchart: { htmlLabels: true, useMaxWidth: false } });
      const { svg } = await mermaid.render(id, code);
      document.getElementById('stage').innerHTML = svg;
    }, [blocks[i], `figure${i + 1}`]);
    const out = path.join(outDir, `diagram-${i + 1}.png`);
    await page.locator('#stage svg').screenshot({ path: out });
    console.log(`wrote ${out}`);
  }
  await browser.close();
})().catch((e) => {
  console.error(e);
  process.exit(1);
});
