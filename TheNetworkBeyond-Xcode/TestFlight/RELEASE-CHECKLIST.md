# From here to TestFlight, then to the App Store

Everything marked **Owner** needs the owner's Apple ID, a Mac with Xcode, or a decision.
Nothing in this list is done by Claude: none of it can be reached from the cloud session.

## A. First internal TestFlight build (the quick test)

1. **Owner:** In App Store Connect, **Apps › + › New App**. Platform iOS, name *The Network Beyond*, bundle ID `com.phoenixhovan.thenetworkbeyond` (register it under *Identifiers* if it isn't listed), SKU `thenetworkbeyond`. Language English (U.S.).
2. **Owner:** Open `TheNetworkBeyond.xcodeproj`, run the **Quick** plan, then the app on your own iPhone.
3. **Owner:** In Xcode choose **Any iOS Device**, then **Product › Archive**, then **Distribute App › App Store Connect › Upload**. (Or open `TheNetworkBeyond.swiftpm` in Swift Playgrounds and choose Upload.)
4. Wait for processing (usually a few minutes). Under **TestFlight**, paste `TESTFLIGHT-TEXT.md` into Test Information and What to Test.
5. **Owner:** Add yourself and up to 100 people as **internal testers** (App Store Connect users). Internal builds need no review.

## B. External testers and the public link

1. Create an external group, add the build, and answer the questions. Use `APP-REVIEW-NOTES.md`.
2. **Owner:** Enter the contact name, phone and email in Beta App Review's section. Submit. The first build for external testing goes through Beta App Review.
3. After approval, turn on the **public link** for the group and set a tester limit. Up to 10,000 people can join. **Posting that link anywhere is the owner's decision** (see `../../marketing/GROWTH-PLAN.md`).

## C. Before the App Store

- [ ] The privacy policy text (`PRIVACY-POLICY.md`) is reviewed and published at a public address (App Store Connect requires one).
- [ ] The final app icon replaces the temporary one.
- [ ] Screenshots exported from the **Screenshots** plan for every device size App Store Connect asks for.
- [ ] Listing text in `APP-STORE-LISTING.md` is approved, with the description rewritten for launch day.
- [ ] `python3 scripts/check_copy_lengths.py --release TheNetworkBeyond-Xcode/TestFlight` shows no placeholders.
- [ ] **Ship gate** in `../LAB.md` is green, including Instruments on a real iPhone.
- [ ] If the waitlist moves to a server: privacy policy, privacy manifest, App Privacy answers and `check_project.py` are updated first.
- [ ] The FAQ promises 20 points for inviting a friend, but the app has no invite button yet. Either build it (a Share link to the beta) or remove that line from `FAQ` and `PrelaunchAction`, so the app says only what it does.

## D. Dates

| When | What |
|---|---|
| This week | App record, first internal build, privacy policy page address decided |
| By Dec 31 | Internal testers have used it for a week; accessibility and layout fixes done |
| January | External beta and public link, if approved; the waitlist service decision |
| By Feb 15 | Fresh build uploaded (December builds expire in March); release candidate frozen |
| By Mar 12 | Submit version 1.0 for App Review, with the version release set to **Manually release** |
| Mar 19 | The orbit vote closes |
| Mar 26, 12:00 AM Eastern | Press **Release This Version** |
