extends SceneTree
## 성능 측정(백로그 10): 봇이 벽 무적으로 후반까지 두고, 45라운드부터 step(FIXED_DT) 시간을 잰다. 수치·전투 코드는 안 바꿈.
##   godot --headless --path game --script res://tools/perf_test.gd
const B := preload("res://scripts/balance.gd")
const FROM := 45


func _initialize() -> void:
	await process_frame
	seed(20261124)
	var g = load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.autosave = false
	g.new_game()
	g.speed = 2
	var ms := []
	var max_en := 0
	var max_fx := 0
	var max_u := 0
	var by_round := {}
	for frame in 60 * 60 * 120:
		if g.phase == "over" or (g.round_no >= B.LAST and g.phase == "over"):
			break
		if g.phase == "prep":
			for r in B.ROLES:
				for _k in 20:
					if g.up_cost(r) > g.chips:
						break
					g.upgrade(r)
			var hand: Array = g.hand
			var ev := Poker.eval_hand(hand)
			var keep: Array = [0, 1, 2, 3, 4] if ev[0] >= B.EDGE_FROM else (ev[1] if ev[0] >= 1 else [])
			for i in B.HAND_SIZE:
				g.card_act(i, not keep.has(i))
			g.summon()
			g.start_wave()
		g.wall = B.WALL_HP  # 무적: 끝까지 가서 최대 부하를 만들기 위함
		var t0 := Time.get_ticks_usec()
		g.step(g.FIXED_DT)
		var dt := (Time.get_ticks_usec() - t0) / 1000.0
		if g.round_no >= FROM:
			ms.append(dt)
			max_en = maxi(max_en, g.enemies.size())
			max_fx = maxi(max_fx, g.fx.size())
			var u := 0
			for row in g.grid:
				for c in row:
					if c:
						u += 1
			max_u = maxi(max_u, u)
			by_round[g.round_no] = by_round.get(g.round_no, 0) + 1
		if g.round_no > B.LAST:
			break
	ms.sort()
	var n := ms.size()
	var sum := 0.0
	for x in ms:
		sum += x
	print("PERF R%d~: %d 프레임 / 평균 %.3f ms / 중간 %.3f / 상위1%% %.3f / 최대 %.3f" % [
		FROM, n, sum / maxi(1, n), ms[n / 2], ms[int(n * 0.99)], ms[-1]])
	print("PERF 최대 적 %d / 유닛 %d / fx %d / 도달 R%d / 라운드별 프레임 %s" % [max_en, max_u, max_fx, g.round_no, by_round])
	print("PERF DONE")
	quit(0)
