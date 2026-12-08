# The morning run: engines at 5:56, ChatGPT at 6:30

What you asked for, and what is real:

| You asked for | What this does | What it cannot do |
|---|---|---|
| Drive the engines in the IDEs (VS Code, Xcode, Codex) at 5:56 AM | On your Mac, at 5:56: fetches the repository, runs the project check and the Quick tests, opens the project in Xcode and the folder in VS Code, asks Codex for a read-only review if the Codex tool is installed, and saves a one-page summary | It cannot type in Xcode or VS Code for you, and it never edits, pushes, posts or spends |
| Run the next steps in ChatGPT at 6:30 AM | At 6:30: builds a prompt from `AGENTS.md`, `NEXT-PHASE.md` and the 5:56 summary, copies it to your clipboard and opens ChatGPT | It cannot press send in ChatGPT. Nothing here can operate ChatGPT. You paste and send |
| Brain intelligence | `AGENTS.md` is the one shared brain. Codex and VS Code read it directly, Claude reads it through `CLAUDE.md`, and the 6:30 step pastes it into ChatGPT, so every engine works from the same facts and your five rules | It is only as good as what is written in it |
| Workflow automation and self-drive compute | launchd runs the two steps on your Mac. In the cloud, Xcode Cloud runs the test plans on its own machines (25 hours a month are included). Both only test, build and draft | Anything that leaves your control (posting, spending, App Store submission) always waits for you |

## The date

You wrote November 10 at 5:56. **November 10, 2026 has already passed** (today is December 8), and November 10, 2027 is after launch.
The December 10 beat in the campaign ("Which orbit are you? quiz", needs the page public) may be what you meant, but I did not guess:
the installer takes the date as an input and refuses a date that has passed.

## Install it (on your Mac, in Terminal, from the repository folder)

```bash
scripts/mac/install-morning-run.sh 2026-12-10 --engines 05:56 --chatgpt 06:30
```

Replace the date with the one you want. It prints a `sudo pmset schedule wake` line to wake the Mac a few minutes early.
That command asks for your password, so it is only printed and never run for you.
launchd runs a missed job when a sleeping Mac wakes, but a Mac that is switched off cannot run anything.

Check it first without installing:

```bash
scripts/mac/install-morning-run.sh 2026-12-10 --print
scripts/mac/morning-run.sh engines --dry-run
scripts/mac/morning-run.sh chatgpt --dry-run
```

Remove it any time:

```bash
scripts/mac/install-morning-run.sh --uninstall
```

Each run does nothing on any other date, so a leftover schedule can't fire by accident next year.

## What you will see

- `~/BassamSystem/evidence/morning-<date>.md`: the one-page summary (what changed, which tests passed, what opened).
- `~/BassamSystem/evidence/codex-review-<date>.md`: Codex's read-only review, if Codex is installed.
- `~/BassamSystem/chatgpt-next-steps-<date>.md`: exactly what was copied for ChatGPT. Read it before you paste if you have added private notes, because ChatGPT is an outside service.
- Logs: `~/BassamSystem/evidence/morning-run-engines.log` and `morning-run-chatgpt.log`.

## Tested here, and not

Tested in the cloud container: the scripts' logic (the date guard, refusing a past date, the generated schedule files, the dry runs of both steps).
Not tested, because it needs your Mac: launchd itself, `xcodebuild`, opening Xcode and VS Code, `pbcopy`, and Codex (`codex exec --sandbox read-only` is written from Codex's documented options; run `codex exec --help` if it complains).
