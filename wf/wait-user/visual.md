# wait-user／visual — 畫面與手感驗收（只列 open）

[WAIT_USER](../WAIT_USER.md)

**怎麼開**：雙擊 `dev\play.cmd` ＝ 3D 畫面（預設）；雙擊 `dev\play2d.cmd` ＝ 2D 除錯視圖；遊戲中按 **F4** 在 2D／3D 間切換（局勢不重開）。2D 的 7 張快照仍可先看 `.local/snapshots/`。

**3D 操作**：左鍵點選／拖曳框選（Shift 追加）、右鍵移動或攻擊；WASD／方向鍵平移、中鍵拖曳抓地面、滾輪縮放（滑鼠下的點不動）；Q／E 旋轉、`[`／`]` 仰角、Home 回預設；F2 輪替四個鏡頭預設（persp55、ortho55、ortho-iso、top）、F3 建築半透明、F1 除錯；B 擺建築（再按換種類、右鍵移除、Esc 離開）；空白暫停、`.` 單步、`-`／`=` 調速、X 停止、R 重開、Ctrl+1–9 實驗開關、1–9 選招。

**z 軸分層場景**：雙擊 `dev\play-space.cmd`（宇宙）或 `dev\play-sea.cmd`（海底）；選單位後按 **PageUp／PageDown** 升／降一層（2D、3D 皆可，HUD 末行 `PGUP/PGDN LAYER`）。不帶旗標的 `dev\play.cmd` 仍是原場景。

出處：原型 verify spec 的玩法項（與視圖無關，2D／3D 皆可）。各項回報後我調整預設或開關。

**小隊場景**：雙擊 `dev\play-squads.cmd`（18 台，含多台小隊與單台小隊）。

**村莊場景（靈能與技能）**：雙擊 `dev\play-village.cmd`，Linux 用 `bash dev/play.sh village`。框選自己的機體，點下方圖示或按 1、2 選招，左鍵點敵機放；Shift＋左鍵＝選中的全放；Esc 或右鍵取消。中路偏南的霜地站滿 3 秒會被凍住，再累計受 40 傷破冰。

## 技能 1 項

- [testing] 村莊打一局：選招與放招順不順手；霜釘、引弧、凍結看不看得懂；敵方放招太多還是太少 → 回報後我調數字或畫面

## 小隊 1 項

- [testing] 小隊目視：點一台＝整隊亮選取環＋外圍隊環；框選兩隊右鍵移動＝各隊成塊、隊間有空隙；暫停中下令照常；HUD 有 `SQ` 行；F4 切 2D 選取保留 → 回報不順處我再調

## 玩法 3 項（沿用 2D 清單）

- [testing] 玩法 1：繞建築的路線自然嗎；B 放建築擋路後會不會重繞
- [testing] 玩法 2：暫停中下令的節奏；比較開關 Ctrl+1 與 Ctrl+9
- [testing] 玩法 3：逐一切換開關 Ctrl+2–8 各玩一局，哪些要留、哪些要改
