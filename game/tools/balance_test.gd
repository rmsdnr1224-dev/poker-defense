extends SceneTree
## 밸런스 회귀 테스트 (백로그 5번). 봇이 여러 판을 자동으로 플레이해 통과율을 출력한다.
## 규칙·수치는 건드리지 않는다 — 결과만 출력하고 밸런스 조정은 총괄이 한다.
## 실행: tools\balance_test.ps1 [-Games 100] [-Seed 20261124]
##   godot --headless --path game --script res://tools/balance_test.gd -- --games 100 --seed 20261124

const B := preload("res://scripts/balance.gd")

# ---------- 봇 전략 값 (게임 수치가 아니라 '봇이 어떻게 노는지'. 바꿔도 게임 밸런스는 안 변함) ----------
const DRAW_SPAN := 4  # 4장 스트레이트 노림: 4장이 이 숫자 폭 안에 들어오면 유지 (거터샷 포함)
const SELL_KEEP := 12  # 약한 유닛 판매: 배치 유닛이 이보다 많을 때만 노페어를 판다
const SELL_RANK := 0  # 판매 대상 등급 (0 = 노페어)
const FRAME_CAP := 60 * 60 * 180  # 한 판 최대 시뮬레이션 프레임 (무한 루프 방지)
const CHECKS := [20, 26, 39]  # 통과율을 볼 라운드
const WEAK_LOW := 0.5  # '약한 덱' 기준: 원페어 이하 유닛 비율이 이보다 크면 (개발자 2026-12-15)
const PROGRESS := 25  # 몇 판마다 중간 경과를 찍을지
# 총괄 제시 목표치 (비교용 출력에만 씀)
const GOAL := "클리어 2~3% / 39통과 25~30% / (스트레이트 이상 0장) 26통과 약 40% · 39통과 0%"


func _initialize() -> void:
	var games := 100  # 기본 100판 (판당 약 11초). 더 보려면 --games 300
	var sd := 20261124
	var merge := false  # --merge: 공격 효율이 좋아질 때만 조합 시도
	var smart := false  # --bot smart: 자리가 꽉 찼을 때 약한 유닛을 팔고 새 유닛을 넣는다
	var no_up := false  # --no-up: 업그레이드를 하지 않는 봇 ('업글 안 한 덱은 26을 못 깬다' 확인용)
	var argv := OS.get_cmdline_user_args()
	for i in argv.size():
		if argv[i] == "--games" and i + 1 < argv.size():
			games = int(argv[i + 1])
		elif argv[i] == "--seed" and i + 1 < argv.size():
			sd = int(argv[i + 1])
		elif argv[i] == "--bot" and i + 1 < argv.size():
			smart = argv[i + 1] == "smart"
		elif argv[i] == "--merge":
			merge = true
		elif argv[i] == "--no-up":
			no_up = true
	await process_frame  # 오토로드·씬 _ready 가 돈 뒤
	seed(sd)  # 재현 가능: 같은 시드 = 같은 결과
	print("밸런스 회귀 테스트: %d판, 시드 %d" % [games, sd])
	print("봇: 페어 유지 · 4장 플러시/스트레이트 노림 · 노페어 판매(유닛 %d기 초과) · 전투력 비중 업그레이드%s" % [
		SELL_KEEP, (" · [smart] 자리 없으면 약한 유닛과 교체" if smart else "") + (" · [merge] 이득일 때 조합" if merge else "") + (" · [no-up] 업그레이드 안 함" if no_up else "")])
	var t0 := Time.get_ticks_msec()
	var g = load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.autosave = false  # 봇 300판 × 라운드마다 저장 파일을 쓰지 않게 (이어하기 저장도 건드리지 않음)
	var runs := []
	for n in games:
		runs.append(_play(g, smart, merge, no_up))
		if merge:
			print("RUN_JSON ", JSON.stringify(runs.back()))
		# 판마다 프레임을 한 번 흘려 queue_free 로 지우라고 한 노드(대기 줄 버튼 등)를 실제로 지운다.
		# 프레임을 안 흘리면 쌓이기만 해서 판이 갈수록 느려지고 300판에서는 메모리가 터졌다.
		# paused 로 감싸 시뮬레이션·난수는 건드리지 않는다 (같은 시드 = 같은 결과 유지)
		g.paused = true
		await process_frame
		g.paused = false
		if (n + 1) % PROGRESS == 0 and n + 1 < games:  # 300판은 오래 걸려서 중간 경과를 찍는다
			print("  ...%d/%d판, %d통과 %.1f%% (경과 %.0f초)" % [
				n + 1, games, CHECKS[-1], _rate(runs, CHECKS[-1]), (Time.get_ticks_msec() - t0) / 1000.0])
	g.free()
	_report(runs, Time.get_ticks_msec() - t0)
	quit(0)


## 한 판. 반환: {"round", "win", "big"} (big = 소환한 스트레이트 이상 유닛 수)
func _play(g, smart := false, merge := false, no_up := false) -> Dictionary:
	g.new_game()
	g.speed = 2  # new_game 이 저장값으로 되돌리므로 여기서. 같은 FIXED_DT 를 두 번 도는 것이라
	# 결과는 1배속과 같고 시뮬만 빨라짐 (결정 22)
	var big := 0
	var merges := 0
	var waste := 0  # 자리가 없어 자동 판매된 소환 유닛 수
	var waste_big := 0  # 그 중 스트레이트 이상
	var d26 = null  # 26라운드 웨이브 직전 덱 상태 (거기까지 못 가면 null)
	for frame in FRAME_CAP:
		if g.phase == "over":
			break
		if g.phase == "prep":
			if merge:
				merges += _merge_if_useful(g)
			_sell_weak(g)
			if not no_up:
				_upgrade(g)
			_cards(g)
			if g.pending and g.pending[0].rank >= B.EDGE_FROM:
				big += 1
			if smart:
				_make_room(g)
			var room := _empty_count(g)  # 자동 배치는 pending 앞에서부터 → 뒤쪽이 팔린다
			for k in range(room, g.pending.size()):
				waste += 1
				if g.pending[k].rank >= B.EDGE_FROM:
					waste_big += 1
			if g.round_no == CHECKS[1]:
				d26 = _deck_state(g, room)
			g.start_wave()
		g.step(g.FIXED_DT)
	return {"round": g.round_no, "win": g.phase == "over" and g.wall > 0, "big": big,
		"waste": waste, "waste_big": waste_big, "merges": merges, "d26": d26}


## 단순 봇 조합 전략: 현재 일반 적 방어력에서 한 타격 총 피해가 증가할 때만 실행.
## 실제 플레이어의 사거리·배치·숙적 상성 판단을 모델링하지 않는다.
func _merge_if_useful(g) -> int:
	var total := 0
	var enemy := {"arm": g.enemy_armor(g.round_no, false)}
	for _try in B.ROWS * B.COLS:
		var found := false
		for y in B.ROWS:
			for x in B.COLS:
				var c := Vector2i(x, y)
				var mats: Array[Vector2i] = g._merge_materials(c)
				if mats.size() != B.MERGE_COUNT - 1:
					continue
				var u = g.grid[y][x]
				var upgraded: Dictionary = u.duplicate()
				upgraded["plus"] = u.get("plus", 0) + 1
				var old: float = g.armored(g.unit_stat(u,c).dmg * g.mult(u,""),enemy)
				for m in mats:
					var material = g.grid[m.y][m.x]
					old += g.armored(g.unit_stat(material,m).dmg * g.mult(material,""),enemy)
				var after: float = g.armored(g.unit_stat(upgraded,c).dmg * g.mult(upgraded,""),enemy)
				if after <= old:
					continue
				g.sel_u = c
				g._confirm_merge()
				total += 1
				found = true
				break
			if found:
				break
		if not found:
			break
	g.sel_u = g.NONE
	return total


## 덱 상태: 원페어 이하 비율(low), 업그레이드 레벨 합(up). 대기 유닛 중 자리가 있는 것(앞쪽 room개)도 센다
func _deck_state(g, room: int) -> Dictionary:
	var units := []
	for row in g.grid:
		for u in row:
			if u:
				units.append(u)
	for k in mini(room, g.pending.size()):
		units.append(g.pending[k])
	var low := units.filter(func(u): return u.rank <= 1).size()
	var up := 0
	for r in B.ROLES:
		up += g.lv[r]
	return {"low": low / float(maxi(1, units.size())), "up": up, "n": units.size()}


# ---------- 봇 ----------

## 페어 이상은 유지, 노페어면 4장 플러시 → 4장 스트레이트 순으로 노리고 나머지는 교체
func _cards(g) -> void:
	var keep := _keep(g.hand)
	for i in B.HAND_SIZE:
		g.card_act(i, not keep.has(i))  # 교체 또는 확정 (한 번만 가능)
	g.summon()


func _keep(hand: Array) -> Array:
	var ev := Poker.eval_hand(hand)
	if ev[0] >= B.EDGE_FROM:  # 스트레이트 이상은 손대지 않음
		return [0, 1, 2, 3, 4]
	if ev[0] >= 1:  # 페어·투페어·트리플·풀하우스·포카드: 족보 카드 유지
		return ev[1]
	var by_suit := {}
	for i in hand.size():
		by_suit[hand[i].s] = by_suit.get(hand[i].s, []) + [i]
	for s in by_suit:
		if by_suit[s].size() == 4:  # 4장 플러시 노림 (남은 1장 교체)
			return by_suit[s]
	return _straight_draw(hand)


## 5장 중 4장이 서로 다르고 숫자 폭 DRAW_SPAN 안이면 그 4장 유지 (A 는 1 로도 봄)
func _straight_draw(hand: Array) -> Array:
	for drop in hand.size():
		var idx := []
		for i in hand.size():
			if i != drop:
				idx.append(i)
		for ace_low in [false, true]:
			var vs := idx.map(func(i): return 1 if ace_low and hand[i].v == 14 else hand[i].v)
			var uniq := []
			for v in vs:
				if not uniq.has(v):
					uniq.append(v)
			if uniq.size() == 4 and uniq.max() - uniq.min() <= DRAW_SPAN:
				return idx
	return []  # 노려 볼 게 없으면 전부 교체


func _empty_count(g) -> int:
	var n := 0
	for row in g.grid:
		for u in row:
			if u == null:
				n += 1
	return n


## [smart] 자리가 없으면, 새 유닛보다 약한 배치 유닛을 약한 순서로 팔아 자리를 만든다
func _make_room(g) -> void:
	for p in g.pending:
		if _empty_count(g) > 0:
			return
		var worst = null
		var worst_rank := 99
		for y in B.ROWS:
			for x in B.COLS:
				var u = g.grid[y][x]
				if u != null and u.rank < worst_rank:
					worst_rank = u.rank
					worst = Vector2i(x, y)
		if worst == null or worst_rank >= p.rank:
			return  # 배치된 유닛이 모두 새 유닛보다 세면 그대로 둔다
		g.sel_u = worst
		g.sell_selected()
		g.sel_u = g.NONE


## 유닛이 넉넉할 때만 노페어를 팔아 업그레이드 칩으로 돌린다
func _sell_weak(g) -> void:
	var cells := []
	var total := 0
	for y in B.ROWS:
		for x in B.COLS:
			var u = g.grid[y][x]
			if u == null:
				continue
			total += 1
			if u.rank == SELL_RANK:
				cells.append(Vector2i(x, y))
	for c in cells:
		if total <= SELL_KEEP:
			break
		g.sel_u = c
		g.sell_selected()
		total -= 1
	g.sel_u = g.NONE


## 전투력 비중(배치 유닛의 공격력 합 ÷ 비용)이 가장 큰 병과를 칩이 되는 만큼 올린다
func _upgrade(g) -> void:
	var w := {"근접": 0.0, "원거리": 0.0, "마법": 0.0}
	for row in g.grid:
		for u in row:
			if u:
				w[u.role] += B.POWER[u.rank] * B.ROLE_MOD[u.role].dm
	for _k in 20:  # 한 정비 시간에 올릴 수 있는 횟수 상한 (무한 루프 방지)
		var best := ""
		var best_score := 0.0
		for r in B.ROLES:
			var cost: int = g.up_cost(r)
			if w[r] <= 0.0 or cost > g.chips:
				continue
			var score: float = w[r] / cost
			if score > best_score:
				best_score = score
				best = r
		if best == "":
			return
		g.upgrade(best)


# ---------- 결과 ----------

func _rate(runs: Array, r: int) -> float:
	var ok := runs.filter(func(x): return x.win or x.round > r)
	return 100.0 * ok.size() / maxi(1, runs.size())


func _report(runs: Array, ms: int) -> void:
	var rounds := runs.map(func(x): return x.round)
	rounds.sort()
	var sum := 0
	for r in rounds:
		sum += r
	var wins := runs.filter(func(x): return x.win).size()
	var line := "전체 %d판:" % runs.size()
	for c in CHECKS:
		line += " %d통과 %.1f%%" % [c, _rate(runs, c)]
	print(line + " / 클리어 %.1f%% (%d판)" % [100.0 * wins / maxi(1, runs.size()), wins])
	print("도달 라운드: 평균 %.1f / 중간값 %d / 최저 %d / 최고 %d" % [
		sum / float(maxi(1, rounds.size())), rounds[rounds.size() / 2], rounds[0], rounds[-1]])
	var dry := runs.filter(func(x): return x.big == 0)
	if dry:
		var dl := "스트레이트 이상 0장 %d판 (%.1f%%):" % [dry.size(), 100.0 * dry.size() / runs.size()]
		for c in CHECKS:
			dl += " %d통과 %.1f%%" % [c, _rate(dry, c)]
		print(dl)
	else:
		print("스트레이트 이상 0장 판 없음")
	var bigs := 0
	for x in runs:
		bigs += x.big
	print("판당 스트레이트 이상 유닛 평균 %.2f기" % (bigs / float(maxi(1, runs.size()))))
	var w := 0
	var wb := 0
	for x in runs:
		w += x.waste
		wb += x.waste_big
	print("판당 자리 없어 자동 판매된 소환 평균 %.1f기 (그 중 스트레이트 이상 %.2f기)" % [
		w / float(maxi(1, runs.size())), wb / float(maxi(1, runs.size()))])
	# 죽은 라운드 분포 (보스 라운드에 몰리는지, 약한 덱이 그 전에 고르게 죽는지 보는 용도)
	var buckets := [[1, 12], [13, 13], [14, 20], [21, 25], [26, 26], [27, 38], [39, 39], [40, 51], [52, 52]]
	var hist := "죽은 라운드 분포:"
	for bk in buckets:
		var c := runs.filter(func(x): return not x.win and x.round >= bk[0] and x.round <= bk[1]).size()
		var nm: String = str(bk[0]) if bk[0] == bk[1] else "%d~%d" % [bk[0], bk[1]]
		hist += " %s=%d" % [nm, c]
	print(hist)
	if dry:
		var dh := "  (스트레이트 이상 0장 판만):"
		for bk in buckets:
			var c := dry.filter(func(x): return not x.win and x.round >= bk[0] and x.round <= bk[1]).size()
			var nm: String = str(bk[0]) if bk[0] == bk[1] else "%d~%d" % [bk[0], bk[1]]
			dh += " %s=%d" % [nm, c]
		print(dh)
	_report_26(runs)
	print("조합: 판당 평균 %.1f회" % (runs.reduce(func(a, x): return a + x.merges, 0) / float(runs.size())))
	print("목표치(총괄): " + GOAL)
	print("걸린 시간 %.1f초" % (ms / 1000.0))
	print("BALANCE TEST DONE")


## 26라운드 관문 확인: 26에 도착한 판을 덱 세기로 나눠 26 통과율을 본다 (개발자 2026-12-15 기준)
## 약한 덱 = 원페어 이하가 절반 넘음 또는 업그레이드 0
func _report_26(runs: Array) -> void:
	var at := runs.filter(func(x): return x.d26 != null)
	if at.is_empty():
		print("26 도착 판 없음")
		return
	var weak := at.filter(func(x): return x.d26.low > WEAK_LOW or x.d26.up == 0)
	var strong := at.filter(func(x): return not (x.d26.low > WEAK_LOW or x.d26.up == 0))
	var line := "26 도착 %d판 → 26통과 %.1f%%" % [at.size(), _rate(at, CHECKS[1])]
	line += " / 약한 덱(원페어 이하 %d%% 초과 또는 업글 0) %d판 %.1f%%" % [
		roundi(WEAK_LOW * 100), weak.size(), _rate(weak, CHECKS[1]) if weak else 0.0]
	line += " / 나머지 %d판 %.1f%%" % [strong.size(), _rate(strong, CHECKS[1]) if strong else 0.0]
	print(line)
	# 원페어 이하 비율 구간별 (경계가 어디쯤인지 보는 용도)
	var bl := "  원페어 이하 비율별 26통과:"
	for bk in [[0.0, 0.3], [0.3, 0.5], [0.5, 0.7], [0.7, 1.01]]:
		var g := at.filter(func(x): return x.d26.low >= bk[0] and x.d26.low < bk[1])
		bl += " %d~%d%%=%s" % [roundi(bk[0] * 100), mini(100, roundi(bk[1] * 100)),
			("%.0f%%(%d판)" % [_rate(g, CHECKS[1]), g.size()]) if g else "-"]
	print(bl)
