#!/bin/bash
#
# morning-run.sh — the scheduled morning run for the Bassam System, on your Mac.
#
#   scripts/mac/morning-run.sh engines [--only-on YYYY-MM-DD] [--full] [--dry-run]
#   scripts/mac/morning-run.sh chatgpt [--only-on YYYY-MM-DD] [--dry-run]
#
# engines (planned for 5:56 AM):
#   1. fetches the repository (it does not merge) and shows what is new
#   2. checks the Xcode project and runs the Quick tests (--full runs the Lab plan too)
#   3. opens the project in Xcode and the folder in VS Code
#   4. asks Codex for a read-only review, if the Codex command-line tool is installed
#   5. saves a one-page summary and shows a notification
#
# chatgpt (planned for 6:30 AM):
#   1. builds the prompt from AGENTS.md, NEXT-PHASE.md and the 5:56 summary
#   2. copies it to your clipboard and opens ChatGPT. You paste it and press send.
#
# --only-on makes a scheduled run do nothing on any other date, so one schedule
# can't fire by accident next year.
#
# Nothing here posts, sends, pays, deletes or changes a setting. It cannot press send in
# ChatGPT, VS Code or Xcode for you, and it never will: the owner approves anything that leaves the Mac.
#
# Schedule it with scripts/mac/install-morning-run.sh. See docs/MORNING-RUN.md.
#
# © 2026 Bassam S Faraj Jr. All rights reserved.

set -uo pipefail

cd "$(dirname "$0")/../.."
repo="$PWD"

mode="${1:-}"
[ $# -gt 0 ] && shift
only_on=""
full=0
dry=0
while [ $# -gt 0 ]; do
  case "$1" in
    --only-on) only_on="${2:?--only-on needs a date like 2026-12-10}"; shift 2 ;;
    --full) full=1; shift ;;
    --dry-run) dry=1; shift ;;
    *) echo "Unknown option: $1"; exit 2 ;;
  esac
done

today="$(date +%Y-%m-%d)"
home_dir="${BSFJ_HOME:-$HOME/BassamSystem}"
evidence="$home_dir/evidence"
summary="$evidence/morning-$today.md"
prompt_file="$home_dir/chatgpt-next-steps-$today.md"

say() { printf '%s\n' "$*"; }
run() { say "+ $*"; if [ "$dry" = 1 ]; then return 0; fi; "$@"; }
note() { if [ "$dry" = 1 ]; then say "(summary) $*"; else printf '%s\n' "$*" >> "$summary"; say "$*"; fi; }

notify() {
  if [ "$dry" = 1 ]; then say "(notification) $1"; return 0; fi
  if command -v osascript >/dev/null 2>&1; then
    osascript -e "display notification \"$1\" with title \"Bassam System\"" >/dev/null 2>&1 || true
  fi
}

if [ -n "$only_on" ] && [ "$only_on" != "$today" ]; then
  say "Today is $today and this run is for $only_on, so nothing was done."
  exit 0
fi

engines() {
  failed=0
  [ "$dry" = 1 ] || { mkdir -p "$evidence"; : > "$summary"; }
  note "# Morning run, $today"
  note ""
  note "Started $(date '+%H:%M')."

  note ""
  note "## Repository"
  run git fetch --quiet origin || note "Could not fetch (offline?). Working from what is already here."
  note "Branch and status: $(git status -sb | head -1)"
  note "Latest commits:"
  git log --oneline -5 | sed 's/^/- /' | while IFS= read -r line; do note "$line"; done

  note ""
  note "## Tests"
  if [ "$dry" = 1 ]; then
    run scripts/mac/tnb-test.sh quick
    note "- Quick plan: not run (dry run)"
    if [ "$full" = 1 ]; then run scripts/mac/tnb-test.sh lab; note "- Lab plan: not run (dry run)"; fi
  else
    if scripts/mac/tnb-test.sh quick; then
      note "- Quick plan: passed"
    else
      failed=1
      note "- Quick plan: FAILED. Open the newest .xcresult in $evidence"
    fi
    if [ "$full" = 1 ]; then
      if scripts/mac/tnb-test.sh lab; then note "- Lab plan: passed"; else failed=1; note "- Lab plan: FAILED"; fi
    fi
  fi

  note ""
  note "## Opened"
  if command -v open >/dev/null 2>&1; then
    run open -a Xcode "$repo/TheNetworkBeyond-Xcode/TheNetworkBeyond.xcodeproj" && note "- Xcode: The Network Beyond"
  else
    note "- Xcode: not opened (this is not a Mac)"
  fi
  if command -v code >/dev/null 2>&1; then
    run code "$repo" && note "- VS Code: this folder"
  else
    note "- VS Code: the 'code' command is not installed (VS Code: Shell Command: Install 'code' command in PATH)"
  fi

  note ""
  note "## Codex review (read-only)"
  if command -v codex >/dev/null 2>&1; then
    review="$evidence/codex-review-$today.md"
    if [ "$dry" = 1 ]; then
      say "+ codex exec --sandbox read-only \"<scripts/mac/prompts/codex-review.md>\" > $review"
    else
      codex exec --sandbox read-only "$(cat scripts/mac/prompts/codex-review.md)" > "$review" 2>&1 \
        && note "- Saved to $review" || note "- Codex did not finish; see $review"
    fi
  else
    note "- The Codex command-line tool is not installed, so this step was skipped."
  fi

  note ""
  note "Finished $(date '+%H:%M'). Next: the ChatGPT hand-off at 6:30."
  if [ "$dry" = 1 ]; then
    notify "Dry run: nothing was run or saved."
  elif [ "$failed" = 1 ]; then
    notify "Morning run finished and a test FAILED. Summary: $summary"
  else
    notify "Morning run finished. Summary: $summary"
  fi
}

chatgpt() {
  [ "$dry" = 1 ] || mkdir -p "$home_dir"
  build() {
    sed "s/{date}/$today/" scripts/mac/prompts/chatgpt-header.md
    printf '\n---\n# AGENTS.md\n\n'
    cat AGENTS.md
    printf '\n---\n# NEXT-PHASE.md\n\n'
    cat NEXT-PHASE.md 2>/dev/null || echo "(NEXT-PHASE.md is not in this checkout)"
    if [ -f "$summary" ]; then
      printf '\n---\n# This morning'"'"'s test summary\n\n'
      cat "$summary"
    fi
  }
  if [ "$dry" = 1 ]; then
    say "+ build prompt from AGENTS.md, NEXT-PHASE.md and $summary: $(build | wc -c | tr -d ' ') characters"
  else
    build > "$prompt_file"
    say "Prompt saved to $prompt_file ($(wc -c < "$prompt_file" | tr -d ' ') characters)."
  fi
  copied=0
  if command -v pbcopy >/dev/null 2>&1; then
    if [ "$dry" = 1 ]; then say "+ pbcopy < $prompt_file"; elif pbcopy < "$prompt_file"; then copied=1; fi
  elif [ "$dry" = 1 ]; then
    say "(pbcopy is not on this machine. On your Mac the prompt would be copied here.)"
  else
    say "pbcopy not found, so the prompt was not copied. It is saved at $prompt_file."
  fi
  if command -v open >/dev/null 2>&1; then run open "https://chatgpt.com/"; fi
  # Say only what really happened. The message is read half-awake.
  if [ "$dry" = 1 ]; then
    notify "Dry run: nothing was copied, saved or opened."
  elif [ "$copied" = 1 ]; then
    notify "Next steps are on your clipboard. Paste them into ChatGPT and press send."
  else
    notify "The next steps are saved in BassamSystem but were not copied. Open the newest chatgpt-next-steps file, copy it and paste it into ChatGPT."
  fi
}

case "$mode" in
  engines) engines ;;
  chatgpt) chatgpt ;;
  *) echo "Usage: scripts/mac/morning-run.sh engines|chatgpt [--only-on YYYY-MM-DD] [--full] [--dry-run]"; exit 2 ;;
esac
