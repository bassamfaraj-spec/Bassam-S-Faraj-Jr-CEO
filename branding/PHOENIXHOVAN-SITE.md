# phoenixhovan.com home page

One page for The Network Beyond at phoenixhovan.com. It runs on its own Cloudflare Worker,
`phoenixhovan-site`. That Worker is separate from the site Worker in the repository root and
from the vote counter in `services/orbit-vote`. The page runs no script: the Worker writes the
countdown into it on each visit, and the font comes from Google Fonts, as on the prelaunch page.

**State on January 2, 2027:** live at https://phoenixhovan.com. On Bassam's yes, phoenixhovan.com
and www.phoenixhovan.com were moved onto `phoenixhovan-site` at about 11:24 UTC, and www sends
visitors on to the main address. workers.dev and preview addresses stay off. Mail and the vote
page were not touched (section 3).

## 1. What is on the page

- The countdown, counted by the calendar in New York, as the posts count it. It reads 85 days on
  December 31 and 60 on January 25. On March 25 it reads "Launch is tomorrow", on March 26
  "Launch day is here", and after that "The Network Beyond is live".
- The six orbits, with the same names and taglines as the prelaunch page and the vote counter.
  A test checks that they match.
- Follow links for Bassam and for ClassyBassy. The footer block comes from `branding/links.json`
  through `scripts/brand/apply-links.py`.
- Questions and answers, and the business inquiries address.
- A link to the prelaunch page, which has the live countdown, the quiz and the share captions.
- The share image (`/share.png`, 1200×630), the icons, `robots.txt`, `sitemap.xml` and
  `llms.txt`, so search engines and AI assistants can read and quote the page correctly.

Left out until each has its own yes:

- The Count my vote link. It goes up after a test vote counts (`services/orbit-vote`).
- Anything about OH-01.
- Anything about how NovaLatch works. Only its name and tagline appear.
- The Faraj MGMT site.

## 2. Files (`services/phoenixhovan-site/`)

| File | What it is |
|---|---|
| `index.html` | The page. `<!--countdown-->…<!--/countdown-->` is where the Worker writes the day count |
| `site.js` | Routes, headers, the New York day count and the countdown wording |
| `worker.js` | Hands `site.js` the page and the files beside it |
| `not-found.html` | The 404 page |
| `llms.txt` | Plain-text summary for AI assistants |
| `favicon.svg`, `favicon.png`, `apple-touch-icon.png` | The flame icons |
| `share.png` | The picture shown when the link is shared |
| `images.html`, `render-images.js` | The source of the three PNGs and the script that draws them |
| `wrangler.jsonc` | Deploy settings, including the two domains |
| `worker.test.mjs` | The tests |

Cloudflare's email obfuscation is on for the zone. It needs a script to undo itself, and this page
runs none, so every address on the page sits inside `<!--email_off-->…<!--/email_off-->`. A test
checks this.

## 3. Going live (done January 2, 2027)

Bassam said yes on January 1, and the move ran on January 2 with Bassam there to approve it:

1. The share image Cloudflare drew on December 31 was compared with a fresh drawing made only
   after all three weights of the brand font had loaded. The two were identical, byte for byte,
   so it stayed.
2. The two apex A records, which pointed at the old host, were checked and removed:

   | Name | Type | Value, kept for undo |
   |---|---|---|
   | phoenixhovan.com | A | 172.66.3.26 (DNS only, TTL auto) |
   | phoenixhovan.com | A | 162.159.143.30 (DNS only, TTL auto) |

3. `phoenixhovan.com` and `www.phoenixhovan.com` were attached to `phoenixhovan-site` as custom
   domains. Cloudflare added an address record for each (AAAA `100::`, proxied) and their
   certificates.
4. The other seven DNS records were the same before and after: vote, and the mail records (MX,
   SPF, DKIM, DMARC and the Apple verification).
5. The `routes` block in `wrangler.jsonc` was uncommented to match.

Checked from outside straight after:

- `https://phoenixhovan.com/` answers with the day's countdown (83 days on January 2) and the
  security headers: HSTS, the content policy, and the frame, type and referrer rules.
- `https://www.phoenixhovan.com/` and any path under it redirect (301) to the same path on
  `https://phoenixhovan.com/`; `/index.html` redirects to `/`.
- `/share.png`, `/robots.txt`, `/sitemap.xml`, `/llms.txt`, `/favicon.svg`, `/favicon.ico` and
  `/apple-touch-icon.png` answer with the right types. An unknown path gets the 404 page, and a
  POST gets 405.
- In a browser at phone and desktop widths the page loads with the brand font and no sideways
  scroll. `vote.phoenixhovan.com` still answers.

Bassam opened the page on a phone the same morning, and it loaded. Still to check: a test email
to the business address.

Plain `http://` addresses: the Worker redirects them to `https://`, but the zone's Bot Fight Mode
looks at each request before the Worker sees it (`branding/ORBIT-VOTE.md`, section 5). From a
server in a data centre, plain `http://` requests got Cloudflare's "Just a moment…" check, while
`https://` requests went straight through. Everything the brand publishes links to
`https://phoenixhovan.com`. On the free plan Bot Fight Mode is one switch for the whole zone and
takes no exceptions.

In a browser's developer console the page shows one refused inline script. As on the vote page,
it is Cloudflare's own bot-detection script, which the page's no-scripts policy blocks. It is
harmless: the page needs no scripts, and nothing on this plan acts on that script's result.

Undo: detach the two custom domains from `phoenixhovan-site`, add the two A records back with
the values above, and comment the `routes` block out again.

## 4. Checks before any change goes up

```bash
node --test services/phoenixhovan-site/worker.test.mjs
```

```bash
python3 scripts/brand/apply-links.py --check
```

Then look at the page in a browser at phone, tablet and desktop widths: no sideways scroll, and
the title stays on two lines ("The Network" / "Beyond").

## 5. Changing it

- Words: edit `index.html` and `llms.txt`. Links come from `branding/links.json`: change them
  there and run `python3 scripts/brand/apply-links.py`.
- Share image or icons: edit `images.html`, then redraw them with
  `node services/phoenixhovan-site/render-images.js`.
- Deploy with `npx wrangler deploy` from `services/phoenixhovan-site`. It can also go up through
  the Cloudflare connector, as the December 31 upload did. That upload sends each text file with
  a fingerprint check and has Cloudflare's browser redraw the three PNGs from `images.html`, so a
  drawing there can differ from a local one by a few pixels. On January 2, 2027 the three PNGs
  in this folder were replaced with the exact files on Cloudflare, so a deploy from here sends the
  same pictures. Files sent through the connector must contain no backticks and no `${`, and a
  test checks that.

## 6. The domain itself

phoenixhovan.com is registered at Cloudflare, and the registration runs to **June 6, 2027**.
Keep auto-renew on. Bassam checks it in Cloudflare under Domain Registration, phoenixhovan.com.
Nothing in this repository changes billing.

<!-- bassam-links:start -->
---

**Bassam S Faraj Jr** · Chief Executive Officer · Faraj Management Inc (Faraj MGMT) · PhoenixHovaN LLC  
[LinkedIn](https://www.linkedin.com/in/bassam-s-faraj-jr) · Instagram [@bassamanova](https://www.instagram.com/bassamanova) · [@classybassy](https://www.instagram.com/classybassy) · Facebook [classybassy](https://www.facebook.com/classybassy) · X [@Bassam_AnovA](https://x.com/Bassam_AnovA) · [@classybassy](https://x.com/classybassy) · Threads [@bassamanova](https://www.threads.net/@bassamanova) · [@classybassy](https://www.threads.net/@classybassy)  
Business inquiries: business@phoenixhovan.com · *The Eotheverse presents The Network Beyond, from The Brand of Bassam — March 26, 2027*
<!-- bassam-links:end -->
