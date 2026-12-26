extends Control
## 시작 화면: 게임 이름 → 시작 → 설정 → 종료

var speed_btn: Button
var setting_dim: Control
var quit_dim: Control
var credits_dim: Control
var stats_dim: Control
var stats_lbl: Label


const Table := preload("res://scripts/pixel_table.gd")
const TITLE := preload("res://assets/ui/ui_all_battle_title.png")
var table := Table.new()


func _menu_button(caption: String, action: Callable, rect: Rect2, fs: int, primary := false) -> Button:
	var button := UI.button(caption, action, Color.TRANSPARENT, Table.PAPER, rect.size, fs, 0)
	button.add_theme_font_override("font", Table.PIXEL)
	table.button(button, Color("205741") if primary else Table.WOOD, Table.GOLD if primary else Table.BRASS)
	button.position = rect.position
	add_child(button)
	return button


func _suit_trim() -> void:
	# 전장 카드와 같은 24px 문양을 정수 배율로 표시한다.
	for x in [105, 483]:
		var rule := ColorRect.new()
		rule.color = Color("a07444")
		rule.position = Vector2(x, 810)
		rule.size = Vector2(132, 3)
		rule.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(rule)
	for i in 4:
		var mark := TextureRect.new()
		mark.texture = table.mark(["♠", "♥", "♣", "♦"][i])
		mark.texture_filter = TEXTURE_FILTER_NEAREST
		mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mark.position = Vector2(255 + i * 54, 787)
		mark.size = Vector2(48, 48)
		mark.modulate = Color("ffe08a") if i % 2 == 0 else Color("ed8455")
		mark.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(mark)


func _build_menu() -> void:
	var bg := TextureRect.new()
	bg.texture = TITLE
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	bg.set_anchors_preset(PRESET_FULL_RECT)
	add_child(bg)
	_suit_trim()

	var resume := SaveData.has_run()
	var primary := _menu_button("이어하기" if resume else "새 게임", Game.play.bind(resume),
		Rect2(105, 854, 510, 102), 42, true)
	if resume:
		# 버튼 중심을 기준으로 제목과 진행 라운드를 두 줄로 배치한다.
		primary.accessibility_name = "이어하기"
		primary.text = ""
		var resume_label := UI.label("이어하기", 36, Table.PAPER)
		resume_label.add_theme_font_override("font", Table.PIXEL)
		resume_label.position = Vector2(0, 14)
		resume_label.size = Vector2(510, 42)
		primary.add_child(resume_label)
		var progress := UI.label("%d 라운드" % int(SaveData.data.run.get("round", 1)), 24, Color("ffe08a"))
		progress.add_theme_font_override("font", Table.PIXEL)
		progress.position = Vector2(0, 56)
		progress.size = Vector2(510, 32)
		primary.add_child(progress)
		_menu_button("새 게임", Game.play.bind(false), Rect2(105, 974, 510, 84), 32)

	var base_y := 1076 if resume else 974
	for i in 3:
		_menu_button(["기록", "설정", "종료"][i], [_open_stats, _open_setting, _quit][i],
			Rect2(105 + 176 * i, base_y, 158, 84), 28)
	var version := UI.label("v" + str(ProjectSettings.get_setting("application/config/version", "")), 20, Color("a7b1c2"))
	version.add_theme_font_override("font", Table.PIXEL)
	version.position = Vector2(0, 1199)
	version.size = Vector2(720, 34)
	add_child(version)


func _menu_modal(title: String) -> Array:
	var modal := UI.modal(self, title)
	var panel: PanelContainer = modal[1].get_parent()
	panel.add_theme_stylebox_override("panel", table.frame(Color("292027"), Table.BRASS, Vector2(28, 24)))
	var heading: Label = modal[1].get_child(0)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_color", Color("ffe08a"))
	return modal


func _style_buttons(node: Node) -> void:
	if node is Button:
		table.button(node, Table.WOOD)
		return
	for child in node.get_children():
		_style_buttons(child)


func _ready() -> void:
	theme = UI.theme()
	Bgm.play("menu")
	_build_menu()

	var m := _menu_modal("설정")
	setting_dim = m[0]
	speed_btn = UI.button("", _toggle_speed, UI.BTN, Color("efe6cf"), Vector2(150, 56))
	m[1].add_child(UI.row("시작 배속", speed_btn))
	UI.settings_rows(m[1])  # 언어 + 소리 (전장 설정 창과 같은 내용)
	var tb := UI.button("연습판 다시 하기", Game.play_practice, UI.BTN, Color("efe6cf"), Vector2(0, 76), 26)
	m[1].add_child(tb)
	var cr := UI.button("크레딧", func(): credits_dim.show(), UI.BTN, Color("efe6cf"), Vector2(0, 76), 26)
	m[1].add_child(cr)
	var st := UI.button("기록 보기", func(): _open_stats(), UI.BTN, Color("efe6cf"), Vector2(0, 76), 26)
	m[1].add_child(st)
	var sc := UI.button("닫기", func(): setting_dim.hide(), UI.BTN, Color("efe6cf"), Vector2(0, 76), 26)
	m[1].add_child(sc)

	m = _menu_modal("크레딧")
	credits_dim = m[0]
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 700
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var cl := _note(FileAccess.get_file_as_string("res://assets/credits.txt"), 20)
	cl.custom_minimum_size.x = 500
	scroll.add_child(cl)
	m[1].add_child(scroll)
	var cc := UI.button("닫기", func(): credits_dim.hide(), UI.BTN, Color("efe6cf"), Vector2(0, 76), 26)
	m[1].add_child(cc)

	m = _menu_modal("플레이 기록")
	stats_dim = m[0]
	stats_lbl = _note("", 22)
	stats_lbl.custom_minimum_size.x = 500
	m[1].add_child(stats_lbl)
	var xc := UI.button("닫기", func(): stats_dim.hide(), UI.BTN, Color("efe6cf"), Vector2(0, 76), 26)
	m[1].add_child(xc)

	m = _menu_modal("종료")
	quit_dim = m[0]
	m[1].add_child(_note("웹 버전에서는 창(탭)을 닫아 주세요.", 21))
	var qc := UI.button("확인", func(): quit_dim.hide(), UI.BTN, Color("efe6cf"), Vector2(0, 76), 26)
	m[1].add_child(qc)
	for modal in [setting_dim, credits_dim, stats_dim, quit_dim]:
		_style_buttons(modal)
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


## 안드로이드 뒤로 가기: 열린 창을 닫고, 없으면 종료
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	for modal in [credits_dim, stats_dim, quit_dim, setting_dim]:
		if modal.visible:
			modal.hide()
			return
	_quit()
