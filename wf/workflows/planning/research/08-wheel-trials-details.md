# 題 8 附檔：試作數字、坑、重現

[08 主檔](08-wheel-trials.md)

## 試作 1：AStar3D（64×64×8，26 鄰接、不切角）

- **規模**：free 28320 點、實心 4448、連線 305826。
- **建圖**：1093–1169 ms；靜態記憶體 +60.1 MB；整張重建 1166–1261 ms。
- **查詢**：200 組平均 827–882 µs、最大約 5 ms，0 組無路徑。
- **改障礙**：關 120 點耗時 0.016 ms，還原 0.014 ms；還原後 hash 與改前相同。
- **品質**：原始路徑長／直線 1.0885，平均 31.2 點；拉直後 1.0264、3.45 點；拉直 200 條共 249 ms。
- **決定性**：`paths_hash` 兩次行程相同，同行程全新重建也相同；`root_child_count=0`。
- 拉直的「視線」語意與圖一致：點狀機體、不切角。

## 試作 2：NavigationServer2D 尋路 vs `pathfinder.gd`

- **設定**：正式場景 48×32；三種半徑各烘一張 navmesh、各建一張 map（cell_size 0.05）；200 組固定起終點，半徑輪流用。
- **耗時**：nav 7.7–13.0 µs，own 581–663 µs。
- **長度比 nav/own**：平均 1.0083、中位 1.000、p95 1.079、最大 1.222、最小 0.945。
- **合法性**：nav 路徑用 `segment_clear(r×0.98)` 檢查，0 段穿牆。
- **決定性**：`nav_hash` 三次行程相同（含單執行緒那次），同行程重建、重查也相同。
- **延遲**（physics frame）：
  - 預設設定：`iteration_id>0` 在第 2 frame，非空路徑要到第 4 frame（重建後 6–7），改地圖要第 4 frame 才反映；
  - 關 async：三項都是第 1 frame；
  - `map_force_update`：同一 frame 內仍查不到。

## 試作 3：RVO vs `movement.gd`

- **情境**：20 單位兩隊對穿，分 open 與 narrow 兩種；narrow 是 x=24 一整欄牆，只留 3 格缺口。
- **執行**：`--fixed-fps 30`，每 tick 正好 1 個 physics frame。
- **RVO 參數**（寫死）：neighbor 4.0、max 10、horizon 1.0／0.5；牆用靜態 obstacle 表示；路徑取自同一個 pathfinder，只算一次。
- **自寫版**：6 跑全同。open 第 389 tick 全到；narrow 第 684 tick 全到，卡住 53 次、15 單位、1705 unit-tick，0 放棄。
- **RVO 預設設定**（3 行程 × 2 跑）：每個行程內兩跑都不同。narrow 的全到 tick 落在 531–784，6 跑中有 2 跑只到 18、19/20；卡住 12–30 次，96–3623 unit-tick。
- **RVO 單執行緒**（2 行程 × 2 跑）：4 跑全同。open 第 382 tick 全到；narrow 只到 19/20，卡住 19 次、9 單位、1978 unit-tick。
- **callback**：都在設速度的同一個 physics frame 送達，0 漏收。

## 踩到的坑（做 X 時要 Y）

多執行緒相關設定（4.7.2 實際列出）；avoidance 的設定只在啟動時讀，要改就在專案根放 `override.cfg`：

- `navigation/world/map_use_async_iterations`
- `navigation/world/region_use_async_iterations`
- `navigation/avoidance/thread_model/avoidance_use_multiple_threads`
- `navigation/avoidance/thread_model/avoidance_use_high_priority_threads`
- `navigation/baking/thread_model/baking_use_multiple_threads`
- `navigation/pathfinding/max_threads`（預設 4）

其他：

- headless 下 NavigationServer2D 是真的在跑（`GodotNavigationServer2D`），要推進就 `await physics_frame`。
- `map_set_use_async_iterations(false)` 設完後，同一 frame 讀 getter 仍回 true，但延遲確實變成 1 frame。
- 判斷「可以查了」要看實際拿到非空路徑，不能只看 `iteration_id>0`。
- `Performance.TIME_NAVIGATION_PROCESS` 讀值不穩（常為 0 或跳動），只當參考。
- headless 要每 tick 正好 1 個 physics frame 時，用 `--fixed-fps 30` 搭配 `physics_ticks_per_second=30`。
- `dev/godot.ps1` 的 `--path` 可以指到 repo 內的別的專案；PowerShell 呼叫時用 `Start-Process -ArgumentList` 傳陣列並自加逾時，就不會發生參數黏成一個字串、留下殘鎖的問題。

## 重現（repo 根，試作目錄不進 git）

```
pwsh -NoProfile -File .local/tmp/trials/run.ps1 -Script t1_astar3d -Tag runX
pwsh -NoProfile -File .local/tmp/trials/run.ps1 -Script t2_navpath -Tag runX
pwsh -NoProfile -File .local/tmp/trials/run.ps1 -Script t3_rvo -Tag runX -TimeoutSec 500 -Extra "--fixed-fps 30"
```

- 單執行緒變體：先把 `override-st.cfg` 複製成 `proj/override.cfg`，跑完再 mv 到 `trash/`。
- 輸出在 `.local/tmp/trials/results/<腳本>-<tag>.log`，每個量測值一行 `RESULT key=value`。
