# BSFJ Studio deployment runbook

The fifth Studio launch blocker in [BSFJ-STUDIO-P0-AUDIT.md](BSFJ-STUDIO-P0-AUDIT.md). This runbook covers:

- how the Bassam System gets onto each device;
- what has to be true, with evidence kept, before anything is called released;
- how to keep each machine and account locked down;
- what to do when something goes wrong.

Nothing in this runbook posts, sends, pays or deletes. Posts still wait for your approval in the posting gate, and money stays outside the Studio.

## 1. What runs where

| Part | Where | How it starts | Proof it worked |
|---|---|---|---|
| The Studio framework and the `bsfj-studio` command | MacBook Air, and the cloud session | `scripts/mac/start-bassam-system.sh` | The test summary, plus readiness and preflight reports in `~/BassamSystem/evidence/` |
| The Network Beyond app | iPhone and iPad, installed from the MacBook Air | `TheNetworkBeyond.swiftpm` in Xcode or Swift Playgrounds | The app opens on each device |
| Morning run | The Claude Code cloud session, daily at 6:13 AM ET | A scheduled task | The dashboard's "updated" times |
| Bassam System Control Panels | A private claude.ai artifact | Refreshed by the morning run | No panel older than 48 hours |
| Time Machine backup | The Toshiba drive | macOS Time Machine | An evidence file from `scripts/mac/backup-check.sh` |
| Private work data (register, records, panels) | `records/`, `dashboard/` and `~/BassamSystem/` on each machine, never in git | — | The preflight's two private-data checks pass |

## 2. Release gates

All six gates must pass, and you keep the evidence for each. A build that compiles is not a release.

| Gate | How | Evidence to keep |
|---|---|---|
| 1. Tests pass | `swift test` | The test summary line |
| 2. The preflight shows no FAIL | `swift run bsfj-studio preflight` | `~/BassamSystem/evidence/preflight-*.json` |
| 3. This Mac is ready (FAR-008) | `bsfj-studio readiness --json` | `readiness-*.json` |
| 4. The backup is proven (FAR-019) | `scripts/mac/backup-check.sh` with the Toshiba drive plugged in | `backup-check-*.txt` |
| 5. You accept the exact packaged version (FAR-002) | Run it on the Mac, iPhone and iPad | A dated note naming the commit |
| 6. The section 5 checklist is ticked | Tick it in your own copy of this page | Your dated ticks |

## 3. Set up the MacBook Air

1. Install Xcode from the App Store and open it once so it installs its components. To check, run `swift --version` in Terminal.
2. Get the code. While the repository is public, no sign-in is needed. Once it's private, git won't accept your GitHub password, so sign in with the GitHub CLI first: install it from cli.github.com, run `gh auth login`, choose HTTPS, and answer yes when it asks to authenticate Git. Git remembers the sign-in after that.

   ```bash
   git clone https://github.com/bassamfaraj-spec/Bassam-S-Faraj-Jr-CEO.git ~/Developer/Bassam-S-Faraj-Jr-CEO
   ```

   Until this work is merged, also check out its branch:

   ```bash
   git -C ~/Developer/Bassam-S-Faraj-Jr-CEO checkout claude/magical-mendel-oimj85
   ```

3. Put the private work register at `~/BassamSystem/work_register.json`; it comes from the Faraj Release Desk kit. It never goes in git.
4. Run everything once:

   ```bash
   ~/Developer/Bassam-S-Faraj-Jr-CEO/scripts/mac/start-bassam-system.sh
   ```

   The script does six things:
   - builds the system and runs the tests;
   - shows the briefing;
   - saves the readiness and preflight reports;
   - updates the control-panel snapshot;
   - checks the backup;
   - opens the app.
5. Fix every FAIL line, then run the script again.

## 4. Put The Network Beyond on iPhone and iPad

1. Open `TheNetworkBeyond.swiftpm` in Xcode. The start script opens it for you.
2. Sign in to Xcode with your Apple ID (Xcode > Settings > Accounts). The signing team, M86Q5S763K, is already set in the package.
3. Connect the iPhone with a cable, unlock it and tap Trust. Choose it as the run destination and press Run. If the phone asks, do two things:
   - turn on Developer Mode (Settings > Privacy & Security > Developer Mode);
   - trust your developer profile (Settings > General > VPN & Device Management).
4. Repeat for the iPad.
5. **If your team is the free personal kind**, apps installed this way stop opening after 7 days, and running them again from Xcode renews them. The paid Apple Developer Program removes that limit, and you need it for a TestFlight beta for fans.

## 5. Hardening checklist

### Checked automatically by `bsfj-studio preflight`

You can run the preflight from anywhere inside the checkout. It exits with status 1 when any check fails, and the morning run puts the same results on the dashboard's Readiness panel.

| Check | Passes when |
|---|---|
| Storage | At least 10 GB is free |
| Memory | At least 8 GB is installed |
| System Integrity Protection (Mac) | Enabled |
| Application firewall (Mac) | On |
| FileVault disk encryption (Mac) | On |
| Gatekeeper (Mac) | On |
| Private data ignored | `records/`, `dashboard/snapshot.json` and `dashboard/panels/` are in `.gitignore` |
| Private data untracked | None of them is in git |
| Key and profile files | No .p12, .pfx, provisioning profile, keychain, SSH key, `.env` or `.netrc` file is in git |
| Secrets in tracked files | No tracked text file holds a private key, or an AWS, GitHub, Slack, Stripe live, Google, Anthropic or OpenAI key |
| Email addresses | Every address in git is on the studio's own domain or on a domain reserved for examples |
| App bundles | No `.app` bundle is in git except the seven you chose to keep |

A finding names the file and line, never the secret or the address itself. N/A means the check could not run on that machine, and it never counts as a pass.

### Checked by you (tick and date each one)

**Repository**

- [ ] Make the GitHub repository private: on github.com, go to the repository, then Settings > General > Danger Zone > Change visibility. It is public today. Making it private does not take back what was already public, so assume anything ever pushed may have been copied.
- [x] The seven app bundles in git: Alignment for Xcode, DetailsPro, DevTools for Xcode, Apple's Developer and Games apps, Shazam, and Swiftify for Xcode. You chose to keep them (December 15, 2026, pull request #7), so the preflight accepts those seven and fails on any new one. While the repository is public, anyone can download them (FAR-029); making it private, above, ends that.
  - Either way, keep the originals on the Mac and in Time Machine.
  - Taking them out of git is your call. Git history keeps them until that history is rewritten, which is also your call.
- [ ] Turn on two-step verification for your GitHub account. Remove any apps and tokens you don't use (Settings > Applications and Settings > Developer settings).
- [ ] Confirm your contact details in `branding/` should stay there. The signature and links page show your phone numbers and email so people can reach you. The repository copy is one more place for scrapers to find them.

**MacBook Air**

- [ ] Turn on automatic macOS and app updates (System Settings > General > Software Update > Automatic Updates).
- [ ] Require your password immediately after sleep or the screen saver (System Settings > Lock Screen).
- [ ] Turn on Find My Mac.
- [ ] Make sure Time Machine backs up to the Toshiba drive with encryption, and that `backup-check.sh` restored a file (FAR-019).
- [ ] Desktop Commander: remove any device you don't recognize, and quit it when you don't need remote access.
- [ ] Claude Remote Control: share only the repository folder, never your home folder.

**iPhone and iPad**

- [ ] Use a passcode with Face ID or Touch ID, and turn on automatic updates and Find My.
- [ ] Turn on Stolen Device Protection on the iPhone (Settings > Face ID & Passcode).

**Accounts**

- [ ] Turn on two-step verification everywhere:
  - your Apple ID and email;
  - GitHub;
  - Instagram (@bassamanova and @classybassy), X, Threads, Facebook and LinkedIn;
  - Picsart and Windsor.ai.
- [ ] Keep a different password for each account in a password manager. The Passwords app works.
- [ ] Review each social account's connected apps, and keep only the ones you still use.

**Cloud and Claude**

- [ ] Keep the cloud environment's network limited to the sites it needs.
- [ ] Save keys only as the environment's network secrets: never in environment variables, the setup script or files.
- [ ] Keep the dashboard and other artifacts private unless you share one on purpose.
- [ ] Review your scheduled tasks: keep the 6:13 AM morning run, and remove the old one-time task, which is already turned off.
- [ ] Remove connectors you no longer use.

**Money and identities**

- [ ] Keep banking, brokerage and payouts outside the Studio, with no live market or broker trades. A payout needs an approval plus a sign-in from the last 5 minutes.
- [ ] Keep business and personal accounts separate.

Checked by: __________ Date: __________ Commit: __________

## 6. Where secrets live

| Secret | Lives in | Never in |
|---|---|---|
| Operator passphrases | Your password manager. The Studio keeps only salted hashes | Git, chat, email or notes |
| Apple signing certificates and keys | The Mac's Keychain, managed by Xcode | Git. Don't export .p12 files into the repository |
| Social and connector sign-ins | Each platform, and the connector (Picsart, Windsor.ai) | The repository or the dashboard |
| Keys the cloud session uses | The environment's network secrets | Environment variables, the setup script or files |
| GitHub access | Your account with two-step verification, and the Claude GitHub App for the session | Personal tokens in files |

## 7. When something goes wrong

- **A post went out by mistake.** Delete it in the platform's app, then tell Claude so the campaign record and the posting gate's ledger show it. The gate already blocks the same post going to the same account twice within a day.
- **A secret was pushed or pasted somewhere.** Revoke it at the provider first: issue a new key and turn off the old one. Then remove it from the files. Removing it from git history is your decision, and making the repository private does not take it back.
- **A device is lost.**
  1. In Find My, mark it as lost, or erase it if you need to.
  2. Remove it from Desktop Commander and from Remote Control.
  3. Change your Apple ID password.
- **Personal data reached the wrong place** (OH-01 form or contacts).
  1. Close the form. Anyone in the studio can.
  2. Write down what happened and when.
  3. Talk to counsel before anything else goes out. The privacy notice's promises still apply.
- **The Mac fails.** Restore it from Time Machine with Migration Assistant, clone the repository, run `start-bassam-system.sh` and fix any FAIL.
- **A dashboard panel is stale** (over 48 hours old). The morning run did not finish. Open the session, or ask Claude to run it.

## 8. Rolling back

- Every change is a commit. To go back, check out the last good commit, run `swift test` and the preflight, then run the app from Xcode again.
- The dashboard keeps showing the last good panels until a run replaces them.
- Nothing else needs rolling back, because the system posts, pays and sends nothing on its own.

## 9. Routine

| When | What happens |
|---|---|
| Daily, 6:13 AM ET | The morning run runs the tests and briefing, refreshes the dashboard and checks posts. Anything public waits for your press. |
| Weekly, on the Mac | Run `start-bassam-system.sh`: it runs the readiness check, the preflight and the backup check. |
| Before each release | Pass every gate in section 2. |
