extends RefCounted
## L0：SVG text 不進 PNG。這裡用每字至多七條線段的單線字。
## glyph 端點以九宮格字母編碼：abc / def / ghi，字型大小由 text 圖元給。

const GLYPHS = {
	"A": "ga ac ci df", "B": "ag ac cf fd fi ig",
	"C": "ca ag gi", "D": "ag ab bf fi ig", "E": "ca ag gi de",
	"F": "ca ag de", "G": "ca ag gi if ef", "H": "ag ci df",
	"I": "ac bh gi", "J": "ac ci ig gd", "K": "ag dc di", "L": "ag gi",
	"M": "ga ae ec ci", "N": "ga ai ic", "O": "ac ci ig ga",
	"P": "ga ac cf fd", "Q": "ac ci ig ga ei", "R": "ga ac cf fd ei",
	"S": "ca ad df fi ig", "T": "ac bh", "U": "ag gi ic",
	"V": "ah hc", "W": "ag ge ei ic", "X": "ai cg", "Y": "ae ce eh",
	"Z": "ac cg gi", "0": "ac ci ig ga cg", "1": "ab bh gi",
	"2": "ac cf fd dg gi", "3": "ac ci ig df", "4": "ad df ci",
	"5": "ca ad df fi ig", "6": "ca ag gi if fd", "7": "ac cg",
	"8": "ac ci ig ga df", "9": "ca ad df ci ig",
	"-": "df", "_": "gi", "+": "df bh", "=": "df gi", "/": "cg",
	"[": "ba ag gh", "]": "bc ci ih", "(": "bd dh", ")": "bf fh",
	".": "hi", ":": "de gh", "#": "ag ci df gi", "?": "ac cf fe eh hi",
	",": "he", " ": "",
}


static func to_svg(prims: Array, size: Vector2i) -> String:
	var parts: PackedStringArray = []
	parts.append('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">' % [size.x, size.y, size.x, size.y])
	parts.append('<rect width="100%%" height="100%%" fill="%s"/>' % Color.DARK_SLATE_GRAY.to_html(false).insert(0, "#"))
	for p in prims:
		match p.t:
			"poly":
				var coords: PackedStringArray = []
				for point in p.pts:
					coords.append("%s,%s" % [_num(point.x), _num(point.y)])
				parts.append('<polygon points="%s" %s/>' % [" ".join(coords), _style(p.fill, p.stroke, p.width)])
			"line":
				parts.append(_line(p.a, p.b, p.color, p.width))
			"circle":
				parts.append('<circle cx="%s" cy="%s" r="%s" %s/>' % [_num(p.c.x), _num(p.c.y), _num(p.r), _style(p.fill, p.stroke, p.width)])
			"text":
				parts.append(_text(p))
	parts.append("</svg>")
	return "\n".join(parts)


static func _num(value: float) -> String:
	return str(value)


static func _style(fill: Color, stroke: Color, width: float) -> String:
	return 'fill="#%s" fill-opacity="%s" stroke="#%s" stroke-opacity="%s" stroke-width="%s" stroke-linejoin="round"' % [
		fill.to_html(false), _num(fill.a), stroke.to_html(false), _num(stroke.a), _num(width)]


static func _line(a: Vector2, b: Vector2, color: Color, width: float) -> String:
	return '<line x1="%s" y1="%s" x2="%s" y2="%s" stroke="#%s" stroke-opacity="%s" stroke-width="%s" stroke-linecap="round"/>' % [
		_num(a.x), _num(a.y), _num(b.x), _num(b.y), color.to_html(false), _num(color.a), _num(width)]


static func _point(key: String) -> Vector2:
	match key:
		"a": return Vector2(0.0, 0.0)
		"b": return Vector2(0.5, 0.0)
		"c": return Vector2(1.0, 0.0)
		"d": return Vector2(0.0, 0.5)
		"e": return Vector2(0.5, 0.5)
		"f": return Vector2(1.0, 0.5)
		"g": return Vector2(0.0, 1.0)
		"h": return Vector2(0.5, 1.0)
		_: return Vector2(1.0, 1.0)


static func _text(p: Dictionary) -> String:
	var out: PackedStringArray = []
	var cursor: Vector2 = p.pos - Vector2(0.0, p.size)
	var glyph_size: Vector2 = Vector2(0.5, 1.0 - 0.5 * 0.5) * p.size
	var advance: float = p.size * (0.5 + 0.5 * 0.5)
	# title 保留原始文字，PNG 則由線段顯示相同的 ASCII HUD。
	out.append("<g><title>%s</title>" % String(p.text).xml_escape())
	for character in String(p.text).to_upper():
		var glyph: String = GLYPHS.get(character, GLYPHS["?"])
		for segment in glyph.split(" ", false):
			out.append(_line(cursor + _point(segment.substr(0, 1)) * glyph_size,
				cursor + _point(segment.substr(1, 1)) * glyph_size, p.color, maxf(1.0, p.size / (p.size + p.size))))
		cursor.x += advance
	out.append("</g>")
	return "".join(out)
