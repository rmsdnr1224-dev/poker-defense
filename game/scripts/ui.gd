class_name UI
extends RefCounted
## 공통 UI 스타일과 위젯 생성 도우미 (starter ui.gd 기반, 색은 프로토타입 v4.1).

const BG := Color("151923")
const BTN := Color("2f3a55")
const TEXT := Color("eeeeee")
const SUB := Color("9999aa")
const GOLD := Color("e8b030")  # 팔레트 22 (♦와 공유, style-guide-v2 2장)
const GREEN := Color("06d6a0")
const RED := Color("d9412b")  # 팔레트 16 (♥와 공유) — 위험·다시 시작
const DARK := Color("112200")

static var _theme: Theme


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = ThemeDB.fallback_font
	t.default_font_size = 22
	t.set_color("font_color", "Label", TEXT)
	_theme = t
	return t


static func box(c: Color, radius := 12, border := Color.TRANSPARENT, border_w := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_content_margin_all(4)
	return s


## 색이 있는 버튼. 비활성은 흐리게.
static func button(text: String, on_press: Callable, bg := BTN, fg := Color.WHITE, min_size := Vector2.ZERO,
		font_size := 22, radius := 12, border := Color.TRANSPARENT) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font_size)
	paint(b, bg, fg, radius, border)
	b.focus_mode = Control.FOCUS_NONE
	if on_press.is_valid():
		b.pressed.connect(on_press)
	return b


static func paint(b: Button, bg: Color, fg := Color.WHITE, radius := 12, border := Color.TRANSPARENT) -> void:
	var bw := 2 if border.a > 0 else 0
	b.add_theme_stylebox_override("normal", box(bg, radius, border, bw))
	b.add_theme_stylebox_override("hover", box(bg.lightened(0.08), radius, border, bw))
	b.add_theme_stylebox_override("pressed", box(bg.darkened(0.2), radius, border, bw))
	b.add_theme_stylebox_override("disabled", box(Color(bg, 0.35), radius, Color(border, 0.35), bw))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg, 0.35))


## 배경색 위에서 읽히는 글자색 (밝은 배경 = 어두운 글자)
static func ink(bg: Color) -> Color:
	return Color("1a1a22") if bg.get_luminance() > 0.5 else Color.WHITE


static func label(text: String, font_size := 22, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## 화면을 덮는 어두운 막 + 가운데 상자(폭 560). 반환: [막, 상자 안 세로 줄]
static func modal(parent: Control, title: String) -> Array:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.visible = false
	parent.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var panel := PanelContainer.new()
	var sb := box(Color("1b2132"), 20, Color("444455"), 3)
	sb.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size.x = 560
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	panel.add_child(col)
	var h := label(title, 32)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(h)
	return [dim, col]


## 왼쪽 글 + 오른쪽 버튼 한 줄 (설정 창)
static func row(text: String, b: Button) -> HBoxContainer:
	var r := HBoxContainer.new()
	var l := label(text, 24)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(l)
	r.add_child(b)
	return r
