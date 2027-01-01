# phoenixhovan.com home page

One page for The Network Beyond at phoenixhovan.com. It runs on its own Cloudflare Worker,
`phoenixhovan-site`. That Worker is separate from the site Worker in the repository root and
from the vote counter in `services/orbit-vote`. The page runs no script: the Worker writes the
countdown into it on each visit, and the font comes from Google Fonts, as on the prelaunch page.

**State on December 31, 2026:** uploaded to Cloudflare with no address. workers.dev and preview
addresses are off and no domain is attached, so nobody can open it yet. phoenixhovan.com still
points at the old host, which answers "Site not found". Moving the domain waits for Bassam's yes
(section 3).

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
| `wrangler.jsonc` | Deploy settings. Its domain block stays commented out until go-live |
| `worker.test.mjs` | The tests |

Cloudflare's email obfuscation is on for the zone. It needs a script to undo itself, and this page
runs none, so every address on the page sits inside `<!--email_off-->…<!--/email_off-->`. A test
checks this.

## 3. Going live (waits for Bassam's yes)

DNS on December 31, 2026:

| Name | Type | Value | On go-live |
|---|---|---|---|
| phoenixhovan.com | A | 172.66.3.26 (DNS only) | removed: it is the old host |
| phoenixhovan.com | A | 162.159.143.30 (DNS only) | removed: it is the old host |
| www | none | none | Cloudflare adds it with the custom domain |
| vote | AAAA | 100:: (proxied) | unchanged |
| MX, SPF, DKIM, DMARC, Apple verification | | | unchanged: mail keeps working |

Steps, on his yes:

1. Before anything else, check that the share image Cloudflare drew on December 31 uses the
   brand font. If it does not, redraw it.
2. Remove the two apex A records above, keeping their values for undo.
3. Attach `phoenixhovan.com` and `www.phoenixhovan.com` to `phoenixhovan-site` as custom
   domains. Cloudflare adds the DNS records and the certificates.
4. Uncomment the `routes` block in `wrangler.jsonc` so it matches.
5. Check the live site:
   - `https://phoenixhovan.com/` shows today's countdown.
   - `www` and plain `http` redirect to `https://phoenixhovan.com/`, keeping the path.
   - `/share.png`, `/robots.txt`, `/sitemap.xml` and `/llms.txt` answer.
   - A test email to the business address still arrives.

Undo: detach the two custom domains from `phoenixhovan-site`, then add the two A records back
with the values above.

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
  a fingerprint check and has Cloudflare's browser redraw the three PNGs from `images.html`. The
  images on Cloudflare can therefore differ from the repository copies by a few pixels. Files
  sent this way must contain no backticks and no `${`, and a test checks that.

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
