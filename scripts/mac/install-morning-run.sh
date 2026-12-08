#!/bin/bash
#
# install-morning-run.sh — schedule the morning run on this Mac with launchd.
#
#   scripts/mac/install-morning-run.sh DATE [--engines HH:MM] [--chatgpt HH:MM] [--print]
#   scripts/mac/install-morning-run.sh --uninstall
#
# Example: 5:56 AM for the engines and 6:30 AM for the ChatGPT hand-off on December 10, 2026:
#   scripts/mac/install-morning-run.sh 2026-12-10 --engines 05:56 --chatgpt 06:30
#
# DATE is required and must be today or later. (November 10, 2026 has already passed, so it
# is refused instead of guessed.) --print shows the two schedule files without installing them.
#
# What it installs: two launchd user agents that run morning-run.sh at those times. Each run
# does nothing on any other date. launchd runs a missed job when the Mac wakes, but cannot
# wake a Mac that is switched off. To wake it for the run, use the command this script prints
# (it needs your password, so it is only printed).
#
# Nothing here posts, sends, pays, deletes or changes a setting.
#
# © 2026 Bassam S Faraj Jr. All rights reserved.

set -euo pipefail

cd "$(dirname "$0")/../.."
repo="$PWD"
agents="$HOME/Library/LaunchAgents"
label_prefix="com.bsfj.morning-run"
logs="${BSFJ_HOME:-$HOME/BassamSystem}/evidence"

date_arg=""
engines_at="05:56"
chatgpt_at="06:30"
print_only=0
uninstall=0
while [ $# -gt 0 ]; do
  case "$1" in
    --engines) engines_at="${2:?--engines needs HH:MM}"; shift 2 ;;
    --chatgpt) chatgpt_at="${2:?--chatgpt needs HH:MM}"; shift 2 ;;
    --print) print_only=1; shift ;;
    --uninstall) uninstall=1; shift ;;
    -*) echo "Unknown option: $1"; exit 2 ;;
    *) date_arg="$1"; shift ;;
  esac
done

if [ "$uninstall" = 1 ]; then
  for mode in engines chatgpt; do
    launchctl bootout "gui/$(id -u)/$label_prefix.$mode" 2>/dev/null || true
    rm -f "$agents/$label_prefix.$mode.plist"
  done
  echo "Removed the morning-run schedules."
  exit 0
fi

if [ -z "$date_arg" ]; then
  echo "Give the date, for example: scripts/mac/install-morning-run.sh 2026-12-10"
  exit 2
fi

# Validate the date and times, and build the two plists, with Python (the same on every Mac).
make_plist() {
  python3 - "$1" "$2" "$3" "$repo" "$logs" "$label_prefix" <<'PY'
import datetime, plistlib, sys
mode, date_text, at, repo, logs, prefix = sys.argv[1:7]
try:
    day = datetime.date.fromisoformat(date_text)
    hour, minute = (int(part) for part in at.split(":"))
    assert 0 <= hour < 24 and 0 <= minute < 60
except Exception:
    sys.exit(f"'{date_text}' at '{at}' is not a date like 2026-12-10 and a time like 05:56.")
if day < datetime.date.today():
    sys.exit(f"{day} has already passed. Choose today or a later date.")
plist = {
    "Label": f"{prefix}.{mode}",
    "ProgramArguments": ["/bin/bash", f"{repo}/scripts/mac/morning-run.sh", mode, "--only-on", day.isoformat()],
    "StartCalendarInterval": {"Month": day.month, "Day": day.day, "Hour": hour, "Minute": minute},
    "EnvironmentVariables": {"PATH": "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"},
    "StandardOutPath": f"{logs}/morning-run-{mode}.log",
    "StandardErrorPath": f"{logs}/morning-run-{mode}.log",
}
sys.stdout.buffer.write(plistlib.dumps(plist))
PY
}

engines_plist="$(make_plist engines "$date_arg" "$engines_at")"
chatgpt_plist="$(make_plist chatgpt "$date_arg" "$chatgpt_at")"

if [ "$print_only" = 1 ]; then
  printf '%s\n%s\n' "$engines_plist" "$chatgpt_plist"
  exit 0
fi

mkdir -p "$agents" "$logs"
for mode in engines chatgpt; do
  file="$agents/$label_prefix.$mode.plist"
  if [ "$mode" = engines ]; then printf '%s\n' "$engines_plist" > "$file"; else printf '%s\n' "$chatgpt_plist" > "$file"; fi
  launchctl bootout "gui/$(id -u)/$label_prefix.$mode" 2>/dev/null || true
  launchctl bootstrap "gui/$(id -u)" "$file"
  echo "Scheduled: $mode"
done

wake="$(python3 -c "import datetime,sys; d=datetime.date.fromisoformat('$date_arg'); h,m=map(int,'$engines_at'.split(':')); t=datetime.datetime(d.year,d.month,d.day,h,m)-datetime.timedelta(minutes=5); print(t.strftime('%m/%d/%y %H:%M:%S'))")"
cat <<EOF

Scheduled for $date_arg: engines at $engines_at, ChatGPT hand-off at $chatgpt_at.
The Mac must be on, or asleep (launchd runs a missed job when the Mac wakes).
To wake it for the run, type this yourself (it asks for your password):

  sudo pmset schedule wake "$wake"

Logs: $logs/morning-run-*.log
Remove the schedules any time: scripts/mac/install-morning-run.sh --uninstall
EOF
