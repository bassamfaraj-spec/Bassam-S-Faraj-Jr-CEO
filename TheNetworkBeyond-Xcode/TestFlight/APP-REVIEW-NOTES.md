# Notes for App Review (and Beta App Review)

Paste into **App Review Information › Notes**. The contact name, phone number and email in that
section are the owner's to enter in App Store Connect; they are not stored in this repository.

<!-- limit:4000 block -->
```text
The Network Beyond is a prelaunch fan app for The Eotheverse. It launches March 26, 2027.

No account or sign-in is needed. The app works fully offline and makes no network requests of its own.

How to review:
1. Launch tab: a live countdown, a daily check-in button, a waitlist form (the email is validated and saved only on the device, and the box must be ticked first) and a list of questions and answers.
2. Orbits tab: tap an orbit to vote for it.
3. Quiz tab: answer the three questions, then press Find my orbit.
4. Share tab: shows a caption for each social network, a Share button (the standard iOS share sheet) and links to the owner's public social profiles, which open outside the app.

Everything the fan does is stored on the device only. There are no purchases, ads, tracking, analytics or third-party code. The app uses UserDefaults for the fan's own progress (privacy manifest reason CA92.1). It sets ITSAppUsesNonExemptEncryption to NO because it uses no encryption.
```
