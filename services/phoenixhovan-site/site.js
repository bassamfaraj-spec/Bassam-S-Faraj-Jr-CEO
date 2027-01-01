// The phoenixhovan.com home page (branding/PHOENIXHOVAN-SITE.md).
//
// worker.js hands this file the page and the files beside it; the tests do the
// same with the files read from disk. The page needs no script: the countdown
// is written into it here, on each request.
//
// This file has no template literals, so the deploy step can send it as it is.

export const HOST = "phoenixhovan.com";
export const ORIGIN = "https://" + HOST;

// Launch day: Friday, March 26, 2027, in New York.
export const LAUNCH_DAY = Date.UTC(2027, 2, 26);
const DAY = 86400000;

const START = "<!--countdown-->";
const END = "<!--/countdown-->";

const ROBOTS = "User-agent: *\nAllow: /\n\nSitemap: " + ORIGIN + "/sitemap.xml\n";
const SITEMAP =
  '<?xml version="1.0" encoding="UTF-8"?>\n' +
  '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n' +
  "  <url>\n    <loc>" + ORIGIN + "/</loc>\n  </url>\n" +
  "</urlset>\n";

const SAFE = {
  "X-Content-Type-Options": "nosniff",
  "Referrer-Policy": "strict-origin-when-cross-origin",
  "Strict-Transport-Security": "max-age=31536000"
};
// The page runs no script. Its font comes from Google Fonts, as the prelaunch page's does.
const PAGE = Object.assign({}, SAFE, {
  "Content-Type": "text/html; charset=utf-8",
  "Content-Security-Policy":
    "default-src 'none'; style-src 'unsafe-inline' https://fonts.googleapis.com; " +
    "font-src https://fonts.gstatic.com; img-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'",
  "X-Frame-Options": "DENY",
  "Permissions-Policy": "camera=(), microphone=(), geolocation=(), payment=()",
  "Cross-Origin-Opener-Policy": "same-origin"
});
const TEXT = Object.assign({}, SAFE, { "Content-Type": "text/plain; charset=utf-8", "Cache-Control": "public, max-age=3600" });
const XML = Object.assign({}, SAFE, { "Content-Type": "application/xml; charset=utf-8", "Cache-Control": "public, max-age=3600" });
const PNG = Object.assign({}, SAFE, { "Content-Type": "image/png", "Cache-Control": "public, max-age=86400" });
const SVG = Object.assign({}, SAFE, {
  "Content-Type": "image/svg+xml",
  "Cache-Control": "public, max-age=86400",
  "Content-Security-Policy": "default-src 'none'; style-src 'unsafe-inline'"
});

// The calendar date in New York, as midnight UTC of that date. US Eastern
// daylight time runs from 2 AM on the second Sunday of March to 2 AM on the
// first Sunday of November.
export function newYorkDay(ms) {
  const year = new Date(ms).getUTCFullYear();
  const summerStarts = Date.UTC(year, 2, sunday(year, 2, 2), 7);
  const summerEnds = Date.UTC(year, 10, sunday(year, 10, 1), 6);
  const hoursBehind = ms >= summerStarts && ms < summerEnds ? 4 : 5;
  const local = new Date(ms - hoursBehind * 3600000);
  return Date.UTC(local.getUTCFullYear(), local.getUTCMonth(), local.getUTCDate());
}

// The day of the month of the nth Sunday of a month (month counts from 0).
function sunday(year, month, n) {
  const weekday = new Date(Date.UTC(year, month, 1)).getUTCDay();
  return 1 + ((7 - weekday) % 7) + (n - 1) * 7;
}

// Days from today's date in New York to launch day, as the posts count them:
// 85 on December 31, 2026, 60 on January 25, 2027, 0 on launch day.
export function daysToLaunch(ms) {
  return Math.round((LAUNCH_DAY - newYorkDay(ms)) / DAY);
}

export function countdown(days) {
  if (days > 1) return "<b>" + days + "</b> days to launch";
  if (days === 1) return "Launch is <b>tomorrow</b>";
  if (days === 0) return "<b>Launch day</b> is here";
  return "<b>The Network Beyond</b> is live";
}

export function createSite(files) {
  const page = String(files.page);
  const start = page.indexOf(START);
  const end = page.indexOf(END);
  if (start < 0 || end < start || page.indexOf(START, start + 1) >= 0) {
    throw new Error("index.html needs one " + START + " ... " + END + " pair");
  }
  const before = page.slice(0, start + START.length);
  const after = page.slice(end);

  const routes = {
    "/robots.txt": [ROBOTS, TEXT],
    "/sitemap.xml": [SITEMAP, XML],
    "/llms.txt": [files.llms, TEXT],
    "/favicon.svg": [files.favicon, SVG],
    "/favicon.ico": [files.favicon48, PNG],
    "/apple-touch-icon.png": [files.touchIcon, PNG],
    "/share.png": [files.share, PNG]
  };

  function handle(request, now) {
    const url = new URL(request.url);
    if (url.hostname === "www." + HOST) return redirect(ORIGIN + url.pathname + url.search);
    if (url.protocol === "http:") return redirect("https://" + url.host + url.pathname + url.search);
    if (request.method !== "GET" && request.method !== "HEAD") {
      return new Response("Method not allowed\n", {
        status: 405,
        headers: Object.assign({}, TEXT, { Allow: "GET, HEAD", "Cache-Control": "no-store" })
      });
    }
    const head = request.method === "HEAD";
    if (url.pathname === "/") {
      const body = before + countdown(daysToLaunch(now)) + after;
      return respond(200, body, Object.assign({}, PAGE, { "Cache-Control": "public, max-age=300" }), head);
    }
    if (url.pathname === "/index.html") return redirect(url.origin + "/" + url.search);
    const file = routes[url.pathname];
    if (file) return respond(200, file[0], file[1], head);
    return respond(404, files.notFound, Object.assign({}, PAGE, { "Cache-Control": "public, max-age=60" }), head);
  }

  return { handle: handle };
}

function respond(status, body, headers, head) {
  return new Response(head ? null : fresh(body), { status: status, headers: headers });
}

// On Cloudflare the images arrive as ArrayBuffers. Each response gets its own
// copy, so no response can use up the bytes the next request needs.
function fresh(body) {
  return body instanceof ArrayBuffer ? body.slice(0) : body;
}

function redirect(location) {
  return new Response(null, { status: 301, headers: { Location: location, "Cache-Control": "public, max-age=86400" } });
}
