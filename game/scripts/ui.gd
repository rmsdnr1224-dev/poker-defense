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

const UI_SCALE := 3  # UI 는 줌이 없어 배율 고정 ×3 (논리 240×427 × 3 = 720×1281)
## 에셋 폴더 규칙 (docs/art/pixel-symbols.md 2장)
const TEX_DIR := {"unit": "units", "enemy": "enemies", "boss": "bosses", "fx": "fx", "map": "map",
	"wall": "map", "ui": "ui", "card": "cards"}

static var _theme: Theme
static var _tex3 := {}
static var _icon3 := {}


static func asset_path(name: String) -> String:
	return "res://assets/%s/%s.png" % [TEX_DIR.get(name.split("_")[0], "ui"), name]


## 1배 원본을 ×3 Nearest 로 키운 텍스처. UI 는 StyleBox·Button 아이콘이라 미리 키워 둔다
## (StyleBoxTexture 는 모서리를 원본 크기로 그려서, 1배 그대로 쓰면 테두리만 1/3 두께가 된다)
static func tex3(name: String) -> Texture2D:
	if _tex3.has(name):
		return _tex3[name]
	var src: Texture2D = load(asset_path(name))
	var img := src.get_image()
	img.resize(img.get_width() * UI_SCALE, img.get_height() * UI_SCALE, Image.INTERPOLATE_NEAREST)
	var t := ImageTexture.create_from_image(img)
	_tex3[name] = t
	return t


## 가로 한 줄 시트의 한 프레임 (논리 크기 fw×fh) → ×3 아이콘
static func icon3(name: String, frame: int, fw: int, fh := 0) -> Texture2D:
	var key := "%s#%d" % [name, frame]
	if _icon3.has(key):
		return _icon3[key]
	var h: int = fh if fh else fw
	var a := AtlasTexture.new()
	a.atlas = tex3(name)
	a.region = Rect2(frame * fw * UI_SCALE, 0, fw * UI_SCALE, h * UI_SCALE)
	_icon3[key] = a
	return a


## 9-slice 상자. margin 은 논리 px (ui-spec 1장: 버튼 4, 패널 6)
static func sb9(name: String, margin: int, pad := Vector2(12, 6), down := false) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tex3(name)
	s.set_texture_margin_all(margin * UI_SCALE)
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y + (UI_SCALE if down else 0)  # 눌림은 글자도 논리 1px 내려 (ui-spec)
	s.content_margin_bottom = pad.y - (UI_SCALE if down else 0)
	return s


## 나무+금 테두리 버튼 (ui-spec 1장). kind: normal / go / danger
static func skin(b: Button, kind := "normal", fg := Color("efe6cf"), pad := Vector2(12, 6)) -> void:
	b.add_theme_stylebox_override("normal", sb9("ui_all_btn_" + kind, 4, pad))
	b.add_theme_stylebox_override("hover", sb9("ui_all_btn_" + kind, 4, pad))
	b.add_theme_stylebox_override("pressed", sb9("ui_all_btn_press", 4, pad, true))
	var dim := sb9("ui_all_btn_" + kind, 4, pad)
	dim.modulate_color = Color(1, 1, 1, 0.35)
	b.add_theme_stylebox_override("disabled", dim)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg, 0.35))
	b.add_theme_color_override("font_outline_color", Color("1c1f28"))
	b.add_theme_constant_override("outline_size", 4)  # 나무 바탕 위에서 글자가 또렷하게 (결정 49)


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
	# static func 안에서는 오토로드 이름을 못 쓰므로 런타임에 /root/Sfx 로 찾는다
	b.pressed.connect(func(): b.get_node("/root/Sfx").play("btn"))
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
	panel.add_theme_stylebox_override("panel", sb9("ui_all_panel_confirm", 6, Vector2(28, 24)))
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
