# 題 7b：社群輪子盤點

[主檔](07-existing-wheels.md)

來源：GitHub repo 頁、GitHub API（`pushed_at`）、Godot Asset Library，2026-12-09 查，只讀，沒有下載。**沒有任何一項在 4.7.2 跑過**。純 GDScript addon 通常可以向上相容，但這裡一律算「待驗證」。星數與日期以查詢當下頁面為準。

**跟本專案慣例的共同衝突**：社群 addon 大多用 `class_name` 與 autoload；放 `addons/` 要符合例外條件（見主檔「已定案」）。

## 純 GDScript

| 類 | 名稱 | URL | 授權 | 最後更新 | 標示的 Godot 版本 | 評語 |
|---|---|---|---|---|---|---|
| 鏡頭 | GodotRTSCamera3D | https://github.com/alfredbaudisch/GodotRTSCamera3D | MIT | 資產庫 2025-01-29 | 4.2 | 功能最全（拖曳、縮放、環繞、邊緣捲動），但是 Camera3D 節點式 |
| 鏡頭 | 3D-RTS-Camera | https://github.com/EmilHakala/3D-RTS-Camera | MIT | 2025-10-11 | 4.3（取自搜尋摘要）| 小巧 |
| 選取 | godot-rts-entity-controller | https://github.com/philipbeaucamp/godot-rts-entity-controller | MIT | 2026-02-16 | 4.4 | 用元件組選取、移動、攻擊；3D 框選靠碰撞形狀 |
| 選取 | RTS Advanced Lite | https://godotengine.org/asset-library/asset/5562 | MIT | 頁面 2026-10-25 | 4.7 | 唯一標 4.7 的一項；地面走 8 向格 A*，模型跟我們不同；作者與品質不確定 |
| steering | godot-steering-ai-framework（GDQuest）| https://github.com/GDQuest/godot-steering-ai-framework | MIT | 2024-09-13 | Godot 4 支援情況不確定 | 純資料的 steering 代理，2D 與 3D 都有，**最貼合 sim 純資料規矩**；沒有編隊 |
| flow field | Godot-4-VectorFieldNavigation | https://github.com/D2klaas/Godot-4-VectorFieldNavigation | MIT | 2024-05-06 | 4.x | 唯一找到的 GDScript flow field；舊、小眾 |
| 行為樹 | Beehave | https://github.com/bitbrain/beehave | MIT | 2026-09-20（v2.9.3 發布於 2026-08-18）| README 寫 4.5 以上要用 2.10 以上，但最新 release 是 2.9.3，兩者對不上 | 節點式，只能放在場景樹裡 |
| 狀態圖 | godot-statecharts | https://github.com/derkork/godot-statecharts | MIT | 2026-06-26 | 4（細版本不確定）| 節點式 |
| 迷霧 | godot-open-rts 內建 | 見下方參考專案 | MIT | — | — | README 自述「basic」，實作沒讀到；**沒找到獨立的 3D 迷霧 addon** |
| 小地圖 | DynamicMinimap | https://github.com/SkooGamer/DynamicMinimap | 不確定（搜尋摘要說 MIT，API 回 NOASSERTION）| 2026-04-09 | 4.6 | 圓形跟隨式，不是 RTS 全圖小地圖 |
| 除錯繪圖 | godot-debug-draw（hardalex）| https://github.com/hardalex/godot-debug-draw | MIT | 2026-08-10 | 4.x | 純 GDScript、用 MultiMesh；是否用 autoload 不確定 |
| 參考專案 | godot-open-rts | https://github.com/lampe-games/godot-open-rts | MIT | 2025-01-07 | 4.3 | 最完整的開源 3D RTS，約 1.1k 星；拿來讀，不拿來搬 |
| 參考專案 | rts-framework | https://github.com/rluders/rts-framework | MIT | 2025-05-13 | 4 | 模組化的選取與命令管理 |
| 教學 | kidscancode 多單位選取 | https://kidscancode.org/godot_recipes/4.x/input/multi_unit_select/ | 不確定 | — | 4.x | 2D 教學，思路是把單位投影到螢幕後比對框選矩形 |

**沒找到的**：純 GDScript 的編隊庫、3D 迷霧、RTS 全圖小地圖、GDScript 的固定點數學或 lockstep 庫。

## 需要 C#／GDExtension／原生（不採用，使用者定案）

| 名稱 | URL | 授權 | 最後更新 | 版本 | 語言 | 評語 |
|---|---|---|---|---|---|---|
| LimboAI | https://github.com/limbonaut/limboai | MIT | 2026-11-29（v1.8.1 發布於 2026-08-20）| GDExtension 版需 4.6 以上；module 版要自己編譯引擎（4.7.2）| C++ | 行為樹加狀態機，最強、維護積極；GDExtension 版能不能在 4.7.2 跑沒驗證 |
| Debug Draw 3D | https://github.com/DmitriySalnikov/godot_debug_draw_3d | 不確定（API 回「Other」）| 2026-04-04（1.7.3）| 4.4.1 以上 | C++ GDExtension | 最強的除錯繪圖；原生二進位檔可能超過 repo 的 1 MB 上限（沒驗證）|
| Klotho | https://github.com/xpTURN/Klotho | Apache-2.0 | 2026-12-08 | Godot .NET | C# | 決定性 lockstep、固定點數學、ECS；我們沒有 mono 版 |
| godot-tilemap-flowfields | https://github.com/arnemileswinter/godot-tilemap-flowfields | 不確定 | 不確定 | 4 | Rust | 2D tilemap 的 flow field |
| gdmapf | https://github.com/nathanfranke/gdmapf | 不確定 | 不確定 | 4 | GDExtension | 多代理路徑規劃 |

## 參考專案的實際做法（godot-open-rts）

- 單位的移動腳本直接繼承 `NavigationAgent3D`，每個物理幀把期望速度交給 `set_velocity`，再用 `velocity_computed` 回傳的 safe_velocity 改 transform，不走剛體。也就是**內建 navmesh 加 RVO 避讓**。
- 它自己補了防卡死：看 10 幀的位移，進度低於預期 30% 就強制側移 15 次；朝向用 10 個樣本做低通濾波。
- 這代表**內建避讓在單位密集時仍要自己補防卡**；我們 `movement.gd` 現有的卡住重算、靠右繞行做的是同一件事。
- 出處：https://raw.githubusercontent.com/lampe-games/godot-open-rts/main/source/match/units/traits/Movement.gd
