#!/usr/bin/env python3
"""fill.py 的測試：在暫存夾造一棵假的 aos 與 CLI 紀錄。打 python3 test_fill.py；FILL=別的檔 可測改壞的版本。"""
import json, os, subprocess, sys, tempfile, unittest
from pathlib import Path

FILL = os.environ.get("FILL", str(Path(__file__).with_name("fill.py")))
SID = "11111111-2222-3333-4444-555555555555"
T = lambda m, s=0: f"2026-01-02T03:{m:02}:{s:02}Z"
U = lambda n: dict(zip(("input_tokens", "cache_read_input_tokens", "cache_creation_input_tokens", "output_tokens"), n))
ask = lambda at, pid: {"type": "user", "promptId": pid, "timestamp": at, "message": {"content": "秘密話"}}
say = lambda at, mid, model, *n: {"type": "assistant", "timestamp": at, "message": {"id": mid, "model": model, "content": "秘密話", "usage": U(n)}}


def put(path, objs):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("".join((o if isinstance(o, str) else json.dumps(o)) + "\n" for o in objs))


class Fill(unittest.TestCase):
    def setUp(self):
        self.d = Path(tempfile.mkdtemp())
        self.proc = self.d / "k/kernel/procs/worker"
        self.sess = self.d / f".claude-x/projects/p/{SID}.jsonl"
        self.subs = self.sess.with_suffix("") / "subagents"
        put(self.proc / "eca/session.json", [{"cli": "claude", "session": SID}])
        # 第一件：一輪兩次回應（a1 拆成兩行）；第二件：信早到 10 秒，帶一個子 agent、一個孫 agent
        put(self.sess, [ask(T(1), "p1"), say(T(1, 5), "a1", "big", 1, 10, 5, 100), say(T(1, 6), "a1", "big", 1, 10, 5, 100),
                        say(T(2), "a2", "big", 2, 20, 0, 200), ask(T(9, 50), "p2"), say(T(10), "a3", "big", 3, 30, 0, 300)])
        self.sub("kid", None, [ask(T(10, 5), "k1"), say(T(10, 6), "b1", "mid", 0, 0, 0, 40), say(T(12), "b2", "mid", 0, 0, 0, 2)])
        self.sub("grandkid", "kid", [ask(T(11), "g1"), say(T(11, 1), "c1", "small", 0, 0, 0, 5)])
        # fork：檔頭抄了上一層的 a3
        self.sub("forked", None, [say(T(10), "a3", "big", 3, 30, 0, 300), ask(T(10, 30), "f1"), say(T(10, 31), "f1", "big", 0, 0, 0, 7)], isFork=True)
        self.usage([3, 30, 5, 300])

    def sub(self, i, parent, objs, **meta):
        put(self.subs / f"agent-{i}.jsonl", objs)
        (self.subs / f"agent-{i}.meta.json").write_text(json.dumps({"finished": i == "kid", **meta, **({"parentAgentId": parent} if parent else {})}))

    def usage(self, n):
        since = {"big": {"inputTokens": n[0], "cacheReadInputTokens": n[1], "cacheCreationInputTokens": n[2], "outputTokens": n[3]}}
        put(self.proc / "eca/usage.jsonl", [{"at": T(2, 1), "sec": 61.5, "kind": "round", "cli": {"session_id": SID, "usage": U(n),
            "modelUsage": {"big": {"outputTokens": 999999}}, "model_usage_since_last_result": since}}])

    def run_fill(self, *lines):
        put(self.d / "l.jsonl", lines)
        r = subprocess.run([sys.executable, FILL, self.d / "l.jsonl", "--kernel", self.d / "k", "--config", self.d / ".claude-x"],
                           capture_output=True, text=True)
        self.assertNotIn("秘密話", r.stdout + r.stderr)
        self.err, self.code, self.raw = r.stderr, r.returncode, r.stdout.splitlines()
        return [json.loads(x).get("auto") for x in self.raw if '"auto"' in x]

    ONE = {"at": T(1), "task": "一", "id": "worker"}
    TWO = {"at": "2026-01-02T03:10Z", "task": "二", "to": "worker（說明）", "hindsight": "人寫的", "rounds": 9}

    def test_two_jobs_one_proc(self):
        a, b = self.run_fill(self.ONE, self.TWO)
        self.assertEqual((a["tokens_in"], a["tokens_cached"], a["tokens_out"], a["rounds"], a["calls"], a["wall_s"]), (3, 30, 300, 1, 2, 60))
        self.assertEqual((a["model"], a["account"]), ("big", ".claude-x"))
        self.assertEqual((b["tokens_out"], b["helpers"], b["id_from"]), (300 + 40 + 2 + 5 + 7, 3, "to"))
        self.assertEqual(json.loads(self.raw[1])["hindsight"], "人寫的")
        self.assertEqual(json.loads(self.raw[1])["rounds"], 9)

    def test_check_against_usage(self):
        self.assertIn("相符（1", self.run_fill(self.ONE)[0]["check"])
        self.usage([3, 30, 5, 301])
        self.assertTrue(self.run_fill(self.ONE)[0]["check"].startswith("不符"))

    def test_subagent_id_and_no_double_count(self):
        w, k, f = self.run_fill(self.TWO, {"at": T(10), "task": "子", "id": "kid"}, {"at": T(10), "task": "叉", "id": "forked"})
        self.assertEqual((k["tokens_out"], k["model"], k["done"], k["wall_s"]), (47, "mid", True, 115))
        self.assertEqual(f["tokens_out"], 7)
        self.assertRegex(self.err, r"\.claude-x .*\b354 ")

    def test_missing_is_null_with_reason(self):
        gone, noid = self.run_fill({"at": T(1), "task": "x", "id": "nobody"}, {"at": T(1), "task": "y", "to": "Claude 子 agent"})
        for a in (gone, noid):
            self.assertIsNone(a["tokens_out"]); self.assertIsNone(a["rounds"]); self.assertTrue(a["why"]["*"])
        self.sess.unlink()
        only = self.run_fill(self.ONE)[0]   # 只剩 usage.jsonl：有數字，帳號不知道
        self.assertEqual((only["tokens_out"], only["source"], only["account"]), (300, "usage.jsonl", None))
        self.assertIn("account", only["why"])

    def test_old_numbers_survive(self):
        self.run_fill(self.ONE); old = json.loads(self.raw[0])
        self.sess.unlink(); (self.proc / "eca/usage.jsonl").unlink()
        new = self.run_fill(old)[0]
        self.assertEqual(new["tokens_out"], old["auto"]["tokens_out"]); self.assertIn("上次的數字", new["notes"][0])

    def test_broken_line_reported(self):
        self.run_fill(self.ONE, '{"at": 壞', "[1]")
        self.assertEqual((self.code, self.raw[1:]), (1, ['{"at": 壞', "[1]"]))
        self.assertIn("第 2 行壞了", self.err); self.assertIn("第 3 行壞了", self.err)


if __name__ == "__main__":
    unittest.main()
