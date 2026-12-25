#!/usr/bin/env python3
"""派工帳補數字：讀 dispatch.jsonl，把人不會知道的數字補進每行的 "auto"。說明見 README.md。

只讀：什麼檔都不寫。補好的帳印在 stdout，總表與警告印在 stderr。
紀錄檔裡只取 usage、模型、時間、編號；不碰對話文字，不開登入檔。
"""
import argparse, collections, datetime as dt, functools, json, math, os, re, sys
from pathlib import Path

NUM = {"tokens_in": "input_tokens", "tokens_cached": "cache_read_input_tokens",
       "tokens_cache_write": "cache_creation_input_tokens", "tokens_out": "output_tokens"}
CAMEL = dict(zip(NUM, ("inputTokens", "cacheReadInputTokens", "cacheCreationInputTokens", "outputTokens")))
FIELDS = ["rounds", "calls", *NUM, "model", "by_model", "account", "wall_s", "last_at", "helpers", "done"]
UUID = re.compile(r"[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}")
Call = collections.namedtuple("Call", "id ts turn model account n")   # n：四個數，順序同 NUM
warn = lambda *a: print("！", *a, file=sys.stderr)


def when(s):
    """時間字串 → 秒。沒寫時區就當本機時間。"""
    return dt.datetime.fromisoformat(s).timestamp()


def rows(path):
    """一檔的 JSON 物件；壞行不悄悄跳過，報在 stderr。"""
    for i, l in enumerate(open(path, encoding="utf-8", errors="replace"), 1):
        try:
            o = json.loads(l)
        except ValueError:
            o = None
        if isinstance(o, dict):
            yield o
        else:
            warn(f"來源檔壞行，沒算進去：{Path(path).name}:{i}")


@functools.lru_cache(None)
def scan(path):
    """一份 CLI 紀錄 → (每輪開始時間, {回應編號: Call})。同一回應拆成多行，用編號去重。"""
    account = next(p.parent.name for p in path.parents if p.name == "projects")
    turns, calls, seen = [], {}, set()
    for o in rows(path):
        m = o.get("message") or {}
        if o.get("type") == "user" and not o.get("toolUseResult") and o.get("promptId") not in seen | {None}:
            seen.add(o["promptId"])
            turns.append(when(o["timestamp"]))
        elif o.get("type") == "assistant" and m.get("usage") and m.get("model") != "<synthetic>":
            ts = when(o["timestamp"])
            calls[m["id"]] = Call(m["id"], ts, turns[-1] if turns else ts, m["model"], account,
                                  tuple(m["usage"].get(k) or 0 for k in NUM.values()))
    return turns, calls


def helpers(folder, parent, born=None):
    """parent 底下（含孫輩）的子 agent：(檔, 出生時間)。孫輩跟著最上面那個算。"""
    for meta in sorted(folder.glob("agent-*.meta.json")):
        f = meta.with_name(meta.name.replace(".meta.json", ".jsonl"))
        if json.loads(meta.read_text()).get("parentAgentId") == parent and f.exists():
            turns, calls = scan(f)
            b = born or min([*turns, *(c.ts for c in calls.values())], default=math.inf)
            yield f, b
            yield from helpers(folder, f.stem[6:], b)


def fresh(f):
    """一個子 agent 自己花的回應；fork 開頭抄了上一層的，要扣掉。"""
    meta, calls = f.with_suffix(".meta.json"), scan(f)[1]
    o = json.loads(meta.read_text()) if meta.exists() else {}
    if o.get("isFork"):
        p = o.get("parentAgentId")
        up = f.with_name(f"agent-{p}.jsonl") if p else f.parent.parent.with_suffix(".jsonl")
        calls = {k: c for k, c in calls.items() if not up.exists() or k not in scan(up)[1]}
    return calls


def usage_rows(root):
    """eca/usage.jsonl → 每次呼叫一筆 (開始, 結束, 四個數, [Call])。modelUsage 是累計，不能加，只用 since_last。"""
    got = collections.defaultdict(list)
    for name in ("usage.jsonl.1", "usage.jsonl"):
        for o in rows(root / "eca" / name) if (root / "eca" / name).exists() else ():
            got[o["at"]].append(o)
    for at, os_ in got.items():
        end, n, calls = when(at), [0] * 4, []
        start = end + 1 - max(o.get("sec") or 0 for o in os_)   # at 去掉了零頭，補一秒
        for i, o in enumerate(os_):
            u, by = o["cli"].get("usage") or {}, o["cli"].get("model_usage_since_last_result")
            one = [u.get(k) or 0 for k in NUM.values()]
            n = [a + b for a, b in zip(n, one)]
            for m, v in by.items() if by else [("(不明)", None)]:
                calls.append(Call(f"{at}/{i}/{m}", end, start, m, None,
                                  tuple(v.get(k) or 0 for k in CAMEL.values()) if v else tuple(one)))
        yield start, end, n, calls


def find(key, old, a):
    """id → (種類, 自己的紀錄檔, aos root 或 None, 找不到的原因)。"""
    look = lambda pat: [f for c in a.config for f in sorted(c.glob(pat))]
    if (f := look(f"projects/*/*/subagents/agent-{key}.jsonl")):
        return "agent", f, None, None
    root = a.kernel / "kernel/procs" / key if a.kernel else None
    root = root if root and root.is_dir() else None
    sids = set(old.get("sessions") or []) | ({key} if UUID.fullmatch(key) else set())
    if root:
        if (s := root / "eca/session.json").exists():
            sids.add(json.loads(s.read_text()).get("session"))
        for n in ("usage.jsonl.1", "usage.jsonl"):
            if (u := root / "eca" / n).exists():
                sids |= {o["cli"].get("session_id") for o in rows(u)}
    files = [f for s in sorted(sids - {None}) for f in look(f"projects/*/{s}.jsonl")]
    return "eca", files, root, None if files else (
        "這個 proc 沒有 CLI 紀錄檔" if root else f"找不到 id「{key}」：不是 --kernel 底下的 proc，也沒有這個子 agent 的紀錄")


def measure(key, how, lo, hi, old, a):
    """一行帳的 auto，和它用到的 Call（給總表去重用）。[lo, hi) 是這件活的時間窗。"""
    out, why, notes = {"id": key, "id_from": how, **dict.fromkeys(FIELDS)}, {}, []
    if not key:
        return out | {"why": {"*": "這行沒寫 id，to 開頭也不是 proc 名，對不到紀錄"}}, {}
    kind, files, root, miss = find(key, old, a)
    inside = lambda t: lo <= t < hi
    turns = sorted(t for f in files for t in scan(f)[0] if inside(t))
    own = {k: c for f in files for k, c in fresh(f).items() if inside(c.turn)}
    kids = [f for f0 in files for f, b in (helpers(f0.parent, key) if kind == "agent" else
            helpers(f0.with_suffix("") / "subagents", None)) if inside(b)]
    used = [r for r in usage_rows(root) if inside(r[0])] if root else []
    out["source"] = "session"
    if files and used:
        bad = []
        for s, e, n, _ in used:
            mine = [c.n for f in files for c in scan(f)[1].values() if s - 2 <= c.ts <= e + 1]
            if (got := [sum(x) for x in zip(*mine)] or [0] * 4) != n:
                bad.append(f"usage.jsonl {n} ≠ 紀錄 {got}")
        out["check"] = "不符：" + "；".join(bad) if bad else f"與 usage.jsonl 相符（{len(used)} 筆）"
    elif used:
        own, turns = {c.id: c for r in used for c in r[3]}, [r[0] for r in used]
        out["source"] = "usage.jsonl"
        why["account"] = "只有 usage.jsonl，它不記帳號"
        why["calls"] = why["helpers"] = "只有 usage.jsonl，它不分次"
    if root and len(turns) > len(used):
        notes.append(f"usage.jsonl 只有 {len(used)} 筆，紀錄檔有 {len(turns)} 輪（在畫面上跑的輪 aos 不記，還在跑的也還沒記）")
    calls = own | {k: c for f in kids for k, c in fresh(f).items()}
    if not calls:
        return out | {"source": None, "why": {"*": miss or "時間窗裡還沒有模型回應（還沒開始，或這封信併進了前一件的那一輪）"}}, {}
    total = lambda cs: dict(zip(NUM, (sum(x) for x in zip(*(c.n for c in cs)))))
    by = collections.defaultdict(list)
    for c in calls.values():
        by[c.model].append(c)
    talk = collections.Counter()
    for c in own.values() or calls.values():
        talk[c.model] += c.n[3]
    last = max(c.ts for c in calls.values())
    acc = sorted({c.account for c in calls.values() if c.account})
    out |= total(calls.values()) | {
        "rounds": len(turns), "calls": None if "calls" in why else len(calls),
        "model": talk.most_common(1)[0][0], "by_model": {m: total(cs) for m, cs in sorted(by.items())},
        "account": (acc[0] if len(acc) == 1 else acc) or None, "helpers": None if "helpers" in why else len(kids),
        "wall_s": round(last - min([*turns, *(c.turn for c in own.values()), last])),
        "last_at": dt.datetime.fromtimestamp(last).isoformat(timespec="seconds")}
    if kind == "agent" and json.loads(files[0].with_suffix(".meta.json").read_text() or "{}").get("finished"):
        out["done"] = True
    else:
        why["done"] = "eca 沒有「做完」的記號" if kind == "eca" else "沒有做完的記號：還在跑，或中途停了"
    if kind == "eca":
        out["sessions"] = sorted({f.stem for f in files})
    return out | ({"why": why} if why else {}) | ({"notes": notes} if notes else {}), calls


def table(calls):
    whole = [sum(x) for x in zip(*(c.n for c in calls))] or [0] * 4
    for title, get in (("模型", lambda c: c.model), ("帳號", lambda c: c.account or "(不明)")):
        print(f"\n{title:<20}{'輸入':>10}{'快取讀':>12}{'快取寫':>10}{'輸出':>9}  輸出佔比  全部佔比", file=sys.stderr)
        g = collections.defaultdict(list)
        for c in calls:
            g[get(c)].append(c.n)
        for k, ns in sorted(g.items(), key=lambda kv: -sum(n[3] for n in kv[1])):
            s = [sum(x) for x in zip(*ns)]
            print(f"{k:<22}{s[0]:>12,}{s[1]:>15,}{s[2]:>13,}{s[3]:>11,}{s[3] / (whole[3] or 1):>9.0%}"
                  f"{sum(s) / (sum(whole) or 1):>9.0%}", file=sys.stderr)


def main():
    p = argparse.ArgumentParser(description="派工帳補數字（只讀）")
    p.add_argument("ledger", type=Path)
    p.add_argument("--kernel", type=Path, default=os.environ.get("AOS_AGENT_SELF"), help="派工者自己的 root")
    p.add_argument("--config", type=Path, action="append", help="CLI 設定夾，可多次；預設 ~/.claude*")
    a = p.parse_args()
    a.config = a.config or sorted(c for c in Path.home().glob(".claude*") if (c / "projects").is_dir())
    lines, broken = [], 0
    for i, raw in enumerate(a.ledger.read_text(encoding="utf-8").splitlines(), 1):
        try:
            o = json.loads(raw)
            why = None if isinstance(o, dict) else "不是一個 JSON 物件"
        except ValueError as e:
            o, why = None, str(e)
        if raw.strip() and why:
            broken += 1
            warn(f"帳本第 {i} 行壞了，原樣留著、沒補：{why}")
        lines.append((i, raw, None if why else o))
    jobs = collections.defaultdict(list)
    for i, _, o in lines:
        if not o:
            continue
        old = o.get("auto") or {}
        key, how = o.get("id"), "id"
        if not key and (g := re.match(r"[\w.-]+", str(o.get("to") or ""), re.A)) and a.kernel \
                and ((a.kernel / "kernel/procs" / g[0]).is_dir() or old.get("id") == g[0]):
            key, how = g[0], "to"
        try:   # 只寫到分鐘的，容許信早一分鐘到
            lo = when(o["at"]) - (0 if re.search(r"T\d\d:\d\d:\d\d", o["at"]) else 60)
        except (KeyError, TypeError, ValueError):
            lo = None
        jobs[key].append((lo, i, o, how, old))
    done, every = {}, {}
    for key, js in jobs.items():
        js.sort(key=lambda j: (j[0] is None, j[0] or 0, j[1]))
        for n, (lo, i, o, how, old) in enumerate(js):
            hi = next((j[0] for j in js[n + 1:] if j[0] is not None), math.inf)
            is_agent = bool(key) and any(True for c in a.config for _ in c.glob(f"projects/*/*/subagents/agent-{key}.jsonl"))
            if lo is None and not (is_agent and len(js) == 1):
                new, calls = {"id": key, "id_from": how, **dict.fromkeys(FIELDS), "why": {"*": "at 沒寫或看不懂，切不出時間窗"}}, {}
            else:   # 子 agent 的第一件從它出生算起
                new, calls = measure(key, how if key else None, -math.inf if is_agent and n == 0 else lo, hi, old, a)
            if new["tokens_out"] is None and old.get("tokens_out") is not None:
                calls = {(i, m): Call((i, m), 0, 0, m, old.get("account"), tuple(v[k] for k in NUM)) for m, v in old["by_model"].items()}
                new = old | {"notes": [f"上次的數字；這次讀不到：{new['why']['*']}"]}
            done[i] = o | {"auto": new}
            every |= calls
    for i, raw, _ in lines:
        print(json.dumps(done[i], ensure_ascii=False) if i in done else raw)
    table(list(every.values()))
    empty = sum(d["auto"]["tokens_out"] is None for d in done.values())
    print(f"\n{len(done)} 行：補好 {len(done) - empty}，對不到 {empty}（原因在 auto.why）；壞行 {broken}", file=sys.stderr)
    return 1 if broken else 0


if __name__ == "__main__":
    sys.exit(main())
