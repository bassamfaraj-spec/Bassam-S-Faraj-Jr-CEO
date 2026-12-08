#!/usr/bin/env python3
"""Checks that listing text, ad copy and posts fit their limits.

Mark each piece of copy in a Markdown file with a comment on the line before it:

    <!-- limit:30 -->
    ```text
    Join the beta
    Count down with us
    ```

* After a fenced block, every non-empty line is one item and must be at most N characters.
* After a bullet list ("- item"), every bullet is one item.
* "<!-- limit:4000 block -->" before a fenced block counts the whole block as a single item.

Usage:
    python3 scripts/check_copy_lengths.py PATH [PATH ...]      PATH is a file or a folder of .md files
    python3 scripts/check_copy_lengths.py --release PATH ...   also fails while "[[...]]" placeholders remain

Characters are counted with Python's len(), which matches App Store Connect and Google Ads for plain text.
Exit status is 0 when every item fits.

(c) 2026 Bassam S Faraj Jr. All rights reserved.
"""
import re
import sys
from pathlib import Path

MARKER = re.compile(r"^\s*<!--\s*limit:(\d+)(\s+block)?\s*-->\s*$")


def items_after(lines, start, whole_block):
    """Items in the fenced block or bullet list that begins at lines[start]."""
    i = start
    while i < len(lines) and not lines[i].strip():
        i += 1
    if i >= len(lines):
        return [], i
    if lines[i].lstrip().startswith("```"):
        j = i + 1
        body = []
        while j < len(lines) and not lines[j].lstrip().startswith("```"):
            body.append(lines[j])
            j += 1
        if whole_block:
            return [(i + 2, "\n".join(body).strip())], j + 1
        return [(i + 2 + k, text.strip()) for k, text in enumerate(body) if text.strip()], j + 1
    found = []
    while i < len(lines) and re.match(r"^\s*[-*]\s+", lines[i]):
        found.append((i + 1, re.sub(r"^\s*[-*]\s+", "", lines[i]).strip()))
        i += 1
    return found, i


def check_file(path, release):
    lines = path.read_text(encoding="utf-8").splitlines()
    problems, checked = [], 0
    i = 0
    while i < len(lines):
        match = MARKER.match(lines[i])
        if match:
            limit, whole = int(match.group(1)), bool(match.group(2))
            items, i = items_after(lines, i + 1, whole)
            for number, text in items:
                checked += 1
                if len(text) > limit:
                    problems.append(f"{path}:{number}: {len(text)} characters, limit {limit}: {text[:60]!r}")
            continue
        i += 1
    if release:
        for number, line in enumerate(lines, 1):
            if "[[" in line:
                problems.append(f"{path}:{number}: placeholder still present: {line.strip()[:70]!r}")
    return problems, checked


def main(argv):
    release = "--release" in argv
    targets = [Path(a) for a in argv if not a.startswith("--")]
    if not targets:
        print(__doc__)
        return 2
    files = []
    for target in targets:
        files += sorted(target.rglob("*.md")) if target.is_dir() else [target]
    problems, checked = [], 0
    for path in files:
        found, count = check_file(path, release)
        problems += found
        checked += count
    for problem in problems:
        print("FAIL  " + problem)
    print(f"{checked} pieces of copy checked in {len(files)} files, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
