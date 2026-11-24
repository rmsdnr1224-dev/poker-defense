extends SceneTree
## 족보 판정이 프로토타입과 같은지 검사한다 (headless). 실패하면 종료 코드 1.
## 정답 데이터 hand_fixture.json 은 gen_hand_fixture.js 가 프로토타입 HTML 코드를 직접 실행해 만든 것.
## 실행: godot --headless --path game --script res://tools/selftest.gd


func _initialize() -> void:
	var fails := _hands()
	await process_frame  # 오토로드·씬 _ready 가 돈 뒤
	# 오토로드는 --script 로 돌리는 스크립트에서 전역 이름으로 안 보여 노드로 가져온다
	var sd := root.get_node("SaveData")
	var backup = sd.data.run.duplicate(true) if sd.has_run() else {}  # 검사가 실제 저장을 지우지 않게
	fails += _save_resume(sd, root.get_node("Game"))
	fails += _smoke()
	if backup.is_empty():
		sd.clear_run()
	else:
		sd.save_run(backup)  # 원래 진행 중이던 판 복구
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


## 중간 저장 → 이어하기 → 판 끝나면 삭제 (백로그 6번). 실제 save.json 을 쓴다 (_initialize 가 원래 값 복구)
func _save_resume(sd: Node, gm: Node) -> int:
	var fails := 0
	var g = load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.round_no = 7
	g.chips = 321
	g.wall = 44.0
	g.lv["마법"] = 2
	g.grid[3][2] = {"suit": "♥", "rank": 5, "role": "마법", "cd": 0.0, "atk_t": 0.0}
	g._autosave()
	if not sd.has_run():
		fails += 1
		print("FAIL 정비 시간 자동 저장이 안 됨")
	g.free()
	sd.load_data()  # 파일에서 다시 읽어 JSON 왕복(숫자 → 실수)까지 확인
	gm.resume_run = true
	var g2 = load("res://scenes/game.tscn").instantiate()
	root.add_child(g2)
	var u = g2.grid[3][2]
	var ok: bool = g2.round_no == 7 and g2.chips == 321 and absf(g2.wall - 44.0) < 0.01 \
		and g2.lv["마법"] == 2 and u != null and u.rank == 5 and u.suit == "♥" and u.role == "마법" \
		and g2.hand.size() == Balance.HAND_SIZE and g2.phase == "prep"
	if not ok:
		fails += 1
		print("FAIL 이어하기 복원: R%d 칩%d 벽%.1f 마법Lv%s 유닛=%s" % [
			g2.round_no, g2.chips, g2.wall, g2.lv["마법"], u])
	g2.game_over(false)
	if sd.has_run():
		fails += 1
		print("FAIL 판이 끝났는데 이어하기 저장이 남아 있음")
	g2.free()
	print("save/resume 검사: %s" % ("OK" if fails == 0 else "실패 %d" % fails))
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
