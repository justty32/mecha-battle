# testing — 跑測試 / 驗證

[WORKFLOWS](../WORKFLOWS.md)｜[INDEX](../INDEX.md)

改完怎麼確認沒壞：有哪些驗證、各自的指令、哪些 agent 自己跑得了、哪些得交給使用者。

**何時用**：改完程式要驗、使用者說「跑測試」、重構前要記基準。
**何時不用**：環境還沒裝好、不知道指令哪來 → [dev-env](dev-env.md)；驗證紅了要查成因 → [investigation](investigation.md)。

## Done when

- 下表標「改完必跑」的列指令回傳 0。
- 「誰跑」是使用者的列，已在 [WAIT_USER](../WAIT_USER.md) 各留一行（寫明跑什麼、什麼算過）。

## 驗證表

<!-- wf-nav -->
| 驗證 | 指令 | 誰跑 |
|------|------|------|
| 快速驗證（改完必跑）| `pwsh -NoProfile -File dev/verify.ps1 -Scope sim`（或 `-Scope view`／`view3d`）| agent |
| 完整驗證（commit 前）| `pwsh -NoProfile -File dev/verify.ps1`（T1–T30＋破壞跑，末行 `VERIFY OK`）| agent |
| headless 冒煙（動 main／view3d 後）| 見表下 | agent |
| 基準軌跡（動 sim 後）| 見表下 | agent |
| lint / 硬規則 | `Get-ChildItem game/sim/*.gd, game/app/sim_clock.gd \| Select-String -CaseSensitive -Pattern '\b(Node\w*\|Input\w*\|DisplayServer\|Engine\|get_tree\|get_node\|rand\w*\|shuffle\|pick_random\|class_name)\b\|Time\.\|OS\.\|res://(view\|view3d\|app\|tests\|tools)/'` 無輸出 | agent |
| 硬規則（Linux，改完必跑）| `bash dev/check.sh static`（不需 Godot、不到 1 秒；`dev/verify.sh` 已含）| agent |
| 呈現快照 | `pwsh -NoProfile -File dev/snapshot.ps1 -Source sim`，產出 `.local/snapshots/` 7 張 PNG，agent 看圖 | agent |
| 畫面／手感目視驗收（開遊戲視窗看）| 雙擊 `dev\play.cmd`（3D）／`dev\play2d.cmd`（2D），清單見 [wait-user/visual](../wait-user/visual.md) | 使用者 → [WAIT_USER](../WAIT_USER.md) |

- **headless 冒煙**：`pwsh -NoProfile -File dev/godot.ps1 --headless --path game -- --smoke-frames=120`，另各跑一次加 `--smoke-toggle`、`--view=2d`、`--scenario=space`、`--scenario=sea --view=2d`（後兩次行尾須有 `scenario=<值> layers=2`）；要印 `SMOKE OK`、log 無 `SCRIPT ERROR`／`ERROR:`。PowerShell 內呼叫要自己加逾時（卡住被殺會留 `.local/locks/godot.lock`）。
- **基準軌跡**（單層行為不變）：`pwsh -NoProfile -File dev/godot.ps1 --headless --path game --script res://tools/trace.gd -- --out <repo 絕對路徑>/.local/tmp/<線>/trace.txt`，末行 `TRACE OK ticks=1800`；與 `.local/tmp/Z0/trace-before.txt` 用 `(Get-FileHash A).Hash -eq (Get-FileHash B).Hash` 比須 `True`；基準不得重錄。
- **3D 截圖**：`dev/snapshot3d.ps1 -Method window|movie|wsl` 需使用者授權開視窗，授權前印 `NOT AUTHORIZED` exit 2；`-Method wire` 未做（exit 3）。T9–T12＝3D 座標鏡頭、點選、機體網格、場景對帳。

小隊場景冒煙：上面冒煙另加 `--scenario=squads` 與 `--scenario=squads --view=2d` 各一次，須 `units=18`、行尾 `scenario=squads layers=1`。村莊（靈能與技能）同樣用 `--scenario=village` 兩次，須 `units=30`。

沒有 `trace-before.txt` 的機器改比 SHA256：`13d127dcafcd48bc5a85bdac6e5356ff8ebe7a3b19d67fbf1adbd45e906f2203`（Windows 4.7.2 與 Linux 4.8 跑出來相同）。

Linux 自動把關：`bash dev/check.sh static` 查行數、sim 純度、只用 `preload`、InputMap、sim 不碰 autoload／addons、`game/` 無素材；`bash dev/check.sh trace` 跑基準軌跡並比 SHA256，加 `--perturb` 必須變紅。每個失敗一行 `CHECK FAIL <規則> <檔>:<行> <怎麼辦>`。`bash dev/verify.sh` 每次都含 static，`all`／`sim` 另含 trace；正常跑、破壞跑、軌跡三段同時跑，約 10 秒。要和別人同時跑 Godot 就設 `GODOT_LANE=<名>`（自己的鎖與使用者資料）。純度樣式與 SHA256 以本檔為準，腳本直接讀這裡，兩者各只能出現一次。`game/tests/`、`game/tools/` 可用 `load()`。Windows 的 `dev/verify.ps1` 還沒有這些檢查，照上表手動跑。

Linux 這台：上面的 `dev/verify.ps1`、`dev/snapshot.ps1`、`dev/godot.ps1` 換成 `bash dev/verify.sh [sim|view|view3d]`、`bash dev/snapshot.sh sim`、`bash dev/godot.sh`，其餘引數與判準相同；硬規則指令用 `grep -nE`。對照表見 [dev-env](dev-env.md)。

「誰跑」只有兩種值：**agent**（本機跑得動）、**使用者 → WAIT_USER**（要實機、外部服務、帳號、付費、目視）。判不準就當後者。

## 測試分類

本專案是 Godot 遊戲：agent 可跑的子集＝不開視窗的自動測試（Godot 命令列 headless 執行，框架＝自寫的 `game/tests/verify.gd`）；要開遊戲視窗看畫面、手感的歸 `external`，交使用者並記 [WAIT_USER](../WAIT_USER.md)。開遊戲視窗還要守 [resources](resources.md) 的螢幕規則。

- `fast`：本專案自己的 unit／source gate；每次小改都跑。
- `contract`：跨元件的真實 CLI／process 邊界；改 producer、consumer 或協定時跑。
- `full`：README 指定的完整離線 suite；commit 前或大改後跑。
- `external`：需要實機、外部服務、素材、帳號或人工感官驗收；agent 代跑不了的記到 [WAIT_USER](../WAIT_USER.md)。

## 綠燈不等於有檢查

**一道檢查通過，可能是因為它根本沒在檢查。** 這不是假設：曾在一天內抓到四個恆真檢查——結構稽核、「鎖已釋放」的檢查指向已刪目錄、連結檢查器走到子 repo 指標就停、自製字元偵測。

**規則：新增或修改一道檢查時，要證明它能變紅。** 先餵一個**應該被擋**的輸入，確認 exit ≠ 0；再餵正確的輸入，確認 exit = 0。**沒做過這個雙向驗證的綠燈不算證據。**

兩個推論：檢查器的**涵蓋範圍要跟著結構走**——拆出子 repo、搬走目錄之後，回頭確認檢查器還看得到那些地方（見 [refactor/moving-things.md](refactor/moving-things.md)）；**靜態全過不等於畫面上是對的**，方框、亂碼、截斷、手感只有人眼看得出來，這類記到 [WAIT_USER](../WAIT_USER.md)，不要自己宣稱通過。

## 交接

- 綠燈後回 [feature-dev](feature-dev/README.md) 接完剩下的步驟（code map → 文檔 → commit）。
- 同一個紅燈第二次撞到 → [common/gotchas](common/gotchas.md)。
