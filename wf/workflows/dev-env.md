# dev-env — 開發環境、指令、外部工具

[WORKFLOWS](../WORKFLOWS.md)｜[INDEX](../INDEX.md)

這台機器上要能開發需要什麼、怎麼裝、跑什麼指令；外部工具設定與 env var 也收在這裡。

**何時用**：fresh clone、換機器、裝不起來、忘了指令、要加一個外部工具或環境變數。
**何時不用**：驗證 / 測試怎麼跑 → [testing](testing.md)；程式碼慣例 → [common/conventions](common/conventions.md)。

## Done when

- 照「流程（fresh clone 後）」走完，冒煙指令（待定（技術選型後補））回傳 0。
- 下面三張表沒有空欄；要使用者親自做的（帳號、授權、金鑰）在 [WAIT_USER](../WAIT_USER.md) 各佔一行。

## 流程（fresh clone 後）

1. 待定（技術選型後補）：專案尚未建立 Godot 專案、尚未進版控，流程定了再寫。

## 指令表

| 做什麼 | 指令 | 備註 |
|--------|------|------|
| 安裝依賴 | 待定（技術選型後補） | |
| build / 匯出 | 待定（技術選型後補） | |
| 跑起來 | 待定（技術選型後補） | 專案根有 `Godot_v4.7.2-stable_win64_console.exe`；`project.godot` 建立後補實際指令 |
| lint / format | 待定（技術選型後補） | |

驗證與測試指令不列這裡——連同「誰跑」一起在 [testing](testing.md)。

## 跨機 / 離線差異

| 環境 | 能跑 | 跑不了的 → 怎麼辦 |
|------|------|------------------|
| 本機（Windows 11）| 全部 | — |
| 其他開發機／CI | 待定（尚未確認有無）| 確認後補；跑不了的記 WAIT_USER |

## 外部工具與 env var

| 名稱 | 用途 | 怎麼取得 / 設定 |
|------|------|----------------|
| Godot | 遊戲引擎 | 專案根已有 `Godot_v4.7.2-stable_win64.exe`（編輯器）與 `_console.exe`（命令列）；正式採用版本待定 |
| env var | — | 目前無 |

需要帳號、付費、授權才能取得的：守鐵律 2（授權來源），並在 [WAIT_USER](../WAIT_USER.md) 記一行。

## 交接

- 環境就緒要開工 → [feature-dev](feature-dev/README.md)；先確認驗證跑得動 → [testing](testing.md)。
- 同一個裝機坑第二次撞到 → [common/gotchas](common/gotchas.md)。
