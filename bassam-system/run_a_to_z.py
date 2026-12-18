#!/usr/bin/env python3
"""Run the Bassam system backlog A-Z through a local Ollama model.

Stdlib only. Reads backlog.json, sorts tasks alphabetically by title (A -> Z),
asks Ollama to draft each one, and writes:
  output/<NN>-<id>-<slug>.md   one draft per task
  handoff/INDEX.md             hand-off index that every app can read

Guardrails from backlog.json are included in every prompt. Nothing here posts,
sends, publishes, pays, or contacts anyone. Owner-gate items are listed, never run.

Usage:
  python3 run_a_to_z.py                      # foreground, all tasks
  python3 run_a_to_z.py --background         # detach; progress in run.log
  python3 run_a_to_z.py --limit 3 --model qwen2.5:0.5b
  python3 run_a_to_z.py --force              # redo tasks that already have output
"""
import argparse
import datetime as dt
import json
import os
import re
import subprocess
import sys
import time
import urllib.request
from pathlib import Path

HERE = Path(__file__).resolve().parent
BACKLOG = HERE / "backlog.json"
OUT = HERE / "output"
HANDOFF = HERE / "handoff"
LOG = HERE / "run.log"


def slugify(text):
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")[:60]


def log(msg):
    line = f"{dt.datetime.now(dt.timezone.utc).strftime('%H:%M:%S')} {msg}"
    print(line, flush=True)


def ollama_generate(host, model, system, prompt, timeout):
    body = json.dumps({
        "model": model,
        "system": system,
        "prompt": prompt,
        "stream": False,
        "options": {"temperature": 0.3, "num_predict": 900},
    }).encode()
    req = urllib.request.Request(
        f"{host}/api/generate", data=body, headers={"Content-Type": "application/json"}
    )
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return json.loads(resp.read())["response"].strip()


def build_system(backlog):
    rules = "\n".join(f"- {g}" for g in backlog["guardrails"])
    return (
        "You are drafting working documents for the owner of the Bassam S Faraj Jr "
        "portfolio (studio projects: music, invention, TV, brand, and an Ohio initiative).\n"
        "Hard rules:\n" + rules + "\n"
        "- Never invent facts, names, dates, prices, partners, colors, taglines, audience sizes, "
        "logos, imagery, or evidence. The owner has not supplied those details.\n"
        "- For any such detail, write a placeholder such as [OWNER INPUT NEEDED: brand color] "
        "or offer 2-3 labelled options marked as options, not facts.\n"
        "- Describe structure, criteria, questions, and steps rather than asserting outcomes.\n"
        "- Write clean Markdown with these headings: Summary, Draft, Checklist, "
        "Open questions, Next step.\n"
        "- Keep it under 500 words."
    )


def build_prompt(task):
    note = ""
    if task.get("requires_human"):
        note = (
            "This task needs a real-world action by a person (recording, search, sketch, "
            "legal or partner review). Write a plan and checklist only; do not claim the "
            "action was done.\n"
        )
    return (
        f"Project: {task['project']}  Lane: {task['lane']}  Task #{task['id']}\n"
        f"Task: {task['title']}\n{note}"
        "Produce the draft now."
    )


def run(args):
    backlog = json.loads(BACKLOG.read_text())
    tasks = sorted(backlog["tasks"], key=lambda t: t["title"].lower())
    if args.limit:
        tasks = tasks[: args.limit]
    OUT.mkdir(exist_ok=True)
    HANDOFF.mkdir(exist_ok=True)
    system = build_system(backlog)

    log(f"model={args.model} host={args.host} tasks={len(tasks)} (A->Z by title)")
    results = []
    for i, task in enumerate(tasks, 1):
        fname = f"{i:02d}-{task['id']}-{slugify(task['title'])}.md"
        path = OUT / fname
        if path.exists() and not args.force:
            log(f"[{i}/{len(tasks)}] skip (done): {task['title']}")
            results.append((task, fname, "cached"))
            continue
        log(f"[{i}/{len(tasks)}] {task['project']} #{task['id']}: {task['title']}")
        started = time.time()
        try:
            text = ollama_generate(args.host, args.model, system, build_prompt(task), args.timeout)
            status = "drafted"
        except Exception as exc:  # keep going; record the failure
            text = f"_Generation failed: {exc}_"
            status = "failed"
        header = (
            f"# {task['title']}\n\n"
            f"- Project: {task['project']}  Lane: {task['lane']}  Carryover #{task['id']}\n"
            f"- Requires human action: {'yes' if task.get('requires_human') else 'no'}\n"
            f"- Model: {args.model}  Generated: {dt.datetime.now(dt.timezone.utc).isoformat(timespec='seconds')}\n"
            f"- Status: draft, not approved, not sent\n\n---\n\n"
        )
        path.write_text(header + text + "\n")
        log(f"    {status} in {time.time() - started:.0f}s -> output/{fname}")
        results.append((task, fname, status))

    write_index(backlog, results, args.model)
    log("done")


def write_index(backlog, results, model):
    now = dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
    lines = [
        "# Bassam system hand-off index",
        "",
        f"Generated {now} with model `{model}`. Every item is a draft; none has been approved, sent, or published.",
        "",
        "Order: alphabetical by task title (A to Z). Source: BSFJ-STUDIO-CARRYOVER.md.",
        "",
        "## Guardrails",
        "",
    ]
    lines += [f"- {g}" for g in backlog["guardrails"]]
    lines += ["", "## Drafts", "", "| # | Project | Task | Status | File |", "|---|---|---|---|---|"]
    for n, (task, fname, status) in enumerate(sorted(results, key=lambda r: r[0]["title"].lower()), 1):
        lines.append(
            f"| {n} | {task['project']} | {task['title']} | {status} | ../output/{fname} |"
        )
    lines += ["", "## Owner gates (not run)", ""]
    for g in backlog["owner_gates_not_run"]:
        lines.append(f"- **{g['project']} {g['title']}** ({g['id']}): {g['reason']}")
    lines += [
        "",
        "## Apps",
        "",
        "Apps in this repo that may read this index: " + ", ".join(
            sorted(p.name for p in HERE.parent.glob("*.app"))
        ) + ".",
        "Which app gets which draft is not defined in the repo. Assign it on the owner's side.",
        "",
    ]
    (HANDOFF / "INDEX.md").write_text("\n".join(lines))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", default=os.environ.get("BASSAM_MODEL", "qwen2.5:0.5b"))
    ap.add_argument("--host", default=os.environ.get("OLLAMA_HOST_URL", "http://127.0.0.1:11434"))
    ap.add_argument("--limit", type=int, default=0)
    ap.add_argument("--timeout", type=int, default=900)
    ap.add_argument("--force", action="store_true")
    ap.add_argument("--background", action="store_true", help="detach and log to run.log")
    ap.add_argument("--_child", action="store_true", help=argparse.SUPPRESS)
    args = ap.parse_args()

    if args.background and not args._child:
        cmd = [sys.executable, str(Path(__file__).resolve())]
        cmd += [a for a in sys.argv[1:] if a != "--background"] + ["--_child"]
        with open(LOG, "a") as fh:
            proc = subprocess.Popen(cmd, stdout=fh, stderr=subprocess.STDOUT, start_new_session=True)
        print(f"started in background, pid {proc.pid}; follow with: tail -f {LOG}")
        return

    if args._child:
        sys.stdout = open(LOG, "a", buffering=1)
    run(args)


if __name__ == "__main__":
    main()
