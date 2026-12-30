#!/usr/bin/env bash
#
# check-all.sh: run every quality check over this repository, A to Z.
#
# Install the tools once with Homebrew (they are listed in the Brewfile):
#   brew bundle
# Then run, from anywhere inside the repository:
#   ./scripts/check-all.sh
#
# Each check prints PASS, FAIL, or SKIP when its tool is not installed.
# The script exits with status 0 only when no check fails.

cd "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)" || exit 2

# Find Homebrew's tools even when the shell is not set up for Homebrew
# (Linux, Intel Macs, Apple silicon Macs).
for brew_bin in /home/linuxbrew/.linuxbrew/bin /usr/local/bin /opt/homebrew/bin; do
  if [ -x "$brew_bin/brew" ]; then
    PATH="$brew_bin:$PATH"
  fi
done

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

passed=0
failed=0
skipped=0
failed_names=""

# Our own files only: the third-party .app bundles are not ours to edit.
md_files=()
while IFS= read -r -d '' f; do
  md_files+=("$f")
done < <(git ls-files -z -- '*.md' ':(exclude)*.app/**')

swift_files=()
while IFS= read -r -d '' f; do
  swift_files+=("$f")
done < <(git ls-files -z -- '*.swift' ':(exclude)*.app/**')

check() {
  name=$1
  tool=$2
  shift 2
  printf '\n== %s (%s)\n' "$name" "$tool"
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "SKIP: $tool is not installed. Run: brew bundle"
    skipped=$((skipped + 1))
  elif "$@"; then
    echo "PASS: $name"
    passed=$((passed + 1))
  else
    echo "FAIL: $name"
    failed=$((failed + 1))
    failed_names="$failed_names $name;"
  fi
}

markdown_style() {
  markdownlint-cli2 "${md_files[@]}"
}

document_links() {
  lychee --offline --no-progress --include-fragments "${md_files[@]}"
}

# Renders every Mermaid diagram the way GitHub would; a diagram that fails
# here shows up on GitHub as an error box instead of a picture.
# Drawing needs a browser: Google Chrome on a Mac, or the Chromium that
# Claude Code cloud machines provide.
mermaid_diagrams() {
  status=0
  config=()
  for browser in "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" /opt/pw-browsers/chromium; do
    if [ -z "${PUPPETEER_EXECUTABLE_PATH:-}" ] && [ -f "$browser" ] && [ -x "$browser" ]; then
      export PUPPETEER_EXECUTABLE_PATH="$browser"
    fi
  done
  if [ "$(id -u)" -eq 0 ]; then
    # Chrome refuses to start as root without this (cloud containers only).
    printf '{"args":["--no-sandbox"]}\n' >"$tmp/puppeteer.json"
    config=(-p "$tmp/puppeteer.json")
  fi
  for f in "${md_files[@]}"; do
    grep -q '^```mermaid' "$f" || continue
    out="$tmp/$(printf '%s' "$f" | tr '/ ' '__')"
    if mmdc -q -e svg -i "$f" -o "$out.md" "${config[@]}" >"$out.log" 2>&1; then
      echo "ok     $f"
    elif grep -q 'Could not find' "$out.log"; then
      version=$(sed -n 's/.*Could not find chrome-headless-shell (ver\. \([0-9.]*\)).*/\1/p' "$out.log")
      echo "No browser found to draw the diagrams. Install Google Chrome, or run once:"
      echo "  npx @puppeteer/browsers install chrome-headless-shell@${version:-stable} --path \"\$HOME/.cache/puppeteer\""
      return 1
    else
      echo "error  $f"
      sed 's/^/       /' "$out.log"
      status=1
    fi
  done
  return $status
}

spelling() {
  typos --exclude '*.app'
}

secrets() {
  gitleaks git --no-banner --redact
}

# Fails when anything reaches four stars (****) on git-sizer's level-of-concern
# scale, such as very large files that every clone of the repository downloads.
# The third-party .app bundles were kept on purpose (December 2026). They score
# three stars (a 30.9 MiB app binary, deep file paths), so this flags only
# something worse than what is already accepted, such as a file of 40 MB or more.
repository_size() {
  report=$(git-sizer --no-progress --threshold=4) || return 1
  echo "$report"
  case $report in
    *"No problems above the current threshold"*) return 0 ;;
    *) return 1 ;;
  esac
}

swift_format() {
  swiftformat --lint "${swift_files[@]}"
}

# On Linux, SwiftLint needs SourceKit from a Swift toolchain. It finds one next
# to `swift` on PATH; this also finds the one the cloud environment puts in /opt/swift.
swift_lint() {
  if [ -z "${LINUX_SOURCEKIT_LIB_PATH:-}" ] && [ -f /opt/swift/usr/lib/libsourcekitdInProc.so ]; then
    export LINUX_SOURCEKIT_LIB_PATH=/opt/swift/usr/lib
  fi
  swiftlint lint --quiet --strict "${swift_files[@]}"
}

shell_scripts() {
  shellcheck scripts/*.sh
}

check "Markdown style" markdownlint-cli2 markdown_style
check "Links between documents" lychee document_links
check "Mermaid diagrams" mmdc mermaid_diagrams
check "Spelling" typos spelling
check "Secrets in git history" gitleaks secrets
check "Repository size" git-sizer repository_size
check "Swift formatting" swiftformat swift_format
check "Swift lint" swiftlint swift_lint
check "Shell scripts" shellcheck shell_scripts

printf '\n== Summary: %d passed, %d failed, %d skipped\n' "$passed" "$failed" "$skipped"
if [ "$failed" -gt 0 ]; then
  echo "Failed:$failed_names"
  exit 1
fi
