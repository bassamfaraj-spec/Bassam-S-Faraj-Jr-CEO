#!/usr/bin/env python3
"""Put Bassam S Faraj Jr's links block in every document and page.

The links come from one file, branding/links.json. Each document gets the
same block between two markers:

    <!-- bassam-links:start --> ... <!-- bassam-links:end -->

Markdown files without the markers get the block added at the end. HTML pages
are changed only where the markers already are. Records (ledgers, audits,
hand-over notes) are evidence and are left unchanged.

Usage:
    python3 scripts/brand/apply-links.py           # update the files
    python3 scripts/brand/apply-links.py --check   # exit 1 if any file is out of date

(c) 2026 Bassam S Faraj Jr. All rights reserved.
"""

import html
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
START, END = "<!-- bassam-links:start -->", "<!-- bassam-links:end -->"

DOCUMENTS = [
    "README.md",
    "PORTFOLIO-INDEX.md",
    "ROADMAP.md",
    "STORYBOARDS.md",
    "BLUEPRINTS.md",
    "PRODUCT-FOOTPRINT-MAP.md",
    "ARCHITECTURE-DIAGRAM.md",
    "TheNetworkBeyond.swiftpm/README.md",
    "branding/BRAND-01-LAUNCH-KIT.md",
    "branding/EOTHEVERSE-ANSWERS.md",
    "branding/CLASSYBASSY-LAUNCH-KIT.md",
    "branding/MONOLOGUE-WHATS-NEXT.md",
    "branding/WHATS-NEXT-CAMPAIGN.md",
    "branding/METASPHERE-SPOTLIGHT.md",
    "branding/PHOENIXHOVAN-SITE.md",
    "branding/NOVALATCH-SPOTLIGHT.md",
    "branding/STUDIO-OS-SPOTLIGHT.md",
    "branding/SIXTY-DAYS-TO-LAUNCH.md",
    "branding/CLASSYBASSY-PICKS-1.md",
    "branding/LAUNCH-WEEK.md",
    "branding/ORBIT-VOTE.md",
]
PAGES = [
    "branding/network-beyond-prelaunch.html",
    "services/phoenixhovan-site/index.html",
]
# Evidence records: never rewritten by this script.
RECORDS = {"TERM-GOVERNANCE-LEDGER.md", "BSFJ-STUDIO-P0-AUDIT.md", "BSFJ-STUDIO-CARRYOVER.md"}


def grouped(links):
    """[(site, [link, ...]), ...] keeping the file's order."""
    out = []
    for link in links:
        if out and out[-1][0] == link["site"]:
            out[-1][1].append(link)
        else:
            out.append((link["site"], [link]))
    return out


def markdown_block(data):
    parts = []
    for site, links in grouped(data["links"]):
        if len(links) == 1 and not links[0]["handle"].startswith("@") and site == "LinkedIn":
            parts.append(f"[{site}]({links[0]['url']})")
        else:
            parts.append(site + " " + " · ".join(f"[{l['handle']}]({l['url']})" for l in links))
    return "\n".join([
        START,
        "---",
        "",
        f"**{data['name']}** · {data['title']} · " + " · ".join(data["companies"]) + "  ",
        " · ".join(parts) + "  ",
        f"Business inquiries: {data['business']} · *{data['credit']} — {data['launch']}*",
        END,
    ])


def html_block(data):
    def a(url, text):
        return f'<a href="{html.escape(url)}" target="_blank" rel="noopener">{html.escape(text)}</a>'

    parts = []
    for site, links in grouped(data["links"]):
        if len(links) == 1 and site == "LinkedIn":
            parts.append(a(links[0]["url"], site))
        else:
            parts.append(html.escape(site) + " " + " · ".join(a(l["url"], l["handle"]) for l in links))
    business = html.escape(data["business"])
    return (
        f'{START}<p class="bassam-links"><strong>{html.escape(data["name"])}</strong> · '
        f'{html.escape(data["title"])}<br>' + " · ".join(parts) +
        f'<br>Business inquiries: <a href="mailto:{business}">{business}</a></p>{END}'
    )


def apply(text, block, append_if_missing):
    pattern = re.compile(re.escape(START) + r".*?" + re.escape(END), re.S)
    if pattern.search(text):
        return pattern.sub(lambda _: block, text, count=1)
    if not append_if_missing:
        return text
    return text.rstrip("\n") + "\n\n" + block + "\n"


def main():
    check = "--check" in sys.argv[1:]
    data = json.loads((ROOT / "branding/links.json").read_text(encoding="utf-8"))
    stale = []
    for rel, block, append in (
        [(d, markdown_block(data), True) for d in DOCUMENTS] +
        [(p, html_block(data), False) for p in PAGES]
    ):
        if rel in RECORDS:
            continue
        path = ROOT / rel
        if not path.exists():
            print(f"skip  {rel} (not found)")
            continue
        old = path.read_text(encoding="utf-8")
        new = apply(old, block, append)
        if new == old:
            print(f"ok    {rel}")
            continue
        stale.append(rel)
        if check:
            print(f"stale {rel}")
        else:
            path.write_text(new, encoding="utf-8")
            print(f"wrote {rel}")
    if check and stale:
        sys.exit(1)


if __name__ == "__main__":
    main()
