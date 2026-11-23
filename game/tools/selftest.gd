extends SceneTree
## 족보 판정이 프로토타입과 같은지 검사한다 (headless). 실패하면 종료 코드 1.
## 정답 데이터 hand_fixture.json 은 gen_hand_fixture.js 가 프로토타입 HTML 코드를 직접 실행해 만든 것.
## 실행: godot --headless --path game --script res://tools/selftest.gd


func _initialize() -> void:
	var fails := _hands()
	await process_frame  # 오토로드·씬 _ready 가 돈 뒤
	fails += _smoke()
	if fails:
		print("SELFTEST FAILED: %d" % fails)
		quit(1)
	else:
		print("SELFTEST OK")
		quit(0)


func _hands() -> int:
	var cases = JSON.parse_string(FileAccess.get_file_as_string("res://tools/hand_fixture.json"))
	var fails := 0
	var per_rank := {}
	for c in cases:
		var h := []
		for cv in c.hand:
			h.append({"v": int(cv[0]), "s": cv[1]})
		var res := Poker.eval_hand(h)
		var want_is: Array = c.is.map(func(i): return int(i))
		var kv := Poker.key_value(h, res[0], res[1])
		var u := Poker.make_unit(h, res[0], res[1])
		var ok: bool = res[0] == int(c.rank) and res[1] == want_is and kv == int(c.kv) \
			and u.role == c.role and u.suit in c.suits and u.rank == res[0]
		if not ok:
			fails += 1
			if fails <= 10:
				print("FAIL ", c, " -> ", res, " kv=", kv, " unit=", u)
		per_rank[res[0]] = per_rank.get(res[0], 0) + 1
	print("hand cases: %d, per rank: %s" % [cases.size(), per_rank])
	return fails


## 게임 화면을 띄워 소환·시작만 반복해 한 판을 끝까지 돌린다 (런타임 오류는 로그의 SCRIPT ERROR 로 확인).
## 업그레이드·배치 조정 없이 몇 라운드까지 가는지도 출력
func _smoke() -> int:
	var g = load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.speed = 2
	for frame in 60 * 60 * 120:
		if g.phase == "prep":
			g.summon()
			g.start_wave()
		elif g.phase == "over":
			break
		g.step(g.FIXED_DT)
	print("smoke: phase=%s round=%d wall=%.1f chips=%d" % [g.phase, g.round_no, g.wall, g.chips])
	var ended: bool = g.phase == "over"
	g.free()
	return 0 if ended else 1
