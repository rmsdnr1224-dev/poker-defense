extends Node
## 효과음. Sfx.play("이름") → assets/sfx/이름.wav. 설정 SaveData.data.sfx 로 끈다.
## 같은 소리가 겹쳐 쏟아지지 않게 이름별 최소 간격(초)을 둔다.

const GAP := {"slash": 0.08, "arrow": 0.08, "magic": 0.15, "hit": 0.3, "place": 0.08}
var _cache := {}
var _last := {}


func play(name: String) -> void:
	if name == "" or not SaveData.data.get("sfx", true):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last.get(name, -9.0) < GAP.get(name, 0.03):
		return
	_last[name] = now
	if not _cache.has(name):
		_cache[name] = load("res://assets/sfx/%s.wav" % name)
	var p := AudioStreamPlayer.new()
	p.stream = _cache[name]
	p.volume_db = -2.0  # 폰에서 작게 들려서 올림 (wav 는 import 에서 normalize)
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()
	# 소리 장치가 없거나 막힌 환경(웹 첫 터치 전)에서는 finished 가 안 와서 쌓인다 → 보험
	get_tree().create_timer(5.0).timeout.connect(p.queue_free)  # p 가 먼저 사라지면 연결도 함께 끊긴다
