extends Node
## 배경음. Bgm.play("menu"|"battle") / Bgm.stop(). 같은 곡을 또 요청하면 그대로 둔다.
## 설정 SaveData.data.bgm 으로 끈다 (끄면 멈추고, 켜면 refresh() 로 현재 화면의 곡을 다시 시작).
## 곡은 assets/bgm/이름.wav — 같은 이름으로 덮어쓰면 교체된다.

var _want := ""  # 지금 화면이 원하는 곡 (스위치가 꺼져 있어도 기억)
var _player: AudioStreamPlayer


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.volume_db = -12.0  # 효과음보다는 조용하게, 다만 폰에서 들리게
	add_child(_player)


func play(name: String) -> void:
	if name == _want and _player.playing:
		return
	_want = name
	refresh()


func stop() -> void:
	_want = ""
	_player.stop()


## 스위치가 바뀐 뒤 부른다: 꺼져 있으면 멈추고, 켜져 있으면 _want 곡을 (안 돌고 있으면) 시작.
func refresh() -> void:
	var path := "res://assets/bgm/%s.wav" % _want
	if _want == "" or not SaveData.data.get("bgm", true) or not ResourceLoader.exists(path):
		_player.stop()
		return
	if _player.playing and _player.stream != null and _player.stream.resource_path == path:
		return
	# 루프는 .wav.import 의 edit/loop_mode=1 로 처리한다 (압축 샘플은 코드로 샘플 수를 셀 수 없음)
	_player.stream = load(path)
	_player.play()
