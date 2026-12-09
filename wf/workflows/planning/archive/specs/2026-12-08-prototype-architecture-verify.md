> 封存 2026-12-09，原因：2D 原型（L0–L3）已完工；現行跨線契約留在 `wf/workflows/planning/plans/2026-12-08-prototype-plan-contracts.md`

# 原型架構：驗證設計（headless 8 條＋使用者目視）

[主檔](2026-12-08-prototype-architecture.md)｜相關：[env](2026-12-08-prototype-architecture-env.md)、[testing](../../testing.md)

使用者要求少寫、少跑測試：自動測試**寫死 8 條**，不加碼。要加第 9 條先問。

## 入口（一支腳本、exit code 回報）

agent 只跑這一個指令（PowerShell，在 repo 根）：

```powershell
pwsh -NoProfile -File dev/verify.ps1
```

`dev/verify.ps1` 做三件事，全部經 `dev/godot.ps1`（重導向 repo 外寫入，見 env）：

1. 正常跑：`--headless --path game --script res://tests/verify.gd`，exit code 必須為 0。
2. 破壞跑：同指令加 `-- --sabotage`，exit code 必須**不為 0**（證明檢查會變紅，對應 testing 的「綠燈不等於有檢查」）。
3. 兩次的輸出存到 `.local/tmp/verify-*.log`；輸出中出現 `SCRIPT ERROR` 或 `Parse Error` 也算失敗（執行期錯誤不一定反映在 exit code）。

最後 `exit 0` 或 `exit 1`。一次只跑一個 Godot 行程，不平行。預估全程 < 20 秒。

`tests/verify.gd`（`extends SceneTree`，在 `_init()` 內執行完就 `quit(失敗條數)`）：依序跑 T1–T8，每條印一行 `PASS Tn 名稱` 或 `FAIL Tn 名稱: 原因`。`--sabotage` 時用 `OS.get_cmdline_user_args()` 讀到旗標，把傳給模擬的設定改壞（移動速度＝0、傷害＝0、掩護倍率＝1），預期 T4、T5、T7 失敗。

這個入口取代逐檔 `--check-only`：T1 會載入每一支腳本，語法錯就失敗，只需啟動一次 Godot。

## 8 條自動測試（寫死）

**T1 腳本可載入**（`verify.gd`）：清單中每個 `.gd` 用 `load()` 載入都不為 null。清單寫在 `verify.gd` 的常數陣列，新增檔時要補。

**T2 投影與排序**（`cases_view.gd`）：四個投影預設下，世界→螢幕→世界往返誤差 < 0.001；建築南側的單位排序在建築之後、北側的在之前；對某單位螢幕位置做點選命中該單位。

**T3 格與佔格**（`cases_sim.gd`）：放一棟 2×2 建築後那四格為 solid；重疊位置與壓到單位的位置 `can_place` 為 false；移除後恢復；`cell_of` 與格中心互相一致。

**T4 繞路抵達**：一道牆擋在起點與終點之間，下 MOVE 後 600 tick 內抵達（距終點 < 0.3 格），且每個 tick 單位的圓都沒壓進實心格。

**T5 避讓**：6 台同時 MOVE 到同一點，600 tick 內全部轉為待命，任兩台重疊量 < 0.05 格；另兩台面對面互換位置，600 tick 內都抵達（不互卡）。

**T6 時鐘與暫停下令**：暫停時 `advance` 回傳 0 且 `digest` 不變；暫停中 `submit` 的 MOVE 在解除暫停後生效（單位位置改變）；單步恰好前進 1 tick；`speed=2` 時同樣的幀時間產生約兩倍 tick。

**T7 戰鬥**：兩台敵對單位在射程內，若干 tick 後 HP 下降、最終一方陣亡並從 `units` 移除；同配置下目標在掩體後受到的總傷害較少；中間隔一棟阻擋物時雙方 HP 不變。

**T8 整局決定性**：用預設場景與敵方 AI 跑 1800 tick 兩次，兩次 `digest` 相同；過程中所有單位座標是有限值且在地圖內。

不測的東西（刻意）：`_draw` 的畫面、輸入事件處理、HUD、AI 好不好、數值合不合理。

## 可選的 agent 冒煙（不算在 8 條內，待細化段驗證後決定要不要納入）

`--headless --path game --quit-after 120`：無視窗跑主場景 120 幀，檢查輸出沒有 `SCRIPT ERROR`。用途是抓 `main.gd` 與 view 節點在 `_ready`／`_process` 的執行期錯誤。**待驗證**：`--quit-after` 實際行為、headless 下 `_draw` 是否會被呼叫。驗證不過就捨棄，改由使用者目視時回報。

## 使用者目視驗收（agent 不能代跑；完成實作後各在 WAIT_USER 留一行）

使用者雙擊 `dev/play.cmd` 開遊戲視窗。agent 不開視窗（守 resources 的螢幕規則：使用者在就連鎖都不拿）。

**呈現形式**

1. 用 F2 輪替四個投影預設：哪一個像你說的「正方格斜俯視／45 度」？方格、建築高度、機甲的比例看起來對不對？
2. 單位走到建築北側時被擋住的樣子、貼著建築走時前後順序有沒有錯亂。
3. 佔位外形下，能不能一眼分出陣營、三種機體、朝向、被選取的單位。

**操作與手感**

4. 點選、框選、右鍵移動／攻擊的反應；多台一起移動會不會擠成一團或亂抖。
5. 單位繞過建築的路線自然嗎；放一棟建築擋路後會不會重新繞路。
6. 鏡頭平移與縮放順不順。

**玩法**

7. 暫停中下令再繼續的節奏；切換開關 1（暫停中不可下令）與開關 9（接敵自動暫停）後比較喜歡哪種。
8. 逐一切換其餘開關（移動中開火、追擊、掩護、擋火線、壓制、佔點勝利、敵方行為）各玩一局：哪些要留、哪些要改。

## 落到工作流文件（L3 收尾時做，不在本段）

`testing.md` 驗證表的「快速驗證」「完整驗證」都填 `pwsh -NoProfile -File dev/verify.ps1`；「畫面／手感目視驗收」填上面 8 項的連結；`dev-env.md` 的「跑起來」填 `dev/play.cmd`。
