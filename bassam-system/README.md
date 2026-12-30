# Bassam system: A-to-Z runner on Ollama

Runs the carryover backlog from `BSFJ-STUDIO-CARRYOVER.md` through a local Ollama model and writes a draft for each item, sorted alphabetically by task title (A to Z).

## Files

| Path | What it is |
|---|---|
| `backlog.json` | The 40 runnable tasks, plus 2 owner-approval gates that are listed and never run |
| `run_a_to_z.py` | Stdlib-only Python runner (no pip installs) |
| `output/` | One complete Markdown draft per task, named `NN-<id>-<slug>.md` |
| `failed/` | The reason a task did not finish. The next run retries it |
| `handoff/INDEX.md` | Index of all 40 tasks: drafted, failed or not run, and the model behind each draft |
| `run.log` | Progress log when run in the background |

## Run it

Ollama must be running on `127.0.0.1:11434`. Then:

```bash
# foreground, all tasks
python3 bassam-system/run_a_to_z.py --model qwen2.5:3b

# background, detached; follow progress
python3 bassam-system/run_a_to_z.py --background --model qwen2.5:3b
tail -f bassam-system/run.log

# a few tasks only
python3 bassam-system/run_a_to_z.py --limit 3 --model qwen2.5:3b

# redo drafts that already exist
python3 bassam-system/run_a_to_z.py --force --model qwen2.5:3b
```

Runs are resumable. Tasks with an existing file in `output/` are skipped unless you pass `--force`.

A draft cut off by the token limit is retried with more room, then recorded as failed. `output/`, `failed/`, `handoff/` and `run.log` stay out of git because this repository is public.

## Tests

```bash
python3 -m unittest discover -s bassam-system/tests
```

## Guardrails

Every prompt carries the guardrails from `backlog.json`:

- Drafts only. Nothing is posted, published, sent, recruited, paid, or moved.
- No invented facts. Unknowns are marked `[OWNER INPUT NEEDED]`.
- Tasks that need a real-world action (`requires_human: true`) get a plan and checklist only.
- Owner gates (`gate-8`, `gate-9`) are never run.

Every draft is marked "machine draft, not checked, not approved, not sent".

## Model choice

The default is `qwen2.5:3b`. Small local models still invent facts despite the guardrails, so check every draft against your own records before using it. Set `--model` or `BASSAM_MODEL` to change the model.

## Not included

- The Swift package, `BassamSystem`, `EngineRunner`, and `executive-arsenal/` named in the planning docs are not in this repository.
- Anything that needs a live account, a real post, a payment, or outreach is out of scope by design.
