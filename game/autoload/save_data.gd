extends Node
## 설정을 user://save.json 에 저장한다. (웹에서는 브라우저 저장소)

const SAVE_PATH := "user://save.json"

var data := {
	"speed": 1,  # 시작 배속 (1 / 2 / 3)
	"sfx_vol": 100,  # 효과음 볼륨 0~100 (0 = 꺼짐)
	"bgm_vol": 100,  # 배경음 볼륨 0~100 (0 = 꺼짐)
	"tutorial_done": false,  # 첫 실행 안내를 끝냈는지
	"stats": {},  # 플레이 기록(로컬 전용): runs wins best ups r0~r9 t_wave t_fast prep_used prep_given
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
		# 옛 저장 파일 맞추기: 소리가 켜기/끄기(참/거짓)뿐이던 때 → 0~100 볼륨
		for k in ["sfx", "bgm"]:
			if not parsed.has(k + "_vol") and parsed.get(k, true) == false:
				data[k + "_vol"] = 0
			data.erase(k)
		data.erase("confirm")  # 옛 저장 파일의 '다시 시작 확인 창' 설정 (지금은 항상 켜짐이라 버튼을 뺐다)
	# 값이 깨져 있어도(없거나 참/거짓이거나 범위를 벗어남) 안전하게
	for k in ["sfx_vol", "bgm_vol"]:
		var v = data.get(k, 100)
		if v is bool:
			v = 100 if v else 0
		elif not (v is int or v is float):
			v = 100
		data[k] = clampi(int(v), 0, 100)
	var sp = data.get("speed", 1)
	data.speed = clampi(int(sp) if (sp is int or sp is float) else 1, 1, 3)


## 기록 누적 (없는 키는 0에서 시작 → 옛 저장 파일도 안전). 저장은 자동 저장·판 끝에서
func stat_add(k: String, v: float = 1.0) -> void:
	data.stats[k] = float(data.stats.get(k, 0)) + v


func stat_max(k: String, v: float) -> void:
	data.stats[k] = maxf(float(data.stats.get(k, 0)), v)


func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


# ---------- 진행 중인 판 (이어하기) ----------

func has_run() -> bool:
	return data.run is Dictionary and not data.run.is_empty()


func save_run(run: Dictionary) -> void:
	data.run = run.duplicate(true)  # 판이 계속되며 바뀌는 배열을 그대로 물고 있으면 저장 뒤의 배치·판매·업그레이드가 섞인다
	save()


func clear_run() -> void:
	data.run = {}
	save()
