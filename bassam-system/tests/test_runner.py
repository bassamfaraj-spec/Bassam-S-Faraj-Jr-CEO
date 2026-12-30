import argparse
import http.server
import json
import sys
import tempfile
import threading
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import run_a_to_z as r


class FakeOllama(http.server.BaseHTTPRequestHandler):
    mode, seen = "ok", []

    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        FakeOllama.seen.append(body)
        short = FakeOllama.mode == "short" and body["options"]["num_predict"] < 1800
        cut = short or FakeOllama.mode == "always-cut"
        self.send_response(500 if FakeOllama.mode == "down" else 200)
        self.end_headers()
        self.wfile.write(json.dumps({"response": "body", "done_reason": "length" if cut else "stop"}).encode())

    def log_message(self, *args):
        pass


class RunnerTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        root = Path(self.tmp.name)
        r.OUT, r.HANDOFF, r.FAILED = root / "output", root / "handoff", root / "failed"
        r.log = lambda msg: None
        FakeOllama.mode, FakeOllama.seen = "ok", []
        self.server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), FakeOllama)
        threading.Thread(target=self.server.serve_forever, daemon=True).start()

    def tearDown(self):
        self.server.shutdown()
        self.server.server_close()
        self.tmp.cleanup()

    def go(self, limit=0, force=False, model="m1"):
        host = f"http://127.0.0.1:{self.server.server_port}"
        return r.run(argparse.Namespace(host=host, model=model, limit=limit, force=force, timeout=5))

    def index(self):
        return (r.HANDOFF / "INDEX.md").read_text()

    def test_full_run_then_resume(self):
        self.assertEqual(self.go(), 0)
        self.assertEqual(len(list(r.OUT.glob("*.md"))), 40)
        calls = len(FakeOllama.seen)
        self.go()
        self.assertEqual(len(FakeOllama.seen), calls)

    def test_failure_is_retried_not_cached(self):
        FakeOllama.mode = "down"
        self.assertEqual(self.go(limit=2), 2)
        self.assertEqual(list(r.OUT.glob("*.md")), [])
        FakeOllama.mode = "ok"
        self.assertEqual(self.go(limit=2), 0)
        self.assertEqual(len(list(r.OUT.glob("*.md"))), 2)
        self.assertEqual(list(r.FAILED.glob("*.md")), [])

    def test_failed_force_keeps_the_old_draft(self):
        self.go(limit=1)
        path = next(r.OUT.glob("*.md"))
        before = path.read_text()
        FakeOllama.mode = "down"
        self.go(limit=1, force=True)
        self.assertEqual(path.read_text(), before)

    def test_cut_off_draft_gets_more_room(self):
        FakeOllama.mode = "short"
        self.assertEqual(self.go(limit=1), 0)
        self.assertEqual([b["options"]["num_predict"] for b in FakeOllama.seen], [900, 1800])

    def test_draft_that_never_finishes_is_a_failure(self):
        FakeOllama.mode = "always-cut"
        self.assertEqual(self.go(limit=1), 1)
        self.assertEqual(list(r.OUT.glob("*.md")), [])

    def test_limited_run_keeps_the_rest_of_the_index(self):
        self.go()
        self.go(limit=3, model="m2")
        self.assertEqual(self.index().count("| drafted |"), 40)

    def test_index_names_the_model_that_wrote_each_draft(self):
        self.go(limit=1, model="m1")
        self.go(limit=2, model="m2")
        self.assertIn("| drafted | m1 |", self.index())
        self.assertIn("| drafted | m2 |", self.index())

    def test_every_prompt_says_what_the_project_is(self):
        self.go()
        projects = json.loads(r.BACKLOG.read_text())["projects"]
        for body in FakeOllama.seen:
            self.assertTrue(any(p["scope"] in body["prompt"] for p in projects.values()))

    def test_owner_gates_never_run(self):
        self.go()
        self.assertFalse(any("Public Launch Review" in b["prompt"] for b in FakeOllama.seen))


if __name__ == "__main__":
    unittest.main()
