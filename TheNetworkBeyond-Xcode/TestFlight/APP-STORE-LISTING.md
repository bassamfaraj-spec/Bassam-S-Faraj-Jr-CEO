# App Store listing for The Network Beyond (version 1.0)

Draft: needs the owner's approval. Fields are in the order App Store Connect shows them.
Rewrite the description and What's New for launch day, when the orbits open.
Anything in double square brackets is something only the owner can supply.
`python3 scripts/check_copy_lengths.py --release TheNetworkBeyond-Xcode/TestFlight` fails until none are left.

## Name

<!-- limit:30 block -->
```text
The Network Beyond
```

## Subtitle

<!-- limit:30 block -->
```text
Fan network of The Eotheverse
```

## Promotional text

<!-- limit:170 block -->
```text
The countdown to March 26, 2027 is on. Check in daily, vote on which orbit opens first, take the quiz and find where you belong.
```

## Description

<!-- limit:4000 block -->
```text
The Eotheverse presents The Network Beyond, from The Brand of Bassam.

Six orbits, one place: music, series, inventions, software, style and the founder's channel. The Network Beyond is where the fan network begins, and it launches Friday, March 26, 2027.

BEFORE LAUNCH
• Follow the live countdown.
• Check in each day to earn warp points and climb from Impulse to Warp 9.
• Vote for the orbit you want to open first. The orbit with the most votes by March 19, 2027 opens first on launch day.
• Take the three-question quiz to find your orbit.
• Share a caption written for Instagram, X, Threads, Facebook or LinkedIn.

PRIVATE BY DESIGN
No account. No ads. No tracking. Your progress and your waitlist email stay on your device.

The waitlist and the prelaunch app are free. Membership details come before launch, and nothing is charged before then.
```

## Keywords

<!-- limit:100 block -->
```text
eotheverse,fan,countdown,music,series,invention,quiz,orbit,Bassam,ClassyBassy,launch,warp
```

## What's New in this version

<!-- limit:4000 block -->
```text
First release of The Network Beyond.
```

## Links and ratings

- Support URL: [[public support page address]]
- Marketing URL: [[prelaunch page address]]
- Privacy Policy URL: [[public privacy policy address]] (the text is in `PRIVACY-POLICY.md`)
- Copyright: © 2026 Bassam S Faraj Jr
- Primary category: Entertainment
- Price: Free. Version release: **Manually release**, so the launch happens when the owner presses the button.
- Age rating: no mature content, no user-generated content, no purchases, no gambling. The Follow links open the owner's public profiles outside the app.
- Screenshots: from the `Screenshots` test plan (see `../LAB.md`), on the device sizes App Store Connect lists.

## App Privacy answers

- Data collection: **Data Not Collected**. This is true while the app has no networking, analytics or sign-in (the project checker fails if that changes).
- Tracking: **No**.
- Export compliance: the app sets `ITSAppUsesNonExemptEncryption` to NO, so App Store Connect should not ask per build. Answer **No** to any encryption question: the app does no encryption of its own.
