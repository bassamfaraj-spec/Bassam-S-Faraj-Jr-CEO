#!/bin/bash
#
# start-bassam-system.sh — run the Bassam System on your Mac in one go.
#
#   1. Builds the system and runs every automated test.
#   2. Shows today's briefing, The Network Beyond and the P1 work register.
#   3. Saves fresh read-only readiness and deployment-preflight reports for
#      this Mac and checkout (FAR-008; DEPLOYMENT-RUNBOOK.md).
#   4. Runs the Time Machine / Toshiba backup check (FAR-019).
#   5. Opens The Network Beyond app in Swift Playgrounds or Xcode.
#
# Nothing here posts, sends, pays, deletes or changes a setting.
#
# Usage:  scripts/mac/start-bassam-system.sh [--no-backup] [--no-open]
#
# The work register is private and is not in git. Put work_register.json
# (from the Faraj Release Desk kit) in ~/BassamSystem/ or records/.
#
# © 2026 Bassam S Faraj Jr. All rights reserved.

set -euo pipefail

backup=1
open_app=1
for arg in "$@"; do
  case "$arg" in
    --no-backup) backup=0 ;;
    --no-open) open_app=0 ;;
    *) echo "Unknown option: $arg"; exit 2 ;;
  esac
done

cd "$(dirname "$0")/../.."
evidence="$HOME/BassamSystem/evidence"
mkdir -p "$evidence"

step() { printf '\n== %s\n' "$*"; }

step "Swift"
if ! command -v swift >/dev/null 2>&1; then
  echo "Swift was not found. Install Xcode from the App Store, open it once, then run this again."
  exit 1
fi
swift --version

step "Build and test"
swift build
swift test

step "Today"
swift run --skip-build bsfj-studio briefing

step "The Network Beyond"
swift run --skip-build bsfj-studio network

step "Work register, P1"
swift run --skip-build bsfj-studio register --priority 1 || echo "(Put work_register.json in ~/BassamSystem/ to see the register.)"

step "Readiness report for this Mac (FAR-008)"
report="$evidence/readiness-$(date +%Y-%m-%d-%H%M%S).json"
swift run --skip-build bsfj-studio readiness --json > "$report"
swift run --skip-build bsfj-studio readiness
echo "Saved: $report"

step "Deployment preflight (DEPLOYMENT-RUNBOOK.md, section 5)"
preflight="$evidence/preflight-$(date +%Y-%m-%d-%H%M%S).json"
swift run --skip-build bsfj-studio preflight --json > "$preflight" || true
swift run --skip-build bsfj-studio preflight || echo "The preflight found something to fix. See the FAIL lines above and DEPLOYMENT-RUNBOOK.md."
echo "Saved: $preflight"

step "Control-panel snapshot"
mkdir -p dashboard
swift run --skip-build bsfj-studio snapshot > dashboard/snapshot.json
echo "Saved: dashboard/snapshot.json"

if [ "$(uname)" = "Darwin" ] && [ "$backup" -eq 1 ]; then
  step "Backup check (FAR-019)"
  scripts/mac/backup-check.sh || echo "The backup check found something to fix. See the lines above."
fi

if [ "$(uname)" = "Darwin" ] && [ "$open_app" -eq 1 ]; then
  step "Open The Network Beyond"
  if open -a "Swift Playgrounds" TheNetworkBeyond.swiftpm 2>/dev/null; then
    echo "Opened in Swift Playgrounds. Press Run."
  elif open -a Xcode TheNetworkBeyond.swiftpm 2>/dev/null; then
    echo "Opened in Xcode. Choose your iPhone, iPad or My Mac (Designed for iPad), then press Run."
  else
    echo "Install Swift Playgrounds or Xcode to run the app."
  fi
fi

step "Done"
echo "Evidence folder: $evidence"
