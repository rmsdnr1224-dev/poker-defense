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
	fails += _scripts()
	fails += _assets()
	fails += _save_resume(sd, root.get_node("Game"))
	fails += _vol_migrate(sd)
	fails += _smoke()
	fails += _company_sequence()
	fails += _wall_survival()
	fails += _wall_stacks()
	fails += _lane_spread()
	fails += _practice_and_merge(sd, root.get_node("Game"))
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


## 일반 적 순번은 매 웨이브 0부터 시작하고 숙적은 세지 않는다.
## 기존 전투 난수는 모든 적의 좌우 위치 1회, 일반 적의 속도 1회뿐이다.
func _company_sequence() -> int:
	var g = load("res://scenes/game.tscn").instantiate()
	g.autosave = false
	var fails := 0
	var draws := 0
	seed(20261124)
	for wave in range(1, Balance.LAST + 1):
		g.round_no = wave
		g.spawn_q.clear()
		g.enemies.clear()
		g._build_wave()
		var index := 0
		for entry in g.spawn_q:
			g._spawn(entry)
			var expected: float = Balance.WALL_HP / (10.0 if entry.boss else 60.0 * 120.0)
			if not is_equal_approx(float(g.enemies.back().atk), expected):
				print("FAIL 벽 피해량: R%d boss=%s" % [wave, entry.boss])
				fails += 1
			draws += 1
			if entry.boss:
				continue
			draws += 1
			if g.enemies.back().style != index % 8:
				print("FAIL 일반 적 외형: R%d #%d" % [wave, index])
				fails += 1
				break
			index += 1
	var actual := randi()
	seed(20261124)
	for i in draws:
		randf()
	if actual != randi():
		print("FAIL 적 등장 난수 소비량 변경")
		fails += 1
	g.free()
	return fails


## 실제 고정 스텝으로 벽에 붙은 적의 누적 피해를 검사한다 (유닛 없음).
func _wall_survival() -> int:
	var g = load("res://scenes/game.tscn").instantiate()
	g.autosave = false
	root.add_child(g)
	var fails := 0
	for scenario in [[60, false, 120.0], [1, true, 10.0], [2, true, 5.0], [4, true, 2.5]]:
		g.new_game()
		g.autosave = false
		g.round_no = 52 if scenario[1] else 20
		g.phase = "wave"
		g.spawn_q.clear()
		for i in int(scenario[0]):
			g._spawn({"boss": scenario[1], "suit": Balance.SUITS[0]})
			g.enemies.back().y = Balance.WALL_Y
		var steps := 0
		var target: float = float(scenario[2])
		while g.phase == "wave" and steps <= int(target / g.FIXED_DT) + 1:
			g._wave_step(g.FIXED_DT)
			steps += 1
		var seconds: float = steps * g.FIXED_DT
		print("벽 생존 검사: %d, boss=%s, %.3f초" % [scenario[0], scenario[1], seconds])
		if g.phase != "over" or absf(seconds - target) > g.FIXED_DT * 1.01:
			fails += 1
			print("FAIL 벽 생존 시간: 기대 %.3f초" % target)
	g.free()
	return fails


## A86: 칩벽 더미는 벽 체력만큼만 남고, 맞은 곳부터 무너지며, 저장값으로 복원된다
func _wall_stacks() -> int:
	var g = load("res://scenes/game.tscn").instantiate()
	g.autosave = false
	root.add_child(g)
	var fails := 0
	var total: int = g.STACKS * g.LAYERS
	g.new_game()
	if total != 100 or g.chips_left != 100 or _sum(g.stack_heights) != 100 or not g.falling_chips.is_empty():
		fails += 1
		print("FAIL 칩벽 시작 상태: %d개, 낙하 %d" % [g.chips_left, g.falling_chips.size()])
	var xs := [0.0, Balance.WORLD_W * 0.5, Balance.WORLD_W]
	var hp: float = Balance.WALL_HP
	var i := 0
	while hp > 0.0:
		hp = maxf(hp - 0.3, 0.0)
		g.wall = hp
		var before: int = g.chips_left
		g._damage_stacks(xs[i % 3])
		i += 1
		var in_range := true
		for h in g.stack_heights:
			in_range = in_range and h >= 0 and h <= g.LAYERS
		if not in_range or _sum(g.stack_heights) != g.chips_left or g.chips_left != g._chip_target() or g.chips_left > before:
			fails += 1
			print("FAIL 칩벽 손상: 벽 %.1f, 칩 %d, 합 %d" % [hp, g.chips_left, _sum(g.stack_heights)])
			break
	if g.chips_left != 0 or g.falling_chips.size() != total:
		fails += 1
		print("FAIL 칩벽 전부 붕괴: 남은 %d, 낙하 %d" % [g.chips_left, g.falling_chips.size()])
	# 첫 칩은 맞은 x 의 더미에서 떨어진다 (가운데는 9·10번 더미 사이)
	for case in [[xs[0], [0]], [xs[1], [9, 10]], [xs[2], [g.STACKS - 1]]]:
		g._reset_stacks()
		g.wall = Balance.WALL_HP - 1.0
		g._damage_stacks(case[0])
		if g.falling_chips.size() != 1 or not int(g.falling_chips[0].x) in case[1]:
			fails += 1
			print("FAIL 칩벽 피격 위치: x=%.0f -> %s" % [case[0], g.falling_chips])
	# 복원 (이어하기처럼 new_game → wall → _restore_stacks). 저장값은 JSON 처럼 실수
	var saved := []
	saved.resize(g.STACKS)
	saved.fill(0.0)
	for k in 8:
		saved[k] = 5.0
	saved[8] = 4.0
	var full := []
	full.resize(g.STACKS)
	full.fill(5.0)
	for case in [[saved, true], [full, false], [null, false]]:
		g.new_game()
		g.wall = 44.0
		g._restore_stacks(case[0])
		var ok: bool = g.chips_left == g._chip_target() and _sum(g.stack_heights) == g.chips_left and g.falling_chips.is_empty()
		if case[1]:
			ok = ok and Array(g.stack_heights) == saved.map(func(v): return int(v))
		if not ok:
			fails += 1
			print("FAIL 칩벽 복원: %s -> %s, 낙하 %d" % [case[0], g.stack_heights, g.falling_chips.size()])
	g.free()
	print("칩벽 검사: %s" % ("OK" if fails == 0 else "실패 %d" % fails))
	return fails


func _sum(a: PackedInt32Array) -> int:
	var n := 0
	for v in a:
		n += v
	return n


## A87: 벽 앞에서 적이 5자리에 고르게 나뉘어 서고 길을 벗어나지 않는다 (유닛 없음)
func _lane_spread() -> int:
	var g = load("res://scenes/game.tscn").instantiate()
	g.autosave = false
	root.add_child(g)
	var fails := 0
	seed(20261225)
	for boss in [false, true]:
		g.new_game()
		g.round_no = 52 if boss else 20  # 숙적 체력은 숙적 라운드에만 있다
		g.phase = "wave"
		g.spawn_q.clear()
		for i in (1 if boss else 25):
			g._spawn({"boss": boss, "suit": Balance.SUITS[0]})
		var arrived := false
		var off_road := 0.0  # 걷는 동안 길 가장자리를 넘은 최대 거리
		for step in 60 * 120:
			g.wall = Balance.WALL_HP  # 도착 전에 벽이 무너지지 않게
			g._wave_step(g.FIXED_DT)
			arrived = true
			for e in g.enemies:
				var half: float = Balance.PATH_W * Balance.CELL * 0.5 + g.MOUTH_EXTRA * g.S * g._flare(e.y)
				off_road = maxf(off_road, absf(e.x - g.path_x(e.y)) - half)
				arrived = arrived and e.y <= Balance.WALL_Y + 14
			if arrived:
				break
		if g.enemies.size() != (1 if boss else 25) or not arrived or off_road > 0.01:
			fails += 1
			print("FAIL 적 이동: boss=%s 도착=%s 길 밖 %.1f" % [boss, arrived, off_road])
		var counts := [0, 0, 0, 0, 0]
		for e in g.enemies:
			if boss:
				if e.x - 24 * g.S < 0.0 or e.x + 24 * g.S > Balance.WORLD_W:
					fails += 1
					print("FAIL 숙적 화면 밖: x=%.1f" % e.x)
				continue
			var lane: int = e.lane
			if lane < 0 or lane > 4:
				fails += 1
				print("FAIL 적 자리 번호: %d" % lane)
				continue
			counts[lane] += 1
			var want: float = Balance.WORLD_W * 0.5 + (lane - 2) * g.LANE_STEP
			if absf(e.x - want) > g.LANE_STEP * 0.5:
				fails += 1
				print("FAIL 적 자리 위치: lane %d x=%.1f (기대 %.1f)" % [lane, e.x, want])
		if not boss and counts != [5, 5, 5, 5, 5]:
			fails += 1
			print("FAIL 적 자리 분배: %s" % [counts])
	g.free()
	print("적 자리 검사: %s" % ("OK" if fails == 0 else "실패 %d" % fails))
	return fails


## 실제 연습판 UI의 플레이 흐름과 기존 저장/기록의 격리, 조합 조건을 검사.
func _practice_and_merge(sd: Node, game: Node) -> int:
	var backup: Dictionary = sd.data.duplicate(true)
	sd.data.tutorial_done = false
	var old_run: Dictionary = sd.data.run.duplicate(true)
	var old_stats: Dictionary = sd.data.stats.duplicate(true)
	game.practice_requested = true
	game.practice_replay = false
	var g = load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	var fails := 0
	if not g.practice_mode or g.practice_step != g.Practice.KEEP or g.autosave or not g.practice_intro.visible:
		fails += 1
	g.practice_intro.hide()
	g.step(10.0)
	if g.timer != Balance.PREP or sd.data.run != old_run:
		fails += 1
	g.summon()  # 교체 전에는 소환 불가
	if g.summoned:
		fails += 1
	var ally: Vector2i = g.PRACTICE_ALLY
	var first = g.grid[ally.y][ally.x]
	if first == null or first.rank != 1 or first.role != "근접" or first.suit != "♠":
		fails += 1
	g.card_act(0, true)
	g.card_act(1, true)
	if g.practice_step != g.Practice.KEEP or g.hand[0].v != 2 or g.hand[1].v != 2:
		fails += 1
	g.swap_all()
	g.card_act(2, true)
	if g.practice_step != g.Practice.KEEP or g._practice_target() != g.top_btns[1]:
		fails += 1
	g.top_btns[1].pressed.emit()
	if g.practice_step != g.Practice.SWAP or g.bot_btns[2].disabled or g.card_st[1] != "kept":
		fails += 1
	g.bot_btns[2].pressed.emit()
	if g.practice_step != g.Practice.SUMMON or g.sum_btn.disabled or g.hand[2].v == 5:
		fails += 1
	if Poker.eval_hand(g.hand)[0] != 1:
		fails += 1
	g.summon()
	if g.practice_step != g.Practice.PLACE or g.pending.size() != 1:
		fails += 1
	g.on_field(g._cell_rect(ally.x, ally.y).get_center())
	g.on_field(Vector2(g.path_x(g.row_y(3)), g.row_y(3)))
	var c := Vector2i(3, 3)
	var at: Vector2 = g._cell_rect(c.x, c.y).get_center()
	g.on_field(at)
	if g.practice_step != g.Practice.UPGRADE or g.grid[c.y][c.x] == null:
		fails += 1
	else:
		var u = g.grid[c.y][c.x]
		var rank: int = u.rank
		var role: String = u.role
		var suit: String = u.suit
		if rank != 1 or role != "근접" or suit != "♠" or g._merge_materials(c) != [ally]:
			fails += 1
		var before: Array = g.grid.duplicate(true)
		g.upgrade(role)
		if g.grid != before:
			fails += 1
			print("FAIL 연습판 강화로 배치 유닛 변경")
		if g.practice_step != g.Practice.SELECT or g.lv[role] != 1 or g._merge_materials(c).size() != 1:
			fails += 1
		if g.sel_u != g.NONE:
			fails += 1
		g.on_field(at)
		if g.practice_step != g.Practice.MERGE or g.sel_u != c or g.act_merge.disabled:
			fails += 1
		g._request_merge()
		g.merge_dim.hide()
		if g._practice_target() != g.act_merge or g.grid[ally.y][ally.x] == null:
			fails += 1
		g._request_merge()
		if not g.merge_dim.visible:
			fails += 1
		g._confirm_merge()
		if g.practice_step != g.Practice.DONE or g.grid[c.y][c.x].rank != rank or u.get("plus", 0) != 1 or g.grid[c.y][c.x].suit != suit or g.grid[c.y][c.x].role != role:
			fails += 1
		if g.grid[ally.y][ally.x] != null or g.grid[c.y].filter(func(v): return v != null).size() != 1:
			fails += 1
	if sd.data.run != old_run or sd.data.stats != old_stats or sd.data.tutorial_done:
		fails += 1
	g.start_wave()
	if g.practice_mode or not sd.data.tutorial_done or g.round_no != 1 or g.chips != Balance.START_CHIPS or g.grid.any(func(row): return row.any(func(u): return u != null)):
		fails += 1
	if sd.data.stats != old_stats:
		fails += 1
	g.autosave = false
	g.sel_u = Vector2i(0, 0)
	var unit := {"suit":"♠","rank":1,"role":"근접","cd":0.0,"atk_t":0.0}
	g.grid[0][0] = unit
	for change in [{"role":"마법"}, {"rank":2}, {"plus":1}]:
		g.grid[0][1] = unit.merged(change, true)
		if not g._merge_materials(g.sel_u).is_empty():
			fails += 1
	# 문양은 달라도 조합된다. 같은 문양이 뒤에 있어도 재료로 먼저 쓰고, 결과는 선택한 유닛의 문양
	g.grid[0][1] = unit.merged({"suit":"♥"}, true)
	g.grid[0][2] = unit.duplicate()
	if g._merge_materials(g.sel_u) != [Vector2i(2, 0)]:
		fails += 1
	g.grid[0][2] = null
	for suit in Balance.SUITS:
		unit.erase("plus")
		g.grid[0][1] = unit.merged({"suit":suit}, true)
		g._request_merge()
		if not g.merge_dim.visible:
			fails += 1
		g._confirm_merge()
		if unit.suit != "♠" or unit.get("plus", 0) != 1 or g.grid[0][1] != null:
			fails += 1
	unit.erase("plus")
	g.grid[0][1] = unit.duplicate()
	g.phase = "over"
	g._confirm_merge()
	if g.grid[0][1] == null:
		fails += 1
	# 전투 중 조합: 확인 창이 떠 있으면 전투가 멈추고, 공격 대기 시간은 유지되고, 저장은 하지 않는다
	g.phase = "wave"
	g.autosave = true
	unit.cd = 0.5
	g.render()
	var saved_run: Dictionary = sd.data.run.duplicate(true)
	g._request_merge()
	var wave_at: float = g.wave_t
	g.step(1.0)
	if not g.merge_dim.visible or g.act_merge.disabled or g.wave_t != wave_at:
		fails += 1
	g._confirm_merge()
	if g.grid[0][1] != null or unit.get("plus", 0) != 1 or unit.cd != 0.5 or sd.data.run != saved_run:
		fails += 1
	g.autosave = false
	unit.cd = 0.0
	g.phase = "prep"
	g.grid[0][1] = {"suit":"♠","rank":1,"role":"근접","cd":0.0,"atk_t":0.0}  # 단계만 다르면 이유를 보여 준다
	g.render()
	if not g.act_merge.disabled or g.act_merge.text != "단계가 달라요":
		fails += 1
	g.grid[0][1] = null
	# 소환한 유닛을 배치하면 3초 뒤 전투가 시작된다 (배치 전에는 줄지 않는다)
	g.start_prep()
	g.summon()
	if g.timer != Balance.PREP:
		fails += 1
	g.on_field(g._cell_rect(4, 5).get_center())
	if g.pending or g.timer != Balance.PLACED_PREP or g.phase != "prep":
		fails += 1
	g.step(2.9)
	if g.phase != "prep":
		fails += 1
	g.step(0.2)
	if g.phase != "wave":
		fails += 1
	g.start_prep()
	if g.timer != Balance.PREP:
		fails += 1
	g.grid[5][4] = null
	# 일시정지 중에는 계속하기와 족보만 남고, 설정 창에서 돌아오면 가림막도 사라진다
	g._toggle_pause()
	if not g.pause_dim.visible or not g.speed_btn.disabled or g.pause_btn.disabled:
		fails += 1
	g._toggle_pause()
	g._open_menu()
	if g.pause_dim.visible or not g.paused:
		fails += 1
	g._restart_cancel()
	if g.pause_dim.visible or g.paused or g.speed_btn.disabled:
		fails += 1
	g.sel_u = Vector2i(0, 0)
	for rank in Balance.RANKS.size():
		unit.rank = rank
		unit.erase("plus")
		var base: float = g.unit_stat(unit).dmg
		for level in range(1, 4):
			g.grid[0][1] = unit.duplicate()
			g._confirm_merge()
			if unit.get("plus", 0) != level or unit.rank != rank or g.grid[0][1] != null:
				fails += 1
			if not is_equal_approx(g.unit_stat(unit).dmg, base * [1.0, 2.0, 4.5, 10.0][level]):
				fails += 1
			if g._unit_of(JSON.parse_string(JSON.stringify(unit)), true).get("plus", 0) != level:
				fails += 1
		g.grid[0][1] = unit.duplicate()
		g._confirm_merge()
		if unit.get("plus", 0) != 3 or g.grid[0][1] == null:
			fails += 1
	g.free()
	sd.data = backup
	sd.save()
	print("연습판·조합 검사: ", "OK" if fails == 0 else "FAIL %d" % fails)
	return fails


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


## A6: 코드가 쓰는 에셋이 모두 있고 규격(프레임 크기 × 프레임 수)이 맞는지 (docs/art/ui-spec.md, style-guide-v2 1-3)
## 이름이 틀리거나 프레임 수가 달라지면 화면에서만 티가 나므로 여기서 잡는다
func _assets() -> int:
	var want := [["enemy_all_soldier_walk", 16, 16, 2], ["map_all_floor", 240, 510, 1], ["map_all_road", 60, 510, 1],
		["enemy_all_company_walk", 16, 16, 32],
		["map_all_high", 30, 30, 1], ["map_all_narrow", 30, 30, 1],
		["fx_all_rank_base", 28, 8, 10], ["fx_all_sparkle", 5, 5, 4], ["fx_all_slash", 16, 16, 4],
		["fx_all_arrow", 8, 3, 1], ["fx_all_magic_ring", 52, 52, 5], ["fx_all_chip_shard", 3, 3, 4],
		["fx_all_burst", 64, 64, 4], ["card_all_front", 40, 44, 1], ["card_all_back", 40, 44, 1],
		["ui_all_hud", 12, 12, 6], ["ui_all_role8", 8, 8, 3], ["ui_all_role12", 12, 12, 3],
		["ui_all_medal", 12, 12, 4], ["ui_all_suits_5x5", 5, 5, 4], ["ui_all_suits_7x7", 7, 7, 4],
		["ui_all_boss_ribbon", 200, 28, 1], ["ui_all_startbg", 240, 427, 1], ["ui_all_logo_frame", 200, 54, 1],
		["ui_all_appicon", 24, 24, 1]]
	for k in ["normal", "press", "go", "danger"]:
		want.append(["ui_all_btn_" + k, 16, 16, 1])
	for k in ["card", "confirm", "sell"]:
		want.append(["ui_all_panel_" + k, 24, 24, 1])
	for i in 4:
		var suit: String = Balance.SUITS[i]
		var en: String = Balance.SUIT_EN[suit]
		want.append(["ui_%s_%s_face" % [en, Balance.BOSS_EN[suit]], 32, 32, 1])
		for role in Balance.ROLES:
			var r: String = Balance.ROLE_EN[role]
			for tier in ["", "_t2", "_t3"]:  # 패 등급 3티어 몸통 (백로그 13)
				want.append(["unit_%s_%s%s_idle" % [en, r, tier], 24, 24, 2])
				want.append(["unit_%s_%s%s_attack" % [en, r, tier], 24, 24, 2])
				want.append(["ui_%s_%s%s_mini" % [en, r, tier], 16, 16, 1])
		for tag in ["walk", "attack"]:  # 숙적 태그는 walk+attack 만 (결정 45)
			want.append(["boss_%s_%s_%s" % [en, Balance.BOSS_EN[suit], tag], 48, 48, 2])
	for i in 4:
		want.append(["wall_all_chips_%d" % (i + 1), 240, 20, 1])
	for t in Balance.TAG:  # 등급 장식 덧그림 10종 (결정 61)
		want.append(["rankmark_all_%s" % t.to_lower(), 24, 24, 1])
	var fails := 0
	for w in want:
		var path: String = UI.asset_path(w[0])
		var t = load(path) if ResourceLoader.exists(path) else null
		if t == null:
			fails += 1
			print("FAIL 에셋 없음: ", path)
		elif t.get_width() != w[1] * w[3] or t.get_height() != w[2]:
			fails += 1
			print("FAIL 에셋 규격: %s = %d×%d (기대 %d×%d, %d프레임)" % [
				w[0], t.get_width(), t.get_height(), w[1] * w[3], w[2], w[3]])
	print("에셋 검사: %d개, %s" % [want.size(), "OK" if fails == 0 else "실패 %d" % fails])
	return fails



## 모든 .gd 가 파싱되는지 (화면 스크립트는 headless 검사에서 안 불려 에러가 숨는다)
func _scripts() -> int:
	var fails := 0
	var n := 0
	for dir in ["res://scripts", "res://autoload", "res://tools"]:
		for f in ResourceLoader.list_directory(dir):
			if not f.ends_with(".gd"):
				continue
			n += 1
			if load(dir + "/" + f) == null:
				fails += 1
				print("FAIL 스크립트 파싱: ", dir + "/" + f)
	print("스크립트 검사: %d개, %s" % [n, "OK" if fails == 0 else "실패 %d" % fails])
	return fails

## 중간 저장 → 이어하기 → 판 끝나면 삭제 (백로그 6번). 실제 save.json 을 쓴다 (_initialize 가 원래 값 복구)
func _save_resume(sd: Node, gm: Node) -> int:
	var fails := 0
	var g = load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	if g._placing():
		fails += 1
	g.sel_u = Vector2i(0, 0)
	if not g._placing():
		fails += 1
	g.sel_u = g.NONE
	for row in Balance.ROWS:
		for col in Balance.COLS:
			var rect: Rect2 = g._cell_rect(col, row).grow(g.S)
			if rect.size.x != Balance.CELL or fmod(rect.position.x, Balance.CELL) != 0.0:
				fails += 1
			if g.cell_at(Vector2(g.col_x(col, row), g.row_y(row))) != Vector2i(col, row):
				fails += 1
	for i in 5:
		var lane: int = g._choose_lane(0.0)
		for enemy in g.enemies:
			if enemy.lane == lane:
				fails += 1
		g.enemies.append({"lane": lane, "hp": 1.0})
	g.enemies.clear()
	g.round_no = 7
	g.chips = 321
	g._reset_stacks()
	g.wall = 99.5
	g._damage_stacks(342.0)
	if g.chips_left != 100 or not g.falling_chips.is_empty():
		fails += 1
	for hp in range(99, -1, -1):
		g.wall = float(hp)
		g._damage_stacks(342.0)
		if g.chips_left != hp or g.falling_chips.size() != 100 - hp:
			fails += 1
			print("FAIL 칩벽 누적 손상 ", hp)
			break
	g._reset_stacks()
	g.wall = 44.0
	g._damage_stacks(378.0)
	var saved_heights: PackedInt32Array = g.stack_heights.duplicate()
	g.lv["마법"] = 2
	g.grid[3][2] = {"suit": "♥", "rank": 5, "plus": 3, "role": "마법", "cd": 0.0, "atk_t": 0.0}
	g._autosave()
	g.lv["마법"] = 9  # 저장한 뒤의 변화는 저장값에 섞이지 않아야 한다
	g.grid[3][2].plus = 0
	if not sd.has_run():
		fails += 1
		print("FAIL 정비 시간 자동 저장이 안 됨")
	g.free()
	sd.load_data()  # 파일에서 다시 읽어 JSON 왕복(숫자 → 실수)까지 확인
	gm.resume_run = true
	var g2 = load("res://scenes/game.tscn").instantiate()
	root.add_child(g2)
	if g2.chips_left != 44 or g2.stack_heights != saved_heights or not g2.falling_chips.is_empty():
		fails += 1
		print("FAIL 칩벽 높이 복원")
	var u = g2.grid[3][2]
	var ok: bool = g2.round_no == 7 and g2.chips == 321 and absf(g2.wall - 44.0) < 0.01 \
		and g2.lv["마법"] == 2 and u != null and u.rank == 5 and u.get("plus", 0) == 3 and u.suit == "♥" and u.role == "마법" \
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


## 옛 저장 파일(소리가 켜기/끄기뿐)이 0~100 볼륨으로 옮겨지는지. 실제 save.json 을 쓰고 원래 값으로 되돌린다
func _vol_migrate(sd: Node) -> int:
	var fails := 0
	var backup = sd.data.duplicate(true)
	# [저장 파일 내용, 바라는 sfx_vol, 바라는 bgm_vol]
	for case in [[{"sfx": false, "bgm": true}, 0, 100], [{}, 100, 100], [{"sfx_vol": 70, "bgm_vol": "깨짐"}, 70, 100]]:
		FileAccess.open(sd.SAVE_PATH, FileAccess.WRITE).store_string(JSON.stringify(case[0]))
		sd.data.sfx_vol = 100  # 새로 켠 것처럼 (load_data 는 기본값을 되돌리지 않는다)
		sd.data.bgm_vol = 100
		sd.load_data()
		if int(sd.data.sfx_vol) != case[1] or int(sd.data.bgm_vol) != case[2] or sd.data.has("sfx"):
			fails += 1
			print("FAIL 소리 볼륨 옮기기: %s -> %s/%s" % [case[0], sd.data.sfx_vol, sd.data.bgm_vol])
	sd.data = backup
	sd.save()
	print("소리 볼륨 검사: %s" % ("OK" if fails == 0 else "실패 %d" % fails))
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
