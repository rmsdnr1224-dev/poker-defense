extends Node
## 효과음. Sfx.play("이름") → assets/sfx/이름.ogg (없으면 .wav). 볼륨은 설정 SaveData.data.sfx_vol (0 = 안 울림).
## 같은 소리가 겹쳐 쏟아지지 않게 이름별 최소 간격(초)을 둔다.

const GAP := {"slash": 0.08, "arrow": 0.08, "magic": 0.15, "hit": 0.3, "place": 0.08}
var _cache := {}
var _last := {}


func play(name: String) -> void:
	var vol := int(SaveData.data.get("sfx_vol", 100))
	if name == "" or vol <= 0:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last.get(name, -9.0) < GAP.get(name, 0.03):
		return
	_last[name] = now
	if not _cache.has(name):
		# kenney CC0 는 ogg, 자체 합성은 wav — 둘 다 받는다
		var path := "res://assets/sfx/%s.ogg" % name
		if not ResourceLoader.exists(path):
			path = "res://assets/sfx/%s.wav" % name
		_cache[name] = load(path)
	var p := AudioStreamPlayer.new()
	p.stream = _cache[name]
	# -2.0 은 볼륨 100 일 때의 기준값 (폰에서 작게 들려서 올림, wav 는 import 에서 normalize)
	p.volume_db = -2.0 + linear_to_db(vol / 100.0)
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()
	# 소리 장치가 없거나 막힌 환경(웹 첫 터치 전)에서는 finished 가 안 와서 쌓인다 → 보험
	get_tree().create_timer(5.0).timeout.connect(p.queue_free)  # p 가 먼저 사라지면 연결도 함께 끊긴다
