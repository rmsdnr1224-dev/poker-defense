extends RefCounted
## 카드와 전투 HUD 전용. 작은 원본을 정수 배율로 확대하고 한 판 동안 재사용한다.
const PIXEL := preload("res://fonts/FourKingsPixel.ttf")
const WOOD := Color("593629")
const BRASS := Color("cb9049")
const DARK := Color("20171b")
const PAPER := Color("ffefcf")
const GOLD := Color("ffc34b")
const RANK := {
	"2":[14,17,1,2,4,8,31], "3":[30,1,1,14,1,1,30], "4":[2,6,10,18,31,2,2],
	"5":[31,16,16,30,1,1,30], "6":[14,16,16,30,17,17,14], "7":[31,1,2,4,8,8,8],
	"8":[14,17,17,14,17,17,14], "9":[14,17,17,15,1,1,14],
	"10":[270,785,273,273,273,273,910], "J":[15,2,2,2,2,18,12],
	"Q":[14,17,17,17,21,18,13], "K":[17,18,20,24,20,18,17], "A":[14,17,17,31,17,17,17],
}
# 문양의 절반을 한 줄씩 기록한다. 가운데 축에서 잰 바깥·안쪽 반경.
const SUIT := {
	"♠":[0,0,0,1,2,3,4,5,6,7,8,9,10,10,10,9,8,7,2,2,3,5,0,0],
	"♣":[0,0,0,3,4,5,5,5,5,4,3,8,10,11,11,11,10,9,2,2,3,5,0,0],
	"♥":[0,0,0,8,10,11,11,11,11,11,10,10,9,8,7,6,5,4,3,2,1,0,0,0],
	"♦":[0,0,0,1,2,3,4,5,6,7,8,9,10,9,8,7,6,5,4,3,2,1,0,0],
}
const GAP := {"♥":{3:3,4:2,5:1}, "♣":{11:4,12:2,16:2,17:4}, "♠":{16:2,17:4}}
var marks := {}
var frames := {}

func mark(symbol: String) -> Texture2D:
	if marks.has(symbol):
		return marks[symbol]
	var suit := SUIT.has(symbol)
	var width := 24 if suit else (10 if symbol == "10" else 5)
	var img := Image.create(width, 24 if suit else 7, false, Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in width:
			if suit:
				var dx := maxi(x - 12, 11 - x)
				var stem := symbol in ["♣", "♠"] and y >= 8 and y <= 19 and dx < 2
				if not stem and (dx < GAP.get(symbol, {}).get(y, 0) or dx >= SUIT[symbol][y]):
					continue
			elif not (RANK[symbol][y] & (1 << (width - x - 1))):
				continue
			img.set_pixel(x, y, Color.WHITE)
	var scale := 3 if suit else 6
	img.resize(width * (scale if suit else 7), img.get_height() * scale, Image.INTERPOLATE_NEAREST)
	marks[symbol] = ImageTexture.create_from_image(img)
	return marks[symbol]

func frame(fill: Color, rim: Color, pad := Vector2.ZERO, card := false, top_inset := 0) -> StyleBoxTexture:
	var key := [fill, rim, pad, card, top_inset]
	if frames.has(key):
		return frames[key]
	var img := Image.create(15, 15, false, Image.FORMAT_RGBA8)
	for y in 15:
		for x in 15:
			var u := mini(x, 14-x)
			var v := mini(y, 14-y)
			var depth := mini(mini(u,v), u+v-2)
			if depth < 0:
				continue
			var top := y < 7 and v <= u
			var col := fill
			match depth:
				0: col = rim.darkened(0.35) if card else DARK
				1: col = rim.lightened(0.24) if top else rim
				2: col = rim if card else fill.darkened(0.45)
				3: col = fill.lightened(0.17) if top else fill.darkened(0.13)
			if not card and u == 3 and v == 3:
				col = rim.lightened(0.5)
			img.set_pixel(x, y, col)
	img.resize(45, 45, Image.INTERPOLATE_NEAREST)
	var box := StyleBoxTexture.new()
	box.texture = ImageTexture.create_from_image(img)
	for side in 4:
		box.set_texture_margin(side, 15)
		box.set_content_margin(side, pad.x if side % 2 == 0 else pad.y)
	box.content_margin_top = pad.y + top_inset
	frames[key] = box
	return box

func button(b: Button, fill: Color, rim := BRASS) -> void:
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# 기본 한글 글꼴의 아래 여백을 보정해 글자의 가운데가 버튼 중앙에 오도록 한다.
	var inset := 0 if b.get_theme_font("font") == PIXEL or b.text == "−" else roundi(b.get_theme_font_size("font_size") * 0.38)
	b.add_theme_stylebox_override("normal", frame(fill, rim, Vector2.ZERO, false, inset))
	b.add_theme_stylebox_override("pressed", frame(fill.darkened(0.28), rim.darkened(0.15), Vector2.ZERO, false, inset))
	b.add_theme_stylebox_override("hover", frame(fill.lightened(0.08), rim.lightened(0.1), Vector2.ZERO, false, inset))
	b.add_theme_stylebox_override("disabled", frame(Color("28222a"), Color("504047"), Vector2.ZERO, false, inset))
	b.add_theme_color_override("font_outline_color", DARK)
	b.add_theme_constant_override("outline_size", 4)

func dress(node: Node) -> void:
	if node is Button:
		var bg: Color = node.get_theme_stylebox("normal").bg_color
		match bg.to_html(false):
			"1c6b45", "1e3b33": button(node, Color("205741"), Color("76b88a"))
			"1b3566": button(node, Color("293f65"), Color("7093be"))
			"7e1f12": button(node, Color("972f1d"), GOLD)
			_: button(node, WOOD)
		return
	for child in node.get_children():
		dress(child)
