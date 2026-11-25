extends Node
## 설정을 user://save.json 에 저장한다. (웹에서는 브라우저 저장소)

const SAVE_PATH := "user://save.json"

var data := {
	"speed": 1,  # 시작 배속 (1 / 2)
	"confirm": true,  # 다시 시작 확인 창
	"sfx": true,  # 효과음
	"bgm": true,  # 배경음 (곡은 백로그 7번)
	"tutorial_done": false,  # 첫 실행 안내를 끝냈는지
	"run": {},  # 진행 중인 판 (정비 시간 시작마다 자동 저장, 판이 끝나면 비움)
}


func _ready() -> void:
	load_data()


func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if parsed is Dictionary:
		for k in parsed:
			data[k] = parsed[k]


func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


# ---------- 진행 중인 판 (이어하기) ----------

func has_run() -> bool:
	return data.run is Dictionary and not data.run.is_empty()


func save_run(run: Dictionary) -> void:
	data.run = run
	save()


func clear_run() -> void:
	data.run = {}
	save()
