extends Control
## 시작 화면: 게임 이름 → 시작 → 설정 → 종료

var speed_btn: Button
var confirm_btn: Button
var setting_dim: Control
var quit_dim: Control
var sfx_btn: Button
var tb_note: Label
var bgm_btn: Button
var credits_dim: Control
var stats_dim: Control
var stats_lbl: Label


func _ready() -> void:
	theme = UI.theme()
	Bgm.play("menu")
	# 배경 240×427 1배 원본을 ×3 (= 720×1281, 맨 아래 1px은 화면에서 잘림 — 결정 20)
	var bg := TextureRect.new()
	bg.texture = UI.tex3("ui_all_startbg")
	bg.set_anchors_preset(PRESET_FULL_RECT)
	add_child(bg)
	# 배치는 style-guide-v2 6장 / ui-spec 4장 표 (논리 y × 3)
	var medals := HBoxContainer.new()
	medals.add_theme_constant_override("separation", 6 * UI.UI_SCALE)
	medals.alignment = BoxContainer.ALIGNMENT_CENTER
	medals.position = Vector2(0, 50 * UI.UI_SCALE)
	medals.size = Vector2(240 * UI.UI_SCALE, 12 * UI.UI_SCALE)
	for i in Balance.SUITS.size():
		var m := TextureRect.new()
		m.texture = UI.icon3("ui_all_medal", i, 12)
		medals.add_child(m)
	add_child(medals)
	var logo := TextureRect.new()  # 로고 틀 200×54 (게임 이름 미정이라 글자는 아래 Label, 결정 47)
	logo.texture = UI.tex3("ui_all_logo_frame")
	logo.position = Vector2(20, 76) * UI.UI_SCALE
	add_child(logo)
	var title := UI.label("포커디펜스", 72, UI.GOLD)
	title.position = Vector2(20, 86) * UI.UI_SCALE
	title.size = Vector2(200, 34) * UI.UI_SCALE
	title.add_theme_color_override("font_outline_color", Color("1c1f28"))
	title.add_theme_constant_override("outline_size", 8)
	add_child(title)
	var sub := UI.label("네 왕의 카드 전쟁 (가제)", 24, Color("efe6cf"))
	sub.position = Vector2(20, 134) * UI.UI_SCALE
	sub.size = Vector2(200, 14) * UI.UI_SCALE
	add_child(sub)
	var menu := [["시작", Game.play, "go"]]
	if SaveData.has_run():  # 이어하기: 저장된 판이 있을 때만 (백로그 6번)
		menu.append(["이어하기 (R%d)" % int(SaveData.data.run.get("round", 1)), func(): Game.play(true), "danger"])
	menu.append(["설정", _open_setting, "normal"])
	menu.append(["종료", _quit, "normal"])
	for i in menu.size():  # 버튼 128×32 논리px, y 186 부터 44 간격 (3개면 186/230/274 = 표 그대로)
		var spec: Array = menu[i]
		var b := UI.button(spec[0], spec[1], UI.BTN, Color("efe6cf"), Vector2(128, 32) * UI.UI_SCALE, 34)
		UI.skin(b, spec[2], Color("efe6cf"))
		b.position = Vector2(56, 186 + i * 44) * UI.UI_SCALE
		add_child(b)
	var ver := UI.label("v0.1", 18, Color("6b7385"))
	ver.position = Vector2(20, 410) * UI.UI_SCALE
	ver.size = Vector2(200, 10) * UI.UI_SCALE
	add_child(ver)

	var m := UI.modal(self, "설정")
	setting_dim = m[0]
	speed_btn = UI.button("", _toggle_speed, UI.BTN, Color("efe6cf"), Vector2(150, 56))
	confirm_btn = UI.button("", _toggle_confirm, UI.BTN, Color("efe6cf"), Vector2(150, 56))
	UI.skin(speed_btn)
	UI.skin(confirm_btn)
	m[1].add_child(UI.row("시작 배속", speed_btn))
	m[1].add_child(UI.row("다시 시작 확인 창", confirm_btn))
	sfx_btn = UI.button("", func(): _toggle("sfx"), UI.BTN, Color("efe6cf"), Vector2(150, 56))
	bgm_btn = UI.button("", func(): _toggle("bgm"), UI.BTN, Color("efe6cf"), Vector2(150, 56))
	UI.skin(sfx_btn)
	UI.skin(bgm_btn)
	m[1].add_child(UI.row("효과음", sfx_btn))
	m[1].add_child(UI.row("배경음", bgm_btn))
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
2배속 비율  %s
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
	SaveData.data.speed = 2 if int(SaveData.data.speed) == 1 else 1
	SaveData.save()
	_sync()


func _toggle(key: String) -> void:
	SaveData.data[key] = not SaveData.data[key]
	SaveData.save()
	_sync()
	if key == "bgm":
		Bgm.refresh()


func _toggle_confirm() -> void:
	SaveData.data.confirm = not SaveData.data.confirm
	SaveData.save()
	_sync()


func _sync() -> void:
	speed_btn.text = "%d배속" % int(SaveData.data.speed)
	confirm_btn.text = "켜짐" if SaveData.data.confirm else "꺼짐"
	sfx_btn.text = "켜짐" if SaveData.data.sfx else "꺼짐"
	bgm_btn.text = "켜짐" if SaveData.data.bgm else "꺼짐"


## 앱은 바로 종료. 웹은 스스로 창을 닫을 수 없어 안내만 (프로토타입과 같음)
func _quit() -> void:
	if OS.has_feature("web"):
		quit_dim.show()
	else:
		get_tree().quit()
