extends Control
## 게임 화면 (프로토타입 v4.1 이식). 규칙·수치는 Balance, 족보는 Poker.
## 화면 배치 (결정 18·20): 논리 40/317/70 × 배율 3 = HUD 120 / 전장 720×951 / 패널 210.
## 합 1281 > 뷰포트 1280 이라 패널 맨 아래 1px은 잘림 (중요한 것을 두지 않음).
## 전투는 계산식 판정, 고정 시간 간격(1/60초)으로 진행.

const B := preload("res://scripts/balance.gd")
const TOP_BAR_H := 72.0
const HUD_H := TOP_BAR_H + 48.0
const WALL_BAR_W := 432.0
const VIEW := Vector2(720, 951)
const FIELD_Y := HUD_H
const PANEL_Y := FIELD_Y + VIEW.y  # 1071
const PANEL_H := 210.0  # 논리 70 (맨 아래 1px 잘림)
const FIXED_DT := 1.0 / 60.0  # 배속은 이 간격을 여러 번 도는 것 → 배속이 달라도 결과가 같다
const S := 3.0  # 월드 px ÷ 논리 px. 에셋은 1배 원본이고 정수 배율(×3)로만 키운다 (결정 12)
const TAP_MOVE := 12.0  # 이만큼 움직이면 탭이 아니라 끌기
const MOUSE_ID := -100
const NONE := Vector2i(-1, -1)

# ---------- 상태 ----------
var round_no := 1
var chips := 0
var wall := 0.0
var lv := {}
var grid := []  # [줄][칸] = 유닛 {"suit","rank","role","cd"} 또는 null
var phase := "prep"  # prep / wave / over
var speed := 1
var paused := false
var was_paused := false
var toast = null  # {"text","t","big"}
var ribbon = null  # 숙적 등장 리본 {"t", "suits"}
var flash := 0.0
# 높은 패 연출 (그리기만 흔든다 — 터치 좌표는 그대로)
const SHAKE_SEC := 0.3  # 화면 흔들림 시간
const SHAKE_PX := 9.0  # 흔들림 최대 폭 (화면 px)
const TOAST_POP_SEC := 0.35  # 족보 글자가 커졌다 돌아오는 시간
const TOAST_POP_SCALE := 1.7  # 처음 크기 배율
const BASE_SPARK_SEC := 1.0  # 배치한 받침 반짝임 시간
var shake := 0.0
var burst_t := 0.0  # 소환 순간 화면 중앙 터짐 빛 남은 시간
var spark := {}  # 칸(Vector2i) → 받침 반짝임 남은 시간
var fx := []
var timer := 0.0
var deck := []
var hand := []
var card_st := []  # open / swapped / kept
var summoned := false
var card_open := true
var pending := []  # 대기 유닛
var sel_p := -1  # 선택한 대기 유닛 번호
# 대기 줄에서 직접 고른 상태인지. 소환 직후 자동 선택(sel_p=0)과 구분한다 —
# 배치된 유닛을 누르면 '그 유닛을 옮기려는 것'이 기본이고, 대기 유닛으로 바꿔 놓는 건 직접 고른 뒤에만
var sel_p_pick := false
var sel_u := NONE  # 선택한 배치 유닛 칸
var enemies := []
var spawn_q := []
var wave_t := 0.0
var acc := 0.0
var pulse := false
var clock := 0.0
var autosave := true  # 봇 테스트(tools/balance_test.gd)는 파일 쓰기를 끈다
var _tex_cache := {}
var _road_tex: Texture2D  # 길 510줄을 한 장으로 미리 붙인 것 (매 프레임 1500번 그리던 것을 1번으로)
var _road_pos := Vector2.ZERO  # 그 한 장의 왼쪽 위 (논리 px)
var _grid_lines := PackedVector2Array()  # 배치 격자 점선 (길이 고정이라 한 번만 계산)
var _hud_key := Vector4i(-1, -1, -1, -1)  # 웨이브 중 HUD 를 값이 바뀔 때만 다시 쓰려고

# ---------- 카메라 / 터치 ----------
var zoom_i: int = B.ZOOM_DEFAULT
var cam_s: float = B.ZOOM_STEPS[B.ZOOM_DEFAULT]
var cam := Vector2.ZERO
var ptrs := {}
var drag = null  # {"s": 시작 화면좌표, "c": 시작 cam, "moved"}
var pinch = null  # {"d": 마지막 단계 이동 때 손가락 거리}

# ---------- UI ----------
var font: Font
var round_lbl: Label
var chip_lbl: Label
var wall_lbl: Label
var wall_meter: ColorRect
var pause_btn: Button
var speed_btn: Button
var field: Control
var card_win: PanelContainer
var cw_title: Label
var timer_lbl: Label
var hand_lbl: Label
var top_btns := []
var bot_btns := []
var card_boxes := []
var card_lbls := []  # [숫자, 문양, 병과] × 5
var all_btn: Button
var sum_btn: Button
var odds_cells := []
var sel_lbl: Label
var tray: HBoxContainer
var up_btns := {}
var card_btn: Button
var go_btn: Button
var act_bar: PanelContainer
var act_pic: PanelContainer  # 초상화 받침 (테두리색 = 등급색)
var act_face: TextureRect  # 초상화 24×24 ×3
var act_mark: TextureRect  # 초상화 위 등급 장식
var act_txt: RichTextLabel
var act_btns: VBoxContainer  # 판매·닫기 (배치된 유닛일 때만)
var act_sell: Button
var help: Control
var over: Control
var over_lbl: Label
var over_sub: Label
var menu_dim: Control  # 설정 버튼 창 (다시 시작·시작 화면·설정·계속하기)
var setting_dim: Control  # 그 안의 설정 창 (언어·소리)
var tut_dim: Control  # 첫 실행 안내
var tut_step := 0
var tut_title: Label
var tut_note: Label
var tut_btn: Button
const TUT := [["1. 카드 고르기", "카드 창에서 카드를 눌러 패를 만들어요.
족보가 높을수록 강한 유닛이 나와요."], ["2. 소환·배치", "소환한 유닛은 대기 목록에 들어가요.
유닛을 고르고 빈 칸을 눌러 배치하세요."], ["3. 시작", "준비가 끝나면 라운드 시작을 누르세요.
몰려오는 적에게서 성벽을 지켜요!"]]


# 칩 20더미 × 5개. 맨 위 칩은 12×8, 그 아래는 옆면 3픽셀씩 노출.
const STACKS := 20
const LAYERS := 5
const FALL_TIME := 0.52
var stack_heights := PackedInt32Array()
var chips_left := 0
var falling_chips: Array[Vector3] = []  # 더미 번호, 시작 높이, 경과 시간


func _reset_stacks() -> void:
	stack_heights.resize(STACKS)
	stack_heights.fill(LAYERS)
	chips_left = STACKS * LAYERS
	falling_chips.clear()


func _chip_target() -> int:
	return ceili(clampf(wall, 0.0, B.WALL_HP) * (STACKS * LAYERS) / B.WALL_HP)


func _restore_stacks(saved: Variant) -> void:
	if saved is Array and saved.size() == STACKS:
		var heights := PackedInt32Array()
		var total := 0
		for value in saved:
			if not (value is int or value is float) or value < 0 or value > LAYERS:
				break
			heights.append(int(value))
			total += int(value)
		if heights.size() == STACKS and total == _chip_target():
			stack_heights = heights
			chips_left = total
			return
	# 이전 저장에는 높이 정보가 없으므로 중앙 피격으로 복원한다.
	_damage_stacks(B.WORLD_W * 0.5, false)


func _damage_stacks(hit_x: float, animate := true) -> void:
	var target := _chip_target()
	var hit_column := hit_x / (12.0 * S) - 0.5
	while chips_left > target:
		var best := -1
		var best_score := INF
		for i in STACKS:
			if stack_heights[i] == 0:
				continue
			# 피격 위치부터 시작하되, 옆에 더 높은 더미가 있으면 그쪽으로 퍼진다.
			var score := absf(i - hit_column) + (LAYERS - stack_heights[i]) * 2.75
			if score < best_score:
				best = i
				best_score = score
		if best < 0:
			break
		if animate:
			falling_chips.append(Vector3(best, (LAYERS - stack_heights[best]) * 3, 0))
		stack_heights[best] -= 1
		chips_left -= 1


func _draw_stacks() -> void:
	for i in stack_heights.size():
		var height := stack_heights[i]
		if height > 0:
			var y := (LAYERS - height) * 3
			_spr_part("wall_all_chips_1", Vector2(i * 12, y), Rect2(i * 12, 0, 12, 20 - y))


func _draw_falling_chips() -> void:
	var sheet := _tex("wall_all_chips_1")
	if sheet == null:
		return
	for chip in falling_chips:
		var t := chip.z / FALL_TIME
		var drift := 1.0 if int(chip.x + chip.y) % 2 == 0 else -1.0
		var x := clampf(chip.x * 12 + drift * 12 * t, 0.0, 228.0)
		var y := chip.y + 62.0 * t * t - 9.0 * t
		var h := roundf(2.0 + 6.0 * absf(cos(t * TAU)))
		var dest := Rect2(Vector2(roundf(x), roundf(y + 4 - h / 2)) * S, Vector2(12, h) * S)
		var tint := Color(1, 1, 1, 1.0 - smoothstep(0.65, 1.0, t))
		field.draw_texture_rect_region(sheet, dest, Rect2(chip.x * 12, 0, 12, 8), tint)


func _ready() -> void:
	theme = UI.theme()
	font = ThemeDB.fallback_font
	_build_ui()
	Bgm.play("battle")
	_clamp_cam()
	var run: Dictionary = SaveData.data.run if Game.resume_run and SaveData.has_run() else {}
	Game.resume_run = false
	if run.is_empty() or not _resume(run):
		new_game()
	if not SaveData.data.tutorial_done:
		_tut_show(0)


func _tut_show(i: int) -> void:
	tut_step = i
	tut_title.text = TUT[i][0]
	tut_note.text = TUT[i][1]
	tut_btn.text = "시작" if i == TUT.size() - 1 else "다음"
	tut_dim.show()


func _tut_next() -> void:
	if tut_step < TUT.size() - 1:
		_tut_show(tut_step + 1)
		return
	tut_dim.hide()
	SaveData.data.tutorial_done = true
	SaveData.save()


# ================= 판 진행 =================

func new_game() -> void:
	round_no = 1
	chips = B.START_CHIPS
	wall = B.WALL_HP
	_reset_stacks()
	lv = {"근접": 0, "원거리": 0, "마법": 0}
	grid = []
	for y in B.ROWS:
		var row := []
		row.resize(B.COLS)
		grid.append(row)
	phase = "prep"
	speed = int(SaveData.data.speed)
	toast = null
	ribbon = null
	flash = 0.0
	shake = 0.0
	burst_t = 0.0
	spark = {}
	paused = false
	_sync_top_buttons()
	start_prep()


func start_prep() -> void:
	phase = "prep"
	timer = B.PREP
	deck = Poker.make_deck()
	hand = deck.slice(0, B.HAND_SIZE)
	deck = deck.slice(B.HAND_SIZE)
	card_st = ["open", "open", "open", "open", "open"]
	summoned = false
	card_open = true
	pending = []
	sel_p = -1
	sel_p_pick = false
	sel_u = NONE
	enemies = []
	spawn_q = []
	wave_t = 0.0
	fx = []
	render()
	for i in B.HAND_SIZE:
		_pop(card_boxes[i])
	_autosave()


# ================= 중간 저장 / 이어하기 (백로그 6번) =================
## 정비 시간 시작 시점만 저장한다 (웨이브 중 상태는 저장하지 않음 → 적·이펙트를 담을 필요가 없음)

func _autosave() -> void:
	if not autosave:
		return
	SaveData.save_run({"round": round_no, "chips": chips, "wall": wall, "stacks": Array(stack_heights), "lv": lv, "grid": grid,
		"deck": deck, "hand": hand, "card_st": card_st, "pending": pending, "summoned": summoned})


static func _card_of(d) -> Dictionary:
	return {"v": int(d.v), "s": str(d.s)}  # JSON 은 숫자를 실수로 읽어 와서 다시 정수로


static func _unit_of(d, with_cd: bool) -> Dictionary:
	var u := {"suit": str(d.suit), "rank": int(d.rank), "role": str(d.role)}
	if with_cd:  # 배치된 유닛만 쿨타임·타격 표시 시간을 가진다
		u["cd"] = 0.0
		u["atk_t"] = 0.0
	return u


## 저장이 깨졌거나 버전이 다르면 false → 새 판으로 시작 (튕기지 않게)
func _resume(run: Dictionary) -> bool:
	for k in ["round", "chips", "wall", "lv", "grid", "deck", "hand", "card_st", "pending", "summoned"]:
		if not run.has(k):
			return false
	if not (run.grid is Array and run.grid.size() == B.ROWS and run.hand is Array and run.hand.size() == B.HAND_SIZE):
		return false
	new_game()  # 기본값·UI 를 먼저 맞추고 저장값으로 덮어쓴다
	round_no = int(run.round)
	chips = int(run.chips)
	wall = float(run.wall)
	_restore_stacks(run.get("stacks", []))
	for r in B.ROLES:
		lv[r] = int(run.lv.get(r, 0))
	for y in B.ROWS:
		for x in B.COLS:
			var cell = run.grid[y][x] if run.grid[y].size() == B.COLS else null
			grid[y][x] = _unit_of(cell, true) if cell else null
	deck = run.deck.map(func(c): return _card_of(c))
	hand = run.hand.map(func(c): return _card_of(c))
	card_st = run.card_st.map(func(s): return str(s))
	pending = run.pending.map(func(u): return _unit_of(u, false))
	summoned = bool(run.summoned)
	sel_p = 0 if pending else -1
	sel_p_pick = false
	card_open = not summoned
	timer = B.PREP
	render()
	show_toast("R%d 이어하기" % round_no, 0)
	return true


## 카드마다 '교체' 또는 '확정' 중 하나만, 한 번 누르면 되돌릴 수 없음
func card_act(i: int, swap: bool) -> void:
	if phase != "prep" or summoned or card_st[i] != "open":
		return
	if swap:
		hand[i] = deck.pop_front()
		card_st[i] = "swapped"
		_pop(card_boxes[i])
		Sfx.play("swap")
	else:
		card_st[i] = "kept"
		Sfx.play("card")
	render()


func swap_all() -> void:
	if phase != "prep" or summoned:
		return
	for i in B.HAND_SIZE:
		if card_st[i] == "open":
			hand[i] = deck.pop_front()
			card_st[i] = "swapped"
			_pop(card_boxes[i])
	Sfx.play("swap")
	render()


func summon() -> void:
	if phase != "prep" or summoned:
		return
	var ev := Poker.eval_hand(hand)
	summoned = true
	card_st = card_st.map(func(s): return "kept" if s == "open" else s)
	SaveData.stat_add("r%d" % ev[0])
	pending.append(Poker.make_unit(hand, ev[0], ev[1]))
	sel_p = 0
	sel_p_pick = false
	card_open = false  # 소환하면 맵으로 돌아가서 배치
	Sfx.play("big" if ev[0] >= B.BIG_HAND else "summon")
	if ev[0] >= B.BIG_HAND:
		flash = 1.2
		shake = SHAKE_SEC
		burst_t = B.FX_BURST[0] * B.FX_BURST[1]
		show_toast(B.RANKS[ev[0]] + "!", ev[0])
	render()


func _empty_cells() -> Array:  # 벽 가까운 줄, 왼쪽 칸부터
	var out := []
	for y in B.ROWS:
		for x in B.COLS:
			if grid[y][x] == null:
				out.append(Vector2i(x, y))
	return out


## 자동 배치 (결정 74): 적이 나오는 아래쪽 길목부터 채운다 — 적을 가장 먼저·가장 오래 때리는 자리.
## 가로는 병과별로: 근접은 길 바로 옆, 원거리는 한 칸 밖, 마법은 두 칸 밖 (점수가 같으면 앞 칸)
func _best_cell(role: String):
	var pref: int = B.ROLES.find(role)
	var best = null
	var best_score := INF
	for c in _empty_cells():
		var sl: int = side_l(c.y)
		var d: int = sl - 1 - c.x if c.x < sl else c.x - sl
		var score: float = (B.ROWS - 1 - c.y) * 0.5 + absi(d - pref) * 3.0
		if score < best_score:
			best_score = score
			best = c
	return best


func start_wave() -> void:
	if phase != "prep":
		return
	SaveData.stat_add("prep_given", B.PREP)  # 정비 시간: 준 시간 / 쓴 시간 (일찍 시작하면 남은 만큼 안 씀)
	SaveData.stat_add("prep_used", B.PREP - maxf(timer, 0.0))
	SaveData.stat_max("best", round_no)
	if not summoned:
		summon()
	var sold := 0
	while pending:
		var u: Dictionary = pending.pop_front()
		var cell = _best_cell(u.role)
		if cell != null:
			grid[cell.y][cell.x] = _placed(u, cell)
			if u.rank >= B.EDGE_FROM:  # 스트레이트 이상: 유닛 중심에 족보 터짐 빛 1회 (ui-spec 5장)
				_fx("burst", Vector2.ZERO, Vector2(col_x(cell.x, cell.y), row_y(cell.y) - 24),
					B.SPARKLE_COL, B.FX_BURST[0] * B.FX_BURST[1])
		else:
			chips += B.SELL[u.rank]
			sold += 1
	if sold:
		show_toast("자리가 없어 %d기 자동 판매" % sold, 0)
	elif B.BOSS.has(round_no):
		Sfx.play("boss")
		ribbon = {"t": B.RIBBON_SEC, "suits": B.BOSS[round_no].duplicate()}
		shake = SHAKE_SEC
	sel_p = -1
	sel_p_pick = false
	sel_u = NONE
	phase = "wave"
	wave_t = 0.0
	card_open = false
	_build_wave()
	render()


func _placed(u: Dictionary, cell: Vector2i) -> Dictionary:
	Sfx.play("place")
	if u.rank >= B.EDGE_FROM:  # 높은 패를 놓은 칸은 받침 반짝임 (자동·수동 배치 모두 여기를 지난다)
		spark[cell] = BASE_SPARK_SEC
	return {"suit": u.suit, "rank": u.rank, "role": u.role, "cd": 0.0, "atk_t": 0.0}


## 이펙트 하나 추가 (kind = slash / arrow / ring / shard / burst)
func _fx(kind: String, a: Vector2, b: Vector2, col: Color, dur: float) -> void:
	Sfx.play({"slash": "slash", "arrow": "arrow", "ring": "magic", "shard": "hit"}.get(kind, ""))
	fx.append({"kind": kind, "a": a, "b": b, "c": col, "t": dur, "dur": dur})


# ================= 웨이브: 매초 1마리 =================

func enemy_hp(r: int) -> int:
	return roundi(B.HP_A + B.HP_B * r + B.HP_C * r * r)


func enemy_count(r: int) -> int:
	return B.COUNT_BASE + roundi(B.COUNT_PER_ROUND * r)


func enemy_armor(r: int, boss: bool) -> float:
	return B.ARMOR_PER_ROUND * r * (B.BOSS_ARMOR_X if boss else 1.0)


## 한 대 피해 (방어력 차감, 최소 MIN_DMG 비율은 들어간다)
func armored(raw: float, e: Dictionary) -> float:
	return maxf(raw - e.get("arm", 0.0), raw * B.MIN_DMG)


func _build_wave() -> void:
	var boss: Array = B.BOSS.get(round_no, [])
	var n: int = enemy_count(round_no)
	var gap: float = B.WAVE_SEC / n  # 수가 늘어도 웨이브 길이는 같고 더 촘촘히 나온다
	for k in boss.size():
		spawn_q.append({"t": k * B.BOSS_SPAWN_GAP, "boss": true, "suit": boss[k], "o": spawn_q.size()})
	for i in n:
		spawn_q.append({"t": 1.0 + i * gap, "boss": false, "suit": "", "o": spawn_q.size()})
	spawn_q.sort_custom(func(a, b): return a.t < b.t or (a.t == b.t and a.o < b.o))


func _spawn(q: Dictionary) -> void:
	var hp: float = enemy_hp(round_no) * (B.BOSS_X[round_no] if q.boss else 1.0)
	var off := -B.ENEMY_OFF + randf() * (2.0 * B.ENEMY_OFF)  # 길 안에서의 좌우 자리 (곡선 중심 기준)
	enemies.append({"x": path_x(B.SPAWN_Y) + off, "off": off, "lane": -1, "y": B.SPAWN_Y, "hp": hp, "max": hp,
		"boss": q.boss, "suit": q.suit, "hit": 0.0, "shard": 0.0, "arm": enemy_armor(round_no, q.boss),
		"spd": B.BOSS_SPD if q.boss else B.ENEMY_SPD + randf() * B.ENEMY_SPD_RAND,
		"atk": (B.BOSS_ATK if q.boss else B.ENEMY_ATK) + round_no * B.ATK_PER_ROUND})


func sell_selected() -> void:
	if phase == "over" or sel_u == NONE:
		return
	var u = grid[sel_u.y][sel_u.x]
	if u == null:
		return
	chips += B.SELL[u.rank]
	grid[sel_u.y][sel_u.x] = null
	sel_u = NONE
	render()


func up_cost(role: String) -> int:
	return B.UP_COST + B.UP_COST_STEP * lv[role]


func upgrade(role: String) -> void:
	var c := up_cost(role)
	if chips < c:
		return
	chips -= c
	SaveData.stat_add("ups")
	lv[role] += 1
	render()


## c = 그 유닛이 선 칸 (NONE 이면 아직 안 놓인 대기 유닛). 특수 칸 보너스를 여기 한 곳에서만 더한다
## — 사거리 원 그림·공격 판정·판매 바 숫자가 늘 같은 값을 쓰게 하려고
func unit_stat(u: Dictionary, c := NONE) -> Dictionary:
	var m: Dictionary = B.ROLE_MOD[u.role]
	var dmg: float = B.POWER[u.rank] * m.dm
	var rng: float = m.rng + B.RNG_PER_RANK * u.rank
	if c in B.HIGH:
		rng += B.HIGH_RNG
	elif c in B.NARROW:
		dmg *= 1.0 + B.NARROW_DMG
	return {"dmg": dmg, "iv": m.iv, "rng": rng, "aoe": m.aoe}


## 업그레이드 + 숙적 상성 (숙적은 자기 상대 왕의 군대에게 약함)
func mult(u: Dictionary, enemy_suit: String) -> float:
	var m: float = 1.0 + B.UP_DMG * lv[u.role]
	if enemy_suit != "" and u.suit == enemy_suit:
		m *= B.RIVAL_X
	return m


# ================= 전장 터치 (배치·이동은 언제나 가능) =================

func cell_at(w: Vector2):
	var r := floori((w.y - B.TOP) / B.CELL)
	if r < 0 or r >= B.ROWS:
		return null
	if w.x >= 0 and w.x < path_l(r):
		return Vector2i(floori(w.x / B.CELL), r)
	if w.x >= path_r(r) and w.x < B.WORLD_W:
		return Vector2i(side_l(r) + floori((w.x - path_r(r)) / B.CELL), r)
	return null


func on_field(w: Vector2) -> void:
	var c = cell_at(w)
	if c == null:
		sel_p = -1
		sel_p_pick = false
		sel_u = NONE
		render()
		return
	var cell = grid[c.y][c.x]
	if cell != null:
		if sel_u == c:  # 같은 유닛 다시 누르면 해제
			sel_u = NONE
		elif sel_u != NONE:  # 배치된 유닛끼리 자리 바꾸기
			grid[c.y][c.x] = grid[sel_u.y][sel_u.x]
			grid[sel_u.y][sel_u.x] = cell
			sel_u = NONE  # 옮기고 나면 선택 해제 (바로 다음 유닛을 고를 수 있게)
			Sfx.play("place")
		elif sel_p_pick and sel_p >= 0 and sel_p < pending.size():  # 대기 줄에서 고른 유닛을 놓고, 원래 유닛은 대기열로
			grid[c.y][c.x] = _placed(pending[sel_p], c)
			pending[sel_p] = {"suit": cell.suit, "rank": cell.rank, "role": cell.role}
		else:  # 배치된 유닛을 누르면 그 유닛을 고른다 (다시 눌러 옮기기)
			sel_u = c
			sel_p = -1
			sel_p_pick = false
		render()
		return
	if sel_p >= 0 and sel_p < pending.size():
		grid[c.y][c.x] = _placed(pending[sel_p], c)
		pending.remove_at(sel_p)
		sel_p = 0 if pending else -1
		sel_p_pick = false
		render()
		return
	if sel_u != NONE:  # 빈 칸으로 옮기기
		grid[c.y][c.x] = grid[sel_u.y][sel_u.x]
		grid[sel_u.y][sel_u.x] = null
		Sfx.play("place")
		sel_u = NONE  # 옮기고 나면 선택 해제
		render()


# ================= 전투 =================

## 굽은 길: 줄마다 길 위치가 다르다 (격자는 줄마다 6칸 직사각형 그대로)
static func side_l(r: int) -> int:
	var center := path_x(B.TOP + (clampi(r, 0, B.ROWS - 1) + 0.5) * B.CELL)
	return roundi(center / B.CELL - B.PATH_W * 0.5)


# 칩벽 앞 2줄에서만 길을 펼치고 첫 줄의 배치 칸 수는 유지한다.
const MOUTH_EXTRA := 12  # 한쪽 추가 폭 (논리 도트)
const LANE_STEP := 15.0 * S


static func _flare(y: float) -> float:
	return 1.0 - smoothstep(B.WALL_Y + 14.0, B.TOP + B.CELL * 2.0, y)


func _choose_lane(off: float) -> int:
	var counts := [0, 0, 0, 0, 0]
	for other in enemies:
		if other.lane >= 0 and other.hp > 0:
			counts[other.lane] += 1
	var best := 2
	var cost := INF
	for i in 5:
		var score := float(counts[i]) * B.WORLD_W + absf((i - 2) * LANE_STEP - off)
		if score < cost:
			best = i
			cost = score
	return best


static func path_l(r: int) -> float:
	return side_l(r) * B.CELL


static func path_r(r: int) -> float:
	return B.WORLD_W - (B.COLS - side_l(r)) * B.CELL


## 벽에서 오른쪽 굽이까지, 다시 왼쪽 입구까지 기울기 0으로 연결한다.
## 적 이동, 길 렌더링, 배치 칸이 같은 중심선을 사용한다.
static func path_x(y: float) -> float:
	var row := clampf((y - B.TOP) / B.CELL, 0.0, B.PATH_END)
	var offset: float
	if row < B.PATH_BEND:
		offset = 0.5 * (1.0 - cos(PI * row / B.PATH_BEND))
	else:
		offset = cos(PI * (row - B.PATH_BEND) / (B.PATH_END - B.PATH_BEND))
	return B.WORLD_W * 0.5 + B.PATH_SWING * B.CELL * offset


static func col_x(c: int, r: int) -> float:
	var s := side_l(r)
	return (c + 0.5 + (0 if c < s else B.PATH_W)) * B.CELL


static func row_y(r: int) -> float:
	return B.TOP + r * B.CELL + B.CELL / 2


func step(dt: float) -> void:
	if phase == "prep":  # 정비 시간은 배속과 무관
		if tut_dim.visible:  # 첫 실행 안내를 읽는 동안에는 정비 시간이 흐르지 않는다
			return
		timer -= dt
		if timer <= 0:
			start_wave()
		return
	if phase == "wave":  # 배속 비율 기록 (웨이브 중 실시간만 — 끝 화면에서 계속 쌓이면 안 된다)
		SaveData.stat_add("t_wave", dt)
		if speed > 1:
			SaveData.stat_add("t_fast", dt)
	for k in speed:
		if phase != "wave":
			return
		_wave_step(dt)


func _wave_step(dt: float) -> void:
	wave_t += dt
	while spawn_q and spawn_q[0].t <= wave_t:
		_spawn(spawn_q.pop_front())
	for e in enemies:
		if e.y > B.WALL_Y + 14:
			e.y -= e.spd * dt
			var spread := _flare(e.y)
			var offset: float = e.off
			if spread > 0.0:
				if e.lane < 0:
					e.lane = _choose_lane(e.off)
				var spacing := LANE_STEP * (0.5 if e.boss else 1.0)
				offset = lerpf(offset, (e.lane - 2) * spacing, spread)
			e.x = move_toward(e.x, path_x(e.y) + offset, e.spd * dt * 1.6)
		else:
			wall -= e.atk * dt
			_damage_stacks(e.x)
			Sfx.play("hit")  # 칩벽 피격 (sfx.gd GAP 으로 초당 1회 이하)
			e.shard -= dt  # 벽 피격 칩 파편 (난수를 쓰지 않아 봇 테스트 결과가 달라지지 않는다)
			if e.shard <= 0.0:
				e.shard = B.SHARD_EVERY
				_fx("shard", Vector2.ZERO, Vector2(e.x, B.WALL_Y + 8), Color.WHITE,
					B.FX_SHARD[0] * B.FX_SHARD[1])
		e.hit -= dt
	for y in B.ROWS:
		for x in B.COLS:
			var u = grid[y][x]
			if u == null:
				continue
			u.cd -= dt
			u.atk_t -= dt  # 타격 프레임을 보여 주는 시간 (그림만, 피해 계산과 무관)
			if u.cd > 0:
				continue
			var st := unit_stat(u, Vector2i(x, y))
			var up := Vector2(col_x(x, y), row_y(y))
			var best = null
			for e in enemies:
				if e.hp > 0 and up.distance_to(Vector2(e.x, e.y)) <= st.rng and (best == null or e.y < best.y):
					best = e
			if best == null:
				u.cd = 0.0
				continue
			var bp := Vector2(best.x, best.y)
			if st.aoe:
				for e in enemies:
					if e.hp > 0 and bp.distance_to(Vector2(e.x, e.y)) <= st.aoe:
						e.hp -= armored(st.dmg * mult(u, e.suit), e)
						e.hit = 0.1
				_fx("ring", up, bp, B.ROLE_COL["마법"], B.FX_RING[0] * B.FX_RING[1])
			else:
				best.hp -= armored(st.dmg * mult(u, best.suit), best)
				best.hit = 0.1
				if u.role == "근접":
					_fx("slash", up, bp, B.ROLE_COL[u.role], B.FX_SLASH[0] * B.FX_SLASH[1])
				else:
					_fx("arrow", up, bp, B.ROLE_COL[u.role], B.FX_ARROW_SEC)
			u.cd = st.iv
			u.atk_t = B.ATK_MS
	var alive := []
	for e in enemies:
		if e.hp > 0:
			alive.append(e)
		else:
			chips += B.BOSS_CHIP + round_no if e.boss else B.KILL_CHIP + floori(round_no / float(B.KILL_CHIP_DIV))
	enemies = alive
	for f in fx:
		f.t -= dt
	fx = fx.filter(func(f): return f.t > 0)
	if wall <= 0:
		wall = 0.0
		game_over(false)
		return
	if not spawn_q and not enemies:
		chips += B.CLEAR_CHIP + round_no
		if round_no >= B.LAST:
			game_over(true)
			return
		round_no += 1
		show_toast("라운드 클리어!", 0)
		start_prep()


func game_over(win: bool) -> void:
	phase = "over"
	Sfx.play("over")
	SaveData.stat_add("runs")
	if win:
		SaveData.stat_add("wins")
	SaveData.stat_max("best", round_no)
	SaveData.save()
	if autosave:
		SaveData.clear_run()  # 판이 끝나면 이어하기 저장 삭제
	over_lbl.text = "52라운드 클리어!" if win else "칩벽이 무너졌어요"
	over_sub.text = "" if win else "도달: %d라운드" % round_no
	over.show()


func show_toast(text: String, r: int) -> void:
	toast = {"text": text, "t": 1.6, "big": r >= B.BIG_HAND}


func _process(delta: float) -> void:
	var dt := minf(0.05, delta)
	clock += dt
	if not paused:  # 일시정지: 시간만 멈추고 배치·업그레이드·카드 조작은 가능
		for i in range(falling_chips.size() - 1, -1, -1):
			var drop := falling_chips[i]
			drop.z += dt
			if drop.z >= FALL_TIME:
				falling_chips.remove_at(i)
			else:
				falling_chips[i] = drop
		acc += dt
		while acc >= FIXED_DT:
			acc -= FIXED_DT
			step(FIXED_DT)
	if toast:
		toast.t -= dt
		if toast.t <= 0:
			toast = null
	if ribbon:
		ribbon.t -= dt
		if ribbon.t <= 0:
			ribbon = null
	if flash > 0:
		flash -= dt
	shake = maxf(0.0, shake - dt)
	burst_t = maxf(0.0, burst_t - dt)
	for c in spark.keys():
		spark[c] -= dt
		if spark[c] <= 0:
			spark.erase(c)
	if phase == "prep":
		var sec := ceili(timer)
		timer_lbl.text = "⏱ %d" % sec
		go_btn.text = "시작 (%d)" % sec
	elif phase == "wave":
		go_btn.text = "웨이브 중"
		if _hud_signature() != _hud_key:  # 칩·칩벽이 그대로면 글자·색을 매 프레임 다시 쓰지 않는다
			refresh_hud()
	card_btn.modulate = Color.WHITE.lerp(Color(1.6, 1.3, 1.3), (sin(clock * TAU) + 1) / 2) if pulse else Color.WHITE
	field.queue_redraw()


# ================= 카메라 (줌·이동) =================

func _off() -> Vector2:
	return Vector2(maxf(0, (VIEW.x - B.WORLD_W * cam_s) / 2), maxf(0, (VIEW.y - B.WORLD_H * cam_s) / 2))


func _clamp_cam() -> void:
	cam.x = 0.0 if B.WORLD_W * cam_s <= VIEW.x else clampf(cam.x, 0, B.WORLD_W - VIEW.x / cam_s)
	cam.y = 0.0 if B.WORLD_H * cam_s <= VIEW.y else clampf(cam.y, 0, B.WORLD_H - VIEW.y / cam_s)


func _to_world(sp: Vector2) -> Vector2:
	return (sp - _off()) / cam_s + cam


## 줌은 정해진 단계로만 (도트가 고르게 보이도록). sp 화면 위치의 전장 지점을 고정한 채 단계 이동
func _zoom_step(sp: Vector2, delta: int) -> void:
	var ni := clampi(zoom_i + delta, 0, B.ZOOM_STEPS.size() - 1)
	if ni == zoom_i:
		return
	var w := _to_world(sp)
	zoom_i = ni
	cam_s = B.ZOOM_STEPS[ni]
	cam = w - (sp - _off()) / cam_s
	_clamp_cam()


## 한 손가락 탭 = 선택/배치, 한 손가락 끌기 = 이동, 두 손가락 = 줌, 마우스 휠 = 줌
func _field_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_ptr_down(ev.index, ev.position)
		else:
			_ptr_up(ev.index, ev.position)
	elif ev is InputEventScreenDrag:
		_ptr_move(ev.index, ev.position)
	elif ev.device == InputEvent.DEVICE_ID_EMULATION:
		return  # 터치가 흉내 낸 마우스 이벤트는 무시 (두 번 처리 방지)
	elif ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				_ptr_down(MOUSE_ID, ev.position)
			else:
				_ptr_up(MOUSE_ID, ev.position)
		elif ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom_step(ev.position, 1 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
	elif ev is InputEventMouseMotion:
		_ptr_move(MOUSE_ID, ev.position)


func _ptr_down(id: int, p: Vector2) -> void:
	ptrs[id] = p
	if ptrs.size() == 1:
		drag = {"s": p, "c": cam, "moved": false}
	elif ptrs.size() == 2:
		var v: Array = ptrs.values()
		pinch = {"d": maxf(1.0, v[0].distance_to(v[1]))}
		drag = null


func _ptr_move(id: int, p: Vector2) -> void:
	if not ptrs.has(id):
		return
	ptrs[id] = p
	if pinch and ptrs.size() == 2:
		var v: Array = ptrs.values()
		var d := maxf(1.0, v[0].distance_to(v[1]))
		if d / pinch.d >= B.PINCH_STEP or pinch.d / d >= B.PINCH_STEP:
			_zoom_step((v[0] + v[1]) / 2, 1 if d > pinch.d else -1)
			pinch.d = d
	elif drag:
		if p.distance_to(drag.s) > TAP_MOVE:
			drag.moved = true
		if drag.moved:
			cam = drag.c - (p - drag.s) / cam_s
			_clamp_cam()


func _ptr_up(id: int, p: Vector2) -> void:
	if not ptrs.has(id):
		return
	if drag and not drag.moved and ptrs.size() == 1:
		on_field(_to_world(p))
	ptrs.erase(id)
	if ptrs.size() < 2:
		pinch = null
	if ptrs.is_empty():
		drag = null


# ================= 그리기 =================

func _text(pos: Vector2, s: String, fs: int, color: Color, outline := 0) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var base := Vector2(pos.x - w / 2, pos.y + (font.get_ascent(fs) - font.get_descent(fs)) / 2)
	if outline:
		field.draw_string_outline(font, base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, outline, Color(0, 0, 0, color.a))
	field.draw_string(font, base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)


func _placing() -> bool:
	return phase != "over" and (sel_u != NONE or (sel_p >= 0 and sel_p < pending.size()))


# 칸마다 3도트 선과 3도트 공백을 5회 반복한다. 교차점은 비워 둔다.
func _draw_placement_grid() -> void:
	if _grid_lines.is_empty():
		_grid_lines = _build_grid_lines()
	field.draw_multiline(_grid_lines, B.GRID_LINE, S)


func _build_grid_lines() -> PackedVector2Array:
	var lines := PackedVector2Array()
	for r in range(B.ROWS + 1):
		var above := maxi(0, r - 1)
		var below := mini(r, B.ROWS - 1)
		var left := maxf(path_l(above), path_l(below))
		var right := minf(path_r(above), path_r(below))
		var y := B.TOP + r * B.CELL
		for col in range(B.COLS + B.PATH_W):
			var x := col * B.CELL
			var horizontal := x < left or x >= right
			var vertical := r < B.ROWS and col > 0 and (x <= path_l(r) or x >= path_r(r))
			for k in 5:
				var start := (2 + k * 6) * S
				if horizontal:
					lines.append(Vector2(x + start, y + S * 0.5))
					lines.append(Vector2(x + start + 3 * S, y + S * 0.5))
				if vertical:
					lines.append(Vector2(x + S * 0.5, y + start))
					lines.append(Vector2(x + S * 0.5, y + start + 3 * S))
	return lines


func _cell_rect(x: int, y: int) -> Rect2:
	return Rect2(col_x(x, y) - B.CELL / 2, row_y(y) - B.CELL / 2, B.CELL, B.CELL).grow(-S)


## 에셋 1배 원본을 폴더 규칙(style-guide-v2 7-1)으로 찾아 캐시한다
func _tex(name: String) -> Texture2D:
	if not _tex_cache.has(name):
		# 폴더 규칙은 UI.asset_path 하나만 쓴다 — 여기에 복사해 두었더니 rankmark 가 빠져서
		# 전장 덧그림이 조용히 안 그려졌다 (art/build_sprites.py 와 같은 규칙)
		_tex_cache[name] = load(UI.asset_path(name))
	return _tex_cache[name]


## 가로 한 줄 시트의 한 프레임을 논리 좌표에 그린다. pos·크기는 모두 논리 px (화면에는 ×3 × 줌)
func _spr(name: String, pos: Vector2, fw: int, fh: int, frame := 0, mod := Color.WHITE) -> void:
	var t := _tex(name)
	if t == null:
		return
	# 논리 픽셀 격자에 맞춰 놓는다 — 모든 줌 단계가 정수 배율이라 도트 크기가 고르게 유지된다
	field.draw_texture_rect_region(t, Rect2(pos.round() * S, Vector2(fw, fh) * S),
		Rect2(frame * fw, 0, fw, fh), mod)


## 시트의 일부만 잘라 그린다 (길·바닥 타일의 1도트 줄 — 꺾이는 모서리 깎기용). pos·src 모두 논리 px
func _spr_part(name: String, pos: Vector2, src: Rect2) -> void:
	var t := _tex(name)
	if t != null:
		field.draw_texture_rect_region(t, Rect2(pos * S, src.size * S), src)


## 가운데 기준으로 그린다 (이펙트·적). 논리 격자에 맞춰 반올림해 도트가 흔들리지 않게
func _spr_mid(name: String, mid: Vector2, fw: int, fh: int, frame := 0, mod := Color.WHITE) -> void:
	_spr(name, (mid / S).round() - (Vector2(fw, fh) / 2.0).floor(), fw, fh, frame, mod)


func _anim(sec: float, spec: Array) -> int:  # [프레임 수, 프레임당 초] → 반복 프레임 번호
	return int(sec / spec[1]) % int(spec[0])


## 패 등급 3티어 → 몸통 스프라이트 이름 꼬리. 0~3 노페어~트리플 / 4~6 스트레이트~풀하우스 / 7~9 포카드 이상
func _tier(rank: int) -> String:
	return "" if rank <= 3 else ("_t2" if rank <= 6 else "_t3")


## 유닛 스프라이트: 공격 간격(cd)을 보고 타격 프레임이 피해 시점에 오게 맞춘다 (결정 42)
func _unit_sheet(u: Dictionary) -> Array:
	if u.atk_t > 0.0:
		return ["attack", 1]  # 타격 = 2번째 프레임, 피해가 들어간 순간부터 ATK_MS 동안
	if u.cd > 0.0 and u.cd <= B.ATK_MS:
		return ["attack", 0]  # 준비 자세 (다음 타격 240ms 전)
	return ["idle", int(clock / B.IDLE_MS) % 2]


## 굽은 길을 1도트 줄 510개로 잘라 붙인 그림을 한 장으로 미리 만든다 (길 모양은 판 내내 같다).
## 길 양옆 풀과 자갈은 원본 비율을 유지하고 가운데 흙만 이어 붙인다. 줄 조각끼리 겹치지 않아 결과는 줄마다 그린 것과 같다.
func _bake_road() -> void:
	var src_tex := _tex("map_all_road")
	if src_tex == null:
		return
	var src := src_tex.get_image()
	if src.is_compressed():
		src.decompress()
	src.convert(Image.FORMAT_RGBA8)
	var y0 := int(B.TOP / S)
	var parts := []  # [놓을 논리 좌표, 원본에서 자를 영역]
	for yd in 17 * 30:
		var xl := roundi((path_x((y0 + yd + 0.5) * S) - B.PATH_W * B.CELL / 2.0) / S)
		var pad := roundi(MOUTH_EXTRA * _flare((y0 + yd + 0.5) * S))
		if pad == 0:
			parts.append([Vector2i(xl, y0 + yd), Rect2i(0, yd, 60, 1)])
		else:
			parts.append([Vector2i(xl - pad, y0 + yd), Rect2i(0, yd, 30, 1)])
			parts.append([Vector2i(xl + 30 - pad, y0 + yd), Rect2i(30 - pad, yd, pad * 2, 1)])
			parts.append([Vector2i(xl + 30 + pad, y0 + yd), Rect2i(30, yd, 30, 1)])
	var box := Rect2i(parts[0][0], parts[0][1].size)
	for p in parts:
		box = box.merge(Rect2i(p[0], p[1].size))
	var img := Image.create_empty(box.size.x, box.size.y, false, Image.FORMAT_RGBA8)
	for p in parts:
		img.blit_rect(src, p[1], p[0] - box.position)
	_road_tex = ImageTexture.create_from_image(img)
	_road_pos = Vector2(box.position)


func _tile_origin(cv: Vector2i) -> Vector2:
	return (Vector2(col_x(cv.x, cv.y), row_y(cv.y)) - Vector2.ONE * B.CELL * 0.5) / S


func _draw_field() -> void:
	var f := field
	f.draw_rect(Rect2(Vector2.ZERO, VIEW), Color("0f131c"))
	var jit := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * SHAKE_PX * (shake / SHAKE_SEC)
	f.draw_set_transform((_off() - cam * cam_s + jit).round(), 0, Vector2(cam_s, cam_s))
	# 연속 초원 위에 투명한 특수 칸만 겹친다.
	_spr("map_all_floor", Vector2(0, B.TOP / S), 240, 510)
	for cv in B.HIGH:
		_spr("map_all_high", _tile_origin(cv), 30, 30)
	for cv in B.NARROW:
		_spr("map_all_narrow", _tile_origin(cv), 30, 30)
	if _placing():
		_draw_placement_grid()
	if _road_tex == null:
		_bake_road()
	if _road_tex != null:
		f.draw_texture_rect(_road_tex, Rect2(_road_pos * S, _road_tex.get_size() * S), false)
	_draw_stacks()
	# 흙길 안쪽에서 위로 흐르는 2단 표식. 적보다 먼저 그린다.
	var entry := Vector2(path_x(B.SPAWN_Y), B.WORLD_H - 51)
	for tier in 2:
		var glow := 0.45 + 0.25 * sin(clock * TAU + tier * PI)
		for step in range(-4, 5):
			var tip := entry + Vector2(step * S, (tier * 7 + absi(step)) * S)
			f.draw_rect(Rect2(tip, Vector2(S, 2 * S)), Color("ffe08a", glow))
	var su = grid[sel_u.y][sel_u.x] if sel_u != NONE else null
	if su:
		f.draw_arc(Vector2(col_x(sel_u.x, sel_u.y), row_y(sel_u.y)), unit_stat(su, sel_u).rng, 0, TAU, 96, Color(1, 1, 1, 0.4), 2)

	for y in B.ROWS:
		for x in B.COLS:
			var u = grid[y][x]
			if u == null:
				continue
			# 칸 30 안에 유닛 24 (사방 3 여유), 발밑 피벗 (12, 22) → 받침 28×8 을 같은 점에 (1-3 표)
			var o := Vector2(col_x(x, y) - B.CELL / 2, row_y(y) - B.CELL / 2) / S
			_spr("fx_all_rank_base", o + Vector2(1, 21), 28, 8, u.rank)
			var sheet := _unit_sheet(u)
			var name := "unit_%s_%s%s_%s" % [B.SUIT_EN[u.suit], B.ROLE_EN[u.role], _tier(u.rank), sheet[0]]
			_spr(name, o + Vector2(3, 3), 24, 24, sheet[1])
			# 등급 장식 덧그림 (같은 피벗에 그대로 겹침, 노페어는 투명 — 결정 61)
			_spr("rankmark_all_%s" % B.TAG[u.rank].to_lower(), o + Vector2(3, 3), 24, 24)
			var edge := _edge_col(u.rank)
			if edge.a > 0:  # 등급 테두리 — 논리 1px (셰이더 실루엣 테두리는 백로그 15번)
				f.draw_rect(_cell_rect(x, y).grow(-S), edge, false, S)
			if sel_u == Vector2i(x, y):
				f.draw_rect(_cell_rect(x, y), Color.WHITE, false, S)
			if spark.has(Vector2i(x, y)):  # 소환 직후 받침 반짝임 (3곳, 시점 어긋나게)
				for k in 3:
					_spr("fx_all_sparkle", o + Vector2(5 + k * 9, 22 + (k % 2) * 3), 5, 5,
						_anim(clock + k * 0.05, B.FX_SPARKLE))
			var period: float = B.SPARKLE_SEC[u.rank]
			var ph := fmod(clock + (x + y) * 0.37, period) if period > 0 else -1.0
			if ph >= 0.0 and ph < B.SPARKLE_SHOW:  # 반짝임 5×5 (칸마다 시점 어긋나게)
				_spr("fx_all_sparkle", o + Vector2(17, 4), 5, 5, _anim(ph, B.FX_SPARKLE))
	# 벽에 겹친 일반 적은 자리별 합산 체력과 수량으로 표시한다.
	var groups := {}
	for e in enemies:
		var sz := 48 if e.boss else 16
		var mod := Color(1.8, 1.8, 1.8) if e.hit > 0 else Color.WHITE  # 피격 번쩍
		var mid := Vector2(e.x, e.y)
		if e.boss:
			var hit: bool = e.y <= B.WALL_Y + 14
			_spr_mid("boss_%s_%s_%s" % [B.SUIT_EN[e.suit], B.BOSS_EN[e.suit], "attack" if hit else "walk"],
				mid, sz, sz, _anim(clock, [2, B.BOSS_ATK_MS if hit else B.WALK_MS]), mod)
			_text(Vector2(e.x, e.y + sz * S / 2 + 14), B.RIVAL[e.suit], 18, Color.WHITE, 4)
		else:
			_spr_mid("enemy_all_soldier_walk", mid, sz, sz, _anim(clock + e.x * 0.01, [2, B.WALK_MS]), mod)
		if not e.boss and e.y <= B.WALL_Y + 14:
			var group: Vector3 = groups.get(e.lane, Vector3.ZERO)
			groups[e.lane] = group + Vector3(e.hp, e.max, 1)
			continue
		# 체력 막대도 논리 픽셀 격자에 맞춘다 (폭은 그림이 실제로 차지하는 만큼 = 캔버스의 0.7)
		var bw := roundf(sz * 0.7) * S
		var bx := roundf(e.x / S) * S - bw / 2
		var by := (roundf(e.y / S) - sz / 2.0 - 3) * S
		f.draw_rect(Rect2(bx, by, bw, 2 * S), Color.BLACK)
		f.draw_rect(Rect2(bx, by, floorf(bw * maxf(0, e.hp / e.max) / S) * S, 2 * S), UI.GREEN)
	for lane in groups:
		var stats: Vector3 = groups[lane]
		var center := B.WORLD_W * 0.5 + (int(lane) - 2) * LANE_STEP
		var bar := Vector2(center - 5 * S, B.TOP + 12 * S)
		f.draw_rect(Rect2(bar, Vector2(11, 2) * S), Color.BLACK)
		f.draw_rect(Rect2(bar, Vector2(ceilf(11 * stats.x / stats.y), 2) * S), UI.GREEN)
		if stats.z > 1:
			_text(Vector2(center, bar.y + 18), "×%d" % int(stats.z), 17, Color.WHITE, 4)
	_draw_fx()
	_draw_falling_chips()
	f.draw_set_transform(Vector2.ZERO)
	if flash > 0:
		f.draw_rect(Rect2(Vector2.ZERO, VIEW), Color(UI.GOLD, flash * 0.25))
	if burst_t > 0:  # 족보 터짐 빛: 화면 중앙, 2배 확대
		var bd: float = B.FX_BURST[0] * B.FX_BURST[1] - burst_t
		f.draw_set_transform(VIEW / 2 - Vector2(64, 64) * S, 0, Vector2(2, 2))
		_spr("fx_all_burst", Vector2.ZERO, 64, 64, mini(B.FX_BURST[0] - 1, _anim(bd, B.FX_BURST)))
		f.draw_set_transform(Vector2.ZERO)
	if ribbon:
		_draw_ribbon()
	if toast:
		var a := minf(1.0, toast.t)
		var fs := 64 if toast.big else 38
		if toast.big:  # 커졌다 제자리로
			var pop := clampf((1.6 - toast.t) / TOAST_POP_SEC, 0.0, 1.0)
			fs = roundi(fs * lerpf(TOAST_POP_SCALE, 1.0, 1.0 - pow(1.0 - pop, 3)))
		_text(VIEW / 2, toast.text, fs, Color(UI.GOLD if toast.big else Color.WHITE, a), 8)
	if paused:
		f.draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0, 0, 0, 0.35))
		_text(VIEW / 2 + Vector2(0, -40), "일시정지", 56, Color.WHITE, 8)
		_text(VIEW / 2 + Vector2(0, 14), "배치·이동·판매·업그레이드는 가능", 22, Color.WHITE, 5)


## 숙적 등장 리본 200×28 + 초상 32×32. 좌표는 docs/art/ui-spec.md 5장 표 그대로 (논리 px × 3)
func _draw_ribbon() -> void:
	for i in ribbon.suits.size():
		var suit: String = ribbon.suits[i]
		var p := Vector2(20, 40 + i * 32) * S  # 가로 가운데(논리 x=20), 여러 명이면 아래로 쌓음
		_spr("ui_all_boss_ribbon", p / S, 200, 28)
		_spr("ui_%s_%s_face" % [B.SUIT_EN[suit], B.BOSS_EN[suit]], p / S + Vector2(6, -2), 32, 32)
		var a := minf(1.0, ribbon.t)
		field.draw_string(font, p + Vector2(44, 16) * S, B.RIVAL[suit], HORIZONTAL_ALIGNMENT_LEFT, -1, 30,
			Color(Color("efe6cf"), a))
		field.draw_string(font, p + Vector2(44, 25) * S, B.RIVAL_TITLE[suit], HORIZONTAL_ALIGNMENT_LEFT, -1, 22,
			Color(B.SUIT_COL[suit].lightened(0.35), a))


## 이펙트: 근접 베기 / 원거리 화살(꼬리는 코드 선, 앞끝을 적에 고정) / 마법 범위 고리 /
## 칩 파편(벽 피격) / 족보 터짐 빛 (style-guide-v2 5-7, ui-spec 5장)
func _draw_fx() -> void:
	for e in fx:
		var done: float = e.dur - e.t  # 지난 시간
		match e.kind:
			"slash":
				_spr_mid("fx_all_slash", e.b, 16, 16, _anim(done, B.FX_SLASH))
			"arrow":
				field.draw_line(e.a, e.b, e.c, 3)
				var dir: Vector2 = (e.b - e.a).normalized()
				_spr_mid("fx_all_arrow", e.b - dir * 12.0, 8, 3)
			"ring":
				_spr_mid("fx_all_magic_ring", e.b, 52, 52, _anim(done, B.FX_RING))
			"shard":
				_spr_mid("fx_all_chip_shard", e.b, 3, 3, _anim(done, B.FX_SHARD))
			"burst":
				_spr_mid("fx_all_burst", e.b, 64, 64, _anim(done, B.FX_BURST))


func _edge_col(rank: int) -> Color:
	if rank == B.RANK_COL.size() - 1:  # 로열: 네 왕의 문양 4색 순환
		return B.SUIT_COL[B.SUITS[int(clock / B.RSF_EDGE_SEC) % 4]]
	if rank == B.RANK_COL.size() - 2:  # 스트레이트 플러시: 두 색 교대
		return B.SF_EDGE[int(clock / B.SF_EDGE_SEC) % 2]
	return B.RANK_COL[rank] if rank >= B.EDGE_FROM else Color.TRANSPARENT


func _pop(c: Control) -> void:  # 패 등장 강조
	c.pivot_offset = c.size / 2
	c.scale = Vector2(1.15, 1.15)
	create_tween().tween_property(c, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ================= UI 갱신 =================

static func stage_of(r: int) -> int:
	return 1 if r <= 13 else 2 if r <= 26 else 3 if r <= 39 else 4


## 웨이브 중 HUD 에 보이는 값 묶음: 칩 / 칩벽 숫자 / 칩벽 막대 칸 / 막대 색 구간
func _hud_signature() -> Vector4i:
	var ratio := clampf(wall / B.WALL_HP, 0.0, 1.0)
	return Vector4i(chips, maxi(0, ceili(wall)), ceili(WALL_BAR_W * ratio / S), int(ratio <= 0.25) + int(ratio <= 0.5))


func refresh_hud() -> void:
	_hud_key = _hud_signature()
	var k := (round_no - 1) % 13 + 1
	var boss := ("숙적 " + "".join(B.BOSS[round_no])) if B.BOSS.has(round_no) else ""
	var face := Poker.face(14 if k == 1 else k)
	round_lbl.text = "%d단계   R%d · %s" % [stage_of(round_no), round_no, face]
	if not boss.is_empty():
		round_lbl.text += "\n" + boss
	round_lbl.add_theme_color_override("font_color", UI.TEXT if boss.is_empty() else Color("ffe08a"))
	chip_lbl.text = "칩 %d" % chips
	wall_lbl.text = "%d / %d" % [maxi(0, ceili(wall)), int(B.WALL_HP)]
	var ratio := clampf(wall / B.WALL_HP, 0.0, 1.0)
	wall_meter.size.x = ceilf(WALL_BAR_W * ratio / S) * S
	wall_meter.color = UI.RED if ratio <= 0.25 else (UI.GOLD if ratio <= 0.5 else Color("7fe0c9"))
	wall_lbl.add_theme_color_override("font_color", Color("f59a8a") if ratio <= 0.25 else Color("fff8e7"))
	var cnt := {"근접": 0, "원거리": 0, "마법": 0}
	for row in grid:
		for u in row:
			if u:
				cnt[u.role] += 1
	for s in B.ROLES:
		up_btns[s].text = "%s Lv%d · %d기\n%d칩" % [s, lv[s], cnt[s], up_cost(s)]
		up_btns[s].modulate.a = 0.45 if chips < up_cost(s) else 1.0


func render() -> void:
	refresh_hud()
	var prep := phase == "prep"
	var ev := Poker.eval_hand(hand)
	var r: int = ev[0]
	hand_lbl.text = ("소환: " if summoned else "현재 패: ") + B.RANKS[r]
	card_win.visible = prep and card_open and not summoned
	cw_title.text = "R%d 카드 뽑기" % round_no
	card_btn.disabled = not prep or summoned
	pulse = prep and not summoned and not card_open
	card_btn.text = "웨이브 중" if not prep else "소환 완료" if summoned else "카드 창 열림" if card_open else "카드 창 열기 (%s)" % B.RANKS[r]
	for i in B.HAND_SIZE:
		var c: Dictionary = hand[i]
		var st: String = card_st[i]
		var open := st == "open" and prep and not summoned
		var top: Button = top_btns[i]
		top.text = "확정" if open or st == "kept" else "교체됨"
		top.mouse_filter = MOUSE_FILTER_STOP if open else MOUSE_FILTER_IGNORE
		UI.skin(top, "normal" if st == "swapped" else "go", Color("efe6cf"), Vector2(4, 4))
		bot_btns[i].modulate.a = 1.0 if open else 0.0
		bot_btns[i].mouse_filter = MOUSE_FILTER_STOP if open else MOUSE_FILTER_IGNORE
		var lbls: Array = card_lbls[i]
		lbls[0].text = Poker.face(c.v)
		lbls[0].add_theme_color_override("font_color", B.SUIT_COL[c.s])  # 숫자도 군대 4색 (결정 3)
		for k in [1, 2]:  # 작은·큰 문양 7×7 (에셋이 이미 문양 색)
			lbls[k].texture = UI.icon3("ui_all_suits_7x7", B.SUIT_I[c.s], 7)
		lbls[3].text = Poker.role_of(c.v)
		lbls[3].add_theme_color_override("font_color", B.ROLE_COL[Poker.role_of(c.v)].darkened(0.45))  # 밝은 병과색은 상아 카드 위에서 안 보여 어둡게
		# 테두리: 족보에 든 카드 = 금 / 확정 = 시작색 / 교체 = ♠중간 (ui-spec 3장)
		var ec: Color = UI.GOLD if i in ev[1] else Color("2fa36b") if st == "kept" \
			else Color("5a8ad6") if st == "swapped" else Color.TRANSPARENT
		lbls[4].add_theme_stylebox_override("panel", _flat(Color.TRANSPARENT, 0, ec, 3 if ec.a > 0 else 0, 0))
	for k in 10:
		var now := k == r
		odds_cells[k][0].add_theme_stylebox_override("panel", _flat(UI.GOLD if now else Color.TRANSPARENT, 6))
		for l in [odds_cells[k][1], odds_cells[k][2]]:
			l.add_theme_color_override("font_color", Color("222222") if now else UI.TEXT)
	all_btn.disabled = not prep or summoned or not card_st.has("open")
	sum_btn.disabled = not prep or summoned
	go_btn.disabled = not prep
	for n in tray.get_children():
		n.queue_free()
	if pending.is_empty():
		tray.add_child(UI.label("대기 유닛 없음", 18, UI.SUB))
	for i in pending.size():
		var u: Dictionary = pending[i]
		var b := UI.button("", func(): sel_p = i; sel_p_pick = true; sel_u = NONE; render(), Color.TRANSPARENT, Color.WHITE,
			Vector2(16, 16) * S, 14)
		b.icon = UI.tex3("ui_%s_%s%s_mini" % [B.SUIT_EN[u.suit], B.ROLE_EN[u.role], _tier(u.rank)])
		b.expand_icon = false
		var sb := _flat(B.RANK_COL[u.rank], 0, Color.WHITE if i == sel_p else Color.TRANSPARENT, 3, 0)
		for k in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(k, sb)
		tray.add_child(b)
	var su = grid[sel_u.y][sel_u.x] if sel_u != NONE else null
	if su == null and sel_p >= 0 and sel_p < pending.size():
		_fill_act(pending[sel_p], false)  # 대기 줄에서 고른 유닛도 같은 묶음으로 보여 준다
	else:
		_fill_act(su, true)
	if prep and not summoned:
		sel_lbl.text = "카드를 뽑아 유닛을 소환하세요"
	elif sel_p >= 0 and sel_p < pending.size():
		var pu: Dictionary = pending[sel_p]
		sel_lbl.text = "대기 %s %s · %s → 빈 칸이나 유닛을 누르세요" % [pu.suit, pu.role, B.RANKS[pu.rank]]
	elif not prep:
		sel_lbl.text = "웨이브 중 · 유닛 이동·판매 가능"
	else:
		sel_lbl.text = "유닛을 누르면 이동·판매 / 준비되면 시작"


## 색 상자(StyleBoxFlat)를 모양별로 한 번만 만들어 나눠 쓴다 — render() 가 누를 때마다 20개 넘게 새로 만들던 것
var _flat_cache := {}


func _flat(bg: Color, radius: int, border := Color.TRANSPARENT, bw := 0, margin := 4) -> StyleBoxFlat:
	var key := "%s|%d|%s|%d|%d" % [bg.to_html(), radius, border.to_html(), bw, margin]
	if not _flat_cache.has(key):
		var sb := UI.box(bg, radius, border, bw)
		sb.set_content_margin_all(margin)
		_flat_cache[key] = sb
	return _flat_cache[key]


## 선택한 유닛 묶음 채우기: 초상화 + 스텟 3줄. u 가 null 이면 숨긴다 (안내는 sel_lbl 이 맡음).
## placed=false 는 대기 줄에서 고른 유닛 — 판매·닫기 버튼은 안 보인다.
func _fill_act(u, placed: bool) -> void:
	act_bar.visible = u != null
	if u == null:
		return
	var st := unit_stat(u, sel_u if placed else NONE)  # 놓인 유닛은 특수 칸 보너스까지 보여 준다
	var rc: Color = B.RANK_COL[u.rank]
	# 초상화: idle 시트(24×24 2프레임)의 첫 프레임만 ×3 = 72×72
	act_face.texture = UI.icon3("unit_%s_%s%s_idle" % [B.SUIT_EN[u.suit], B.ROLE_EN[u.role], _tier(u.rank)], 0, 24)
	act_mark.texture = UI.tex3("rankmark_all_%s" % B.TAG[u.rank].to_lower())
	var pb := UI.box(rc.darkened(0.6), 0, rc, 3)  # 등급색 테두리로 등급이 보이게
	pb.set_content_margin_all(4)
	act_pic.add_theme_stylebox_override("panel", pb)
	var l2 := "공격 %d · 간격 %.2f초" % [roundi(st.dmg * mult(u, "")), st.iv]
	if st.aoe:
		l2 += " · 범위 %.1f칸" % (st.aoe / B.CELL)
	act_txt.text = "\n".join([
		"[b][color=#%s]%s %s[/color][/b]의 [b][color=#%s]%s[/color][/b] · [color=#%s]%s[/color]" % [
			B.SUIT_COL[u.suit].to_html(false), u.suit, B.KING[u.suit],
			B.ROLE_COL[u.role].to_html(false), u.role, rc.to_html(false), B.RANKS[u.rank]],
		l2,
		"사거리 %.1f칸 · %s 적에게 ×%.1f배 · 판매 +%d칩" % [
			st.rng / B.CELL, u.suit, B.RIVAL_X, B.SELL[u.rank]]])
	act_sell.text = "판매 +%d칩" % B.SELL[u.rank]
	act_btns.visible = placed


func _sync_top_buttons() -> void:
	speed_btn.text = "%d배속" % speed
	UI.skin(speed_btn, "go" if speed > 1 else "normal", Color("efe6cf"), Vector2(6, 4))
	pause_btn.text = "▶" if paused else "⏸"
	UI.skin(pause_btn, "danger" if paused else "normal", Color("efe6cf"), Vector2(6, 4))


# ================= 버튼 =================

func _toggle_pause() -> void:
	paused = not paused
	_sync_top_buttons()


func _toggle_speed() -> void:
	speed = speed % 3 + 1  # 1 → 2 → 3 → 1
	_sync_top_buttons()


## 설정 버튼: 창이 떠 있는 동안 게임을 멈춘다 (이 창이 다시 시작 확인 역할도 한다)
func _open_menu() -> void:
	was_paused = paused
	paused = true
	_sync_top_buttons()
	menu_dim.show()


func _restart_now() -> void:
	menu_dim.hide()
	over.hide()
	new_game()


func _restart_cancel() -> void:
	menu_dim.hide()
	paused = was_paused
	_sync_top_buttons()


# ================= UI 만들기 =================

func _place(c: Control, pos: Vector2, sz: Vector2) -> Control:
	c.position = pos
	c.size = sz
	add_child(c)
	return c


func _panel(bg: Color, radius: int, border := Color.TRANSPARENT, bw := 0, pad := Vector2(14, 14)) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := UI.box(bg, radius, border, bw)
	sb.content_margin_left = pad.x
	sb.content_margin_right = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_bottom = pad.y
	p.add_theme_stylebox_override("panel", sb)
	return p


## 9-slice 패널 (ui-spec 1장: 패널 24×24, 모서리 6 논리px). kind: card / confirm / sell
func _panel9(kind: String, pad := Vector2(18, 14)) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.sb9("ui_all_panel_" + kind, 6, pad))
	return p


## 카드 한 장 (앞면 틀 40×44 + 숫자·문양. 좌표는 docs/art/ui-spec.md 3장, 논리 px × 3)
func _card_face(i: int) -> Control:
	var box := Control.new()
	box.custom_minimum_size = Vector2(40, 44) * S
	var face := TextureRect.new()
	face.texture = UI.tex3("card_all_front")
	face.set_anchors_preset(PRESET_FULL_RECT)
	face.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_child(face)
	var num := _left("", 32)  # 숫자 (4,4), 글자 높이 10~12 논리px. 색은 군대 4색 (결정 3)
	num.add_theme_color_override("font_outline_color", Color("1c1f28"))
	num.add_theme_constant_override("outline_size", 4)  # ♦ 금색이 상아 바탕에서 묻혀 외곽선만 추가 (결정 49)
	num.position = Vector2(4, 3) * S
	num.size = Vector2(26, 13) * S
	num.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var small := _icon("ui_all_suits_7x7", 0, 7)  # 작은 문양 (4,17)
	small.position = Vector2(4, 17) * S
	var big := _icon("ui_all_suits_7x7", 0, 7)  # 큰 문양 (16,26) — J·Q·K 자리 대신 (ui-spec 3장)
	big.position = Vector2(16, 26) * S
	var role := UI.label("", 15, Color("2c303c"))  # 병과 (프로토타입에 있던 정보, 카드 아래)
	role.position = Vector2(2, 36) * S
	role.size = Vector2(36, 7) * S
	var edge := Panel.new()  # 상태 테두리: 확정·교체·족보 (ui-spec 3장)
	edge.set_anchors_preset(PRESET_FULL_RECT)
	edge.mouse_filter = MOUSE_FILTER_IGNORE
	for n in [num, small, big, role, edge]:
		box.add_child(n)
	card_boxes.append(box)
	card_lbls.append([num, small, big, role, edge])
	return box


## 아이콘 한 장 (논리 fw×fh → 화면 ×3)
func _icon(name: String, frame: int, fw: int, fh := 0) -> TextureRect:
	var r := TextureRect.new()
	r.texture = UI.icon3(name, frame, fw, fh)
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	r.mouse_filter = MOUSE_FILTER_IGNORE
	r.size_flags_vertical = SIZE_SHRINK_CENTER
	return r


func _left(text: String, fs: int, color := UI.TEXT) -> Label:
	var l := UI.label(text, fs, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l


func _hbox(gap: int, h := 0.0) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	b.custom_minimum_size.y = h
	return b


func _build_wall_bar() -> void:
	var strip := ColorRect.new()
	strip.color = Color("0e1014")
	_place(strip, Vector2(0, TOP_BAR_H), Vector2(720, 45))
	_place(_icon("ui_all_hud", 1, 12), Vector2(12, 76), Vector2(36, 36))
	_place(_left("칩벽", 24, Color("efe6cf")), Vector2(54, 72), Vector2(60, 45))
	var track := ColorRect.new()
	track.color = Color("454b5a")
	_place(track, Vector2(120, 84), Vector2(WALL_BAR_W, 21))
	wall_meter = ColorRect.new()
	wall_meter.mouse_filter = MOUSE_FILTER_IGNORE
	track.add_child(wall_meter)
	wall_meter.size = track.size
	for i in range(1, 4):
		var tick := ColorRect.new()
		tick.color = Color("0e101499")
		_place(tick, track.position + Vector2(i * WALL_BAR_W / 4, 0), Vector2(S, 21))
	wall_lbl = UI.label("", 27, Color("fff8e7"))
	_place(wall_lbl, Vector2(558, 72), Vector2(156, 45))


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = UI.BG
	_place(bg, Vector2.ZERO, Vector2(720, 1280))
	# ---- 상단 HUD ----
	var hud_bg := ColorRect.new()
	hud_bg.color = Color("1c1f28")
	_place(hud_bg, Vector2.ZERO, Vector2(720, HUD_H))
	var trim := ColorRect.new()
	trim.color = Color("8a6510")
	_place(trim, Vector2(0, HUD_H - S), Vector2(720, S))
	var hud := _hbox(6)
	_place(hud, Vector2(10, 0), Vector2(700, TOP_BAR_H))
	round_lbl = _left("", 19)
	chip_lbl = _left("", 19, UI.GOLD)
	round_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	hud.add_child(round_lbl)
	hud.add_child(_icon("ui_all_hud", 0, 12))
	chip_lbl.custom_minimum_size.x = 84
	hud.add_child(chip_lbl)
	_build_wall_bar()
	# 족보는 아이콘만, 일시정지(▶/⏸ 두 상태)·설정·배속은 글자 (ui_all_hud 3 족보)
	for spec in [["", 2, func(): help.show(), 56], ["⏸", -1, _toggle_pause, 56],
			["설정", -1, _open_menu, 92], ["", -1, _toggle_speed, 92]]:
		var b := UI.button(spec[0], spec[2], UI.BTN, UI.TEXT, Vector2(spec[3], 46), 20)
		UI.skin(b, "normal", Color("efe6cf"), Vector2(6, 4))
		if spec[1] >= 0:
			b.icon = UI.icon3("ui_all_hud", spec[1], 12)
			b.expand_icon = false
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		hud.add_child(b)
	pause_btn = hud.get_child(4)
	speed_btn = hud.get_child(6)

	# ---- 전장 ----
	field = Control.new()
	field.clip_contents = true
	field.mouse_filter = MOUSE_FILTER_STOP
	field.draw.connect(_draw_field)
	field.gui_input.connect(_field_input)
	_place(field, Vector2(0, FIELD_Y), VIEW)

	# ---- 아래 패널 ----
	var tray_bg := ColorRect.new()
	tray_bg.color = Color("1c1f28")
	_place(tray_bg, Vector2(0, PANEL_Y), Vector2(720, PANEL_H))
	var panel := VBoxContainer.new()
	panel.add_theme_constant_override("separation", 3)
	_place(panel, Vector2(14, PANEL_Y), Vector2(692, PANEL_H))
	# 줌 +/− 는 전장 밖(패널 첫 줄 오른쪽)에 둔다 — 전장 칸을 가리지 않게
	var zrow := _hbox(6)
	sel_lbl = _left("", 19, Color("ccccdd"))
	sel_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	sel_lbl.size_flags_vertical = SIZE_SHRINK_CENTER
	zrow.add_child(sel_lbl)
	for spec in [["−", -1], ["+", 1]]:
		var zb := UI.button(spec[0], func(): _zoom_step(VIEW / 2, spec[1]), UI.BTN, UI.TEXT, Vector2(52, 38), 20)
		UI.skin(zb, "normal", Color("efe6cf"), Vector2(6, 4))
		zb.size_flags_vertical = SIZE_SHRINK_CENTER
		zrow.add_child(zb)
	panel.add_child(zrow)
	var tray_scroll := ScrollContainer.new()
	tray_scroll.custom_minimum_size.y = 48
	tray_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tray = _hbox(8, 48)
	tray_scroll.add_child(tray)
	panel.add_child(tray_scroll)
	var ups := _hbox(8, 54)
	for s in B.ROLES:
		var b := UI.button("", upgrade.bind(s), B.ROLE_COL[s], UI.ink(B.ROLE_COL[s]), Vector2(0, 54), 18)
		UI.skin(b, "normal", Color("efe6cf"), Vector2(8, 4))  # 글자는 상아, 병과 구분은 아이콘이 맡음 (결정 49)
		b.icon = UI.icon3("ui_all_role12", B.ROLES.find(s), 12)
		b.expand_icon = false
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		up_btns[s] = b
		ups.add_child(b)
	panel.add_child(ups)
	var btns := _hbox(10, 54)
	card_btn = UI.button("", func(): card_open = true; render(), UI.RED, Color.WHITE, Vector2(0, 54), 23)
	go_btn = UI.button("", start_wave, UI.GREEN, Color("110022"), Vector2(0, 54), 23)
	UI.skin(card_btn, "danger")
	UI.skin(go_btn, "go")
	for b in [card_btn, go_btn]:
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		btns.add_child(b)
	panel.add_child(btns)

	# ---- 카드 뽑기 미니창 ----
	card_win = _panel9("card")
	_place(card_win, Vector2(12, 200), Vector2(696, 0))
	var cw := VBoxContainer.new()
	cw.add_theme_constant_override("separation", 10)
	card_win.add_child(cw)
	var head := _hbox(10)
	cw_title = _left("", 24)
	cw_title.size_flags_horizontal = SIZE_EXPAND_FILL
	timer_lbl = UI.label("", 26)
	timer_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(cw_title)
	head.add_child(timer_lbl)
	var mapb := UI.button("맵 보기 ▾", func(): card_open = false; render(), UI.BTN, Color.WHITE, Vector2(0, 44), 20)
	UI.skin(mapb, "normal")
	head.add_child(mapb)
	cw.add_child(head)
	hand_lbl = UI.label("", 24, Color("7fdbff"))
	hand_lbl.custom_minimum_size.y = 34
	cw.add_child(hand_lbl)
	var cards := _hbox(8)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in B.HAND_SIZE:
		var slot := VBoxContainer.new()
		slot.custom_minimum_size.x = 120  # 카드 40 논리px × 3
		slot.add_theme_constant_override("separation", 8)
		var top := UI.button("확정", card_act.bind(i, false), Color("4a7c59"), Color.WHITE, Vector2(0, 56), 22)
		var bot := UI.button("교체", card_act.bind(i, true), Color("3d5a80"), Color.WHITE, Vector2(0, 56), 22)
		UI.skin(top, "go", Color("efe6cf"), Vector2(4, 4))
		UI.skin(bot, "normal", Color("efe6cf"), Vector2(4, 4))
		slot.add_child(top)
		slot.add_child(_card_face(i))
		slot.add_child(bot)
		top_btns.append(top)
		bot_btns.append(bot)
		cards.add_child(slot)
	cw.add_child(cards)
	var cwb := _hbox(10, 60)
	all_btn = UI.button("남은 카드 전부교체", swap_all, UI.BTN, Color.WHITE, Vector2(0, 60), 23)
	sum_btn = UI.button("소환하기", summon, UI.RED, Color.WHITE, Vector2(0, 60), 23)
	UI.skin(all_btn, "normal")
	UI.skin(sum_btn, "danger")
	for b in [all_btn, sum_btn]:
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		cwb.add_child(b)
	cw.add_child(cwb)
	var odds_box := _panel9("card", Vector2(14, 10))
	var grid_c := GridContainer.new()
	grid_c.columns = 2
	grid_c.add_theme_constant_override("h_separation", 14)
	grid_c.add_theme_constant_override("v_separation", 4)
	odds_box.add_child(grid_c)
	odds_cells.resize(10)
	for k in range(9, -1, -1):
		var cell := _panel(Color.TRANSPARENT, 6, Color.TRANSPARENT, 0, Vector2(6, 3))
		cell.size_flags_horizontal = SIZE_EXPAND_FILL
		var row := _hbox(4)
		var name_l := _left(B.RANKS[k], 18)
		name_l.size_flags_horizontal = SIZE_EXPAND_FILL
		var pct := UI.label(B.ODDS[k], 18)
		row.add_child(name_l)
		row.add_child(pct)
		cell.add_child(row)
		grid_c.add_child(cell)
		odds_cells[k] = [cell, name_l, pct]
	cw.add_child(odds_box)
	var hint := UI.label("확률은 카드를 잘 교체했을 때 한 판에 그 패가 나올 확률(대략)이에요.", 16, UI.SUB)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cw.add_child(hint)

	# ---- 선택한 유닛 묶음 (초상화 + 스텟 + 판매) ----
	act_bar = _panel9("sell", Vector2(14, 6))
	_place(act_bar, Vector2(12, PANEL_Y - 100), Vector2(696, 98))  # 전장 맨 아래에 붙여 패널과 겹치지 않게
	var ab := _hbox(10)
	act_pic = PanelContainer.new()  # 받침 스타일박스는 등급색이라 _fill_act 에서 매번 덮어쓴다
	act_pic.size_flags_vertical = SIZE_SHRINK_CENTER
	act_face = TextureRect.new()
	act_face.custom_minimum_size = Vector2(72, 72)
	act_face.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	act_face.mouse_filter = MOUSE_FILTER_IGNORE
	act_mark = TextureRect.new()  # 초상화 위에 등급 장식을 같은 크기로 겹친다
	act_mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	act_mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	act_mark.mouse_filter = MOUSE_FILTER_IGNORE
	act_face.add_child(act_mark)
	act_pic.add_child(act_face)
	act_txt = RichTextLabel.new()
	act_txt.bbcode_enabled = true
	act_txt.fit_content = true
	act_txt.scroll_active = false
	act_txt.autowrap_mode = TextServer.AUTOWRAP_OFF
	act_txt.add_theme_font_size_override("normal_font_size", 17)
	act_txt.add_theme_font_size_override("bold_font_size", 17)
	act_txt.size_flags_horizontal = SIZE_EXPAND_FILL
	act_txt.size_flags_vertical = SIZE_SHRINK_CENTER
	act_txt.mouse_filter = MOUSE_FILTER_IGNORE
	act_btns = VBoxContainer.new()
	act_btns.add_theme_constant_override("separation", 4)
	act_btns.size_flags_vertical = SIZE_SHRINK_CENTER
	act_sell = UI.button("", sell_selected, UI.GOLD, Color("222222"), Vector2(136, 40), 19)
	var close := UI.button("닫기", func(): sel_u = NONE; render(), Color("3a4258"), Color.WHITE, Vector2(136, 40), 19)
	UI.skin(act_sell, "danger", Color("efe6cf"), Vector2(8, 2))
	UI.skin(close, "normal", Color("efe6cf"), Vector2(8, 2))
	act_btns.add_child(act_sell)
	act_btns.add_child(close)
	for n in [act_pic, act_txt, act_btns]:
		ab.add_child(n)
	act_bar.add_child(ab)

	# ---- 족보 창 ----
	help = ColorRect.new()
	help.color = Color(0.031, 0.039, 0.063, 1.0)  # 전장이 비치면 글씨가 안 읽힌다
	help.visible = false
	_place(help, Vector2.ZERO, Vector2(720, 1280))
	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.add_theme_font_size_override("normal_font_size", 20)
	body.add_theme_font_size_override("bold_font_size", 20)
	body.add_theme_constant_override("table_h_separation", 0)  # 칸 여백(padding)으로 띄운다
	body.add_theme_constant_override("table_v_separation", 4)  # 줄 바탕색으로 구분하므로 간격은 좁게
	body.text = _help_bbcode()
	body.position = Vector2(22, 90)
	body.size = Vector2(676, 1170)
	help.add_child(body)
	var hc := UI.button("닫기", func(): help.hide(), UI.GREEN, Color("111111"), Vector2(110, 52), 22)
	UI.skin(hc, "go")
	hc.position = Vector2(588, 20)
	help.add_child(hc)

	# ---- 게임 끝 ----
	over = ColorRect.new()
	over.color = Color(0, 0, 0, 0.8)
	over.visible = false
	_place(over, Vector2.ZERO, Vector2(720, 1280))
	var oc := VBoxContainer.new()
	oc.alignment = BoxContainer.ALIGNMENT_CENTER
	oc.add_theme_constant_override("separation", 24)
	oc.set_anchors_preset(PRESET_FULL_RECT)
	over.add_child(oc)
	over_lbl = UI.label("", 36)
	over_sub = UI.label("", 28)
	oc.add_child(over_lbl)
	oc.add_child(over_sub)
	for spec in [["다시 하기", _restart_now, "go"], ["시작 화면으로", Game.goto_menu, "normal"]]:
		var b := UI.button(spec[0], spec[1], UI.BTN, Color.WHITE, Vector2(300, 76), 30)
		UI.skin(b, spec[2])
		b.size_flags_horizontal = SIZE_SHRINK_CENTER
		oc.add_child(b)

	# ---- 설정 버튼 창 (다시 시작 확인 창을 겸한다) ----
	var m := UI.modal(self, "설정")
	menu_dim = m[0]
	var note := _left("다시 시작하면 지금 판은 저장되지 않아요.", 20, UI.SUB)
	m[1].add_child(note)
	for spec in [["처음부터 다시 시작", _restart_now, "danger"], ["시작 화면으로", Game.goto_menu, "normal"],
			["설정", func(): setting_dim.show(), "normal"], ["계속하기", _restart_cancel, "go"]]:
		var b := UI.button(spec[0], spec[1], UI.BTN, Color.WHITE, Vector2(0, 76), 26)
		UI.skin(b, spec[2])
		m[1].add_child(b)

	# ---- 설정 창 (언어·소리 — 시작 화면 설정과 같은 내용) ----
	m = UI.modal(self, "설정")
	setting_dim = m[0]
	UI.settings_rows(m[1])
	var gc := UI.button("닫기", func(): setting_dim.hide(), UI.BTN, Color("efe6cf"), Vector2(0, 76), 26)
	UI.skin(gc)
	m[1].add_child(gc)

	# ---- 첫 실행 안내 (dim 이 터치를 막는다) ----
	m = UI.modal(self, "")
	tut_dim = m[0]
	tut_title = m[1].get_child(0)
	tut_note = _left("", 22, UI.TEXT)
	m[1].add_child(tut_note)
	tut_btn = UI.button("다음", _tut_next, UI.BTN, Color.WHITE, Vector2(0, 76), 26)
	UI.skin(tut_btn, "go")
	m[1].add_child(tut_btn)


func _help_bbcode() -> String:
	# 가독성: 줄마다 바탕색 번갈이 + 칸 여백 + 숫자 오른쪽 정렬 + 패 이름에 등급색
	var zeb := "bg=#1b2234,#0d1320 padding=5,6,5,6"
	var head := "[cell bg=#2e3858 padding=5,6,5,6][color=#efe6cf][b]%s[/b][/color][/cell]"
	var h := "[font_size=26][color=#e8b030]족보 (위로 갈수록 강함)[/color][/font_size]\n[table=5]"
	for t in ["패", "예시", "공격", "판매", "확률"]:
		h += head % t
	for r in range(9, -1, -1):
		var rc: Color = B.RANK_COL[r]
		if rc.get_luminance() < 0.5:  # 어두운 등급색은 검은 바탕에서 안 보인다
			rc = rc.lightened(0.55)
		h += "[cell %s][b][color=#%s]%s[/color][/b][/cell]" % [zeb, rc.to_html(false), B.RANKS[r]]
		h += "[cell %s]%s[/cell]" % [zeb, _example_cards(B.EXAMPLES[r])]
		h += "[cell %s][right][b]%d[/b][/right][/cell]" % [zeb, B.POWER[r]]
		h += "[cell %s][right]%d[/right][/cell]" % [zeb, B.SELL[r]]
		h += "[cell %s][right][font_size=15][color=#aab2c6]%s[/color][/font_size][/right][/cell]" % [zeb, B.ODDS_TEXT[r]]
	h += "[/table]\n[font_size=17][color=#9999aa]한 패에 유닛 1기. 패 한 등급당 사거리 +10px. 확률은 카드를 잘 교체했을 때 기준(대략).[/color][/font_size]\n\n"

	h += "[font_size=26][color=#e8b030]병과 = 족보 카드 중 가장 높은 숫자[/color][/font_size]\n[table=3]"
	for t in ["숫자", "병과", "특징"]:
		h += head % t
	for spec in [["2~8", "근접", "공격 강함, 사거리 짧음 → 길 옆"], ["9~Q", "원거리", "빠른 단일 공격, 중간 사거리 → 가운데 칸"],
			["K~A", "마법", "사거리 가장 김, 범위 공격, 느림 → 바깥 칸"]]:
		h += "[cell %s][b]%s[/b][/cell][cell %s][b][color=#%s]%s[/color][/b][/cell][cell %s]%s[/cell]" % [
			zeb, spec[0], zeb, B.ROLE_COL[spec[1]].to_html(false), spec[1], zeb, spec[2]]
	h += "[/table]\n[font_size=17][color=#9999aa]풀하우스는 트리플 숫자, A-2-3-4-5 스트레이트는 5 기준. 문양은 그 카드의 문양(같은 숫자가 여럿이면 랜덤).[/color][/font_size]\n\n"

	h += "[font_size=26][color=#e8b030]네 왕과 숙적 (유닛은 같은 문양 적에게 %s배 피해)[/color][/font_size]\n[table=4]" % str(B.RIVAL_X)
	for t in ["문양", "왕", "숙적", "등장 라운드"]:
		h += head % t
	for s in B.SUITS:
		var rounds := B.BOSS.keys().filter(func(k): return s in B.BOSS[k]).map(func(k): return str(k))
		h += "[cell %s][color=#%s]%s[/color][/cell][cell %s][b]%s[/b][/cell][cell %s]%s[/cell][cell %s]%s[/cell]" % [
			zeb, B.SUIT_COL[s].to_html(false), s, zeb, B.KING[s], zeb, B.RIVAL[s], zeb, "·".join(rounds)]
	h += "[/table]\n[font_size=17][color=#9999aa]52라운드 = 카드 한 벌. 13라운드 1명 → 26라운드 2명 동맹 → 39라운드 3명 동맹 → 52라운드 4명 최종전.[/color][/font_size]\n\n"

	h += "[font_size=26][color=#e8b030]특수 칸 (자리 고정)[/color][/font_size]\n[font_size=19]"
	h += "[color=#d3d8e0]높은 지대[/color][color=#aab2c6] — 돌 받침이 올라선 칸. 그 칸 유닛의 사거리 +%.0f칸[/color]\n" % (B.HIGH_RNG / B.CELL)
	h += "[color=#d3d8e0]좁은 길목[/color][color=#aab2c6] — 가시 울타리로 좁힌 칸. 그 칸 유닛의 피해 +%d%%[/color][/font_size]" % roundi(B.NARROW_DMG * 100)
	return h


## 족보 창 '예시' 칸: "K♠ 9♥ …" 를 작은 카드 모양으로 (숫자는 크게, 문양은 문양색)
func _example_cards(ex: String) -> String:
	var out := ""
	for card in ex.split(" ", false):
		var suit := card.substr(card.length() - 1)
		out += "[bgcolor=#efe6cf][color=#15161c][font_size=18] [b]%s[/b][/font_size][/color][color=#%s][font_size=18]%s [/font_size][/color][/bgcolor] " % [
			card.left(card.length() - 1), B.SUIT_COL[suit].darkened(0.25).to_html(false), suit]
	return out
