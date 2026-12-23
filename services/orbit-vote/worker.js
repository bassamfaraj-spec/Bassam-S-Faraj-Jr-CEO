// Orbit vote counter for The Network Beyond.
//
// Runs on Cloudflare Workers at https://vote.phoenixhovan.com with a D1
// database bound as DB (tables in schema.sql). Fans reach it from the
// "Count my vote" link on the prelaunch page, which can only link out: a
// published claude.ai page can't send data to another site.
//
// One vote per browser, kept as a random code in a cookie. A fan can change
// their vote until voting closes at 9 AM on March 19, 2027, New York time:
// three hours before the noon post that names the winner.
// Standings are never shown here: the owner reads them from D1, as
// branding/ORBIT-VOTE.md describes.
//
// This file has no template literals, so the deploy step can send it as it is.

const ORBITS = [
  { id: "going-beyond", name: "Going Beyond", tag: "The founder's channel: the work, in the open", color: "#ff7a4d" },
  { id: "echo-frequency", name: "Echo Frequency", tag: "Music from the first verse to the master", color: "#9b84ff" },
  { id: "metasphere", name: "Metasphere", tag: "Series and stories in development", color: "#4cc0f0" },
  { id: "novalatch", name: "NovaLatch", tag: "An invention, from sketch to prototype", color: "#f2c94c" },
  { id: "studio-os", name: "BSFJ Studio OS", tag: "The software running the studio", color: "#3ed1a8" },
  { id: "classy-bassy", name: "ClassyBassy", tag: "Style, tech and leisure picks", color: "#f27ba0" }
];
const BY_ID = new Map(ORBITS.map((o) => [o.id, o]));
const CLOSES_AT = Date.UTC(2027, 2, 19, 13, 0, 0); // 9 AM on March 19, 2027 in New York (EDT)
const HOME = "https://claude.ai/artifact/XBeEMkr54F8pE2rWGFnNcU";
const CONTACT = "business@phoenixhovan.com";
const COOKIE = "nb_voter";
const NEW_VOTERS_PER_NETWORK_PER_DAY = 30;

export default {
  fetch(request, env) {
    return handle(request, env, Date.now());
  },
  scheduled(event, env, ctx) {
    ctx.waitUntil(cleanup(env, day(Date.now())));
  }
};

export async function handle(request, env, now) {
  const url = new URL(request.url);
  // The vote cookie is kept only over https, so plain http goes there first.
  if (url.protocol === "http:") {
    url.protocol = "https:";
    return new Response(null, { status: 308, headers: { Location: url.toString(), "Cache-Control": "no-store" } });
  }
  try {
    if (url.pathname === "/robots.txt") return text(200, "User-agent: *\nDisallow: /\n");
    if (url.pathname !== "/" && url.pathname !== "/vote") return text(404, "Not found");
    if (request.method === "GET" || request.method === "HEAD") return await show(request, env, url, now);
    if (request.method === "POST" && url.pathname === "/vote") return await vote(request, env, now);
    return text(405, "Method not allowed", { Allow: url.pathname === "/vote" ? "GET, HEAD, POST" : "GET, HEAD" });
  } catch (err) {
    console.error(err && err.stack ? err.stack : String(err));
    return text(500, "Something went wrong. Please try again in a minute.");
  }
}

// Count a vote, or move this browser's vote to another orbit.
async function vote(request, env, now) {
  const home = new URL("/", request.url);
  if (!fromThisSite(request)) return redirect(home, "?e=origin");
  if (Number(request.headers.get("Content-Length") || 0) > 2048) return text(413, "Too large");
  let id = "";
  try {
    id = String((await request.formData()).get("orbit") || "");
  } catch (e) {
    id = "";
  }
  if (!BY_ID.has(id)) return redirect(home, "?e=orbit");
  if (now >= CLOSES_AT) return redirect(home, "?e=closed");
  const at = new Date(now).toISOString();

  let voter = cookieVoter(request);
  if (voter) {
    const moved = await env.DB.prepare("UPDATE votes SET orbit = ?1, updated_at = ?2 WHERE voter = ?3")
      .bind(id, at, voter).run();
    if (moved.meta.changes > 0) return redirect(home, "?done=1");
  }

  const today = day(now);
  const network = await networkCode(env, request, today);
  const seen = await env.DB.prepare(
    "INSERT INTO ip_day (hash, day, n) VALUES (?1, ?2, 1) " +
    "ON CONFLICT (hash, day) DO UPDATE SET n = n + 1 RETURNING n"
  ).bind(network, today).first();
  if (seen && seen.n > NEW_VOTERS_PER_NETWORK_PER_DAY) return redirect(home, "?e=limit");

  voter = randomHex(16);
  await env.DB.prepare("INSERT INTO votes (voter, orbit, first_at, updated_at) VALUES (?1, ?2, ?3, ?3)")
    .bind(voter, id, at).run();
  return redirect(home, "?done=1", voterCookie(voter));
}

// The vote page. It never shows standings.
async function show(request, env, url, now) {
  let current = null;
  const voter = cookieVoter(request);
  if (voter) {
    const row = await env.DB.prepare("SELECT orbit FROM votes WHERE voter = ?1").bind(voter).first();
    if (row && BY_ID.has(row.orbit)) current = BY_ID.get(row.orbit);
  }
  const closed = now >= CLOSES_AT;
  const wanted = BY_ID.get(url.searchParams.get("orbit") || "") || null;
  const e = url.searchParams.get("e");

  let note = "";
  if (url.searchParams.get("done") === "1" && current) {
    note = box("ok", "Counted. Your vote: <b>" + esc(current.name) + "</b>. You can change it until voting closes.");
  } else if (closed || e === "closed") {
    note = box("", "Voting closed at 9 AM Eastern on March 19. The orbit with the most votes opens first on launch day, March 26.");
  } else if (e === "limit") {
    note = box("warn", "A lot of new votes have come from your network today, so this one wasn't counted. Please try again tomorrow.");
  } else if (e === "origin") {
    note = box("warn", "That vote didn't come from this page, so it wasn't counted. Tap your orbit below to count it.");
  } else if (e === "orbit") {
    note = box("warn", "Pick one of the six orbits below.");
  } else if (current) {
    note = box("", "Your vote: <b>" + esc(current.name) + "</b>. Tap another orbit to change it.");
  }

  let choices;
  if (closed) {
    choices = '<div class="list">' + ORBITS.map((o) => row(o, current, "div")).join("") + "</div>";
  } else {
    let feature = "";
    if (wanted && wanted !== current) {
      feature =
        '<button class="feature" name="orbit" value="' + esc(wanted.id) + '" style="--c:' + wanted.color + '">' +
        '<span class="dot"></span><span class="txt"><b>Count my vote for ' + esc(wanted.name) + "</b>" +
        "<small>" + esc(wanted.tag) + "</small></span></button>" +
        "<h2>Or pick another orbit</h2>";
    }
    const rest = ORBITS.filter((o) => !feature || o !== wanted);
    choices = '<form method="post" action="/vote">' + feature + rest.map((o) => row(o, current, "button")).join("") + "</form>";
  }

  const body = [
    "<main>",
    '<p class="kicker">The Network Beyond · Friday, March 26, 2027</p>',
    "<h1>Which orbit opens first?</h1>",
    '<p class="lede">The orbit with the most votes opens first on launch day. Voting closes at 9 AM Eastern on Friday, March 19.</p>',
    note,
    choices,
    '<div class="foot">',
    closed ? "" : "<p>One vote per browser. Change it any time until voting closes.</p>",
    '<p><a href="' + HOME + '">Back to The Network Beyond</a></p>',
    // Cloudflare's email obfuscation needs a script, and this page runs none: email_off keeps the address readable.
    "<details><summary>How your vote is counted</summary>",
    "<p>We save the orbit you pick, when you picked it, and a random code this browser keeps so you can change your vote later. " +
    "To stop repeat voting, we also keep a scrambled code made from your internet address, and delete it the next day. " +
    "There's no sign-in, and we never ask for your name or email. Votes are only ever shown as totals for each orbit. " +
    "Questions: <!--email_off-->" + CONTACT + "<!--/email_off--></p>",
    "</details>",
    "</div>",
    "</main>"
  ].join("\n");
  return html(body);
}

function row(o, current, tag) {
  const mine = current === o;
  const attrs = tag === "button" ? ' name="orbit" value="' + esc(o.id) + '"' : "";
  return "<" + tag + ' class="orbit' + (mine ? " mine" : "") + '"' + attrs + ' style="--c:' + o.color + '">' +
    '<span class="dot"></span><span class="txt"><b>' + esc(o.name) + "</b><small>" + esc(o.tag) + "</small></span>" +
    (mine ? '<span class="badge">Your vote</span>' : "") + "</" + tag + ">";
}

function box(kind, inner) {
  return '<p class="note' + (kind ? " " + kind : "") + '">' + inner + "</p>";
}

const CSS = [
  ":root{color-scheme:dark}",
  "*{box-sizing:border-box}",
  "body{margin:0;min-height:100vh;background:#141214 radial-gradient(1100px 640px at 50% -12%,#5a1c0c 0,#141214 62%) no-repeat;color:#fbf1ea;font:17px/1.5 Inter,system-ui,-apple-system,'Segoe UI',Roboto,sans-serif}",
  "main{max-width:560px;margin:0 auto;padding:40px 18px 56px}",
  ".kicker{margin:0 0 10px;color:#e8b21e;font-size:15px;font-weight:600}",
  "h1{margin:0 0 10px;font-size:clamp(32px,8vw,44px);line-height:1.05;font-weight:800}",
  ".lede{margin:0 0 22px;color:#e9d9cf}",
  ".note{margin:0 0 20px;padding:14px 16px;border-radius:14px;background:#231c1e;border:1px solid #3a2e31}",
  ".note.ok{border-color:#3ed1a8;background:#10261f}",
  ".note.warn{border-color:#e2577e;background:#2a1219}",
  "form,.list{display:grid;gap:12px;margin:0}",
  ".orbit,.feature{display:flex;align-items:center;gap:14px;width:100%;min-height:64px;padding:14px 16px;border:1px solid #3a2e31;border-radius:16px;background:#1d181a;color:inherit;font:inherit;text-align:left}",
  "button{cursor:pointer}",
  "button:hover,button:focus-visible{border-color:var(--c);outline:none;box-shadow:0 0 0 3px color-mix(in srgb,var(--c) 40%,transparent)}",
  ".dot{flex:none;width:22px;height:22px;border-radius:50%;background:var(--c);box-shadow:0 0 14px var(--c)}",
  ".txt{display:grid;flex:1;min-width:0}",
  ".txt small{color:#cdbbb1;font-size:14px}",
  ".mine{border-color:var(--c)}",
  ".badge{flex:none;font-size:13px;font-weight:700;color:#141214;background:var(--c);padding:3px 10px;border-radius:999px}",
  ".feature{min-height:84px;border:2px solid var(--c);background:linear-gradient(135deg,#2a1a14,#1d181a)}",
  ".feature b{font-size:19px}",
  "h2{margin:12px 0 0;font-size:15px;font-weight:600;color:#cdbbb1}",
  ".foot{margin-top:26px;font-size:15px;color:#cdbbb1}",
  ".foot a{color:#ffb38a}",
  "details{margin-top:14px}",
  "summary{cursor:pointer;color:#fbf1ea}",
  "@media (prefers-reduced-motion:reduce){*{transition:none!important}}"
].join("");

function html(body) {
  const doc = '<!DOCTYPE html>\n<html lang="en"><head><meta charset="utf-8">' +
    '<meta name="viewport" content="width=device-width,initial-scale=1">' +
    "<title>Count my vote · The Network Beyond</title>" +
    '<meta name="robots" content="noindex">' +
    "<style>" + CSS + "</style></head><body>\n" + body + "\n</body></html>\n";
  return new Response(doc, {
    status: 200,
    headers: {
      "Content-Type": "text/html; charset=utf-8",
      "Cache-Control": "no-store",
      "Content-Security-Policy": "default-src 'none'; style-src 'unsafe-inline'; img-src data:; form-action 'self'; base-uri 'none'; frame-ancestors 'none'",
      "Referrer-Policy": "same-origin",
      "X-Content-Type-Options": "nosniff"
    }
  });
}

function text(status, body, extra) {
  const headers = Object.assign({ "Content-Type": "text/plain; charset=utf-8", "Cache-Control": "no-store", "X-Content-Type-Options": "nosniff" }, extra || {});
  return new Response(body, { status: status, headers: headers });
}

function redirect(base, search, cookie) {
  const headers = { Location: new URL(search, base).toString(), "Cache-Control": "no-store" };
  if (cookie) headers["Set-Cookie"] = cookie;
  return new Response(null, { status: 303, headers: headers });
}

// A vote counts only from this site's own page, so another site can't cast
// votes from its visitors' browsers.
function fromThisSite(request) {
  const self = new URL(request.url).origin;
  const site = request.headers.get("Sec-Fetch-Site");
  if (site) return site === "same-origin";
  const origin = request.headers.get("Origin");
  if (origin) return origin === self;
  const referer = request.headers.get("Referer") || "";
  return referer === self || referer.indexOf(self + "/") === 0;
}

function cookieVoter(request) {
  const parts = (request.headers.get("Cookie") || "").split(";");
  for (const part of parts) {
    const kv = part.trim();
    if (kv.indexOf(COOKIE + "=") === 0) {
      const value = kv.slice(COOKIE.length + 1);
      return /^[0-9a-f]{32}$/.test(value) ? value : null;
    }
  }
  return null;
}

function voterCookie(voter) {
  return COOKIE + "=" + voter + "; Max-Age=34560000; Path=/; Secure; HttpOnly; SameSite=Lax";
}

// A salted hash of the visitor's address, with a new salt each day. Old salts
// and codes are deleted, so a code can't be traced back once its day is over.
async function networkCode(env, request, today) {
  const address = request.headers.get("CF-Connecting-IP") || "unknown";
  let salt = await env.DB.prepare("SELECT salt FROM salts WHERE day = ?1").bind(today).first();
  if (!salt) {
    const made = await env.DB.prepare("INSERT OR IGNORE INTO salts (day, salt) VALUES (?1, ?2)").bind(today, randomHex(32)).run();
    if (made.meta.changes > 0) await cleanup(env, today);
    salt = await env.DB.prepare("SELECT salt FROM salts WHERE day = ?1").bind(today).first();
  }
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(salt.salt + "|" + address));
  return hex(new Uint8Array(digest));
}

async function cleanup(env, today) {
  await env.DB.batch([
    env.DB.prepare("DELETE FROM ip_day WHERE day < ?1").bind(today),
    env.DB.prepare("DELETE FROM salts WHERE day < ?1").bind(today)
  ]);
}

function day(now) {
  return new Date(now).toISOString().slice(0, 10);
}

function randomHex(bytes) {
  const a = new Uint8Array(bytes);
  crypto.getRandomValues(a);
  return hex(a);
}

function hex(a) {
  let s = "";
  for (const b of a) s += b.toString(16).padStart(2, "0");
  return s;
}

function esc(s) {
  return String(s).replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]);
}
