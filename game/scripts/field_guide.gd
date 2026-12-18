extends ColorRect
## 전장 안내. 720×1280 기준으로 머리말과 패 예시는 고정하고 목록만 스크롤한다.

const B := preload("res://scripts/balance.gd")
const NIGHT := Color("0e1014")
const BASE := Color("1c1f28")
const INK := Color("2c303c")
const LINE := Color("454b5a")
const PAPER := Color("fff8e7")
const SILVER := Color("d3d8e0")
const MUTED := Color("a7b1c2")
const GOLD := Color("ffe08a")
const FELT := Color("1e3b33")
const SUIT_INK := {"♠": Color("1b3566"), "♥": Color("d9412b"), "♣": Color("0b5a4a"), "♦": Color("8a6510")}
const TABS := ["족보", "병과", "숙적", "특수 칸"]
const NOTES := [
	"다른 족보가 없으면 가장 높은 카드가 기준이에요.",
	"같은 숫자 두 장이 한 쌍이에요.",
	"서로 다른 숫자로 두 쌍을 만들어요.",
	"같은 숫자 세 장을 모아요.",
	"숫자 다섯 개가 연속으로 이어져요.",
	"다섯 장의 문양이 모두 같아요.",
	"트리플과 원페어를 함께 만들어요.",
	"같은 숫자 네 장을 모아요.",
	"같은 문양으로 숫자 다섯 개가 이어져요.",
	"같은 문양으로 10부터 A까지 모아요.",
]
const ROW_H := 90
const WIDTH := 648
const Table := preload("res://scripts/pixel_table.gd")
const PLUM := Color("292027")
const SEAM := Color("513a32")
var table := Table.new()
var tabs: Array[Button] = []
var pages: Array[Control] = []
var rows: Array[Button] = []
var ranks: ScrollContainer
var detail: Panel
var selected := -1


func _ready() -> void:
	hide()
	color = Color("0e10147a")
	mouse_filter = MOUSE_FILTER_STOP
	var frame := _panel(self, 18, 148, 684, 1110, PLUM)
	frame.add_theme_stylebox_override("panel", table.frame(PLUM, Table.BRASS))
	var book := TextureRect.new()
	book.texture = UI.icon3("ui_all_hud", 2, 12)
	_put(frame, book, 36, 42, 36, 36)
	_label(frame, "전장 안내", 90, 19, 448, 96, 37, Table.PAPER)
	var close := UI.button("×", hide, NIGHT, PAPER, Vector2.ZERO, 36, 0)
	table.button(close, Table.WOOD)
	_put(frame, close, 582, 21, 78, 78)
	for i in TABS.size():
		var tab := UI.button(TABS[i], _switch.bind(i), INK, PAPER, Vector2.ZERO, 28, 0)
		_put(frame, tab, 18 + i * 164, 111, 156, 76)
		tabs.append(tab)
		var page := Control.new()
		_put(frame, page, 18, 196, WIDTH, 896)
		pages.append(page)
	_build_ranks(pages[0])
	_build_roles(_list(pages[1]))
	_build_rivals(_list(pages[2]))
	var tiles := _list(pages[3])
	_article(tiles, "높은 지대  사거리 +%.0f칸" % (B.HIGH_RNG / B.CELL),
		"돌 받침이 있는 칸에 유닛을 놓으면 더 멀리 공격할 수 있어요.")
	_article(tiles, "좁은 길목  피해 +%d%%" % roundi(B.NARROW_DMG * 100),
		"길가에 가시 울타리가 있는 칸이에요. 그 칸에 배치한 유닛의 피해가 늘어요.")
	_switch(0)


func open_for(rank: int) -> void:
	show()
	_switch(0)
	_select(rank)
	var index := B.RANKS.size() - 1 - rank
	ranks.set_deferred("scroll_vertical", clampi(index - 2, 0, 5) * ROW_H)


func _switch(index: int) -> void:
	for i in tabs.size():
		var active := i == index
		pages[i].visible = active
		UI.paint(tabs[i], FELT if active else INK, GOLD if active else Table.PAPER, 0)
		table.button(tabs[i], Color("205741") if active else Table.WOOD, Table.GOLD if active else Table.BRASS)


func _build_ranks(page: Control) -> void:
	detail = _panel(page, 0, 0, WIDTH, 362, Color("12261f"))
	detail.add_theme_stylebox_override("panel", table.frame(Color("15352c"), Color("49745b")))
	var caption := _panel(page, 0, 366, WIDTH, 64, Color("1d161b"))
	_label(caption, "강한 순서 · 패 선택", 20, 3, 285, 64, 24, Table.PAPER)
	_label(caption, "추정 확률", 300, 3, 145, 64, 24, Table.PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
	_label(caption, "기본 공격력", 451, 3, 160, 64, 24, Table.PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
	var list := _list(page, 430)
	ranks = list.get_parent() as ScrollContainer
	for r in range(B.RANKS.size() - 1, -1, -1):
		var row := UI.button("", _select.bind(r), BASE, PAPER, Vector2(0, ROW_H), 30, 0)
		list.add_child(row)
		rows.push_front(row)
		_panel(row, 0, ROW_H - 2, 628, 2, SEAM)
		_panel(row, 0, 0, 7, ROW_H, UI.GOLD).hide()
		_label(row, "%02d" % (B.RANKS.size() - r), 20, 0, 54, ROW_H, 24, Table.BRASS)
		var caption_text: String = B.RANKS[r].replace("로열 ", "로열\n")
		var name_label := _label(row, caption_text, 76, 3, 232, ROW_H, 26, PAPER)
		name_label.add_theme_constant_override("line_spacing", 0)
		_label(row, B.ODDS[r], 313, 3, 132, ROW_H, 25, SILVER, HORIZONTAL_ALIGNMENT_RIGHT)
		_label(row, str(B.POWER[r]), 493, 3, 118, ROW_H, 30, PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
	_article(list, "소환과 확률", "한 패로 유닛 한 기를 소환해요. 빈도는 카드를 잘 교체했을 때의 추정치예요.")


func _select(rank: int) -> void:
	if selected == rank:
		return
	selected = rank
	for r in rows.size():
		var active := r == rank
		var row := rows[r]
		UI.paint(row, FELT if active else PLUM, PAPER, 0)
		row.get_child(1).visible = active
		for i in [3, 4, 5]:
			row.get_child(i).add_theme_color_override("font_color", GOLD if active else PAPER)
	for child in detail.get_children():
		child.free()
	_label(detail, B.RANKS[rank], 30, 14, 588, 64, 35, GOLD)
	_label(detail, NOTES[rank], 30, 74, 588, 48, 25, PAPER)
	var cards: PackedStringArray = B.EXAMPLES[rank].split(" ", false)
	for i in cards.size():
		var suit := cards[i].right(1)
		var used: bool = i < [1, 2, 4, 3, 5, 5, 5, 4, 5, 5][rank]
		var card := _panel(detail, 30 + i * 120, 132, 108, 144, PAPER)
		card.add_theme_stylebox_override("panel", table.frame(
			Table.PAPER if used else Color("dcd8c9"), Table.GOLD if used else Color("94877a"), Vector2.ZERO, true))
		for symbol in [cards[i].left(-1), suit]:
			var glyph := TextureRect.new()
			glyph.mouse_filter = MOUSE_FILTER_IGNORE
			glyph.texture_filter = TEXTURE_FILTER_NEAREST
			glyph.texture = table.mark(symbol)
			glyph.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			glyph.modulate = SUIT_INK[suit]
			_put(card, glyph, 0, 60 if symbol == suit else 15, 108, 72 if symbol == suit else 42)
		if not used:
			card.modulate.a = 0.55
	_label(detail, "공격", 30, 286, 58, 62, 24, SILVER)
	_label(detail, str(B.POWER[rank]), 92, 286, 90, 62, 30, GOLD)
	_label(detail, "판매", 184, 286, 58, 62, 24, SILVER)
	_label(detail, str(B.SELL[rank]), 246, 286, 100, 62, 27, Table.PAPER)
	_label(detail, "약 " + B.ODDS_TEXT[rank], 346, 286, 272, 62, 25, Table.PAPER, HORIZONTAL_ALIGNMENT_RIGHT)


func _build_roles(list: VBoxContainer) -> void:
	_article(list, "병과를 정하는 카드",
		"족보에서 가장 높은 숫자를 봐요. 풀하우스는 트리플, A·2·3·4·5는 5가 기준이에요.")
	_article(list, "2~8  근접", "길 바로 옆에 배치하세요. 사거리가 짧고 한 번의 공격이 강해요.")
	_article(list, "9~Q  원거리", "가운데 칸에서 적 한 명을 빠르게 공격해요.")
	_article(list, "K~A  마법", "바깥 칸에서도 멀리 닿아요. 공격은 느리지만 여러 적에게 피해를 줘요.")
	_article(list, "문양과 사거리", "기준 카드가 여러 장이면 문양은 무작위예요. 족보 한 등급마다 사거리가 %dpx 늘어요." % B.RNG_PER_RANK)


func _build_rivals(list: VBoxContainer) -> void:
	_article(list, "같은 문양으로 상대하세요",
		"숙적과 문양이 같은 유닛은 피해를 %s배 줘요. 마지막 %d라운드에는 네 명이 함께 등장해요." % [str(B.RIVAL_X), B.LAST])
	var appearances := {}
	for round_no in B.BOSS:
		for suit in B.BOSS[round_no]:
			if not appearances.has(suit):
				appearances[suit] = []
			appearances[suit].append(str(round_no))
	for suit in appearances:
		var face := "ui_%s_%s_face" % [B.SUIT_EN[suit], B.BOSS_EN[suit]]
		_article(list, "%s %s · %s" % [suit, B.KING[suit], B.RIVAL[suit]],
			" · ".join(appearances[suit]) + "라운드", face)


func _list(page: Control, top := 0) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_put(page, scroll, 0, top, WIDTH, 896 - top)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 0)
	scroll.add_child(list)
	return list


func _article(list: VBoxContainer, title: String, body: String, face := "") -> void:
	var section := PanelContainer.new()
	var style := UI.box(PLUM, 0, SEAM)
	style.border_width_bottom = 2
	style.set_content_margin_all(19)
	style.content_margin_left = 28
	style.content_margin_right = 28
	section.add_theme_stylebox_override("panel", style)
	list.add_child(section)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 18)
	section.add_child(line)
	if not face.is_empty():
		var portrait := TextureRect.new()
		portrait.texture = UI.tex3(face)
		portrait.size_flags_vertical = SIZE_SHRINK_CENTER
		line.add_child(portrait)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 9)
	line.add_child(text)
	for label in [UI.label(title, 32, GOLD), UI.label(body, 28, SILVER)]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_constant_override("line_spacing", 6)
		text.add_child(label)


func _put(parent: Control, item: Control, x: int, y: int, w: int, h: int) -> void:
	item.position = Vector2(x, y)
	item.size = Vector2(w, h)
	parent.add_child(item)


func _panel(parent: Control, x: int, y: int, w: int, h: int, bg: Color, radius := 0) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UI.box(bg, radius))
	_put(parent, panel, x, y, w, h)
	return panel


func _label(parent: Control, value: String, x: int, y: int, w: int, h: int, fs: int,
		fg: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := UI.label(value, fs, fg)
	label.horizontal_alignment = align
	_put(parent, label, x, y, w, h)
	return label
