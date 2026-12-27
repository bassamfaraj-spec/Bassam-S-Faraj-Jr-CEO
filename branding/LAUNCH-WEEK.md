# Launch week: "Tomorrow" on March 25 and launch day on March 26

**Ready, except the name of the winning orbit.** Images, Stories, a launch-day Reel and captions for Thursday, March 25 and Friday, March 26, 2027. Until the vote closes on March 19, they say the orbit with the most votes opens first. Once the winner is known, the images are redrawn with its name.

© 2026 Bassam S Faraj Jr. All rights reserved.

Prepared December 23, 2026. Approval #8 covers posts on these accounts. Each post still goes out only when Bassam presses Post. Nothing is scheduled ahead in Picsart: twice now, a post set for a later date went out at once (see `SIXTY-DAYS-TO-LAUNCH.md`, section 4).

## 1. Thursday, March 25, 12:00 PM: "Tomorrow"

| File | Size | Use |
|---|---|---|
| `branding/media/launch/tomorrow-post.png` | 1080×1350 | Feed image for Instagram, Threads and X |
| `branding/media/launch/tomorrow-story-1.png` | 1080×1920 | Story 1. Put Instagram's countdown sticker under the words, set to March 26, 2027 and named "The Network Beyond" |
| `branding/media/launch/tomorrow-story-2-first.png` | 1080×1920 | Story 2: the orbit that opens first |

**Caption** for Instagram, Threads and X. X counts it as 183 of 280 characters.

> Tomorrow.
>
> The Eotheverse presents The Network Beyond, from The Brand of Bassam, on Friday, March 26, 2027. Six orbits, and the one with the most votes opens first.
>
> #TheNetworkBeyond

Once the winner is known, end the second paragraph with "Six orbits, and [the winning orbit] opens first." instead.

## 2. Friday, March 26: launch day

| File | Size | Use |
|---|---|---|
| `branding/media/launch/launch-day-post.png` | 1080×1350 | Feed image for Instagram, Threads, X and LinkedIn |
| `branding/media/launch/launch-day-reel.mp4` | 1080×1920, 12 seconds | The Reel: It's here, the six orbits, the orbit that opens today, Start here. The track is silent: add a sound in the Instagram app |
| `branding/media/launch/launch-day-story-1-live.png` | 1080×1920 | Story 1: it's here |
| `branding/media/launch/launch-day-story-2-first.png` | 1080×1920 | Story 2: the orbit that opens today |
| `branding/media/launch/launch-day-story-3-find.png` | 1080×1920 | Story 3. Put a link sticker in the space under "Tap the link", linking to the page fans start from |

**Caption** for Instagram, Threads and X. X counts it as 263 of 280 characters.

> The Network Beyond is live.
>
> The Eotheverse presents The Network Beyond, from The Brand of Bassam: one network, six orbits. The orbit with the most votes opens first today, and the other five get their dates.
>
> Start here: https://claude.ai/artifact/XBeEMkr54F8pE2rWGFnNcU #TheNetworkBeyond

Once the winner is known: "[The winning orbit] opens first today, as you voted, and the other five get their dates."

**LinkedIn**, 626 of 3,000 characters. Post it from the LinkedIn app with the feed image.

> Today, The Network Beyond launches.
>
> The Eotheverse presents The Network Beyond, from The Brand of Bassam: one network with six orbits.
>
> • Going Beyond: the work, in the open
> • Echo Frequency: music, from the first verse to the master
> • Metasphere: series and stories in development
> • NovaLatch: an invention, from sketch to prototype
> • BSFJ Studio OS: the software running the studio
> • ClassyBassy: style, tech and leisure picks
>
> Fans voted on which orbit opens first. The winner opens today, and the other five get their dates.
>
> Start here: https://claude.ai/artifact/XBeEMkr54F8pE2rWGFnNcU
>
> #TheNetworkBeyond #BuildInPublic

Once the winner is known: "[The winning orbit] opens today, and the other five get their dates."

`bsfj-studio post-check` passes all three captions and finds no claims needing evidence.

**The time.** The campaign plan has the launch-day posts at 12:00 AM. Picsart can't be trusted to hold a post until then, so either press Post now at midnight, or post first thing that morning.

## 3. Counting the vote

The votes are counted at https://vote.phoenixhovan.com: one vote per browser, and fans can change theirs until voting closes at **9 AM Eastern on March 19**, three hours before the noon post. The counter is live, but nothing links to it yet. The "Count my vote" button goes on the prelaunch page once a test vote from your phone counts (you said yes on Dec 24). `ORBIT-VOTE.md` says how it works, what it saves and how the count is read. If the link never goes up, there is still no total on March 19. Then you choose the first orbit yourself, and the images and captions drop the vote wording.

## 4. On March 19, when the vote closes

1. After 9 AM Eastern, ask me to read the orbit vote (`ORBIT-VOTE.md`, section 4). If orbits tie for the most votes, you choose among them.
2. Set `FIRST_ORBIT` near the top of the launch-week section in `scripts/brand/render-media.js` to the winning orbit's name, written as in the orbit list (for example `'Metasphere'`).
3. Redraw the images: `node scripts/brand/render-media.js launch/`
4. Cut the Reel again:
   `scripts/brand/make-reel.sh branding/media/launch/launch-day-reel.mp4 branding/media/launch/launch-day-story-1-live.png branding/media/stories/whats-next-3-orbits.png branding/media/launch/launch-day-story-2-first.png branding/media/launch/launch-day-story-3-find.png`
5. Put the winning orbit into the three captions, as above.

Or tell me the winner, and I'll do steps 2 to 5.

## 5. What the posts do not claim

- **No numbers.** They give no vote counts, standings, followers, sign-ups or revenue.
- **"Is live" goes out on March 26 only**, once the page fans start from is ready for launch and the first orbit's opening drop is up. That is what "out" means in `EOTHEVERSE-ANSWERS.md`, section 3. A successful build does not prove a public release.
- **No app store claim.** The posts don't say the app is on TestFlight or the App Store. If it is by then, add its link to Story 3 and the captions.
- **No partners, sponsors or OH-01.** The Ohio Silicon State Initiative stays out of the campaign.
- **No private panels.** The Bassam System Control Panels never appear.

## 6. What happens next

1. Now: test a vote from your phone. Once it counts, the Count my vote link goes on the prelaunch page (`ORBIT-VOTE.md`, section 7).
2. On March 19, after 9 AM Eastern: ask me to read the count. The images, Reel and captions then name the winner (section 4).
3. On March 25 at noon: say "Open the launch-week preview" and press Post now for the "Tomorrow" image on Instagram, Threads and X. Post its two Stories from the Instagram app.
4. On March 26: press Post now for the launch-day image and Reel, post the three Stories from the Instagram app, and post the LinkedIn version from LinkedIn.

<!-- bassam-links:start -->
---

**Bassam S Faraj Jr** · Chief Executive Officer · Faraj Management Inc (Faraj MGMT) · PhoenixHovaN LLC  
[LinkedIn](https://www.linkedin.com/in/bassam-s-faraj-jr) · Instagram [@bassamanova](https://www.instagram.com/bassamanova) · [@classybassy](https://www.instagram.com/classybassy) · Facebook [classybassy](https://www.facebook.com/classybassy) · X [@Bassam_AnovA](https://x.com/Bassam_AnovA) · [@classybassy](https://x.com/classybassy) · Threads [@bassamanova](https://www.threads.net/@bassamanova) · [@classybassy](https://www.threads.net/@classybassy)  
Business inquiries: business@phoenixhovan.com · *The Eotheverse presents The Network Beyond, from The Brand of Bassam — March 26, 2027*
<!-- bassam-links:end -->
