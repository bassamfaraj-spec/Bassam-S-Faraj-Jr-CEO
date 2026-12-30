#!/usr/bin/env python3
"""Run the Bassam system backlog A-Z through a local Ollama model.

Stdlib only. Reads backlog.json, sorts tasks alphabetically by title (A -> Z),
asks Ollama to draft each one, and writes:
  output/<NN>-<id>-<slug>.md   one complete draft per task
  failed/<NN>-<id>-<slug>.md   what went wrong, when a task did not finish
  handoff/INDEX.md             index of every task and its state

Those three folders stay out of git: this repository is public, and some drafts
concern unreleased work.

Guardrails from backlog.json are included in every prompt. Nothing here posts,
sends, publishes, pays, or contacts anyone. Owner-gate items are listed, never run.

Usage:
  python3 run_a_to_z.py                      # foreground, all tasks
  python3 run_a_to_z.py --background         # detach; progress in run.log
  python3 run_a_to_z.py --limit 3 --model qwen2.5:3b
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
FAILED = HERE / "failed"
LOG = HERE / "run.log"


def slugify(text):
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")[:60]


def log(msg):
    line = f"{dt.datetime.now(dt.timezone.utc).strftime('%H:%M:%S')} {msg}"
    print(line, flush=True)


class Truncated(Exception):
    """The model hit its token limit, so the draft has no ending."""


def ollama_generate(host, model, system, prompt, timeout, num_predict=900):
    body = json.dumps({
        "model": model,
        "system": system,
        "prompt": prompt,
        "stream": False,
        "options": {"temperature": 0.3, "num_predict": num_predict},
    }).encode()
    req = urllib.request.Request(
        f"{host}/api/generate", data=body, headers={"Content-Type": "application/json"}
    )
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        reply = json.loads(resp.read())
    text = reply.get("response", "").strip()
    if not text:
        raise ValueError("the model returned no text")
    if reply.get("done_reason") == "length":
        raise Truncated(f"stopped at the {num_predict}-token limit")
    return text


def generate_complete(host, model, system, prompt, timeout, budgets=(900, 1800, 3600)):
    """Retry with more room when a draft is cut off; never return a partial one."""
    for budget in budgets:
        try:
            return ollama_generate(host, model, system, prompt, timeout, budget)
        except Truncated as exc:
            last = exc
    raise last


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


def build_prompt(task, projects):
    project = projects[task["project"]]
    note = ""
    if task.get("requires_human"):
        note = (
            "This task needs a real-world action by a person (recording, search, sketch, "
            "legal or partner review). Write a plan and checklist only; do not claim the "
            "action was done.\n"
        )
    return (
        f"Project: {task['project']} ({project['name']})  Lane: {task['lane']}  Task #{task['id']}\n"
        f"What this project is: {project['scope']}\n"
        f"Task: {task['title']}\n{note}"
        "Produce the draft now."
    )


def plan(backlog):
    """Every task with its fixed file name, A to Z by title."""
    tasks = sorted(backlog["tasks"], key=lambda t: t["title"].lower())
    return [(t, f"{i:02d}-{t['id']}-{slugify(t['title'])}.md") for i, t in enumerate(tasks, 1)]


def run(args):
    backlog = json.loads(BACKLOG.read_text(encoding="utf-8"))
    planned = plan(backlog)
    batch = planned[: args.limit] if args.limit else planned
    for folder in (OUT, HANDOFF, FAILED):
        folder.mkdir(exist_ok=True)
    system = build_system(backlog)
    failures = 0

    log(f"model={args.model} host={args.host} tasks={len(batch)} (A->Z by title)")
    for i, (task, fname) in enumerate(batch, 1):
        path, failed = OUT / fname, FAILED / fname
        if path.exists() and not args.force:
            log(f"[{i}/{len(batch)}] skip (done): {task['title']}")
            continue
        log(f"[{i}/{len(batch)}] {task['project']} #{task['id']}: {task['title']}")
        started = time.time()
        now = dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
        try:
            prompt = build_prompt(task, backlog["projects"])
            text = generate_complete(args.host, args.model, system, prompt, args.timeout)
        except Exception as exc:  # keep going; the next run retries this task
            failures += 1
            failed.write_text(f"# {task['title']}\n\n{now}, model {args.model}: {exc}\n", encoding="utf-8")
            log(f"    failed: {exc}")
            continue
        header = (
            f"# {task['title']}\n\n"
            f"- Project: {task['project']}  Lane: {task['lane']}  Carryover #{task['id']}\n"
            f"- Requires human action: {'yes, not done' if task.get('requires_human') else 'no'}\n"
            f"- Model: {args.model}  Generated: {now}\n"
            "- Status: machine draft, not checked, not approved, not sent\n\n---\n\n"
        )
        path.write_text(header + text + "\n", encoding="utf-8")
        failed.unlink(missing_ok=True)
        log(f"    drafted in {time.time() - started:.0f}s -> output/{fname}")

    write_index(backlog, planned)
    log(f"done, {failures} failed")
    return failures


def draft_model(path):
    """The model named in a draft's own header, which may not be today's."""
    m = re.search(r"^- Model: (\S+)", path.read_text(encoding="utf-8"), re.M)
    return m.group(1) if m else "unknown"


def write_index(backlog, planned):
    now = dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
    lines = [
        "# Bassam system hand-off index",
        "",
        f"Index refreshed {now}. Every item is a machine draft; none has been approved, sent, or published.",
        "",
        "Order: alphabetical by task title (A to Z). Source: BSFJ-STUDIO-CARRYOVER.md.",
        "",
        "## Guardrails",
        "",
    ]
    lines += [f"- {g}" for g in backlog["guardrails"]]
    lines += ["", "## Drafts", "", "| # | Project | Task | Status | Model | File |", "|---|---|---|---|---|---|"]
    for n, (task, fname) in enumerate(planned, 1):
        if (OUT / fname).exists():
            status, model, link = "drafted", draft_model(OUT / fname), f"../output/{fname}"
        elif (FAILED / fname).exists():
            status, model, link = "failed, will retry", "", f"../failed/{fname}"
        else:
            status, model, link = "not run", "", ""
        lines.append(f"| {n} | {task['project']} | {task['title']} | {status} | {model} | {link} |")
    lines += ["", "## Owner gates (not run)", ""]
    for g in backlog["owner_gates_not_run"]:
        lines.append(f"- **{g['project']} {g['title']}** ({g['id']}): {g['reason']}")
    (HANDOFF / "INDEX.md").write_text("\n".join(lines) + "\n", encoding="utf-8")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", default=os.environ.get("BASSAM_MODEL", "qwen2.5:3b"))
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
    sys.exit(1 if run(args) else 0)


if __name__ == "__main__":
    main()
