// Tests for the phoenixhovan.com site Worker, with its files read from disk.
//   Run: node --test services/phoenixhovan-site/worker.test.mjs
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { createSite, daysToLaunch, newYorkDay, countdown } from "./site.js";

const here = (name) => new URL("./" + name, import.meta.url);
const text = (name) => readFileSync(here(name), "utf8");
const bytes = (name) => readFileSync(here(name));

const FILES = {
  page: text("index.html"),
  notFound: text("not-found.html"),
  llms: text("llms.txt"),
  favicon: text("favicon.svg"),
  favicon48: bytes("favicon.png"),
  touchIcon: bytes("apple-touch-icon.png"),
  share: bytes("share.png")
};
const site = createSite(FILES);
const BASE = "https://phoenixhovan.com";
const DEC_31 = Date.UTC(2026, 11, 31, 11, 20); // 6:20 AM ET, December 31, 2026

function get(path, opts = {}) {
  const url = (opts.base || BASE) + path;
  return site.handle(new Request(url, { method: opts.method || "GET" }), opts.now ?? DEC_31);
}

test("counts days to launch by the calendar in New York, as the posts do", () => {
  assert.equal(daysToLaunch(DEC_31), 85);
  assert.equal(daysToLaunch(Date.UTC(2026, 11, 31, 4, 30)), 86, "11:30 PM on Dec 30 in New York");
  assert.equal(daysToLaunch(Date.UTC(2027, 0, 1, 4, 59)), 85, "11:59 PM on Dec 31 in New York");
  assert.equal(daysToLaunch(Date.UTC(2027, 0, 25, 5, 0)), 60, "midnight starting Jan 25, the 60-days post");
  assert.equal(daysToLaunch(Date.UTC(2027, 0, 26, 4, 59)), 60, "11:59 PM on Jan 25");
  assert.equal(daysToLaunch(Date.UTC(2027, 2, 25, 16, 0)), 1);
  assert.equal(daysToLaunch(Date.UTC(2027, 2, 26, 3, 59)), 1, "11:59 PM EDT on Mar 25");
  assert.equal(daysToLaunch(Date.UTC(2027, 2, 26, 4, 0)), 0, "midnight EDT starting launch day");
  assert.equal(daysToLaunch(Date.UTC(2027, 2, 27, 12, 0)), -1);
});

test("follows daylight time in New York on both changes", () => {
  // March 14, 2027: clocks go from 2:00 to 3:00 AM.
  assert.equal(newYorkDay(Date.UTC(2027, 2, 14, 6, 59)), Date.UTC(2027, 2, 14), "1:59 AM EST");
  assert.equal(newYorkDay(Date.UTC(2027, 2, 14, 7, 0)), Date.UTC(2027, 2, 14), "3:00 AM EDT");
  assert.equal(newYorkDay(Date.UTC(2027, 2, 15, 3, 59)), Date.UTC(2027, 2, 14), "11:59 PM EDT");
  // November 1, 2026: clocks go from 2:00 back to 1:00 AM.
  assert.equal(newYorkDay(Date.UTC(2026, 10, 1, 3, 59)), Date.UTC(2026, 9, 31), "11:59 PM EDT on Oct 31");
  assert.equal(newYorkDay(Date.UTC(2026, 10, 2, 4, 59)), Date.UTC(2026, 10, 1), "11:59 PM EST on Nov 1");
});

test("words the countdown for each stage", () => {
  assert.equal(countdown(85), "<b>85</b> days to launch");
  assert.equal(countdown(1), "Launch is <b>tomorrow</b>");
  assert.equal(countdown(0), "<b>Launch day</b> is here");
  assert.equal(countdown(-3), "<b>The Network Beyond</b> is live");
});

test("serves the home page with the countdown written in and no script", async () => {
  const res = await get("/");
  assert.equal(res.status, 200);
  assert.equal(res.headers.get("Content-Type"), "text/html; charset=utf-8");
  const csp = res.headers.get("Content-Security-Policy");
  assert.match(csp, /default-src 'none'/);
  assert.doesNotMatch(csp, /script-src/, "no script may run");
  assert.equal(res.headers.get("X-Frame-Options"), "DENY");
  assert.equal(res.headers.get("Strict-Transport-Security"), "max-age=31536000");
  const html = await res.text();
  assert.ok(html.includes("<!--countdown--><b>85</b> days to launch<!--/countdown-->"));
  assert.ok(!html.includes("Launching soon"), "the fallback text is replaced");
  assert.ok(!/<script(?![^>]*application\/ld\+json)/i.test(html), "the only script tag is the structured data");
  assert.ok(html.includes('<link rel="canonical" href="https://phoenixhovan.com/">'));
  assert.ok(html.includes('<meta property="og:image" content="https://phoenixhovan.com/share.png">'));
});

test("states the launch date, the countdown stages and the time zone the same way", async () => {
  const day = await (await get("/", { now: Date.UTC(2027, 2, 26, 15, 0) })).text();
  assert.ok(day.includes("<b>Launch day</b> is here"));
  const after = await (await get("/", { now: Date.UTC(2027, 3, 2, 15, 0) })).text();
  assert.ok(after.includes("<b>The Network Beyond</b> is live"));
  for (const html of [day, after, FILES.page]) assert.ok(html.includes("Friday, March 26, 2027"));
});

test("keeps the description short enough for search results", () => {
  const description = FILES.page.match(/<meta name="description" content="([^"]+)">/)[1];
  assert.ok(description.length <= 160, description.length + " characters");
  const title = FILES.page.match(/<title>([^<]+)<\/title>/)[1];
  assert.ok(title.length <= 60, title.length + " characters");
});

test("has structured data that parses, with the public links", () => {
  const block = FILES.page.match(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/)[1];
  const data = JSON.parse(block);
  const types = data["@graph"].map((item) => item["@type"]);
  assert.deepEqual(types, ["WebSite", "Person", "Brand"]);
  const person = data["@graph"][1];
  assert.equal(person.name, "Bassam S Faraj Jr");
  assert.equal(person.email, "business@phoenixhovan.com");
});

test("links every public account in branding/links.json, and only those", () => {
  const links = JSON.parse(readFileSync(new URL("../../branding/links.json", import.meta.url), "utf8"));
  const listed = new Set(links.links.map((l) => l.url));
  for (const url of listed) {
    assert.ok(FILES.page.includes('href="' + url + '"'), url + " on the page");
    assert.ok(FILES.llms.includes(url), url + " in llms.txt");
  }
  const outside = [...FILES.page.matchAll(/href="(https:\/\/[^"]+)"/g)].map((m) => m[1])
    .filter((u) => !u.startsWith("https://phoenixhovan.com") && !u.startsWith("https://fonts.") && !listed.has(u));
  assert.deepEqual([...new Set(outside)], ["https://claude.ai/artifact/XBeEMkr54F8pE2rWGFnNcU"], "the prelaunch page is the only other link");
});

test("names the six orbits with the taglines the prelaunch page and vote counter use", () => {
  const counter = readFileSync(new URL("../orbit-vote/worker.js", import.meta.url), "utf8");
  const orbits = [...counter.matchAll(/name: "([^"]+)", tag: "([^"]+)"/g)].map((m) => [m[1], m[2]]);
  assert.equal(orbits.length, 6);
  for (const [name, tag] of orbits) {
    assert.ok(FILES.page.includes("<h3>" + name + "</h3><p>" + tag + "</p>"), name + " on the page");
    assert.ok(FILES.llms.includes("- " + name + ": "), name + " in llms.txt");
  }
});

test("keeps the business address readable past Cloudflare's email obfuscation", async () => {
  const html = await (await get("/")).text();
  const outside = html.replace(/<!--email_off-->[\s\S]*?<!--\/email_off-->/g, "");
  assert.ok(html.includes("business@phoenixhovan.com"));
  assert.ok(!outside.includes("@phoenixhovan.com"), "every address sits inside email_off");
});

test("leaves out what is not public yet", () => {
  for (const file of [FILES.page, FILES.llms, FILES.notFound, text("images.html")]) {
    assert.ok(!/vote\.phoenixhovan\.com|count my vote/i.test(file), "the vote link waits for the phone test");
    assert.ok(!/patent|OH-01|interest form/i.test(file));
    assert.ok(!/workers\.dev/i.test(file), "no workers.dev address");
    for (const address of file.match(/[\w.+-]+@[\w-]+(?:\.[\w-]+)+/g) || []) {
      assert.equal(address.toLowerCase(), "business@phoenixhovan.com", "the business address is the only one");
    }
    assert.ok(!/tel:|\b\d{3}[-.]\d{3}[-.]\d{4}\b|\(\d{3}\)\s?\d{3}-\d{4}|\+1\d{10}/.test(file), "no phone number");
  }
  const novalatch = FILES.page.split(/(?<=[.>])/).filter((s) => s.includes("NovaLatch"));
  for (const s of novalatch) assert.match(s, /NovaLatch(<\/text>|<\/h3>)/, "NovaLatch appears only as a name");
});

test("redirects www and plain http to https://phoenixhovan.com, keeping the path", async () => {
  let res = await get("/x?y=1", { base: "https://www.phoenixhovan.com" });
  assert.equal(res.status, 301);
  assert.equal(res.headers.get("Location"), "https://phoenixhovan.com/x?y=1");
  res = await get("/?utm_source=x", { base: "http://www.phoenixhovan.com" });
  assert.equal(res.headers.get("Location"), "https://phoenixhovan.com/?utm_source=x");
  res = await get("/llms.txt", { base: "http://phoenixhovan.com" });
  assert.equal(res.status, 301);
  assert.equal(res.headers.get("Location"), "https://phoenixhovan.com/llms.txt");
  res = await get("/index.html?a=b");
  assert.equal(res.headers.get("Location"), "https://phoenixhovan.com/?a=b");
});

test("serves robots.txt, sitemap.xml and llms.txt for search and AI crawlers", async () => {
  const robots = await get("/robots.txt");
  assert.equal(robots.headers.get("Content-Type"), "text/plain; charset=utf-8");
  assert.equal(await robots.text(), "User-agent: *\nAllow: /\n\nSitemap: https://phoenixhovan.com/sitemap.xml\n");
  const sitemap = await get("/sitemap.xml");
  assert.equal(sitemap.headers.get("Content-Type"), "application/xml; charset=utf-8");
  assert.match(await sitemap.text(), /<loc>https:\/\/phoenixhovan\.com\/<\/loc>/);
  const llms = await (await get("/llms.txt")).text();
  assert.ok(llms.startsWith("# The Network Beyond\n"));
  assert.ok(llms.includes("Website: https://phoenixhovan.com/"));
});

test("serves the share image and icons as they are on disk", async () => {
  for (const [path, name, type] of [
    ["/share.png", "share", "image/png"],
    ["/apple-touch-icon.png", "touchIcon", "image/png"],
    ["/favicon.ico", "favicon48", "image/png"],
    ["/favicon.svg", "favicon", "image/svg+xml"]
  ]) {
    const res = await get(path);
    assert.equal(res.status, 200, path);
    assert.equal(res.headers.get("Content-Type"), type, path);
    const body = Buffer.from(await res.arrayBuffer());
    assert.ok(body.equals(Buffer.from(FILES[name])), path + " bytes");
  }
  const png = bytes("share.png");
  assert.equal(png.readUInt32BE(16), 1200);
  assert.equal(png.readUInt32BE(20), 630);
});

test("serves an image again and again when it arrives as an ArrayBuffer, as on Cloudflare", async () => {
  const disk = bytes("share.png");
  const buffer = disk.buffer.slice(disk.byteOffset, disk.byteOffset + disk.byteLength);
  const cloud = createSite(Object.assign({}, FILES, { share: buffer }));
  for (const n of [1, 2, 3]) {
    const res = await cloud.handle(new Request(BASE + "/share.png"), DEC_31);
    assert.ok(Buffer.from(await res.arrayBuffer()).equals(disk), "request " + n);
  }
  assert.equal(buffer.byteLength, disk.byteLength, "the stored bytes are untouched");
});

test("answers HEAD without a body, refuses other methods, and 404s the rest", async () => {
  const head = await get("/", { method: "HEAD" });
  assert.equal(head.status, 200);
  assert.equal(await head.text(), "");
  const post = await get("/", { method: "POST" });
  assert.equal(post.status, 405);
  assert.equal(post.headers.get("Allow"), "GET, HEAD");
  const missing = await get("/no-such-page");
  assert.equal(missing.status, 404);
  assert.match(await missing.text(), /This page isn't here/);
});

test("refuses a page without exactly one countdown slot", () => {
  assert.throws(() => createSite(Object.assign({}, FILES, { page: "<p>no slot</p>" })), /countdown/);
  const twice = FILES.page.replace("<!--/countdown-->", "<!--/countdown--><!--countdown--><!--/countdown-->");
  assert.throws(() => createSite(Object.assign({}, FILES, { page: twice })), /countdown/);
});

test("keeps every file the deploy step sends free of template-literal characters", () => {
  for (const name of ["site.js", "worker.js", "index.html", "not-found.html", "llms.txt", "favicon.svg", "images.html"]) {
    const body = text(name);
    assert.ok(!body.includes("`") && !body.includes("${") && !body.endsWith("\\"), name);
  }
});
