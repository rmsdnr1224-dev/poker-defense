extends Node
## 화면 전환과 공통 글꼴.


func _ready() -> void:
	# 한글 + 기호(♦ ⏸ 등, Noto Sans Symbols 2). 둘 다 OFL — fonts/OFL*.txt
	# PokerDefense Sans = 나눔고딕 Bold 를 쓰는 글자만 남겨 줄인 것. OFL 의 Reserved Font
	# Name 때문에 수정본은 "나눔" 계열 이름을 쓸 수 없어 이름을 바꿨다 (tools/subset_fonts.py)
	var font: FontFile = load("res://fonts/PokerDefenseSans-Bold.ttf")
	font.fallbacks = [load("res://fonts/NotoSansSymbols2-Regular.ttf")]
	ThemeDB.fallback_font = font


var practice_requested := false
var practice_replay := false
var resume_run := false  # true 로 들어가면 게임 화면이 저장된 판을 이어서 시작


func goto_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func play(resume := false) -> void:
	resume_run = resume
	practice_requested = not resume and not SaveData.data.tutorial_done
	practice_replay = false
	get_tree().change_scene_to_file("res://scenes/game.tscn")


## 설정에서 연습판 재실행: 진행 중인 저장 판은 그대로 둔다.
func play_practice() -> void:
	resume_run = false
	practice_requested = true
	practice_replay = true
	get_tree().change_scene_to_file("res://scenes/game.tscn")
