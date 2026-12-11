extends Node
## 배경음. Bgm.play("menu"|"battle") / Bgm.stop(). 같은 곡을 또 요청하면 그대로 둔다.
## 볼륨은 설정 SaveData.data.bgm_vol (0 이면 멈춤). 바꾼 뒤 refresh() 를 부르면 바로 반영된다.
## 곡은 assets/bgm/이름.mp3/.ogg — 같은 이름으로 덮어쓰면 교체된다.

var _want := ""  # 지금 화면이 원하는 곡 (스위치가 꺼져 있어도 기억)
var _player: AudioStreamPlayer


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	add_child(_player)


func play(name: String) -> void:
	if name == _want and _player.playing:
		return
	_want = name
	refresh()


func stop() -> void:
	_want = ""
	_player.stop()


## 볼륨이 바뀐 뒤 부른다: 재생 중이면 볼륨만 바로 바뀌고, 0 이면 멈춘다.
func refresh() -> void:
	var vol := int(SaveData.data.get("bgm_vol", 100))
	# -12.0 은 볼륨 100 일 때의 기준값 (효과음보다는 조용하게, 다만 폰에서 들리게)
	_player.volume_db = -12.0 + linear_to_db(maxi(vol, 1) / 100.0)
	var path := ""
	for ext in ["ogg", "mp3"]:
		if ResourceLoader.exists("res://assets/bgm/%s.%s" % [_want, ext]):
			path = "res://assets/bgm/%s.%s" % [_want, ext]
	if _want == "" or vol <= 0 or path == "":
		_player.stop()
		return
	if _player.playing and _player.stream != null and _player.stream.resource_path == path:
		return
	_player.stream = load(path)
	_player.stream.loop = true
	_player.play()
