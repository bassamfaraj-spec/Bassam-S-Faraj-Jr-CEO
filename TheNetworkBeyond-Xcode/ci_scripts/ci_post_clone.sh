#!/bin/bash
#
# Xcode Cloud runs this after it clones the repository.
# It stops the build early, with a plain message, if the project file is broken
# or if code that sends data has appeared (the app says it collects nothing).
#
# © 2026 Bassam S Faraj Jr. All rights reserved.

set -euo pipefail

repo="${CI_PRIMARY_REPOSITORY_PATH:-$(cd "$(dirname "$0")/../.." && pwd)}"
cd "$repo"

echo "Xcode: $(xcodebuild -version 2>/dev/null | tr '\n' ' ')"

if command -v python3 >/dev/null 2>&1; then
  python3 TheNetworkBeyond-Xcode/check_project.py
else
  echo "python3 was not found on this machine, so the project check was skipped."
fi
