extends Control
## 시작 화면: 게임 이름 → 시작 → 설정 → 종료

var speed_btn: Button
var setting_dim: Control
var quit_dim: Control
var tb_note: Label
var credits_dim: Control
var stats_dim: Control
var stats_lbl: Label


const PIXEL := preload("res://fonts/FourKingsPixel.ttf")
const TITLE := preload("res://assets/ui/ui_all_battle_title.png")


func _menu_button(caption: String, action: Callable, rect: Rect2, fs: int, fg: Color) -> Button:
	var button := UI.button(caption, action, Color.TRANSPARENT, fg, rect.size, fs, 0)
	button.add_theme_font_override("font", PIXEL)
	button.position = rect.position
	add_child(button)
	return button


func _build_menu() -> void:
	# C안의 전장과 로고만 배경에 포함. 버튼, 진행 라운드, 버전은 실행 시 표시한다.
	var bg := TextureRect.new()
	bg.texture = TITLE
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	bg.set_anchors_preset(PRESET_FULL_RECT)
	add_child(bg)

	var resume := SaveData.has_run()
	var primary := _menu_button("이어하기" if resume else "새 게임", Game.play.bind(resume),
		Rect2(104, 854, 512, 100), 40, Color("fff8e7"))
	UI.paint(primary, Color("7e1f12"), Color("fff8e7"), 10, Color("ffe08a"))
	primary.add_theme_color_override("font_shadow_color", Color("12261f"))
	primary.add_theme_constant_override("shadow_offset_y", 3)
	for state in ["normal", "hover", "pressed"]:
		var style := primary.get_theme_stylebox(state) as StyleBoxFlat
		style.set_border_width_all(3)
		style.shadow_color = Color("8a6510")
		style.shadow_size = 1
		style.shadow_offset = Vector2(0, 2 if state == "pressed" else 6)
	var inset := Panel.new()
	inset.mouse_filter = MOUSE_FILTER_IGNORE
	inset.position = Vector2(3, 3)
	inset.size = primary.size - Vector2(6, 6)
	inset.add_theme_stylebox_override("panel", UI.box(Color.TRANSPARENT, 7, Color("4a3322"), 5))
	primary.add_child(inset)
	if resume:
		primary.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for state in ["normal", "hover", "pressed"]:
			var style := primary.get_theme_stylebox(state) as StyleBoxFlat
			style.content_margin_left = 88
		var divider := ColorRect.new()
		divider.color = Color("ffe08a77")
		divider.mouse_filter = MOUSE_FILTER_IGNORE
		divider.position = Vector2(268, 34)
		divider.size = Vector2(2, 32)
		primary.add_child(divider)
		var progress := UI.label("%d 라운드" % int(SaveData.data.run.get("round", 1)), 28, Color("ffe08a"))
		progress.add_theme_font_override("font", PIXEL)
		progress.position = Vector2(284, 0)
		progress.size = Vector2(164, 100)
		primary.add_child(progress)
		var fresh := _menu_button("새 게임", Game.play.bind(false), Rect2(104, 979, 512, 82), 34, Color("efe6cf"))
		UI.paint(fresh, Color("1c1f28"), Color("efe6cf"), 10, Color("a07444"))

	var base_y := 1083 if resume else 980
	for i in 3:
		_menu_button(["기록", "설정", "종료"][i], [_open_stats, _open_setting, _quit][i],
			Rect2(173 + 125 * i, base_y, 124, 84), 28, Color("d3d8e0"))
		if i < 2:
			var dot := ColorRect.new()
			dot.color = Color("a07444")
			dot.position = Vector2(298 + i * 125, base_y + 38)
			dot.size = Vector2(6, 6)
			dot.rotation = PI / 4
			dot.mouse_filter = MOUSE_FILTER_IGNORE
			add_child(dot)
	var version := UI.label("v" + str(ProjectSettings.get_setting("application/config/version", "")), 20, Color("a7b1c2"))
	version.add_theme_font_override("font", PIXEL)
	version.position = Vector2(0, 1199)
	version.size = Vector2(720, 34)
	add_child(version)


func _ready() -> void:
	theme = UI.theme()
	Bgm.play("menu")
	_build_menu()

	var m := UI.modal(self, "설정")
	setting_dim = m[0]
	speed_btn = UI.button("", _toggle_speed, UI.BTN, Color("efe6cf"), Vector2(150, 56))
	UI.skin(speed_btn)
	m[1].add_child(UI.row("시작 배속", speed_btn))
	UI.settings_rows(m[1])  # 언어 + 소리 (전장 설정 창과 같은 내용)
	var tb := UI.button("안내 다시 보기", func():
		SaveData.data.tutorial_done = false
		SaveData.save()
		tb_note.text = "다음 판에서 다시 보여드려요", UI.BTN, Color("efe6cf"), Vector2(0, 76), 26)
	UI.skin(tb)
	m[1].add_child(tb)
	tb_note = _note("", 20)
	m[1].add_child(tb_note)
	var cr := UI.button("크레딧", func(): credits_dim.show(), UI.BTN, Color("efe6cf"), Vector2(0, 76), 26)
	UI.skin(cr)
	m[1].add_child(cr)
	var st := UI.button("기록 보기", func(): _open_stats(), UI.BTN, Color("efe6cf"), Vector2(0, 76), 26)
	UI.skin(st)
	m[1].add_child(st)
	var sc := UI.button("닫기", func(): setting_dim.hide(), UI.BTN, Color("efe6cf"), Vector2(0, 76), 26)
	UI.skin(sc)
	m[1].add_child(sc)

	m = UI.modal(self, "크레딧")
	credits_dim = m[0]
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 700
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var cl := _note(FileAccess.get_file_as_string("res://assets/credits.txt"), 20)
	cl.custom_minimum_size.x = 500
	scroll.add_child(cl)
	m[1].add_child(scroll)
	var cc := UI.button("닫기", func(): credits_dim.hide(), UI.BTN, Color("efe6cf"), Vector2(0, 76), 26)
	UI.skin(cc)
	m[1].add_child(cc)

	m = UI.modal(self, "플레이 기록")
	stats_dim = m[0]
	stats_lbl = _note("", 22)
	stats_lbl.custom_minimum_size.x = 500
	m[1].add_child(stats_lbl)
	var xc := UI.button("닫기", func(): stats_dim.hide(), UI.BTN, Color("efe6cf"), Vector2(0, 76), 26)
	UI.skin(xc)
	m[1].add_child(xc)

	m = UI.modal(self, "종료")
	quit_dim = m[0]
	m[1].add_child(_note("웹 버전에서는 창(탭)을 닫아 주세요.", 21))
	var qc := UI.button("확인", func(): quit_dim.hide(), UI.BTN, Color("efe6cf"), Vector2(0, 76), 26)
	UI.skin(qc)
	m[1].add_child(qc)
	_sync()


func _note(text: String, fs: int) -> Label:
	var l := UI.label(text, fs, UI.SUB)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _open_stats() -> void:
	var s: Dictionary = SaveData.data.stats
	var n := func(k: String) -> int: return int(s.get(k, 0))
	var pct := func(a: String, b: String) -> String:
		return "%d%%" % roundi(100.0 * float(s.get(a, 0)) / float(s.get(b, 0))) if float(s.get(b, 0)) > 0 else "-"
	var t := "판 수  %d
클리어  %d
최고 도달  R%d
업그레이드  %d회
빨리감기 비율  %s
정비 시간 사용  %s

[소환한 패]" % [
		n.call("runs"), n.call("wins"), n.call("best"), n.call("ups"), pct.call("t_fast", "t_wave"), pct.call("prep_used", "prep_given")]
	for i in Balance.RANKS.size():
		t += "
%s  %d회" % [Balance.RANKS[i], n.call("r%d" % i)]
	stats_lbl.text = t
	stats_dim.show()


func _open_setting() -> void:
	_sync()
	setting_dim.show()


func _toggle_speed() -> void:
	SaveData.data.speed = int(SaveData.data.speed) % 3 + 1
	SaveData.save()
	_sync()


func _sync() -> void:
	speed_btn.text = "%d배속" % int(SaveData.data.speed)


## 앱은 바로 종료. 웹은 스스로 창을 닫을 수 없어 안내만 (프로토타입과 같음)
func _quit() -> void:
	if OS.has_feature("web"):
		quit_dim.show()
	else:
		get_tree().quit()
