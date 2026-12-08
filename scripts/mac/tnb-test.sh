#!/bin/bash
#
# tnb-test.sh — run The Network Beyond's tests on this Mac.
#
#   scripts/mac/tnb-test.sh quick         unit tests only (about a minute)
#   scripts/mac/tnb-test.sh lab           unit + UI + accessibility, at two text sizes
#   scripts/mac/tnb-test.sh sanitizers    address, undefined-behavior and thread sanitizers
#   scripts/mac/tnb-test.sh screenshots   App Store screenshots, saved in the test report
#   scripts/mac/tnb-test.sh performance   Release build: launch, memory, CPU, scrolling
#   scripts/mac/tnb-test.sh all           every plan above, in that order
#
# Options:
#   --device "iPhone 17"   choose a simulator by name (default: the newest iPhone available)
#   --dry-run              print the commands without running them
#
# Results (.xcresult bundles) go to ~/BassamSystem/evidence/.
# Nothing here posts, sends, pays, deletes or changes a setting.
#
# © 2026 Bassam S Faraj Jr. All rights reserved.

set -uo pipefail

cd "$(dirname "$0")/../.."
project="TheNetworkBeyond-Xcode/TheNetworkBeyond.xcodeproj"
evidence="${BSFJ_EVIDENCE_DIR:-$HOME/BassamSystem/evidence}"

plan="${1:-quick}"
[ $# -gt 0 ] && shift
device=""
dry=0
while [ $# -gt 0 ]; do
  case "$1" in
    --device) device="${2:?--device needs a name}"; shift 2 ;;
    --dry-run) dry=1; shift ;;
    *) echo "Unknown option: $1"; exit 2 ;;
  esac
done

run() { echo "+ $*"; if [ "$dry" = 1 ]; then return 0; fi; "$@"; }

pick_device() {
  if [ -n "$device" ]; then echo "$device"; return; fi
  if [ "$dry" = 1 ]; then echo "iPhone 17"; return; fi
  xcrun simctl list devices available -j | python3 -c '
import json, sys
best = None
for runtime, devices in json.load(sys.stdin)["devices"].items():
    if "iOS" not in runtime:
        continue
    version = tuple(int(p) for p in runtime.split("iOS-")[-1].split("-") if p.isdigit())
    for d in devices:
        if d["name"].startswith("iPhone") and d.get("isAvailable", True):
            key = (version, d["name"])
            if best is None or key > best[0]:
                best = (key, d["name"])
print(best[1] if best else "")'
}

run_plan() {
  local scheme="$1" name="$2" dest result
  dest="$(pick_device)"
  if [ -z "$dest" ]; then
    echo "No iPhone simulator found. In Xcode: Settings > Components, add an iOS simulator."
    return 1
  fi
  [ "$dry" = 1 ] || mkdir -p "$evidence"
  result="$evidence/tnb-$(echo "$name" | tr 'A-Z' 'a-z')-$(date +%Y%m%d-%H%M%S).xcresult"
  run xcodebuild test -project "$project" -scheme "$scheme" -testPlan "$name" \
      -destination "platform=iOS Simulator,name=$dest" -resultBundlePath "$result"
  local status=$?
  echo "Result bundle: $result"
  return $status
}

echo "== Project check"
run python3 TheNetworkBeyond-Xcode/check_project.py || exit 1

failed=()
case "$plan" in
  quick)       run_plan TheNetworkBeyond Quick || failed+=(Quick) ;;
  lab)         run_plan TheNetworkBeyond Lab || failed+=(Lab) ;;
  sanitizers)  run_plan TheNetworkBeyond Sanitizers || failed+=(Sanitizers) ;;
  screenshots) run_plan TheNetworkBeyond Screenshots || failed+=(Screenshots) ;;
  performance) run_plan TheNetworkBeyond-Performance Performance || failed+=(Performance) ;;
  all)
    run_plan TheNetworkBeyond Quick || failed+=(Quick)
    run_plan TheNetworkBeyond Lab || failed+=(Lab)
    run_plan TheNetworkBeyond Sanitizers || failed+=(Sanitizers)
    run_plan TheNetworkBeyond-Performance Performance || failed+=(Performance)
    ;;
  *) echo "Unknown plan: $plan (quick, lab, sanitizers, screenshots, performance, all)"; exit 2 ;;
esac

if [ ${#failed[@]} -gt 0 ]; then
  echo "FAILED: ${failed[*]}"
  exit 1
fi
if [ "$dry" = 1 ]; then echo "Dry run: nothing was executed."; else echo "All requested plans passed."; fi
