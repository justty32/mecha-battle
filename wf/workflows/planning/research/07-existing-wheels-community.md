# 題 7b：社群輪子盤點

[主檔](07-existing-wheels.md)

來源：GitHub repo 頁、GitHub API（`pushed_at`）、Godot Asset Library，2026-12-09 查，只讀，沒有下載。**沒有任何一項在 4.7.2 跑過**。純 GDScript addon 通常可以向上相容，但這裡一律算「待驗證」。星數與日期以查詢當下頁面為準。

**跟本專案慣例的共同衝突**：社群 addon 大多用 `class_name` 與 autoload；放 `addons/` 要符合例外條件（見主檔「已定案」）。

## 純 GDScript

已抽到 [07-existing-wheels-community.json](07-existing-wheels-community.json)（14 列）。

欄位說明：

- `category`：類。
- `name`：名稱。
- `url`：URL。
- `license`：授權。
- `updated`：最後更新。
- `godot_version`：標示的 Godot 版本。
- `comment`：評語。

**沒找到的**：純 GDScript 的編隊庫、3D 迷霧、RTS 全圖小地圖、GDScript 的固定點數學或 lockstep 庫。

## 需要 C#／GDExtension／原生（不採用，使用者定案）

已抽到 [07-existing-wheels-community-native.json](07-existing-wheels-community-native.json)（5 列）。

欄位說明：

- `name`：名稱。
- `url`：URL。
- `license`：授權。
- `updated`：最後更新。
- `version`：版本。
- `language`：語言。
- `comment`：評語。

## 參考專案的實際做法（godot-open-rts）

- 單位的移動腳本直接繼承 `NavigationAgent3D`，每個物理幀把期望速度交給 `set_velocity`，再用 `velocity_computed` 回傳的 safe_velocity 改 transform，不走剛體。也就是**內建 navmesh 加 RVO 避讓**。
- 它自己補了防卡死：看 10 幀的位移，進度低於預期 30% 就強制側移 15 次；朝向用 10 個樣本做低通濾波。
- 這代表**內建避讓在單位密集時仍要自己補防卡**；我們 `movement.gd` 現有的卡住重算、靠右繞行做的是同一件事。
- 出處：https://raw.githubusercontent.com/lampe-games/godot-open-rts/main/source/match/units/traits/Movement.gd
