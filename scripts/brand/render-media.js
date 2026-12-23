#!/usr/bin/env node
/*
 * render-media.js — draws the "What's coming next" and ClassyBassy Stories
 * and posts from text, so they can be redrawn whenever the words change.
 *
 *   node scripts/brand/render-media.js             # writes branding/media/...
 *   node scripts/brand/render-media.js metasphere  # only files whose path has that word
 *
 * Needs Playwright with Chromium (preinstalled on the cloud machine; on a
 * Mac: npm i -g playwright && npx playwright install chromium).
 * Then scripts/brand/make-reel.sh turns the Stories into the Reel, and
 * scripts/brand/make-studio-os-reel.sh puts a screen recording of the app
 * between the Studio OS title and vote cards.
 *
 * (c) 2026 Bassam S Faraj Jr. All rights reserved.
 */
const path = require('path');
const fs = require('fs');
const { chromium } = require('playwright');

const ROOT = path.resolve(__dirname, '..', '..');
const OUT = path.join(ROOT, 'branding', 'media');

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

// Orbit spotlight: Metasphere, the Dec 23 carousel. Four 1080x1350 slides,
// since X takes up to four images. The logline is the one Bassam picks in
// branding/METASPHERE-SPOTLIGHT.md: change it here, then run
//   node scripts/brand/render-media.js metasphere
const CYAN = '#4CC0F0';
const METASPHERE_LOGLINE = 'A broke young filmmaker stumbles into the Metasphere, a hidden world where every story ever told is still playing out, and has to repair the ones that are breaking before their endings spill into ours.';
const P = { w: 1080, h: 1350 };
const esc = (t) => t.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
// Styles for an orbit spotlight; .cy, .cgrad and .crule take the orbit's color.
const spotStyle = (col, light) => `<style>
.cy{color:${col}}
.cgrad{background:linear-gradient(180deg,${light},${col});-webkit-background-clip:text;background-clip:text;color:transparent}
.crule{width:200px;height:4px;background:${col};border-radius:2px;margin:44px auto 36px}
.ptop{position:absolute;top:96px;left:0;right:0;text-align:center}
.pbottom{position:absolute;bottom:72px;left:0;right:0;text-align:center;font-size:34px;font-weight:600}
</style>`;
const metaStyle = spotStyle(CYAN, '#D9F4FF');
const metaTag = '<div class="pbottom mute">The Network Beyond · 3.26.27</div>';

// Key art: a wireframe world of story panels with a lit doorway at its heart.
// It suits live action or animation, and shows no faces or likenesses.
function metasphereArt(size) {
  const c = size / 2, R = size * 0.4, rx = R * 1.2, ry = R * 0.36;
  let s = 97;
  const rnd = () => ((s = (s * 16807) % 2147483647) / 2147483647);
  let grid = '';
  for (let i = 0; i < 12; i++) {
    grid += `<ellipse cx="${c}" cy="${c}" rx="${(Math.abs(Math.cos(i * Math.PI / 12)) * R).toFixed(1)}" ry="${R}"/>`;
  }
  for (const deg of [-60, -40, -20, 0, 20, 40, 60]) {
    const p = deg * Math.PI / 180, w = Math.cos(p) * R;
    grid += `<ellipse cx="${c}" cy="${(c + Math.sin(p) * R).toFixed(1)}" rx="${w.toFixed(1)}" ry="${(w * 0.14).toFixed(1)}"/>`;
  }
  const tints = [CYAN, CYAN, CYAN, '#9B84FF', '#FF7A4D', '#F27BA0', '#F2C94C'];
  let panels = '';
  for (let i = 0; i < 30; i++) {
    const lon = (rnd() * 2 - 1) * 1.25, lat = (rnd() * 2 - 1) * 1.05;
    const x = c + Math.sin(lon) * Math.cos(lat) * R, y = c + Math.sin(lat) * R;
    const depth = Math.cos(lon) * Math.cos(lat);
    if (Math.abs(x - c) < size * 0.1 && Math.abs(y - c) < size * 0.17) continue;  // keep the doorway clear
    const w = (18 + rnd() * 34) * (0.45 + depth * 0.75), h = w * (0.56 + rnd() * 0.3);
    panels += `<rect x="${(x - w / 2).toFixed(1)}" y="${(y - h / 2).toFixed(1)}" width="${w.toFixed(1)}" height="${h.toFixed(1)}" rx="${(w * 0.12).toFixed(1)}" fill="${tints[i % tints.length]}" opacity="${(0.25 + depth * 0.55).toFixed(2)}"/>`;
  }
  const dw = size * 0.11, dh = size * 0.2, tilt = `rotate(-14 ${c} ${c})`;
  return `<svg width="${size}" height="${size}" viewBox="0 0 ${size} ${size}" aria-hidden="true">
  <defs>
    <radialGradient id="mglow"><stop offset="0" stop-color="${CYAN}" stop-opacity=".45"/><stop offset=".6" stop-color="${CYAN}" stop-opacity=".12"/><stop offset="1" stop-color="${CYAN}" stop-opacity="0"/></radialGradient>
    <linearGradient id="door" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFFFFF"/><stop offset="1" stop-color="#BDEBFF"/></linearGradient>
    <linearGradient id="beam" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#D9F4FF" stop-opacity=".5"/><stop offset="1" stop-color="#D9F4FF" stop-opacity="0"/></linearGradient>
    <filter id="soft" x="-80%" y="-80%" width="260%" height="260%"><feGaussianBlur stdDeviation="${(size * 0.025).toFixed(1)}"/></filter>
  </defs>
  <circle cx="${c}" cy="${c}" r="${(R * 1.25).toFixed(1)}" fill="url(#mglow)"/>
  <ellipse cx="${c}" cy="${c}" rx="${rx.toFixed(1)}" ry="${ry.toFixed(1)}" fill="none" stroke="${GOLD}" stroke-opacity=".28" stroke-width="3" transform="${tilt}"/>
  <g fill="none" stroke="${CYAN}" stroke-opacity=".3" stroke-width="2">${grid}</g>
  <circle cx="${c}" cy="${c}" r="${R}" fill="none" stroke="${CYAN}" stroke-opacity=".75" stroke-width="3"/>
  ${panels}
  <path d="M${c - dw / 2} ${c + dh / 2} L${c + dw / 2} ${c + dh / 2} L${c + dw * 1.7} ${c + dh * 1.5} L${c - dw * 1.7} ${c + dh * 1.5} Z" fill="url(#beam)"/>
  <rect x="${c - dw * 0.75}" y="${c - dh * 0.62}" width="${dw * 1.5}" height="${dh * 1.24}" rx="${dw * 0.75}" fill="#9FE3FF" filter="url(#soft)" opacity=".85"/>
  <path d="M${c - dw / 2} ${c + dh / 2} L${c - dw / 2} ${c - dh / 2 + dw / 2} A${dw / 2} ${dw / 2} 0 0 1 ${c + dw / 2} ${c - dh / 2 + dw / 2} L${c + dw / 2} ${c + dh / 2} Z" fill="url(#door)"/>
  <g transform="${tilt}">
    <path d="M${(c - rx).toFixed(1)} ${c} A${rx.toFixed(1)} ${ry.toFixed(1)} 0 0 0 ${(c + rx).toFixed(1)} ${c}" fill="none" stroke="${GOLD}" stroke-opacity=".85" stroke-width="3"/>
    <circle cx="${(c + rx * Math.cos(0.55)).toFixed(1)}" cy="${(c + ry * Math.sin(0.55)).toFixed(1)}" r="${(size * 0.022).toFixed(1)}" fill="${EMBER}"/>
  </g>
</svg>`;
}

// The six orbits as on the vote Story, with one orbit picked out, or with
// pick 'all' every orbit drawn alike, in full color.
function orbitRing(size, pick) {
  const c = size / 2, outer = size * 0.4, inner = size * 0.25;
  return `<svg width="${size}" height="${size}" viewBox="0 0 ${size} ${size}" style="margin:34px 0 18px" aria-hidden="true">
    <defs><radialGradient id="core2"><stop offset="0" stop-color="#FFB36B"/><stop offset="1" stop-color="${EMBER}"/></radialGradient></defs>
    <circle cx="${c}" cy="${c}" r="${outer}" fill="none" stroke="rgba(255,247,242,.22)" stroke-width="3" stroke-dasharray="6 14"/>
    <circle cx="${c}" cy="${c}" r="${inner}" fill="none" stroke="rgba(255,247,242,.16)" stroke-width="3"/>
    <circle cx="${c}" cy="${c}" r="${(size * 0.07).toFixed(1)}" fill="url(#core2)"/>
    ${ORBITS.map(([, , col], i) => {
      const a = i / 6 * Math.PI * 2 - Math.PI / 2, r = i % 2 ? inner : outer;
      const x = (c + r * Math.cos(a)).toFixed(1), y = (c + r * Math.sin(a)).toFixed(1);
      if (pick === 'all') return `<circle cx="${x}" cy="${y}" r="${(size * 0.06).toFixed(1)}" fill="${col}"/>`;
      return i === pick
        ? `<circle cx="${x}" cy="${y}" r="${(size * 0.115).toFixed(1)}" fill="none" stroke="${col}" stroke-width="3" opacity=".8"/><circle cx="${x}" cy="${y}" r="${(size * 0.075).toFixed(1)}" fill="${col}"/>`
        : `<circle cx="${x}" cy="${y}" r="${(size * 0.045).toFixed(1)}" fill="${col}" opacity=".55"/>`;
    }).join('')}
  </svg>`;
}

// Orbit spotlight: NovaLatch, the Dec 30 carousel. Until there is a patent
// decision (FAR-029) it shows the problem only, never a shape, part or
// mechanism. Slide 2 comes in two versions:
//   - under wraps: reveals nothing that isn't already public;
//   - the problem: Bassam's words, read from a private file (records/ is kept
//     out of git) and drawn into records/products/media/, so the wording stays
//     private until he and a patent attorney clear it for posting.
const NOVA = '#F2C94C';
const novaStyle = spotStyle(NOVA, '#FFF3C4');
const PRIVATE_MEDIA = path.join(ROOT, 'records', 'products', 'media');
const PROBLEM_FILE = path.join(ROOT, 'records', 'products', 'INV-01-NOVALATCH-PROBLEM.txt');
const NOVALATCH_PROBLEM = fs.existsSync(PROBLEM_FILE) ? fs.readFileSync(PROBLEM_FILE, 'utf8').trim() : '';

// Key art: a blueprint nobody can read, taped shut, with a nova breaking out.
function novalatchArt(size) {
  const W = size, bx = W * 0.1, by = W * 0.16, bw = W * 0.8, bh = W * 0.6;
  let s = 41;
  const rnd = () => ((s = (s * 16807) % 2147483647) / 2147483647);
  let grid = '';
  for (let i = 0; i <= 16; i++) { const x = (bx + bw * i / 16).toFixed(1); grid += `<line x1="${x}" y1="${by}" x2="${x}" y2="${by + bh}"/>`; }
  for (let i = 0; i <= 12; i++) { const y = (by + bh * i / 12).toFixed(1); grid += `<line x1="${bx}" y1="${y}" x2="${bx + bw}" y2="${y}"/>`; }
  let hidden = '';
  for (let i = 0; i < 9; i++) {
    const w = bw * (0.12 + rnd() * 0.22), h = bh * (0.08 + rnd() * 0.2);
    const x = bx + bw * 0.06 + rnd() * (bw * 0.88 - w), y = by + bh * 0.08 + rnd() * (bh * 0.84 - h);
    hidden += `<rect x="${x.toFixed(1)}" y="${y.toFixed(1)}" width="${w.toFixed(1)}" height="${h.toFixed(1)}" rx="${(h * 0.3).toFixed(1)}" fill="#CFE6FF" opacity="${(0.18 + rnd() * 0.22).toFixed(2)}"/>`;
  }
  const cx = bx + bw * 0.76, cy = by + bh * 0.26, r = W * 0.15;
  const star = (R, k) => `M${cx} ${cy - R} Q${cx + R * k} ${cy - R * k} ${cx + R} ${cy} Q${cx + R * k} ${cy + R * k} ${cx} ${cy + R} Q${cx - R * k} ${cy + R * k} ${cx - R} ${cy} Q${cx - R * k} ${cy - R * k} ${cx} ${cy - R} Z`;
  const tilt = `rotate(-3 ${W / 2} ${W / 2})`, ty = by + bh * 0.6, th = W * 0.075;
  return `<svg width="${W}" height="${W}" viewBox="0 0 ${W} ${W}" aria-hidden="true">
  <defs>
    <filter id="nb" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="${(W * 0.012).toFixed(1)}"/></filter>
    <filter id="ng" x="-100%" y="-100%" width="300%" height="300%"><feGaussianBlur stdDeviation="${(W * 0.03).toFixed(1)}"/></filter>
    <radialGradient id="nova"><stop offset="0" stop-color="#FFFFFF"/><stop offset=".35" stop-color="#FFF3C4"/><stop offset="1" stop-color="${NOVA}"/></radialGradient>
    <clipPath id="sheet"><rect x="${bx}" y="${by}" width="${bw}" height="${bh}" rx="18"/></clipPath>
  </defs>
  <rect x="${bx}" y="${by}" width="${bw}" height="${bh}" rx="18" fill="#123156" stroke="#5E8DC0" stroke-opacity=".6" stroke-width="3" transform="${tilt}"/>
  <g transform="${tilt}" clip-path="url(#sheet)">
    <g stroke="#9CC3EE" stroke-opacity=".16" stroke-width="1.5">${grid}</g>
    <g filter="url(#nb)">${hidden}</g>
  </g>
  <g transform="rotate(-9 ${W / 2} ${W / 2})">
    <rect x="${(bx - bw * 0.05).toFixed(1)}" y="${ty.toFixed(1)}" width="${(bw * 1.1).toFixed(1)}" height="${th.toFixed(1)}" fill="${NOVA}" opacity=".96"/>
    <text x="${W / 2}" y="${(ty + th * 0.68).toFixed(1)}" text-anchor="middle" font-family="Inter" font-weight="800" font-size="${(W * 0.036).toFixed(1)}" letter-spacing="${(W * 0.006).toFixed(1)}" fill="${CHAR}">UNDER WRAPS  ·  UNDER WRAPS</text>
  </g>
  <circle cx="${cx}" cy="${cy}" r="${(r * 1.1).toFixed(1)}" fill="${NOVA}" opacity=".55" filter="url(#ng)"/>
  <path d="${star(r, 0.18)}" fill="url(#nova)"/>
  <path d="${star(r * 0.55, 0.22)}" fill="#FFFFFF" opacity=".9" transform="rotate(45 ${cx} ${cy})"/>
</svg>`;
}

// Orbit spotlight: BSFJ Studio OS, the Jan 6 Reel. Bassam's screen recording
// of The Network Beyond app plays inside a phone window on studio-os-2-frame;
// scripts/brand/make-studio-os-reel.sh puts the title card before it and the
// vote card after it. The window's place and size must match that script.
const STUDIO = '#3ED1A8';
const studioStyle = spotStyle(STUDIO, '#CFF8EC');
const WIN = { x: 194, y: 232, w: 692, h: 1500, r: 64 };

// Key art: a chip with the flame at its core, wired out to the six orbits.
function studioArt(size) {
  const c = size / 2, chip = size * 0.3, half = chip / 2, R = size * 0.4;
  let pins = '', traces = '', nodes = '';
  for (let side = 0; side < 4; side++) {
    for (let k = 0; k < 5; k++) {
      const t = -half + chip * (k + 1) / 6, len = size * 0.028, w = size * 0.012;
      const [x, y, pw, ph] = side === 0 ? [c + t - w / 2, c - half - len, w, len] : side === 1 ? [c + half, c + t - w / 2, len, w]
        : side === 2 ? [c + t - w / 2, c + half, w, len] : [c - half - len, c + t - w / 2, len, w];
      pins += `<rect x="${x.toFixed(1)}" y="${y.toFixed(1)}" width="${pw.toFixed(1)}" height="${ph.toFixed(1)}" rx="2" fill="${STUDIO}" opacity=".7"/>`;
    }
  }
  const clamp = (v) => Math.max(-half * 0.6, Math.min(half * 0.6, v));
  ORBITS.forEach(([, , col], i) => {
    const a = i / 6 * Math.PI * 2 - Math.PI / 2, nx = c + R * Math.cos(a), ny = c + R * Math.sin(a);
    // A trace leaves the nearest side of the chip and turns once on its way to the orbit.
    const pts = Math.abs(Math.cos(a)) > Math.abs(Math.sin(a))
      ? [[c + Math.sign(Math.cos(a)) * (half + size * 0.03), c + clamp(ny - c)], [nx, c + clamp(ny - c)], [nx, ny]]
      : [[c + clamp(nx - c), c + Math.sign(Math.sin(a)) * (half + size * 0.03)], [c + clamp(nx - c), ny], [nx, ny]];
    traces += `<polyline points="${pts.map(([x, y]) => `${x.toFixed(1)},${y.toFixed(1)}`).join(' ')}" fill="none" stroke="${STUDIO}" stroke-opacity=".55" stroke-width="3" stroke-linejoin="round"/>`;
    nodes += `<circle cx="${nx.toFixed(1)}" cy="${ny.toFixed(1)}" r="${(size * 0.05).toFixed(1)}" fill="${col}" opacity=".3" filter="url(#sglow)"/>
      <circle cx="${nx.toFixed(1)}" cy="${ny.toFixed(1)}" r="${(size * 0.032).toFixed(1)}" fill="${col}"/>`;
  });
  const fk = chip * 0.0085, fx = c - 32 * fk, fy = c - 40 * fk;
  return `<svg width="${size}" height="${size}" viewBox="0 0 ${size} ${size}" aria-hidden="true">
  <defs>
    <filter id="sglow" x="-100%" y="-100%" width="300%" height="300%"><feGaussianBlur stdDeviation="${(size * 0.018).toFixed(1)}"/></filter>
    <radialGradient id="score"><stop offset="0" stop-color="${STUDIO}" stop-opacity=".55"/><stop offset="1" stop-color="${STUDIO}" stop-opacity="0"/></radialGradient>
    <linearGradient id="sflame" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="${EMBER}"/><stop offset="1" stop-color="#FFB36B"/></linearGradient>
  </defs>
  <circle cx="${c}" cy="${c}" r="${(R * 1.18).toFixed(1)}" fill="url(#score)" opacity=".5"/>
  <circle cx="${c}" cy="${c}" r="${R.toFixed(1)}" fill="none" stroke="rgba(255,247,242,.14)" stroke-width="2" stroke-dasharray="4 12"/>
  ${traces}${pins}
  <rect x="${c - half}" y="${c - half}" width="${chip}" height="${chip}" rx="${(chip * 0.16).toFixed(1)}" fill="#0C2720" stroke="${STUDIO}" stroke-width="4"/>
  <rect x="${c - half * 0.72}" y="${c - half * 0.72}" width="${chip * 0.72}" height="${chip * 0.72}" rx="${(chip * 0.1).toFixed(1)}" fill="none" stroke="${STUDIO}" stroke-opacity=".35" stroke-width="2"/>
  <g transform="translate(${fx.toFixed(1)} ${fy.toFixed(1)}) scale(${fk.toFixed(3)})">
    <path d="M32 2C36 18 52 26 52 46C52 64 42 76 32 78C22 76 12 64 12 46C12 34 20 28 22 18C26 26 28 30 30 32C30 22 30 12 32 2Z" fill="url(#sflame)"/>
    <path d="M32 40C35 48 42 52 42 60C42 68 37 73 32 74C27 73 22 68 22 60C22 54 26 51 27 46C29 50 31 51 31 52C31 48 31 44 32 40Z" fill="${CHAR}" opacity=".35"/>
  </g>
  ${nodes}
</svg>`;
}

const novaSteps = [['The sketch', 'The idea, on paper'], ['The prototype', 'A first working build'], ['The tests', 'Real use, real feedback']];
const problemSlide = NOVALATCH_PROBLEM
  ? `<div class="d" style="font-size:60px;font-weight:700;line-height:1.22;margin-top:56px">${esc(NOVALATCH_PROBLEM)}</div>
      <div class="crule"></div>
      <div class="mute" style="font-size:40px">How it works stays under wraps for now.</div>`
  : `<div style="margin-top:56px;border:4px dashed ${NOVA};border-radius:28px;padding:70px 60px">
        <div class="d" style="font-size:54px;font-weight:700;line-height:1.25">Your words go here: the problem NovaLatch solves, in a sentence or two.</div>
        <div class="mute" style="font-size:40px;margin-top:30px">Not how it works.</div>
      </div>
      <div class="k" style="font-size:30px;letter-spacing:.2em;color:${ROSE};margin-top:56px">Draft · not for posting</div>`;

// Launch week: "Tomorrow" on Mar 25 and launch day on Mar 26, 2027. Until the
// vote closes on March 19 the slides say one orbit opens first; then set
// FIRST_ORBIT to the winning orbit's name, exactly as in ORBITS, redraw with
//   node scripts/brand/render-media.js launch/
// and cut the launch-day Reel again (branding/LAUNCH-WEEK.md says how).
const FIRST_ORBIT = null;  // e.g. 'Metasphere', once the vote has closed
const firstIdx = ORBITS.findIndex(([n]) => n === FIRST_ORBIT);
if (FIRST_ORBIT && firstIdx < 0) throw new Error(`FIRST_ORBIT must be one of: ${ORBITS.map(([n]) => n).join(', ')}`);
const first = firstIdx < 0 ? null : { name: ORBITS[firstIdx][0], color: ORBITS[firstIdx][2] };
// A font size that keeps a one-line headline inside the frame's 900px.
const fit = (text, max, width = 900) => Math.min(max, Math.floor(width / (text.length * 0.7)));
const orbitDots = (hi) => `<div style="display:flex;gap:30px;margin-top:44px">${ORBITS.map(([, , c], i) =>
  `<span style="width:30px;height:30px;border-radius:50%;background:${c};box-shadow:0 0 24px ${c};opacity:${hi < 0 || i === hi ? 1 : 0.35}"></span>`).join('')}</div>`;
const opensFirst = (when) => first
  ? `<div class="d" style="font-size:${fit(first.name, 150)}px;font-weight:900;line-height:1;color:${first.color};text-transform:uppercase">${esc(first.name)}</div>
      <div class="d grad" style="font-size:104px;font-weight:900;line-height:1;margin-top:18px;padding:0 .04em">OPENS ${when}</div>`
  : `<div class="d" style="font-size:104px;font-weight:900;line-height:.98">ONE ORBIT<br><span class="grad">OPENS ${when}</span></div>`;

// ClassyBassy picks #1, the Jan 13 carousel for Instagram and Facebook
// classybassy: a cover, one 1080x1350 slide per pick and a closing slide.
// Bassam's photos stay private in records/media/classybassy-picks-1/ as
// style.jpg, tech.jpg and leisure.jpg (.jpeg, .png or .webp work too). Fill in
// each pick's name and why, then run
//   node scripts/brand/render-media.js picks-1
// A pick still missing its photo, name or why is drawn as a draft into that
// private folder, so a placeholder never takes the place of a finished slide.
const cbStyle = spotStyle(ROSE, '#FFD3E0');
const PICKS_DIR = path.join(ROOT, 'records', 'media', 'classybassy-picks-1');
const PICKS_1 = [
  { pillar: 'Style', name: '', why: '' },
  { pillar: 'Tech', name: '', why: '' },
  { pillar: 'Leisure', name: '', why: '' },
];
function pickPhoto(pillar) {
  for (const ext of ['jpg', 'jpeg', 'png', 'webp']) {
    const f = path.join(PICKS_DIR, `${pillar.toLowerCase()}.${ext}`);
    if (fs.existsSync(f)) return `data:image/${ext === 'jpg' ? 'jpeg' : ext};base64,${fs.readFileSync(f).toString('base64')}`;
  }
  return null;
}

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
  ['metasphere/metasphere-1-key-art.png', P, 'rgba(18,96,140,.9)', `${metaStyle}
    <div class="ptop k" style="font-size:34px">Orbit spotlight</div>
    <div style="position:absolute;top:156px;left:0;right:0;display:flex;justify-content:center">${metasphereArt(760)}</div>
    <div style="position:absolute;top:948px;left:0;right:0;text-align:center">
      <div class="d cgrad" style="font-size:124px;font-weight:900;line-height:1;letter-spacing:-.01em">METASPHERE</div>
      <div class="mute" style="font-size:44px;margin-top:26px">Series 01 · in development</div>
    </div>${metaTag}`],
  ['metasphere/metasphere-2-logline.png', P, 'rgba(18,96,140,.75)', `${metaStyle}
    <div class="ptop k" style="font-size:34px">Metasphere · Series 01</div>
    <div class="f" style="padding:0 100px">
      <div class="k cy" style="font-size:30px;letter-spacing:.24em">The first series</div>
      <div class="d cgrad" style="font-size:200px;font-weight:900;line-height:.62;margin-top:60px">“</div>
      <div class="d" style="font-size:60px;font-weight:700;line-height:1.22;margin-top:6px">${esc(METASPHERE_LOGLINE)}</div>
      <div class="crule"></div>
      <div class="mute" style="font-size:40px">In development</div>
    </div>${metaTag}`],
  ['metasphere/metasphere-3-next.png', P, 'rgba(18,96,140,.7)', `${metaStyle}
    <div class="ptop k" style="font-size:34px">Metasphere</div>
    <div class="f" style="align-items:stretch;padding:0 110px">
      <div class="d" style="font-size:112px;font-weight:900;line-height:.95;text-align:center;margin-bottom:64px">WHAT<br><span class="cgrad">COMES NEXT</span></div>
      ${[['The series bible', 'The world, its rules, its people'], ['The pilot script', 'Episode one, page by page'], ['The pitch deck', 'The series, ready to pitch']].map(([n, t], i) => `<div style="display:flex;align-items:center;gap:34px;margin:22px 0;text-align:left">
        <span class="d" style="flex:none;width:76px;height:76px;border-radius:50%;background:${CYAN};box-shadow:0 0 36px ${CYAN};color:${CHAR};font-size:40px;font-weight:900;display:flex;align-items:center;justify-content:center">${i + 1}</span>
        <span><span class="d" style="display:block;font-size:60px;font-weight:800;line-height:1.05">${n}</span>
        <span class="mute" style="display:block;font-size:36px;margin-top:6px">${t}</span></span></div>`).join('')}
      <div class="mute" style="font-size:38px;line-height:1.35;text-align:center;margin-top:60px">After launch: development diaries,<br>from the first page to the pitch.</div>
    </div>${metaTag}`],
  ['metasphere/metasphere-4-vote.png', P, 'rgba(18,96,140,.85)', `${metaStyle}
    <div class="ptop k" style="font-size:34px">Your vote</div>
    <div class="f" style="justify-content:flex-start;padding-top:200px">
      <div class="d" style="font-size:100px;font-weight:900;line-height:.98">SHOULD<br><span class="cgrad">METASPHERE</span><br>OPEN FIRST?</div>
      ${orbitRing(500, 2)}
      <div class="d" style="font-size:54px;font-weight:700">Vote on the prelaunch page.</div>
      <div class="mute" style="font-size:38px;margin-top:18px">Six orbits. You pick which opens first.</div>
    </div>${metaTag}`],
  ['novalatch/novalatch-1-key-art.png', P, 'rgba(150,118,22,.72)', `${novaStyle}
    <div class="ptop k" style="font-size:34px">Orbit spotlight</div>
    <div style="position:absolute;top:156px;left:0;right:0;display:flex;justify-content:center">${novalatchArt(760)}</div>
    <div style="position:absolute;top:948px;left:0;right:0;text-align:center">
      <div class="d cgrad" style="font-size:124px;font-weight:900;line-height:1;letter-spacing:-.01em">NOVALATCH</div>
      <div class="mute" style="font-size:44px;margin-top:26px">An invention, from sketch to prototype</div>
    </div>${metaTag}`],
  ['novalatch/novalatch-2-under-wraps.png', P, 'rgba(150,118,22,.6)', `${novaStyle}
    <div class="ptop k" style="font-size:34px">NovaLatch</div>
    <div class="f" style="padding:0 100px">
      <div class="k cy" style="font-size:30px;letter-spacing:.24em">What it does</div>
      <div class="d cgrad" style="font-size:150px;font-weight:900;line-height:.95;margin-top:40px">UNDER<br>WRAPS</div>
      <div class="d" style="font-size:52px;font-weight:700;line-height:1.25;margin-top:44px">An invention is taking shape.<br>I'll show you more when it's ready.</div>
      <div class="crule"></div>
      <div style="font-size:44px;font-weight:600;line-height:1.3">What everyday problem would you<br>invent your way out of?</div>
      <div class="mute" style="font-size:38px;margin-top:18px">Tell me in the comments.</div>
    </div>${metaTag}`],
  [path.join(PRIVATE_MEDIA, 'novalatch-2-problem.png'), P, 'rgba(150,118,22,.6)', `${novaStyle}
    <div class="ptop k" style="font-size:34px">NovaLatch</div>
    <div class="f" style="padding:0 100px">
      <div class="k cy" style="font-size:30px;letter-spacing:.24em">The problem it solves</div>
      ${problemSlide}
    </div>${metaTag}`],
  ['novalatch/novalatch-3-next.png', P, 'rgba(150,118,22,.55)', `${novaStyle}
    <div class="ptop k" style="font-size:34px">NovaLatch</div>
    <div class="f" style="align-items:stretch;padding:0 110px">
      <div class="d" style="font-size:112px;font-weight:900;line-height:.95;text-align:center;margin-bottom:64px">WHAT<br><span class="cgrad">COMES NEXT</span></div>
      ${novaSteps.map(([n, t], i) => `<div style="display:flex;align-items:center;gap:34px;margin:22px 0;text-align:left">
        <span class="d" style="flex:none;width:76px;height:76px;border-radius:50%;background:${NOVA};box-shadow:0 0 36px ${NOVA};color:${CHAR};font-size:40px;font-weight:900;display:flex;align-items:center;justify-content:center">${i + 1}</span>
        <span><span class="d" style="display:block;font-size:60px;font-weight:800;line-height:1.05">${n}</span>
        <span class="mute" style="display:block;font-size:36px;margin-top:6px">${t}</span></span></div>`).join('')}
      <div class="mute" style="font-size:38px;line-height:1.35;text-align:center;margin-top:60px">After launch: prototype milestones.<br>How it works stays under wraps for now.</div>
    </div>${metaTag}`],
  ['novalatch/novalatch-4-vote.png', P, 'rgba(150,118,22,.7)', `${novaStyle}
    <div class="ptop k" style="font-size:34px">Your vote</div>
    <div class="f" style="justify-content:flex-start;padding-top:200px">
      <div class="d" style="font-size:100px;font-weight:900;line-height:.98">SHOULD<br><span class="cgrad">NOVALATCH</span><br>OPEN FIRST?</div>
      ${orbitRing(500, 3)}
      <div class="d" style="font-size:54px;font-weight:700">Vote on the prelaunch page.</div>
      <div class="mute" style="font-size:38px;margin-top:18px">Six orbits. You pick which opens first.</div>
    </div>${metaTag}`],
  ['studio-os/studio-os-1-title.png', S, 'rgba(20,130,104,.8)', `${studioStyle}
    <div class="top k">Orbit spotlight</div>
    <div style="position:absolute;top:290px;left:0;right:0;display:flex;justify-content:center">${studioArt(700)}</div>
    <div style="position:absolute;top:1030px;left:0;right:0;text-align:center;padding:0 80px">
      <div class="k cy" style="display:inline-block;font-size:40px;letter-spacing:.3em;padding:12px 18px 12px 30px;border:3px solid ${STUDIO};border-radius:40px;background:rgba(10,32,27,.92)">BSFJ</div>
      <div class="d cgrad" style="font-size:150px;font-weight:900;line-height:1;margin-top:14px;letter-spacing:-.01em">STUDIO OS</div>
      <div class="mute" style="font-size:44px;margin-top:26px">The software running the studio</div>
      <div class="crule"></div>
      <div class="d" style="font-size:54px;font-weight:700;line-height:1.25">A first look:<br>The Network Beyond app</div>
      <div class="mute" style="font-size:38px;margin-top:18px">In development</div>
    </div>${tag}`],
  ['studio-os/studio-os-2-frame.png', S, 'rgba(20,130,104,.7)', `${studioStyle}
    <div class="k cy" style="position:absolute;top:118px;left:0;right:0;text-align:center;font-size:30px;letter-spacing:.24em">BSFJ Studio OS · A first look</div>
    <div style="position:absolute;left:${WIN.x - 10}px;top:${WIN.y - 10}px;width:${WIN.w + 20}px;height:${WIN.h + 20}px;border-radius:${WIN.r + 10}px;border:4px solid ${STUDIO};box-shadow:0 0 60px rgba(62,209,168,.45)"></div>
    <div style="position:absolute;left:${WIN.x}px;top:${WIN.y}px;width:${WIN.w}px;height:${WIN.h}px;border-radius:${WIN.r}px;background:#070B0A"></div>
    <div class="mute" style="position:absolute;bottom:96px;left:0;right:0;text-align:center;font-size:34px;font-weight:600">The Network Beyond app · in development</div>`],
  ['studio-os/studio-os-3-vote.png', S, 'rgba(20,130,104,.8)', `${studioStyle}
    <div class="top k">Your vote</div>
    <div class="f" style="justify-content:flex-start;padding-top:330px">
      <div class="d" style="font-size:112px;font-weight:900;line-height:.98">SHOULD<br><span class="cgrad">STUDIO OS</span><br>OPEN FIRST?</div>
      ${orbitRing(620, 4)}
      <div class="d" style="font-size:58px;font-weight:700">Vote on the prelaunch page.</div>
      <div class="mute" style="font-size:40px;margin-top:20px">You pick which of the six orbits opens first</div>
    </div>${tag}`],

  // 60 days to launch, the Jan 25 countdown: a 1080x1350 feed image and three
  // Stories. The vote line repeats the prelaunch page: the orbit with the most
  // votes by March 19, 2027 opens first on launch day. Story 1 leaves room
  // for Instagram's countdown sticker, Story 3 for a link sticker to the vote.
  // Redraw with: node scripts/brand/render-media.js 60-days
  ['countdown/60-days-post.png', P, 'rgba(122,31,12,.92)', `${spotStyle(EMBER, '#FFB36B')}
    <div class="ptop k" style="font-size:34px">The Eotheverse presents</div>
    <div class="f" style="padding-top:10px">
      <div class="d grad" style="font-size:500px;font-weight:900;line-height:.8;letter-spacing:-.04em;padding:0 .08em">60</div>
      <div class="d" style="font-size:88px;font-weight:900;line-height:1;margin-top:40px;letter-spacing:.01em">DAYS TO LAUNCH</div>
      <div class="rule" style="margin:42px auto 40px"></div>
      <div class="d" style="font-size:62px;font-weight:800;line-height:1.05">THE NETWORK BEYOND</div>
      <div class="mute" style="font-size:40px;margin-top:16px">Friday, March 26, 2027</div>
      <div style="display:flex;gap:30px;margin-top:46px">${ORBITS.map(([, , c]) => `<span style="width:30px;height:30px;border-radius:50%;background:${c};box-shadow:0 0 24px ${c}"></span>`).join('')}</div>
    </div>
    <div class="pbottom mute">from The Brand of Bassam</div>`],
  ['countdown/60-days-story-1-count.png', S, 'rgba(122,31,12,.95)', `${credit}
    <div class="f" style="justify-content:flex-start;padding-top:320px">${flame(104)}
      <div class="d grad" style="font-size:620px;font-weight:900;line-height:.8;letter-spacing:-.04em;padding:0 .08em;margin-top:34px">60</div>
      <div class="d" style="font-size:150px;font-weight:900;line-height:.95;margin-top:44px">DAYS</div>
      <div class="d" style="font-size:60px;font-weight:800;line-height:1.1;margin-top:28px">TO THE NETWORK BEYOND</div>
    </div>${tag}`],
  ['countdown/60-days-story-2-orbits.png', S, 'rgba(70,30,90,.85)', `${credit}
    <div class="f" style="align-items:stretch">
      <div class="d" style="font-size:112px;font-weight:900;line-height:.95;text-align:center;margin-bottom:66px">SIX ORBITS.<br><span class="grad">ONE OPENS FIRST.</span></div>
      ${ORBITS.map(([n, t, c]) => `<div style="display:flex;align-items:center;gap:34px;margin:20px 0;text-align:left">
        <span style="flex:none;width:58px;height:58px;border-radius:50%;background:${c};box-shadow:0 0 40px ${c}"></span>
        <span><span class="d" style="display:block;font-size:62px;font-weight:800;line-height:1.05">${n}</span>
        <span class="mute" style="display:block;font-size:36px;margin-top:4px">${t}</span></span></div>`).join('')}
    </div>${tag}`],
  ['countdown/60-days-story-3-vote.png', S, 'rgba(122,31,12,.85)', `
    <div class="top k">Your vote</div>
    <div class="f" style="justify-content:flex-start;padding-top:330px">
      <div class="d" style="font-size:118px;font-weight:900;line-height:.98">WHICH ORBIT<br><span class="grad">OPENS FIRST?</span></div>
      ${orbitRing(600, 'all')}
      <div class="d" style="font-size:58px;font-weight:700">Vote on the prelaunch page.</div>
      <div class="mute" style="font-size:40px;margin-top:20px;line-height:1.3">The orbit with the most votes by March 19<br>opens first on launch day.</div>
    </div>${tag}`],

  // Launch week (see FIRST_ORBIT above). Redraw with:
  //   node scripts/brand/render-media.js launch/
  ['launch/tomorrow-post.png', P, 'rgba(122,31,12,.92)', `${spotStyle(EMBER, '#FFB36B')}
    <div class="ptop k" style="font-size:34px">The Eotheverse presents</div>
    <div class="f" style="padding:0 40px">${flame(100)}
      <div class="d grad" style="font-size:150px;font-weight:900;line-height:1;margin-top:36px;letter-spacing:-.02em;padding:0 .04em">TOMORROW</div>
      <div class="d" style="font-size:66px;font-weight:800;line-height:1.05;margin-top:34px">THE NETWORK BEYOND</div>
      <div class="mute" style="font-size:42px;margin-top:16px">Friday, March 26, 2027</div>
      <div class="rule" style="margin:44px auto 38px"></div>
      <div style="font-size:44px;font-weight:600;line-height:1.3">${first ? `${esc(first.name)} opens first.` : 'The orbit with the most votes<br>opens first.'}</div>
      ${orbitDots(firstIdx)}
    </div>
    <div class="pbottom mute">from The Brand of Bassam</div>`],
  ['launch/tomorrow-story-1.png', S, 'rgba(122,31,12,.95)', `${credit}
    <div class="f" style="justify-content:flex-start;padding:360px 40px 0">${flame(120)}
      <div class="d grad" style="font-size:150px;font-weight:900;line-height:1;margin-top:44px;letter-spacing:-.02em;padding:0 .04em">TOMORROW</div>
      <div class="d" style="font-size:70px;font-weight:800;line-height:1.05;margin-top:40px">THE NETWORK BEYOND</div>
      <div class="mute" style="font-size:46px;margin-top:20px">Friday, March 26, 2027</div>
    </div>${tag}`],
  ['launch/tomorrow-story-2-first.png', S, 'rgba(70,30,90,.85)', `
    <div class="top k">Tomorrow</div>
    <div class="f" style="justify-content:flex-start;padding-top:330px">
      ${opensFirst('FIRST')}
      ${orbitRing(600, first ? firstIdx : 'all')}
      <div class="d" style="font-size:58px;font-weight:700">Friday, March 26, 2027</div>
      <div class="mute" style="font-size:40px;margin-top:20px;line-height:1.3">${first ? 'The vote is in.' : 'The one with the most votes.'}<br>The other five get their dates on launch day.</div>
    </div>${tag}`],
  ['launch/launch-day-post.png', P, 'rgba(122,31,12,.95)', `${spotStyle(EMBER, '#FFB36B')}
    <div class="ptop k" style="font-size:34px">The Eotheverse presents</div>
    <div class="f" style="padding:0 60px">${flame(96)}
      <div class="d" style="font-size:116px;font-weight:900;line-height:.94;margin-top:34px">THE NETWORK<br>BEYOND</div>
      <div class="d grad" style="font-size:170px;font-weight:900;line-height:1;margin-top:16px;padding:0 .04em">IS LIVE</div>
      <div class="rule" style="margin:40px auto 36px"></div>
      <div class="mute" style="font-size:42px">Friday, March 26, 2027</div>
      <div style="font-size:44px;font-weight:600;line-height:1.3;margin-top:22px">${first ? `${esc(first.name)} opens first, as you voted.` : 'The orbit with the most votes<br>opens first.'}</div>
      ${orbitDots(firstIdx)}
    </div>
    <div class="pbottom mute">from The Brand of Bassam</div>`],
  ['launch/launch-day-story-1-live.png', S, 'rgba(122,31,12,.95)', `${credit}
    <div class="f">${flame(150)}
      <div class="d" style="font-size:220px;font-weight:900;line-height:.9;margin-top:50px">IT’S<br><span class="grad" style="padding:0 .04em">HERE</span></div>
      <div class="d" style="font-size:66px;font-weight:800;line-height:1.1;margin-top:56px">THE NETWORK BEYOND<br>IS LIVE</div>
      <div class="mute" style="font-size:46px;margin-top:30px">Friday, March 26, 2027</div>
    </div>${tag}`],
  ['launch/launch-day-story-2-first.png', S, 'rgba(70,30,90,.85)', `
    <div class="top k">Launch day</div>
    <div class="f" style="justify-content:flex-start;padding-top:330px">
      ${opensFirst('TODAY')}
      ${orbitRing(600, first ? firstIdx : 'all')}
      <div class="d" style="font-size:58px;font-weight:700">${first ? 'The vote is in.' : 'The one with the most votes.'}</div>
      <div class="mute" style="font-size:40px;margin-top:20px">The other five get their dates today.</div>
    </div>${tag}`],
  ['launch/launch-day-story-3-find.png', S, 'rgba(122,31,12,.9)', `${credit}
    <div class="f" style="justify-content:flex-start;padding-top:420px">${flame(120)}
      <div class="d" style="font-size:200px;font-weight:900;line-height:.92;margin-top:50px">START<br><span class="grad" style="padding:0 .04em">HERE</span></div>
      <div style="font-size:52px;font-weight:600;margin-top:44px">Tap the link.</div>
    </div>
    <div class="d" style="position:absolute;bottom:250px;left:0;right:0;text-align:center;font-size:46px;font-weight:700;line-height:1.5">@bassamanova · @classybassy<br><span class="mute" style="font-weight:600">X</span> @Bassam_AnovA</div>
    <div class="bottom">Let’s go beyond.</div>`],

  // ClassyBassy picks #1 (see PICKS_1 above). Redraw with:
  //   node scripts/brand/render-media.js picks-1
  ['classybassy/picks-1-1-cover.png', P, 'rgba(226,87,126,.6)', `${cbStyle}
    <div class="ptop k gold" style="font-size:30px;letter-spacing:.18em">An orbit of The Network Beyond</div>
    <div class="f">
      <div class="d rose" style="font-size:150px;font-weight:900;line-height:.9;letter-spacing:-.01em">CLASSY<br>BASSY</div>
      <div class="d" style="font-size:150px;font-weight:900;line-height:1;margin-top:34px">PICKS <span class="cgrad" style="padding:0 .04em">#1</span></div>
      <div class="rule" style="margin:40px auto"></div>
      <div class="d" style="font-size:60px;font-weight:700">Style · Tech · Leisure</div>
      <div class="mute" style="font-size:40px;margin-top:22px">Three picks I actually live with.</div>
    </div><div class="pbottom">@classybassy · 3.26.27</div>`],
  ...PICKS_1.map((p, i) => {
    const slug = `picks-1-${i + 2}-${p.pillar.toLowerCase()}`;
    const photo = pickPhoto(p.pillar);
    const ready = Boolean(photo && p.name && p.why);
    const file = ready ? `classybassy/${slug}.png` : path.join(PICKS_DIR, 'drafts', `${slug}-draft.png`);
    return [file, P, 'rgba(226,87,126,.5)', `${cbStyle}
      <div class="k" style="position:absolute;top:58px;left:0;right:0;text-align:center;font-size:28px;letter-spacing:.22em">ClassyBassy picks #1 · ${i + 1} of ${PICKS_1.length}</div>
      ${photo
        ? `<div style="position:absolute;left:80px;top:126px;width:920px;height:780px;border-radius:40px;overflow:hidden;box-shadow:0 0 0 4px rgba(242,123,160,.6),0 30px 80px rgba(0,0,0,.55)"><img src="${photo}" style="width:100%;height:100%;object-fit:cover;display:block"></div>`
        : `<div style="position:absolute;left:80px;top:126px;width:920px;height:780px;border-radius:40px;border:4px dashed ${ROSE};display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center;padding:0 90px">
            <div class="d" style="font-size:54px;font-weight:700;line-height:1.2">Your photo of your ${p.pillar.toLowerCase()} pick goes here</div>
            <div class="k rose" style="font-size:28px;letter-spacing:.2em;margin-top:36px">Draft · not for posting</div>
          </div>`}
      <div style="position:absolute;top:944px;left:80px;right:80px;text-align:left">
        <span class="k" style="display:inline-block;font-size:26px;letter-spacing:.24em;padding:10px 14px 10px 22px;border-radius:28px;background:${ROSE};color:${CHAR};opacity:1">${p.pillar}</span>
        <div class="d" style="font-size:62px;font-weight:800;line-height:1.08;margin-top:22px">${esc(p.name || 'The name of your pick')}</div>
        <div class="mute" style="font-size:38px;line-height:1.3;margin-top:12px">${esc(p.why || 'One line on why you live with it.')}</div>
      </div>
      <div class="pbottom mute">@classybassy · 3.26.27</div>`];
  }),
  ['classybassy/picks-1-5-yours.png', P, 'rgba(226,87,126,.6)', `${cbStyle}
    <div class="ptop k gold" style="font-size:30px;letter-spacing:.18em">ClassyBassy picks #1</div>
    <div class="f">
      <div class="d" style="font-size:150px;font-weight:900;line-height:.95">WHICH<br>ONE’S<br><span class="rose">YOURS?</span></div>
      <div style="font-size:50px;font-weight:600;margin-top:44px">Tell me in the comments.</div>
      <div class="rule" style="margin:44px auto"></div>
      <div class="d" style="font-size:56px;font-weight:700">Follow @classybassy</div>
      <div class="mute" style="font-size:40px;margin-top:18px">for the next picks.</div>
    </div><div class="pbottom mute">An orbit of The Network Beyond · 3.26.27</div>`],
];

(async () => {
  const only = process.argv[2];  // e.g. "metasphere" draws only the files whose path has it
  const browser = await chromium.launch();
  const ctx = await browser.newContext({ deviceScaleFactor: 1 });
  const pg = await ctx.newPage();
  let seed = 11;
  for (const [file, size, glow, body] of frames) {
    seed += 13;  // each frame keeps its own star field, drawn or not
    if (only && !file.includes(only)) continue;
    const out = path.isAbsolute(file) ? file : path.join(OUT, file);
    fs.mkdirSync(path.dirname(out), { recursive: true });
    await pg.setViewportSize({ width: size.w, height: size.h });
    await pg.setContent(page({ w: size.w, h: size.h, glow, body, seed }), { waitUntil: 'load' });
    await pg.evaluate(() => document.fonts.ready);
    await pg.screenshot({ path: out, type: 'png' });
    console.log('wrote', path.relative(ROOT, out));
  }
  await browser.close();
})().catch((e) => { console.error(e); process.exit(1); });
