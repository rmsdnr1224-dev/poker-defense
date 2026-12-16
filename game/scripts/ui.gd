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

const UI_SCALE := 3  # UI 는 줌이 없어 배율 고정 ×3 (논리 240×427 × 3 = 720×1281)
## 에셋 폴더 규칙 (docs/art/pixel-symbols.md 2장)
const TEX_DIR := {"unit": "units", "rankmark": "units", "enemy": "enemies", "boss": "bosses", "fx": "fx", "map": "map",
	"wall": "map", "ui": "ui", "card": "cards"}

static var _theme: Theme
static var _tex3 := {}
static var _icon3 := {}
static var _sb9 := {}  # 같은 9-slice 상자는 한 번만 만들어 나눠 쓴다 (render 때마다 새로 만들던 것)
static var _no_focus := StyleBoxEmpty.new()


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
## 나눠 쓰는 상자이므로 받은 쪽에서 값을 바꾸지 말 것 (바꿀 거면 duplicate)
static func sb9(name: String, margin: int, pad := Vector2(12, 6), down := false, dim := false) -> StyleBoxTexture:
	var key := "%s|%d|%s|%s|%s" % [name, margin, pad, down, dim]
	if _sb9.has(key):
		return _sb9[key]
	var s := StyleBoxTexture.new()
	s.texture = tex3(name)
	s.set_texture_margin_all(margin * UI_SCALE)
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y + (UI_SCALE if down else 0)  # 눌림은 글자도 논리 1px 내려 (ui-spec)
	s.content_margin_bottom = pad.y - (UI_SCALE if down else 0)
	if dim:  # 비활성 버튼: 흐리게
		s.modulate_color = Color(1, 1, 1, 0.35)
	_sb9[key] = s
	return s


## 나무+금 테두리 버튼 (ui-spec 1장). kind: normal / go / danger
static func skin(b: Button, kind := "normal", fg := Color("efe6cf"), pad := Vector2(12, 6)) -> void:
	b.add_theme_stylebox_override("normal", sb9("ui_all_btn_" + kind, 4, pad))
	b.add_theme_stylebox_override("hover", sb9("ui_all_btn_" + kind, 4, pad))
	b.add_theme_stylebox_override("pressed", sb9("ui_all_btn_press", 4, pad, true))
	b.add_theme_stylebox_override("disabled", sb9("ui_all_btn_" + kind, 4, pad, false, true))
	b.add_theme_stylebox_override("focus", _no_focus)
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


## static func 안에서는 오토로드 이름(SaveData·Bgm·Sfx)을 못 쓴다 → 트리 루트로 찾는다
static func auto(name: String) -> Node:
	return Engine.get_main_loop().root.get_node_or_null(name)


## 설정 창의 공통 줄 (시작 화면·전장에서 같은 내용): 언어 + 소리 볼륨
static func settings_rows(col: VBoxContainer) -> void:
	var lang := button("한국어", Callable(), BTN, Color("efe6cf"), Vector2(150, 56))
	skin(lang)
	lang.disabled = true  # 지금은 한국어만 (전체 번역 전)
	col.add_child(row("언어", lang))
	var note := label("English 준비 중", 18, SUB)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(note)
	col.add_child(vol_row("배경음", "bgm_vol"))
	col.add_child(vol_row("효과음", "sfx_vol"))


## "− 70 +" 한 줄 (폰에서 손가락으로 누르기 쉽게 큰 버튼). 누르는 즉시 저장·소리 반영
static func vol_row(text: String, key: String) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	var l := label(text, 24)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(l)
	var val := label("", 24)
	val.custom_minimum_size.x = 74
	var minus := button("−", Callable(), BTN, Color("efe6cf"), Vector2(74, 56), 30)
	var plus := button("+", Callable(), BTN, Color("efe6cf"), Vector2(74, 56), 30)
	skin(minus)
	skin(plus)
	var step := func(d: int) -> void:
		var sd := auto("SaveData")
		sd.data[key] = clampi(int(sd.data.get(key, 100)) + d, 0, 100)
		sd.save()
		val.text = "%d" % int(sd.data[key])
		auto("Bgm").refresh()  # 배경음은 재생 중에도 볼륨이 바로 바뀐다
	minus.pressed.connect(func(): step.call(-10))
	plus.pressed.connect(func(): step.call(10))
	r.add_child(minus)
	r.add_child(val)
	r.add_child(plus)
	val.text = "%d" % int(auto("SaveData").data.get(key, 100))
	return r
