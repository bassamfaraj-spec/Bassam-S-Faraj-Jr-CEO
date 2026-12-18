# Bassam system: A-to-Z runner on Ollama

Runs the carryover backlog from `BSFJ-STUDIO-CARRYOVER.md` through a local Ollama model and writes a draft for each item, sorted alphabetically by task title (A to Z).

## Files

| Path | What it is |
|---|---|
| `backlog.json` | The 40 runnable tasks, plus 2 owner-approval gates that are listed and never run |
| `run_a_to_z.py` | Stdlib-only Python runner (no pip installs) |
| `output/` | One Markdown draft per task, named `NN-<id>-<slug>.md` |
| `handoff/INDEX.md` | Hand-off index that links every draft and lists the guardrails |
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

## Guardrails

Every prompt carries the guardrails from `backlog.json`:

- Drafts only. Nothing is posted, published, sent, recruited, paid, or moved.
- No invented facts. Unknowns are marked `[OWNER INPUT NEEDED]`.
- Tasks that need a real-world action (`requires_human: true`) get a plan and checklist only.
- Owner gates (`gate-8`, `gate-9`) are never run.

Every draft is marked "draft, not approved, not sent".

## Model choice

`qwen2.5:0.5b` is fast but invents brand details that the guardrails forbid. `qwen2.5:3b` follows the rules more reliably and is the default recommendation. Set `--model` or `BASSAM_MODEL` to change it.

## Not included

- The Swift package, `BassamSystem`, `EngineRunner`, and `executive-arsenal/` named in the planning docs are not in this repository.
- The `.app` bundles are not modified. The index lists them, but which app receives which draft is not defined in the repo, so that mapping is left to the owner.
- Anything that needs a live account, a real post, a payment, or outreach is out of scope by design.
