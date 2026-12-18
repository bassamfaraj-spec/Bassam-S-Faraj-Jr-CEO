#!/usr/bin/env python3
"""Assign the A-to-Z drafts to the app bundles in this repo.

Writes:
  apps.json                     id -> app mapping (edit this to reassign)
  handoff/apps/<App>.md         one hand-off note per app, linking its drafts

The mapping is a proposal based on app names and project fit. The repo does not
define one. Reassign by editing APP_FOR_ID and re-running. Stdlib only.
"""
import json
import re
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent

# Task id -> app bundle. Ids come from backlog.json (carryover numbering).
APP_FOR_ID = {
    # Finance and budget worksheets, cross-project: Swiftify for Xcode
    "15": "Swiftify for Xcode.app",  # P0.3 operating-cost and revenue worksheet
    "9": "Swiftify for Xcode.app",   # TV budget estimate
    "24": "Swiftify for Xcode.app",  # TV budget template
    "19": "Swiftify for Xcode.app",  # music revenue-path worksheet
    "22": "Swiftify for Xcode.app",  # invention commercialization paths
    "26": "Swiftify for Xcode.app",  # TV revenue-path worksheet
    "31": "Swiftify for Xcode.app",  # brand revenue-path assumptions
    # APP-01 Studio software: DevTools for Xcode
    "13": "DevTools for Xcode.app",  # launch-blocker audit
    "14": "DevTools for Xcode.app",  # workflow QA
    # MUS-01 music: Shazam (audio)
    "1": "Shazam.app", "2": "Shazam.app", "3": "Shazam.app",
    "16": "Shazam.app", "17": "Shazam.app", "18": "Shazam.app",
    # TV-01 story and pitch: Games (creative media)
    "7": "Games.app", "8": "Games.app", "23": "Games.app", "25": "Games.app",
    # INV-01 invention: Developer
    "4": "Developer.app", "5": "Developer.app", "6": "Developer.app",
    "20": "Developer.app", "21": "Developer.app",
    # BRAND-01 brand: AlignmentForXcode
    "27": "AlignmentForXcode.app", "28": "AlignmentForXcode.app",
    "29": "AlignmentForXcode.app", "30": "AlignmentForXcode.app",
    "32": "AlignmentForXcode.app",
    # OH-01 initiative records and public-facing drafts: DetailsPro
    "33": "DetailsPro.app", "34": "DetailsPro.app", "35": "DetailsPro.app",
    "36": "DetailsPro.app", "37": "DetailsPro.app", "38": "DetailsPro.app",
    "39": "DetailsPro.app", "40": "DetailsPro.app", "41": "DetailsPro.app",
    "42": "DetailsPro.app", "43": "DetailsPro.app",
}

NAME_RE = re.compile(r"^(\d{2})-(\d+|gate-\d+)-.*\.md$")


def main():
    backlog = json.loads((HERE / "backlog.json").read_text())
    tasks = {t["id"]: t for t in backlog["tasks"]}
    missing = sorted(set(tasks) - set(APP_FOR_ID), key=int)
    extra = sorted(set(APP_FOR_ID) - set(tasks), key=lambda x: x)
    if missing or extra:
        raise SystemExit(f"mapping mismatch: missing={missing} extra={extra}")

    drafts = {}
    for path in sorted((HERE / "output").glob("*.md")):
        m = NAME_RE.match(path.name)
        if m:
            drafts[m.group(2)] = path.name

    by_app = {}
    for tid, app in APP_FOR_ID.items():
        by_app.setdefault(app, []).append(tid)

    (HERE / "apps.json").write_text(
        json.dumps({"basis": "app name and project fit; proposal, not defined in repo",
                    "assignments": APP_FOR_ID}, indent=2, sort_keys=True) + "\n"
    )

    out_dir = HERE / "handoff" / "apps"
    out_dir.mkdir(parents=True, exist_ok=True)
    for app in sorted(by_app):
        ids = sorted(by_app[app], key=int)
        lines = [
            f"# Hand-off: {app}",
            "",
            "Drafts assigned to this app. Each is a draft, not approved, not sent.",
            "Assignment is a proposal (see `bassam-system/apps.json`); reassign by editing it.",
            "",
            "| Task | Project | Title | Draft |",
            "|---|---|---|---|",
        ]
        for tid in ids:
            t = tasks[tid]
            fname = drafts.get(tid)
            link = f"../../output/{fname}" if fname else "(not drafted)"
            lines.append(f"| #{tid} | {t['project']} | {t['title']} | {link} |")
        lines += ["", "Guardrails: draft only; never post, publish, send, recruit, or move money.", ""]
        (out_dir / f"{app.replace('.app', '')}.md").write_text("\n".join(lines))

    for app in sorted(by_app):
        print(f"{app}: {len(by_app[app])} drafts")


if __name__ == "__main__":
    main()
