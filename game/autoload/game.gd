extends Node
## 화면 전환과 공통 글꼴.


func _ready() -> void:
	# 한글(나눔고딕) + 기호(♦ ⏸ 등, Noto Sans Symbols 2). 둘 다 OFL — fonts/OFL*.txt
	var font: FontFile = load("res://fonts/NanumGothic-Bold.ttf")
	font.fallbacks = [load("res://fonts/NotoSansSymbols2-Regular.ttf")]
	ThemeDB.fallback_font = font


var resume_run := false  # true 로 들어가면 게임 화면이 저장된 판을 이어서 시작


func goto_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func play(resume := false) -> void:
	resume_run = resume
	get_tree().change_scene_to_file("res://scenes/game.tscn")
