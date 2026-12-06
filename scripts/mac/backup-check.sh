#!/bin/bash
#
# backup-check.sh — FAR-019 Independent backup, read-only check.
#
# Checks that Time Machine backs up to the Toshiba drive, that the drive is
# encrypted, and that one file can be restored from the latest backup with a
# matching checksum. It changes no settings, starts no backup and deletes
# nothing of yours: it reads, copies one file into a temporary folder, and
# writes an evidence file to ~/BassamSystem/evidence/.
#
# Usage:  scripts/mac/backup-check.sh [file-to-test]
#         (default file: this repository's README.md)
#
# If Terminal is refused, allow it in System Settings > Privacy & Security >
# Full Disk Access, then run again.
#
# © 2026 Bassam S Faraj Jr. All rights reserved.

set -uo pipefail

if [ "$(uname)" != "Darwin" ]; then
  echo "Run this on the Mac that backs up to the Toshiba drive (macOS only)."
  exit 2
fi

here="$(cd "$(dirname "$0")/../.." && pwd)"
evidence="$HOME/BassamSystem/evidence"
mkdir -p "$evidence"
out="$evidence/backup-check-$(date +%Y-%m-%d-%H%M%S).txt"
passes=0
fails=0

log()  { printf '%s\n' "$*" | tee -a "$out"; }
pass() { log "PASS  $*"; passes=$((passes + 1)); }
fail() { log "FAIL  $*"; fails=$((fails + 1)); }
info() { log "      $*"; }

log "Bassam System — FAR-019 backup check"
log "When: $(date)"
log "Mac:  $(scutil --get ComputerName 2>/dev/null || hostname)"
log ""

# 1. Destination
if ! dest="$(tmutil destinationinfo 2>&1)"; then
  fail "Time Machine destination could not be read."
  info "$dest"
  info "Set up the Toshiba drive in System Settings > General > Time Machine, or give Terminal Full Disk Access."
  log ""; log "Result: $passes passed, $fails failed. Evidence: $out"; exit 1
fi
name="$(printf '%s\n' "$dest" | awk -F' *: *' '/^Name/{print $2; exit}')"
mount="$(printf '%s\n' "$dest" | awk -F' *: *' '/^Mount Point/{print $2; exit}')"
kind="$(printf '%s\n' "$dest" | awk -F' *: *' '/^Kind/{print $2; exit}')"
if [ -z "$name" ]; then
  fail "Time Machine has no backup destination."
  log ""; log "Result: $passes passed, $fails failed. Evidence: $out"; exit 1
fi
pass "Time Machine destination: $name ($kind)"
case "$(printf '%s' "$name" | tr '[:upper:]' '[:lower:]')" in
  *toshiba*) ;;
  *) info "Note: the destination's name does not say Toshiba. Check it is the Toshiba drive." ;;
esac

# 2. Drive connected and encrypted
if [ -z "$mount" ] || [ ! -d "$mount" ]; then
  fail "The backup drive is not connected. Plug in the Toshiba drive and run this again."
  log ""; log "Result: $passes passed, $fails failed. Evidence: $out"; exit 1
fi
pass "Drive is connected at $mount"
enc="$(diskutil info "$mount" 2>/dev/null | grep -E '^ *(FileVault|Encrypted):' | head -1 | sed 's/^ *//')"
if printf '%s' "$enc" | grep -qi 'yes'; then
  pass "Drive is encrypted ($enc)"
else
  fail "Drive does not report encryption (${enc:-no FileVault line}). Turn on \"Encrypt backups\" for this disk in Time Machine settings."
fi

# 3. Latest backup
if ! latest="$(tmutil latestbackup 2>&1)" || [ ! -d "$latest" ]; then
  fail "No completed backup found on the drive. Choose Back Up Now, wait for it to finish, then run this again."
  info "$latest"
  log ""; log "Result: $passes passed, $fails failed. Evidence: $out"; exit 1
fi
stamp="$(basename "$latest" | sed 's/\.backup$//; s/\.previous$//')"
pass "Latest backup: $stamp"

# 4. Representative file: find it in the backup, restore a copy, compare checksums
file="${1:-$here/README.md}"
if [ ! -f "$file" ]; then
  fail "Test file not found: $file"
  log ""; log "Result: $passes passed, $fails failed. Evidence: $out"; exit 1
fi
file="$(cd "$(dirname "$file")" && pwd)/$(basename "$file")"
found=""
for vol in "$latest"/*/; do
  candidate="${vol%/}$file"
  if [ -f "$candidate" ]; then found="$candidate"; break; fi
done
if [ -z "$found" ]; then
  fail "$file is not in the latest backup. Back up again (or choose an older file) and run this again."
else
  tmp="$(mktemp -d "${TMPDIR:-/tmp}/bassam-restore.XXXXXX")"
  if cp -p "$found" "$tmp/"; then
    restored="$tmp/$(basename "$file")"
    sum_backup="$(shasum -a 256 "$found" | awk '{print $1}')"
    sum_restored="$(shasum -a 256 "$restored" | awk '{print $1}')"
    info "File:     $file"
    info "Backup:   $sum_backup"
    info "Restored: $sum_restored"
    if [ "$sum_backup" = "$sum_restored" ]; then
      pass "Test restore matches the backup copy (SHA-256)"
    else
      fail "Restored copy does not match the backup copy"
    fi
    sum_live="$(shasum -a 256 "$file" | awk '{print $1}')"
    if [ "$sum_live" = "$sum_backup" ]; then
      info "The file on the Mac is unchanged since that backup."
    else
      info "The file on the Mac has changed since that backup (expected if you edited it)."
    fi
  else
    fail "Could not copy the file out of the backup."
  fi
  rm -rf "$tmp"
fi

log ""
log "Result: $passes passed, $fails failed."
log "Evidence for FAR-019 saved to: $out"
[ "$fails" -eq 0 ]
