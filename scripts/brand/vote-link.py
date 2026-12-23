#!/usr/bin/env python3
"""Put the "Count my vote" link on The Network Beyond's prelaunch page.

The page keeps each fan's orbit pick on their own device, so it has no total.
These five changes add a button under the orbit map that opens the counter at
https://vote.phoenixhovan.com with the fan's orbit ready to count, and say so
in the FAQ (branding/ORBIT-VOTE.md, section 7).

    python3 scripts/brand/vote-link.py --check   # can the repo copy take them?
    python3 scripts/brand/vote-link.py --edits   # print them for the live page
    python3 scripts/brand/vote-link.py           # change the repo copy

The live page changes only when Bassam says yes. Then the same edits go to it
in one new version, and the repo copy is changed to match.
"""
import json
import pathlib
import sys

PAGE = pathlib.Path(__file__).resolve().parents[2] / "branding" / "network-beyond-prelaunch.html"
COUNTER = "https://vote.phoenixhovan.com"

EDITS = [
    # A description for search, which the page didn't have.
    ('<meta name="viewport" content="width=device-width,initial-scale=1">',
     '<meta name="viewport" content="width=device-width,initial-scale=1">\n'
     '<meta name="claude:search" content="The prelaunch page for The Network Beyond, a network of six orbits '
     'that launches on March 26, 2027. Fans watch a countdown, tap a planet on an orbit map to vote for the '
     'orbit that opens first and count that vote, take a quiz to find their orbit and earn warp points. '
     'A dark starfield with ember accents: a fan hub and launch countdown.">'),
    # The button's look: the page's ember colour, a 44 px touch target.
    ('.hint{color:var(--mute);font-size:14px;margin:.4rem 0 0;text-align:center}',
     '.hint{color:var(--mute);font-size:14px;margin:.4rem 0 0;text-align:center}\n'
     '.count{display:block;width:fit-content;margin:.7rem auto 0;min-height:44px;padding:11px 18px;'
     'border-radius:12px;background:var(--ember);color:#1a0b08;font-weight:800;text-decoration:none}\n'
     '.count[hidden]{display:none}\n'
     '.count:focus-visible{outline:2px solid #fff;outline-offset:2px}'),
    # The button, hidden until the fan picks an orbit.
    ('<p class="hint" id="voteHint">Tap a planet to vote (+10)</p>',
     '<p class="hint" id="voteHint">Tap a planet to vote (+10)</p>\n'
     '      <a class="count" id="countVote" href="' + COUNTER + '/" hidden>Count my vote</a>'),
    # After a pick, and for fans who picked before: name the orbit and point the button at it.
    ('$("voteHint").textContent=v?"Your vote: "+v.name+" opens first. Tap another planet to change it.":"Tap a planet to vote (+10)";',
     '$("voteHint").textContent=v?"You picked "+v.name+". Count your vote below, or tap another planet to change it.":"Tap a planet to vote (+10)";\n'
     '  const cv=$("countVote");cv.hidden=!v;if(v){cv.href="' + COUNTER + '/vote?orbit="+encodeURIComponent(v.id);'
     'cv.textContent="Count my vote for "+v.name}'),
    # The FAQ says how a vote is counted.
    ('<p>You decide. The orbit with the most votes by March 19, 2027 opens first on launch day.</p>',
     '<p>You decide. The orbit with the most votes by March 19, 2027 opens first on launch day. Tap a planet, '
     'then Count my vote to add yours: one vote per browser, and you can change it until voting closes at '
     '9 AM Eastern on March 19.</p>'),
]


def state(text):
    """'ready' if every change can be made once, 'done' if all are in, else the problems."""
    if all(text.count(new) == 1 for _, new in EDITS):
        return "done"
    problems = [old[:70] for old, _ in EDITS if text.count(old) != 1]
    return "ready" if not problems else problems


def main(args):
    text = PAGE.read_text(encoding="utf-8")
    now = state(text)
    if "--edits" in args:
        json.dump([{"old_text": old, "new_text": new} for old, new in EDITS], sys.stdout, indent=1)
        print()
        return 0
    if "--check" in args:
        if now == "done":
            print("The repo copy already has the Count my vote link.")
        elif now == "ready":
            print("Ready: the repo copy can take all %d changes." % len(EDITS))
        else:
            print("Not ready. Each of these must appear exactly once:\n  " + "\n  ".join(now))
            return 1
        return 0
    if now == "done":
        print("Nothing to do: the repo copy already has the link.")
        return 0
    if now != "ready":
        print("Not changed. Each of these must appear exactly once:\n  " + "\n  ".join(now))
        return 1
    for old, new in EDITS:
        text = text.replace(old, new)
    PAGE.write_text(text, encoding="utf-8")
    print("Added the Count my vote link to %s." % PAGE.relative_to(PAGE.parents[1]))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
