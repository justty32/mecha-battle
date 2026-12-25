# 派工帳：誰做了什麼、花了多少

派工的人寫一行「交給誰、為什麼」，`fill.py` 去補他不會知道的數字：幾輪、多少 token、哪個模型、哪個帳號、多久。累積起來，就是以後自動派工的原料。

## 打這一行

```
python3 fill.py dispatch.jsonl --kernel "$AOS_AGENT_SELF" > filled.jsonl
```

- 補好的帳在 stdout，總表和警告在 stderr。程式只讀，什麼檔都不寫。**不要**直接 `> dispatch.jsonl`，shell 會先把它清空；先寫到別的檔再換過去。
- `--kernel` 是派工者自己的 root，它的 proc 在底下的 `kernel/procs/`。預設就是 `$AOS_AGENT_SELF`。
- `--config` 是 CLI 的設定夾，可以給多次。預設是所有有 `projects/` 的 `~/.claude*`。
- 結束碼：0 沒事，1 有壞行（印出行號，那行原樣留著）。
- 測試：`python3 test_fill.py`。

## 派工時要寫什麼

```json
{"at": "2026-01-02T10:08:05", "id": "mb-alt", "task": "…", "to": "…", "why": "…", "rework": null, "hindsight": null}
```

- **`id` 是唯一的鑰匙**。派給 aos agent 就寫 proc 名；派給 Claude 子 agent 就寫開工時 Agent 工具回的 `agentId`。CLI 的 session 編號也行。
- **`at` 寫到秒，而且先記帳再寄信**。同一個 agent 接好幾件時，靠 `at` 切開：從這行的 `at` 到同一個 `id` 下一行的 `at`，中間開始的輪都算這件。只寫到分鐘的，容許信早一分鐘到。
- 舊帳沒有 `id` 時，`to` 開頭若剛好是 proc 名就拿來用，並標 `id_from: "to"`。

## 欄位

<!-- wf-nav -->
| 欄 | 誰寫 | 意思 |
|---|---|---|
| `at` `id` `task` `to` | 人 | 何時、給誰、什麼事 |
| `why` `rework` `hindsight` | 人 | 為何選它、退回幾次、事後看合不合適。程式不碰 |
| `auto` | 程式 | 以下全部；每次重跑整塊重算 |
| `rounds` / `calls` | 程式 | 被叫醒幾次（含子 agent 回報）／模型回應幾次 |
| `tokens_in` `tokens_cached` `tokens_cache_write` `tokens_out` | 程式 | 新輸入、快取讀、快取寫、輸出。**含它底下所有子 agent** |
| `model` / `by_model` | 程式 | 它自己主要用的模型／連子 agent 一起，各模型的四個數 |
| `account` | 程式 | 帳號，只寫設定夾的名字 |
| `wall_s` / `last_at` | 程式 | 從第一輪開始到最後一次回應的秒數（含中間等待）／最後一次回應的時間 |
| `helpers` / `done` | 程式 | 底下幾個子 agent／只有子 agent 有「做完」的記號 |
| `source` / `check` | 程式 | 數字出自 `session` 或 `usage.jsonl`／兩邊對帳的結果 |
| `why` / `notes` | 程式 | 每個 null 的原因（`*` 是全部）／要留意的事 |

不知道就是 null 加原因，不會是 0。這次讀不到、但帳裡已有舊的 `auto`，就留舊數字並註明。所以拿補過的帳再跑一次是安全的。

總表用回應編號去重：上層和它的子 agent 都記在帳裡，也只算一次。各行直接相加則會重複。

## 為什麼主要讀 CLI 的紀錄檔

- aos 的 `eca/usage.jsonl` **只記不開畫面時的輪**，在畫面上跑的輪一筆都沒有。所以它只用來對帳，紀錄檔不在時才頂替。
- 它裡面的 `modelUsage` 是整個 CLI 行程的**累計**，逐行相加會多算。要用 `model_usage_since_last_result`。
- Agent 工具回報的子 agent `tokens` 是**最後一次呼叫的大小**，不是總花費。實測一個回報 18 萬的，光它自己就讀了 336 萬快取。

## 已知的洞

- 信若併進正在跑的那一輪，花費算在前一件，新的這件可能是 null。
- 同一個 `id` 的最後一件沒有終點：之後的閒聊、回報都算進去。
- 子 agent 算在它出生時的那件；之後再叫它做別的，花費仍算在那件。
- eca 換過 session、proc 又已刪掉，舊 session 就對不到。刪 proc 前先跑一次，`auto.sessions` 會記住編號。
- CLI 會清舊紀錄檔。若只清掉一部分，數字會變小而沒有警告。
- 只會讀 Claude Code；codex 等別的 CLI 給 null。
- 紀錄檔的格式不是公開約定，CLI 改版可能讀不到；`check` 寫「不符」就先懷疑這個。
- 不算錢，也不換算成額度的百分比。
