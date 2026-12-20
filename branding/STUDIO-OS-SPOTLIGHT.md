# Orbit spotlight: BSFJ Studio OS, the Jan 6 Reel

**Recorded, but the file hasn't reached me yet.** A Reel for Instagram and Threads @bassamanova and X @Bassam_AnovA, and a video post for LinkedIn, on Wednesday, January 6, 2027, at 12:00 PM Eastern. BSFJ Studio OS is the orbit for the software running the studio (APP-01). Its first drop is a first look at The Network Beyond app, the prelaunch app for fans. The private control panels never appear in public.

© 2026 Bassam S Faraj Jr. All rights reserved.

Prepared December 19, 2026. Approval #8 covers posts on these accounts. This one still goes out only when Bassam presses Post or Schedule in the preview. LinkedIn isn't connected, so that post goes from the LinkedIn app.

## 1. Record the app

About 30 seconds, held upright.

**Before you record**

- Turn on Do Not Disturb, so no notifications appear.
- In the app, tap ⋯ at the top right of Launch, then Reset my progress, so it starts at Impulse.
- Don't type a real email address on camera. Scroll past the waitlist box.
- Show only the app: no other apps, no home screen and no control panels.

**On your iPhone:** open `TheNetworkBeyond.swiftpm` in Xcode on the Mac, choose your iPhone and press Run (see `TheNetworkBeyond.swiftpm/README.md`). Then open Control Center, tap Screen Recording, wait for the three-second countdown and go. To stop, tap the red recording indicator at the top of the screen. The video goes to Photos. If Control Center has no Screen Recording button, add it when you edit Control Center.

**Or in the iPhone Simulator on the Mac:** it shows no notifications, and the status bar can be set to a clean 9:41. In Xcode, choose an iPhone simulator and press Run. Then, in Terminal:

```
xcrun simctl status_bar booted override --time 9:41 --batteryState charged --batteryLevel 100
xcrun simctl io booted recordVideo --codec=h264 ~/Desktop/studio-os.mov
```

Tap with the mouse, and press Control-C in Terminal to stop.

**Shot list**

| Time | Tab | Do this |
|---|---|---|
| 0:00–0:05 | Launch | Hold still on the countdown so the seconds tick. |
| 0:05–0:09 | Launch | Tap Daily check-in. "+5 · Checked in for today" appears and the warp points go up. |
| 0:09–0:13 | Launch | Scroll down past Get launch news without typing, and open "Which orbit opens first?" |
| 0:13–0:18 | Orbits | Tap BSFJ Studio OS. A tick appears beside it. |
| 0:18–0:25 | Quiz | Pick "Shipping code", "Building apps by thinking" and "Tools I can use", then tap Find my orbit. It answers "You're in BSFJ Studio OS". |
| 0:25–0:30 | Share | Hold on the caption and its character count, then switch Platform to X so the caption resizes. Don't press Share. |

Move slowly and pause for a beat after each tap. If a take runs long, that's fine: the extra gets trimmed.

## 2. The Reel

| Part | Length | File |
|---|---|---|
| Title card | 2.6 seconds | `branding/media/studio-os/studio-os-1-title.png` |
| Your recording, in the phone frame | up to 40 seconds | `branding/media/studio-os/studio-os-2-frame.png` and your video |
| Vote card | 3.4 seconds | `branding/media/studio-os/studio-os-3-vote.png` |

Half-second fades join the parts. The track is silent, so add a sound in the Instagram app. The title card is the first frame, so it works as the cover.

To cut the Reel on the Mac (it needs ffmpeg: `brew install ffmpeg`), run:

```
scripts/brand/make-studio-os-reel.sh ~/Desktop/studio-os.mov
```

It writes `branding/media/studio-os/studio-os-reel.mp4`. To trim, put `START=2 LENGTH=30` in front of the command, in seconds. To redraw the cards, run `node scripts/brand/render-media.js studio-os`.

## 3. Captions

**Instagram, Threads and X.** The post preview takes one caption. X counts this one as 258 of 280 characters.

> Orbit spotlight: BSFJ Studio OS, the software running the studio. A first look at The Network Beyond app, in development: the countdown, the orbit vote, the quiz and the share kit.
>
> Should Studio OS open first? Vote: https://claude.ai/artifact/XBeEMkr54F8pE2rWGFnNcU #TheNetworkBeyond

**LinkedIn**, 916 of 3,000 characters. Post it from the LinkedIn app with the same Reel.

> BSFJ Studio OS is the software side of my studio. Here's a first look at what it's building: The Network Beyond app, a prototype in development for the launch on March 26, 2027.
>
> In about 30 seconds:
> • A live countdown to launch day, with a daily check-in
> • A vote on which of six orbits opens first: music, series, an invention, software, style and the founder's channel
> • A three-question quiz that matches you to an orbit
> • Captions sized for each platform, ready to share
>
> In this preview, everything stays on the phone. Nothing is sent anywhere unless you choose to share it.
>
> After launch, the plan is to turn Studio OS into tools fans can use. If you build software for a creative business, I'd like to compare notes.
>
> Vote for the orbit that opens first: https://claude.ai/artifact/XBeEMkr54F8pE2rWGFnNcU
>
> The Eotheverse presents The Network Beyond, from The Brand of Bassam.
> #TheNetworkBeyond #BuildInPublic

`bsfj-studio post-check` passes both captions and finds no claims needing evidence.

## 4. What the post does not claim

- **Not on the App Store or TestFlight.** The app is a prototype in development, and the post doesn't say where to get it.
- **No numbers.** It gives no downloads, users, waitlist sign-ups or revenue.
- **"Everything stays on the phone" is what the app does today.** It keeps a fan's progress on the phone and sends nothing unless they share. Change that line before a waitlist service goes live.
- **Tools after launch are a plan.** The post doesn't promise them or give a date.
- **No private panels.** The Bassam System Control Panels never appear.

## 5. What happens next

1. You record the app, following the shot list.
2. Send the recording through the private upload page I made in your Claude account, and stay on the page until it says Received. Two Picsart upload panels didn't pass it on. The page takes MP4 or WebM up to 32 MB and explains how to convert a .mov. Before using the recording, I check it for anything private, such as a notification or an email address.
3. I cut the Reel, upload it to Picsart and open the post preview for Instagram, Threads and X, set for Wednesday, January 6, 2027, at 12:00 PM ET. I also send you the Reel for LinkedIn.
4. You press Schedule, and post the Reel with the LinkedIn caption from the LinkedIn app. Nothing posts before that.

<!-- bassam-links:start -->
---

**Bassam S Faraj Jr** · Chief Executive Officer · Faraj Management Inc (Faraj MGMT) · PhoenixHovaN LLC  
[LinkedIn](https://www.linkedin.com/in/bassam-s-faraj-jr) · Instagram [@bassamanova](https://www.instagram.com/bassamanova) · [@classybassy](https://www.instagram.com/classybassy) · Facebook [classybassy](https://www.facebook.com/classybassy) · X [@Bassam_AnovA](https://x.com/Bassam_AnovA) · [@classybassy](https://x.com/classybassy) · Threads [@bassamanova](https://www.threads.net/@bassamanova) · [@classybassy](https://www.threads.net/@classybassy)  
Business inquiries: business@phoenixhovan.com · *The Eotheverse presents The Network Beyond, from The Brand of Bassam — March 26, 2027*
<!-- bassam-links:end -->
