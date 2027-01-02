# Orbit vote: how fans' votes get counted

**The counter is live and empty, and nothing links to it yet.** It runs at https://vote.phoenixhovan.com. The "Count my vote" link goes on the prelaunch page when you say yes (section 7). The prelaunch page keeps each fan's pick on their own phone or computer, so until now there was no total to read on March 19. Now there is.

## 1. What fans do

1. On the prelaunch page, a fan taps a planet. The page keeps that pick on their device, as before, and gives +10 warp points the first time.
2. A button appears under the orbit map: **Count my vote for Metasphere**, or whichever orbit they picked. It opens the vote page in their browser with that orbit ready.
3. They tap **Count my vote for Metasphere**. The vote page says "Counted. Your vote: Metasphere."
4. To change their vote, they pick another orbit and count it again. The vote moves; it isn't added twice.

Fans who picked an orbit before the link existed see the button when they come back, so they can count their earlier pick. The Network Beyond app's orbit screen has the same button.

## 2. The rules

- **One vote per browser.** The browser keeps a random code in a cookie, which is how a fan can change their vote later.
- **Voting closes at 9 AM Eastern on Friday, March 19, 2027**, three hours before the noon post that names the first orbit. After that, the vote page lists the six orbits with no buttons.
- **At most 30 new voters a day from one internet address**, such as a home or an office. The 31st sees "A lot of new votes have come from your network today" and can vote the next day.
- **A vote counts only from the vote page itself.** If another site tries to send a vote from a visitor's browser, it isn't counted.
- **The vote page never shows the standings.** Only you and I read them (section 4).
- **A tie:** if two or more orbits tie for the most votes, you choose among them, and the March 19 post says it was a tie. This rule is my suggestion, so change it if you want another.

## 3. What is saved

The vote page tells fans this under "How your vote is counted":

> We save the orbit you pick, when you picked it, and a random code this browser keeps so you can change your vote later. To stop repeat voting, we also keep a scrambled code made from your internet address, and delete it the next day. There's no sign-in, and we never ask for your name or email. Votes are only ever shown as totals for each orbit. Questions: business@phoenixhovan.com

In detail:

- **Votes:** the random code, the orbit, and when the vote was first made and last changed. No names, emails, internet addresses or device details.
- **Network codes:** a scrambled form of the internet address with that day's secret, kept only to count new voters per network. Each day gets a new secret. A job at 05:17 UTC deletes the earlier days' codes and secrets, so a code can't be traced back afterwards.
- **The cookie** is called `nb_voter`. It holds only the random code and lasts 400 days. The page has no analytics, ads or outside scripts.
- **After launch:** once the first orbit has opened on March 26, I suggest writing each orbit's total into the register and deleting the votes. Nothing is deleted until you say so.

## 4. Reading the count

Ask me to "read the orbit vote". I read it from the database with the Cloudflare connector:

```sql
SELECT orbit, COUNT(*) AS votes FROM votes GROUP BY orbit ORDER BY votes DESC;
```

You can run the same query yourself in the Cloudflare dashboard: open D1, pick the database `network-beyond-votes`, then its console.

- **February 24, 30 days to launch:** the standings post (`WHATS-NEXT-CAMPAIGN.md`). It's built once you've seen the standings and decided how much of them to show.
- **March 19, after 9 AM Eastern:** the final count names the first orbit. Then follow `LAUNCH-WEEK.md`, section 4.

## 5. Cloudflare's security check

phoenixhovan.com's security level is **Medium**, Cloudflare's normal setting. Bot Fight Mode and the browser check are still on. Until December 27 the level was "I'm Under Attack", and its check stopped everyone: from December 23 to 27, about 165 attempts to open the vote page were stopped and none got through. At your request I lowered it on December 27 at 11:22 UTC.

After the change, the vote page opened straight away in a phone-sized browser. A test vote for a made-up orbit also got through Cloudflare to the counter, which turned it down without saving anything. Bot Fight Mode still challenges traffic that Cloudflare sees as automated, which keeps scripted voting slow. Since January 2, 2027 the home page at phoenixhovan.com runs on Cloudflare too (`PHOENIXHOVAN-SITE.md`), so these settings apply to it as well. If scripted voting shows up in the count, the level can go back up, but that would also put the check in front of home-page visitors.

In a browser's developer console, the vote page shows one refused inline script. It is Cloudflare's own bot-detection script, which the page's no-scripts policy blocks. It is harmless: the page needs no scripts, and nothing on this plan acts on that script's result.

## 6. Where it runs

| Part | Where |
|---|---|
| Vote page and counting | Cloudflare Worker `network-beyond-votes`, at vote.phoenixhovan.com only (it has no workers.dev address) |
| Votes | Cloudflare D1 database `network-beyond-votes` (tables in `services/orbit-vote/schema.sql`) |
| Code | `services/orbit-vote/worker.js`, with its settings in `services/orbit-vote/wrangler.jsonc` |
| Tests | `node --test services/orbit-vote/worker.test.mjs` (11 tests) |
| Daily clean-up | 05:17 UTC, deleting the earlier days' network codes |

At the sizes expected, it stays within Cloudflare's free allowances for Workers and D1. To change the code, edit `worker.js`, run the tests, and deploy it again, through me or with `npx wrangler deploy` from `services/orbit-vote`. The site Worker `bassam-s-faraj-jr-ceo` is separate and is not affected.

## 7. Putting the link on the page (waits for your test vote)

1. **Test it on your phone first.** Open https://vote.phoenixhovan.com/vote?orbit=metasphere and tap **Count my vote for Metasphere**. Tell me what you saw. I'll check that the vote was counted, then delete it so the count starts at zero.
2. **Then I publish it.** You said yes on December 24, so once your test vote counts, I publish the change to the public page in one new version and update the repo copy to match. `python3 scripts/brand/vote-link.py --check` shows whether the change can still be applied. The change:
   - adds the **Count my vote for …** button under the orbit map, shown once a fan has picked an orbit;
   - changes the hint under the map to "You picked Metasphere. Count your vote below, or tap another planet to change it.";
   - adds to the FAQ answer to "Which orbit opens first?": "Tap a planet, then Count my vote to add yours: one vote per browser, and you can change it until voting closes at 9 AM Eastern on March 19.";
   - adds a search description to the page.

The app's orbit screen already has the button. It shows up in the next build from Xcode. It couldn't be compiled here, since the app's screens need a Mac.

## 8. Limits

- Someone who clears cookies, or uses several browsers or devices, can vote more than once. The 30-a-day network limit and Bot Fight Mode make that slow. It's a fan vote, not an election.
- A pick that a fan never counts stays on their device and isn't in the total.
- Many people on one mobile network can share an internet address. If 30 new voters on the same address vote in one day, the next ones have to wait a day. At the expected size this is unlikely; if it happens, the limit can be raised.

<!-- bassam-links:start -->
---

**Bassam S Faraj Jr** · Chief Executive Officer · Faraj Management Inc (Faraj MGMT) · PhoenixHovaN LLC  
[LinkedIn](https://www.linkedin.com/in/bassam-s-faraj-jr) · Instagram [@bassamanova](https://www.instagram.com/bassamanova) · [@classybassy](https://www.instagram.com/classybassy) · Facebook [classybassy](https://www.facebook.com/classybassy) · X [@Bassam_AnovA](https://x.com/Bassam_AnovA) · [@classybassy](https://x.com/classybassy) · Threads [@bassamanova](https://www.threads.net/@bassamanova) · [@classybassy](https://www.threads.net/@classybassy)  
Business inquiries: business@phoenixhovan.com · *The Eotheverse presents The Network Beyond, from The Brand of Bassam — March 26, 2027*
<!-- bassam-links:end -->
