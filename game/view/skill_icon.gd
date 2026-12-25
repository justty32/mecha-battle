extends RefCounted
## 技能圖示：在 item 的 draw 時機裡用程式畫，不用圖檔。形狀查 data/skill_icons.gd，顏色查道途的元素。空殼，由資料線寫。


## skill＝cfg.skills 的一列；ready＝現在放得出來（否則畫暗）。
static func paint(item: CanvasItem, rect: Rect2, _skill_id: String, _skill: Dictionary, ready: bool) -> void:
	item.draw_rect(rect, Color.WHITE if ready else Color.DIM_GRAY, false, 1.0)
