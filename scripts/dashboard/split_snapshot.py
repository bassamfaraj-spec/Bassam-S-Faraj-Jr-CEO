#!/usr/bin/env python3
"""Split the Bassam System snapshot into one file per control panel.

Reads dashboard/snapshot.json (made by `swift run bsfj-studio snapshot`) and
branding/campaign.json, and writes dashboard/panels/<panel>.json, each as
{"rows": [...], "meta": [...]} for the Bassam System Control Panels dashboard.
It only reshapes: every value comes from those two files.

Usage:  python3 scripts/dashboard/split_snapshot.py
(dashboard/ is private and kept out of git.)

(c) 2026 Bassam S Faraj Jr. All rights reserved.
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SNAPSHOT = ROOT / "dashboard" / "snapshot.json"
CAMPAIGN = ROOT / "branding" / "campaign.json"
OUT = ROOT / "dashboard" / "panels"
MEANING = {1: "Preservation or shared blocker", 2: "Acceptance / readiness",
           3: "Scoped delivery", 4: "Hold or further definition"}


def main():
    snap = json.loads(SNAPSHOT.read_text(encoding="utf-8"))
    plan = json.loads(CAMPAIGN.read_text(encoding="utf-8"))
    code = Path(__file__).read_text(encoding="utf-8")
    reg = snap.get("register") or {}
    net = snap["network"]
    ready = snap["readiness"]

    def meta(source):
        return [
            {"label": "Made by", "value": "swift run bsfj-studio snapshot, then python3 scripts/dashboard/split_snapshot.py"},
            {"label": "Input", "value": source},
            {"label": "split_snapshot.py", "value": code, "type": "code", "lang": "python"},
        ]

    from_snapshot = f"dashboard/snapshot.json, made {snap['generatedAt']}"
    latest = lambda r: (r.get("progress") or [{}])[-1]
    panels = {
        "status": [{
            "generatedAt": snap["generatedAt"], "owner": snap["owner"],
            "overdue": snap["overdue"], "ledgerIntact": snap["ledgerIntact"],
            "credit": net["credit"], "launch": net["launch"],
            "registerSource": reg.get("source"), "registerReviewed": reg.get("reviewed"),
            "registerTotal": reg.get("total"), "registerMaintained": reg.get("maintained"),
            "registerRelated": reg.get("related"), "externalActions": reg.get("externalActions"),
            "signingName": snap["signing"]["name"], "teamID": snap["signing"]["teamID"],
            "readinessHost": ready["host"], "readinessAt": ready["generatedAt"],
        }],
        "today": [{k: t[k] for k in ("id", "title", "due", "priority", "nextStep", "owner")} for t in snap["today"]],
        "approvals": [{"id": a["id"], "project": a["project"], "title": a["title"], "state": a["state"],
                       "decidedBy": a.get("decidedBy")} for a in snap["approvals"]],
        "projects": snap["projects"],
        "register": [{
            "id": r["id"], "name": r["name"], "priority": f"P{r['priority']}",
            "priorityMeaning": MEANING[r["priority"]], "state": r["state"], "gate": r["gate"],
            "phase": r["phase"], "source": r["source"], "sourceDate": r["sourceDate"],
            "parent": r.get("parent"), "progressDate": latest(r).get("date"),
            "progressDone": latest(r).get("done"), "progressStillNeeds": latest(r).get("stillNeeds"),
        } for r in reg.get("records", [])],
        "orbits": net["orbits"],
        "handoff": net["handoff"],
        "readiness": ready["results"],
        "devices": snap["devices"],
        "certificates": snap["signing"]["certificates"],
        "runs": snap["runs"],
        "campaign": plan["beats"],
    }
    OUT.mkdir(parents=True, exist_ok=True)
    for name, rows in panels.items():
        source = "branding/campaign.json" if name == "campaign" else from_snapshot
        (OUT / f"{name}.json").write_text(
            json.dumps({"rows": rows, "meta": meta(source)}, ensure_ascii=False, indent=1) + "\n",
            encoding="utf-8")
        print(f"{name}: {len(rows)} rows")


if __name__ == "__main__":
    main()
