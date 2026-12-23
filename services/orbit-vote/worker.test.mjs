// Tests for the orbit vote counter, against an in-memory SQLite database that
// stands in for D1.   Run: node --test services/orbit-vote/worker.test.mjs
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { DatabaseSync } from "node:sqlite";
import worker, { handle } from "./worker.js";

// The parts of the D1 API that the worker uses.
class Statement {
  constructor(db, sql, args = []) { this.db = db; this.sql = sql; this.args = args; }
  bind(...args) { return new Statement(this.db, this.sql, args); }
  async first() { return this.db.prepare(this.sql).get(...this.args) ?? null; }
  async all() { return { results: this.db.prepare(this.sql).all(...this.args) }; }
  async run() { const r = this.db.prepare(this.sql).run(...this.args); return { success: true, meta: { changes: Number(r.changes) } }; }
}
class FakeD1 {
  constructor() {
    this.db = new DatabaseSync(":memory:");
    this.db.exec(readFileSync(new URL("./schema.sql", import.meta.url), "utf8"));
  }
  prepare(sql) { return new Statement(this.db, sql); }
  async batch(statements) { const out = []; for (const s of statements) out.push(await s.run()); return out; }
  rows(sql) { return this.db.prepare(sql).all(); }
}

const BASE = "https://vote.phoenixhovan.com";
const DEC_23 = Date.UTC(2026, 11, 23, 15, 0, 0);
const CLOSED = Date.UTC(2027, 2, 19, 13, 0, 0);

function post(orbit, { cookie, ip = "203.0.113.7", site = "same-origin", headers = {} } = {}) {
  const h = { "CF-Connecting-IP": ip, ...headers };
  if (site) h["Sec-Fetch-Site"] = site;
  if (cookie) h.Cookie = cookie;
  return new Request(BASE + "/vote", { method: "POST", headers: h, body: new URLSearchParams({ orbit }) });
}
function get(path, cookie) {
  return new Request(BASE + path, { headers: cookie ? { Cookie: cookie } : {} });
}
function voterFrom(res) {
  const m = /nb_voter=([0-9a-f]{32})/.exec(res.headers.get("Set-Cookie") || "");
  return m ? "nb_voter=" + m[1] : null;
}

test("the page lists the six orbits as buttons, with strict headers", async () => {
  const env = { DB: new FakeD1() };
  const res = await handle(get("/"), env, DEC_23);
  assert.equal(res.status, 200);
  const body = await res.text();
  assert.equal((body.match(/<button class="orbit"/g) || []).length, 6);
  assert.match(res.headers.get("Content-Security-Policy"), /default-src 'none'/);
  assert.match(res.headers.get("Content-Security-Policy"), /form-action 'self'/);
  assert.equal(res.headers.get("Cache-Control"), "no-store");
  assert.doesNotMatch(body, /\bvotes?:\s*\d/i, "no standings on the page");
  assert.match(body, /<!--email_off-->business@phoenixhovan\.com<!--\/email_off-->/, "the contact stays readable");
});

test("a link with an orbit puts that orbit first, ready to count", async () => {
  const env = { DB: new FakeD1() };
  const body = await (await handle(get("/vote?orbit=metasphere"), env, DEC_23)).text();
  assert.match(body, /class="feature" name="orbit" value="metasphere"/);
  assert.match(body, /Count my vote for Metasphere/);
  assert.equal((body.match(/<button class="orbit"/g) || []).length, 5);
  const odd = await (await handle(get("/vote?orbit=__proto__"), env, DEC_23)).text();
  assert.doesNotMatch(odd, /class="feature"/);
});

test("a vote is counted once per browser, and can be changed", async () => {
  const env = { DB: new FakeD1() };
  const first = await handle(post("metasphere"), env, DEC_23);
  assert.equal(first.status, 303);
  assert.equal(first.headers.get("Location"), BASE + "/?done=1");
  const cookie = voterFrom(first);
  assert.ok(cookie, "sets the voter cookie");
  assert.match(first.headers.get("Set-Cookie"), /HttpOnly; SameSite=Lax/);
  assert.deepEqual(env.DB.rows("SELECT orbit FROM votes").map((r) => r.orbit), ["metasphere"]);

  const shown = await (await handle(get("/?done=1", cookie), env, DEC_23)).text();
  assert.match(shown, /Counted\. Your vote: <b>Metasphere<\/b>/);
  assert.match(shown, /class="orbit mine" name="orbit" value="metasphere"/);

  const moved = await handle(post("novalatch", { cookie }), env, DEC_23);
  assert.equal(moved.status, 303);
  assert.equal(moved.headers.get("Set-Cookie"), null, "keeps the same code");
  assert.deepEqual(env.DB.rows("SELECT orbit FROM votes").map((r) => r.orbit), ["novalatch"]);
});

test("votes from other sites are refused", async () => {
  const env = { DB: new FakeD1() };
  for (const req of [
    post("metasphere", { site: "cross-site" }),
    post("metasphere", { site: "same-site" }),
    post("metasphere", { site: null, headers: { Origin: "https://evil.example" } }),
    post("metasphere", { site: null })
  ]) {
    const res = await handle(req, env, DEC_23);
    assert.equal(res.headers.get("Location"), BASE + "/?e=origin");
  }
  const ok = await handle(post("metasphere", { site: null, headers: { Origin: BASE } }), env, DEC_23);
  assert.equal(ok.headers.get("Location"), BASE + "/?done=1");
  assert.equal(env.DB.rows("SELECT * FROM votes").length, 1);
});

test("an unknown orbit, a forged cookie and a large body are handled", async () => {
  const env = { DB: new FakeD1() };
  assert.equal((await handle(post("pluto"), env, DEC_23)).headers.get("Location"), BASE + "/?e=orbit");
  const forged = await handle(post("metasphere", { cookie: "nb_voter=" + "a".repeat(32) }), env, DEC_23);
  assert.ok(voterFrom(forged), "an unknown code becomes a new voter");
  const junk = await handle(post("metasphere", { cookie: "nb_voter=<script>" }), env, DEC_23);
  assert.ok(voterFrom(junk));
  const big = await handle(post("metasphere", { headers: { "Content-Length": "999999" } }), env, DEC_23);
  assert.equal(big.status, 413);
  assert.equal(env.DB.rows("SELECT * FROM votes").length, 2);
});

test("each network gets at most 30 new voters a day", async () => {
  const env = { DB: new FakeD1() };
  for (let i = 0; i < 30; i++) {
    assert.equal((await handle(post("studio-os", { ip: "198.51.100.1" }), env, DEC_23)).headers.get("Location"), BASE + "/?done=1");
  }
  assert.equal((await handle(post("studio-os", { ip: "198.51.100.1" }), env, DEC_23)).headers.get("Location"), BASE + "/?e=limit");
  assert.equal((await handle(post("studio-os", { ip: "198.51.100.2" }), env, DEC_23)).headers.get("Location"), BASE + "/?done=1");
  const nextDay = DEC_23 + 24 * 3600 * 1000;
  assert.equal((await handle(post("studio-os", { ip: "198.51.100.1" }), env, nextDay)).headers.get("Location"), BASE + "/?done=1");
  assert.equal(env.DB.rows("SELECT * FROM votes").length, 32);
  const days = env.DB.rows("SELECT DISTINCT day FROM ip_day").map((r) => r.day);
  assert.deepEqual(days, ["2026-12-24"], "the day before is deleted when a new day starts");
  assert.equal(env.DB.rows("SELECT * FROM salts").length, 1);
  for (const r of env.DB.rows("SELECT hash FROM ip_day")) assert.doesNotMatch(r.hash, /198\.51/);
});

test("voting closes at 9 AM on March 19, New York time", async () => {
  const env = { DB: new FakeD1() };
  assert.equal((await handle(post("going-beyond"), env, CLOSED - 1000)).headers.get("Location"), BASE + "/?done=1");
  assert.equal((await handle(post("going-beyond"), env, CLOSED)).headers.get("Location"), BASE + "/?e=closed");
  const body = await (await handle(get("/"), env, CLOSED)).text();
  assert.match(body, /Voting closed/);
  assert.doesNotMatch(body, /<form/);
  assert.equal(env.DB.rows("SELECT * FROM votes").length, 1);
});

test("plain http is sent to https, where the vote cookie is kept", async () => {
  const env = { DB: new FakeD1() };
  const res = await handle(new Request("http://vote.phoenixhovan.com/vote?orbit=metasphere"), env, DEC_23);
  assert.equal(res.status, 308);
  assert.equal(res.headers.get("Location"), BASE + "/vote?orbit=metasphere");
  const sent = await handle(new Request("http://vote.phoenixhovan.com/vote", { method: "POST", body: new URLSearchParams({ orbit: "metasphere" }) }), env, DEC_23);
  assert.equal(sent.status, 308, "a vote over http is not counted there");
  assert.equal(env.DB.db.prepare("SELECT COUNT(*) AS n FROM votes").get().n, 0);
});

test("other paths and methods", async () => {
  const env = { DB: new FakeD1() };
  assert.equal((await handle(get("/robots.txt"), env, DEC_23)).status, 200);
  assert.equal((await handle(get("/results"), env, DEC_23)).status, 404);
  assert.equal((await handle(new Request(BASE + "/", { method: "POST" }), env, DEC_23)).status, 405);
  assert.equal((await handle(new Request(BASE + "/vote", { method: "PUT" }), env, DEC_23)).status, 405);
});

test("the daily schedule clears earlier days", async () => {
  const env = { DB: new FakeD1() };
  env.DB.db.exec("INSERT INTO salts VALUES ('2000-01-01','x'); INSERT INTO ip_day VALUES ('h','2000-01-01',3)");
  const waits = [];
  worker.scheduled({}, env, { waitUntil: (p) => waits.push(p) });
  await Promise.all(waits);
  assert.equal(env.DB.rows("SELECT * FROM salts").length, 0);
  assert.equal(env.DB.rows("SELECT * FROM ip_day").length, 0);
});

test("the worker source has no template literals, so it can be sent as it is", () => {
  const src = readFileSync(new URL("./worker.js", import.meta.url), "utf8");
  assert.equal(src.includes("`"), false);
  assert.equal(src.includes("${"), false);
});
