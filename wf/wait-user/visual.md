# wait-user／visual — 畫面與手感驗收（只列 open）

[WAIT_USER](../WAIT_USER.md)

**怎麼開**：雙擊 `dev\play.cmd` ＝ 3D 畫面（預設）；雙擊 `dev\play2d.cmd` ＝ 2D 除錯視圖；遊戲中按 **F4** 在 2D／3D 間切換（局勢不重開）。2D 的 7 張快照仍可先看 `.local/snapshots/`。

**3D 操作**：左鍵點選／拖曳框選（Shift 追加）、右鍵移動或攻擊；WASD／方向鍵平移、中鍵拖曳抓地面、滾輪縮放（滑鼠下的點不動）；Q／E 旋轉、`[`／`]` 仰角、Home 回預設；F2 輪替四個鏡頭預設（persp55、ortho55、ortho-iso、top）、F3 建築半透明、F1 除錯；B 擺建築（再按換種類、右鍵移除、Esc 離開）；空白暫停、`.` 單步、`-`／`=` 調速、X 停止、R 重開、1–9 實驗開關。

出處：[view3d verify spec](../workflows/planning/specs/2026-12-08-view3d-verify.md) 目視 8 項；後三項玩法沿用 [原型 verify spec](../workflows/planning/specs/2026-12-08-prototype-architecture-verify.md)（與視圖無關，2D／3D 皆可）。各項回報後我調整預設或開關。

## 3D 目視 8 項

- [testing] 3D 目視 1：F2 四個鏡頭預設，透視與正交哪個對；預設仰角、距離合不合意
- [testing] 3D 目視 2：機體相對建築的大小感（1 格＝10 公尺）對不對
- [testing] 3D 目視 3：能否一眼分出陣營、三種機體、朝向、被選取者；組件化外形可不可接受
- [testing] 3D 目視 4：點哪裡選哪裡——點選、框選、右鍵落點有沒有偏
- [testing] 3D 目視 5：擺建築時預覽格與實際落點一致、紅綠分明
- [testing] 3D 目視 6：鏡頭平移、縮放、旋轉順不順；會不會轉到看不懂方向
- [testing] 3D 目視 7：血條、曳光、選取圈、目的地標記看不看得清楚
- [testing] 3D 目視 8：F4 切回 2D 再切回來，選取與局勢是否連續；幀率與風扇聲可不可接受

## 玩法 3 項（沿用 2D 清單）

- [testing] 玩法 1：繞建築的路線自然嗎；B 放建築擋路後會不會重繞
- [testing] 玩法 2：暫停中下令的節奏；比較開關 1 與開關 9
- [testing] 玩法 3：逐一切換開關 2–8 各玩一局，哪些要留、哪些要改
