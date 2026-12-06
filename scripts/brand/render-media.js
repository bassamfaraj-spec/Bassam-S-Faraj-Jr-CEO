#!/usr/bin/env node
/*
 * render-media.js — draws the "What's coming next" and ClassyBassy Stories
 * and posts from text, so they can be redrawn whenever the words change.
 *
 *   node scripts/brand/render-media.js        # writes branding/media/...
 *
 * Needs Playwright with Chromium (preinstalled on the cloud machine; on a
 * Mac: npm i -g playwright && npx playwright install chromium).
 * Then scripts/brand/make-reel.sh turns the Stories into the Reel.
 *
 * (c) 2026 Bassam S Faraj Jr. All rights reserved.
 */
const path = require('path');
const fs = require('fs');
const { chromium } = require('playwright');

const ROOT = path.resolve(__dirname, '..', '..');
const OUT = path.join(ROOT, 'branding', 'media');
const STORIES = path.join(OUT, 'stories');

const EMBER = '#D2461F', GOLD = '#E8B21E', ROSE = '#E2577E', INK = '#FFF7F2', CHAR = '#141214';
const ORBITS = [
  ['Going Beyond', 'The work, in the open', '#FF7A4D'],
  ['Echo Frequency', 'Music, first verse to master', '#9B84FF'],
  ['Metasphere', 'Series and stories', '#4CC0F0'],
  ['NovaLatch', 'An invention, sketch to prototype', '#F2C94C'],
  ['BSFJ Studio OS', 'The software running the studio', '#3ED1A8'],
  ['ClassyBassy', 'Style, tech and leisure', '#F27BA0'],
];

const flame = (size) => `<svg width="${size}" height="${size * 1.25}" viewBox="0 0 64 80" aria-hidden="true">
  <defs><linearGradient id="fl" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="${EMBER}"/><stop offset="1" stop-color="#FFB36B"/></linearGradient></defs>
  <path d="M32 2C36 18 52 26 52 46C52 64 42 76 32 78C22 76 12 64 12 46C12 34 20 28 22 18C26 26 28 30 30 32C30 22 30 12 32 2Z" fill="url(#fl)"/>
  <path d="M32 40C35 48 42 52 42 60C42 68 37 73 32 74C27 73 22 68 22 60C22 54 26 51 27 46C29 50 31 51 31 52C31 48 31 44 32 40Z" fill="${CHAR}" opacity=".35"/></svg>`;

// Deterministic star field.
function stars(w, h, n, seed) {
  let s = seed;
  const rnd = () => ((s = (s * 16807) % 2147483647) / 2147483647);
  let dots = '';
  for (let i = 0; i < n; i++) {
    const r = (rnd() * 2.2 + 0.8).toFixed(1);
    dots += `<circle cx="${(rnd() * w).toFixed(0)}" cy="${(rnd() * h).toFixed(0)}" r="${r}" fill="#fff" opacity="${(rnd() * 0.5 + 0.2).toFixed(2)}"/>`;
  }
  return `<svg class="stars" viewBox="0 0 ${w} ${h}" aria-hidden="true">${dots}</svg>`;
}

function page({ w, h, glow, body, seed = 7 }) {
  return `<!doctype html><html><head><meta charset="utf-8"><style>
*{box-sizing:border-box;margin:0;padding:0}
html,body{width:${w}px;height:${h}px;overflow:hidden}
body{font-family:Inter,sans-serif;color:${INK};background:${CHAR};position:relative;
  background:radial-gradient(${w * 1.1}px ${h * 0.55}px at 50% 42%, ${glow} 0%, rgba(20,18,20,0) 70%), ${CHAR}}
.stars{position:absolute;inset:0;width:100%;height:100%}
.f{position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center;padding:0 90px}
.d{font-family:"Inter Display",Inter,sans-serif}
.k{font-size:40px;letter-spacing:.32em;font-weight:600;text-transform:uppercase;opacity:.85}
.mute{color:rgba(255,247,242,.72)}
.ember{color:${EMBER}} .rose{color:${ROSE}} .gold{color:${GOLD}}
.grad{background:linear-gradient(180deg,#FFB36B,${EMBER});-webkit-background-clip:text;background-clip:text;color:transparent}
.rule{width:220px;height:4px;background:${GOLD};border-radius:2px;margin:46px auto}
.top{position:absolute;top:150px;left:0;right:0;text-align:center}
.bottom{position:absolute;bottom:150px;left:0;right:0;text-align:center;font-size:38px;font-weight:600}
</style></head><body>${stars(w, h, Math.round(w * h / 9000), seed)}${body}</body></html>`;
}

const S = { w: 1080, h: 1920 };
const credit = `<div class="top k">The Brand of Bassam</div>`;
const tag = `<div class="bottom mute">The Network Beyond · 3.26.27</div>`;

const frames = [
  ['stories/whats-next-1-coming.png', S, 'rgba(122,31,12,.95)', `${credit}
    <div class="f">${flame(150)}
      <div class="d" style="font-size:150px;font-weight:900;line-height:.95;margin-top:60px">SOMETHING<br>IS COMING</div>
      <div class="d grad" style="font-size:230px;font-weight:900;line-height:1;margin-top:40px;letter-spacing:-.02em">3.26.27</div>
    </div>${tag}`],
  ['stories/whats-next-2-network.png', S, 'rgba(122,31,12,.9)', `
    <div class="f">
      <div class="k">The Eotheverse presents</div>
      <div class="d" style="font-size:190px;font-weight:900;line-height:.92;margin:70px 0;letter-spacing:-.01em">THE<br>NETWORK<br><span class="grad">BEYOND</span></div>
      <div style="font-size:52px;font-weight:300">from The Brand of Bassam</div>
    </div>${tag}`],
  ['stories/whats-next-3-orbits.png', S, 'rgba(70,30,90,.85)', `${credit}
    <div class="f" style="align-items:stretch">
      <div class="d" style="font-size:118px;font-weight:900;line-height:.95;text-align:center;margin-bottom:70px">SIX ORBITS.<br><span class="grad">ONE NETWORK.</span></div>
      ${ORBITS.map(([n, t, c]) => `<div style="display:flex;align-items:center;gap:34px;margin:20px 0;text-align:left">
        <span style="flex:none;width:58px;height:58px;border-radius:50%;background:${c};box-shadow:0 0 40px ${c}"></span>
        <span><span class="d" style="display:block;font-size:62px;font-weight:800;line-height:1.05">${n}</span>
        <span class="mute" style="display:block;font-size:36px;margin-top:4px">${t}</span></span></div>`).join('')}
    </div>${tag}`],
  ['stories/whats-next-4-vote.png', S, 'rgba(122,31,12,.85)', `${credit}
    <div class="f" style="justify-content:flex-start;padding-top:330px">
      <div class="d" style="font-size:132px;font-weight:900;line-height:.95">YOU PICK<br>WHICH ORBIT<br><span class="grad">OPENS FIRST</span></div>
      <svg width="760" height="760" viewBox="0 0 760 760" style="margin-top:40px" aria-hidden="true">
        <circle cx="380" cy="380" r="300" fill="none" stroke="rgba(255,247,242,.22)" stroke-width="3" stroke-dasharray="6 14"/>
        <circle cx="380" cy="380" r="190" fill="none" stroke="rgba(255,247,242,.16)" stroke-width="3"/>
        <circle cx="380" cy="380" r="64" fill="url(#core)"/>
        <defs><radialGradient id="core"><stop offset="0" stop-color="#FFB36B"/><stop offset="1" stop-color="${EMBER}"/></radialGradient></defs>
        ${ORBITS.map(([n, , c], i) => { const a = i / 6 * Math.PI * 2 - Math.PI / 2, r = i % 2 ? 190 : 300;
          return `<circle cx="${(380 + r * Math.cos(a)).toFixed(0)}" cy="${(380 + r * Math.sin(a)).toFixed(0)}" r="${i % 2 ? 40 : 52}" fill="${c}"/>`; }).join('')}
      </svg>
    </div><div class="bottom mute">Vote in The Network Beyond</div>`],
  ['stories/whats-next-5-classybassy.png', S, 'rgba(226,87,126,.55)', `${credit}
    <div class="f">
      <div class="k">And introducing</div>
      <div class="d rose" style="font-size:200px;font-weight:900;line-height:.9;margin:70px 0 10px;letter-spacing:-.01em">CLASSY<br>BASSY</div>
      <div class="rule"></div>
      <div class="d" style="font-size:72px;font-weight:700">Style · Tech · Leisure</div>
      <div class="mute" style="font-size:44px;margin-top:30px">@classybassy</div>
    </div>${tag}`],
  ['stories/whats-next-6-follow.png', S, 'rgba(122,31,12,.95)', `
    <div class="f">${flame(120)}
      <div class="d" style="font-size:150px;font-weight:900;line-height:.95;margin-top:60px">MARCH 26,<br><span class="grad">2027</span></div>
      <div style="font-size:50px;font-weight:300;margin:40px 0 80px">The Eotheverse presents The Network Beyond</div>
      <div class="d" style="font-size:58px;font-weight:700;line-height:1.5">@bassamanova<br>@classybassy<br><span class="mute" style="font-weight:600">X</span> @Bassam_AnovA</div>
    </div><div class="bottom">Let's go beyond.</div>`],
  ['stories/classybassy-1-open.png', S, 'rgba(226,87,126,.6)', `
    <div class="top k gold" style="font-size:32px;letter-spacing:.2em">An orbit of The Network Beyond</div>
    <div class="f">
      <div class="d rose" style="font-size:200px;font-weight:900;line-height:.9;letter-spacing:-.01em">CLASSY<br>BASSY</div>
      <div class="d" style="font-size:120px;font-weight:900;margin-top:30px">IS OPEN.</div>
      <div class="rule"></div>
      <div style="font-size:52px;font-weight:300;line-height:1.3">Style, tech and leisure picks<br>from Bassam S Faraj Jr</div>
    </div><div class="bottom">@classybassy</div>`],
  ['stories/classybassy-2-pillars.png', S, 'rgba(226,87,126,.5)', `
    <div class="top k gold">ClassyBassy</div>
    <div class="f" style="justify-content:flex-start;padding-top:360px">
      <div class="d" style="font-size:170px;font-weight:900;line-height:1">STYLE</div><div class="rule" style="margin:36px auto"></div>
      <div class="d rose" style="font-size:170px;font-weight:900;line-height:1">TECH</div><div class="rule" style="margin:36px auto"></div>
      <div class="d" style="font-size:170px;font-weight:900;line-height:1">LEISURE</div>
      <div style="font-size:56px;font-weight:600;margin-top:90px">Which first?</div>
    </div>`],
  ['stories/classybassy-3-follow.png', S, 'rgba(226,87,126,.6)', `
    <div class="f">
      <div class="d" style="font-size:150px;font-weight:900;line-height:.95">THREE PICKS<br><span class="rose">A WEEK.</span></div>
      <div class="rule"></div>
      <div class="d" style="font-size:70px;font-weight:700">Follow @classybassy</div>
      <div class="mute" style="font-size:42px;margin-top:40px;line-height:1.4">An orbit of The Network Beyond<br>3.26.27</div>
    </div>`],
  ['classybassy-launch-post.png', { w: 1080, h: 1350 }, 'rgba(226,87,126,.6)', `
    <div class="f">
      <div class="k gold" style="font-size:30px;letter-spacing:.18em">An orbit of The Network Beyond</div>
      <div class="d rose" style="font-size:190px;font-weight:900;line-height:.9;margin-top:50px;letter-spacing:-.01em">CLASSY<br>BASSY</div>
      <div class="d" style="font-size:104px;font-weight:900;margin-top:20px">IS OPEN.</div>
      <div class="rule" style="margin:40px auto"></div>
      <div class="d" style="font-size:60px;font-weight:700">Style · Tech · Leisure</div>
      <div class="mute" style="font-size:40px;margin-top:22px">Picks I actually live with.</div>
    </div><div class="bottom" style="bottom:70px;font-size:34px">@classybassy · 3.26.27</div>`],
];

(async () => {
  fs.mkdirSync(STORIES, { recursive: true });
  const browser = await chromium.launch();
  const ctx = await browser.newContext({ deviceScaleFactor: 1 });
  const pg = await ctx.newPage();
  let seed = 11;
  for (const [file, size, glow, body] of frames) {
    await pg.setViewportSize({ width: size.w, height: size.h });
    await pg.setContent(page({ w: size.w, h: size.h, glow, body, seed: seed += 13 }), { waitUntil: 'load' });
    await pg.evaluate(() => document.fonts.ready);
    const out = path.join(OUT, file);
    await pg.screenshot({ path: out, type: 'png' });
    console.log('wrote', path.relative(ROOT, out));
  }
  await browser.close();
})().catch((e) => { console.error(e); process.exit(1); });
