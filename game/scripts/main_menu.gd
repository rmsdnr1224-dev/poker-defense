extends Control
## 시작 화면: 게임 이름 → 시작 → 설정 → 종료

var speed_btn: Button
var confirm_btn: Button
var setting_dim: Control
var quit_dim: Control


func _ready() -> void:
	theme = UI.theme()
	var bg := TextureRect.new()
	var grad := GradientTexture2D.new()
	grad.gradient = Gradient.new()
	grad.gradient.set_color(0, Color("2b3550"))
	grad.gradient.set_color(1, Color("0b0d12"))
	grad.fill = GradientTexture2D.FILL_RADIAL
	grad.fill_from = Vector2(0.5, 0.3)
	grad.fill_to = Vector2(0.5 + 0.7 * 0.94, 0.3)  # 반지름 = 대각선 70%
	bg.texture = grad
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # 그라데이션은 Nearest 면 계단이 생김
	bg.set_anchors_preset(PRESET_FULL_RECT)
	add_child(bg)

	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	col.offset_top = 230
	col.alignment = BoxContainer.ALIGNMENT_BEGIN
	col.add_theme_constant_override("separation", 26)
	add_child(col)
	var suits := HBoxContainer.new()
	suits.alignment = BoxContainer.ALIGNMENT_CENTER
	suits.add_theme_constant_override("separation", 18)
	for s in Balance.SUITS:
		suits.add_child(UI.label(s, 46, Balance.SUIT_COL[s]))
	col.add_child(suits)
	var title := UI.label("포커디펜스", 84, UI.GOLD)
	title.add_theme_color_override("font_shadow_color", Color("6b4e00"))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 6)
	col.add_child(title)
	var sub := UI.label("네 왕의 카드 전쟁 (가제)", 24, UI.SUB)
	sub.custom_minimum_size.y = 24 + 60
	sub.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	col.add_child(sub)
	var menu := [["시작", Game.play, UI.GREEN, Color("110022")]]
	if SaveData.has_run():  # 이어하기: 저장된 판이 있을 때만 (백로그 6번)
		menu.append(["이어하기 (R%d)" % int(SaveData.data.run.get("round", 1)),
			func(): Game.play(true), UI.GOLD, Color("222222")])
	menu.append(["설정", _open_setting, UI.BTN, Color.WHITE])
	menu.append(["종료", _quit, UI.BTN, Color.WHITE])
	for spec in menu:
		var b := UI.button(spec[0], spec[1], spec[2], spec[3], Vector2(380, 96), 36, 20)
		b.size_flags_horizontal = SIZE_SHRINK_CENTER
		col.add_child(b)

	var m := UI.modal(self, "설정")
	setting_dim = m[0]
	speed_btn = UI.button("", _toggle_speed, UI.BTN, Color.WHITE, Vector2(150, 56))
	confirm_btn = UI.button("", _toggle_confirm, UI.BTN, Color.WHITE, Vector2(150, 56))
	m[1].add_child(UI.row("시작 배속", speed_btn))
	m[1].add_child(UI.row("다시 시작 확인 창", confirm_btn))
	m[1].add_child(_note("효과음·배경음·진동은 준비 중이에요.", 18))
	m[1].add_child(UI.button("닫기", func(): setting_dim.hide(), UI.BTN, Color.WHITE, Vector2(0, 76), 26, 14))

	m = UI.modal(self, "종료")
	quit_dim = m[0]
	m[1].add_child(_note("웹 버전에서는 창(탭)을 닫아 주세요.", 21))
	m[1].add_child(UI.button("확인", func(): quit_dim.hide(), UI.BTN, Color.WHITE, Vector2(0, 76), 26, 14))
	_sync()


func _note(text: String, fs: int) -> Label:
	var l := UI.label(text, fs, UI.SUB)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _open_setting() -> void:
	_sync()
	setting_dim.show()


func _toggle_speed() -> void:
	SaveData.data.speed = 2 if int(SaveData.data.speed) == 1 else 1
	SaveData.save()
	_sync()


func _toggle_confirm() -> void:
	SaveData.data.confirm = not SaveData.data.confirm
	SaveData.save()
	_sync()


func _sync() -> void:
	speed_btn.text = "%d배속" % int(SaveData.data.speed)
	confirm_btn.text = "켜짐" if SaveData.data.confirm else "꺼짐"


## 앱은 바로 종료. 웹은 스스로 창을 닫을 수 없어 안내만 (프로토타입과 같음)
func _quit() -> void:
	if OS.has_feature("web"):
		quit_dim.show()
	else:
		get_tree().quit()
