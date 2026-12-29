extends Control
## 게임 화면 (프로토타입 v4.1 이식). 규칙·수치는 Balance, 족보는 Poker.
## 화면 배치 (결정 18·20): 논리 40/317/70 × 배율 3 = HUD 120 / 전장 720×951 / 패널 210.
## 합 1281 > 뷰포트 1280 이라 패널 맨 아래 1px은 잘림 (중요한 것을 두지 않음).
## 전투는 계산식 판정, 고정 시간 간격(1/60초)으로 진행.

const B := preload("res://scripts/balance.gd")
const COMPANY_STYLES := 8
const COMPANY_WALK := [4, B.WALK_MS]
const TOP_BAR_H := 72.0
const HUD_H := TOP_BAR_H + 48.0
const WALL_BAR_W := 432.0
const VIEW := Vector2(720, 951)
const FIELD_Y := HUD_H
const PANEL_Y := FIELD_Y + VIEW.y  # 1071
const ACT_H := 158.0  # 선택한 유닛 바 높이 (조합·판매·닫기 줄 포함)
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
var prep_cut := 0.0  # 배치를 마쳐 건너뛴 정비 시간 (쓴 시간 기록에서 뺀다)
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
const MERGE_FX := [20, 0.1]  # 2초 반복. 전투 배속과 무관한 전장 연출
var merge_clock := 0.0
var autosave := true  # 봇 테스트(tools/balance_test.gd)는 파일 쓰기를 끈다
var _tex_cache := {}
var _wall_edge: Texture2D
var _wall_back: Texture2D
var _meadow: Texture2D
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
const Meadow := preload("res://scripts/meadow.gd")
const Table := preload("res://scripts/pixel_table.gd")
var table := Table.new()
var card_boxes := []
var card_lbls := []  # [숫자, 문양, 병과, 카드 바탕] × 5
var all_btn: Button
var sum_btn: Button
var summon_preview: Label
var sel_lbl: Label
var tray: HBoxContainer
var up_btns := {}
var upgrade_info := {}
var tray_scroll: ScrollContainer
var card_btn: Button
var go_btn: Button
var act_bar: PanelContainer
var act_pic: PanelContainer  # 초상화 받침 (테두리색 = 등급색)
var act_face: TextureRect  # 초상화 24×24 ×3
var act_mark: TextureRect  # 초상화 위 등급 장식
var act_txt: RichTextLabel
var act_btns: HBoxContainer  # 판매·닫기 (배치된 유닛일 때만)
var act_sell: Button
const FieldGuide := preload("res://scripts/field_guide.gd")
var help: FieldGuide
var over: Control
var over_lbl: Label
var over_sub: Label
var pause_dim: Control  # 일시정지 가림막: 떠 있는 동안 계속하기와 족보만 누를 수 있다
var menu_dim: Control  # 설정 버튼 창 (다시 시작·시작 화면·설정·계속하기)
var setting_dim: Control  # 그 안의 설정 창 (언어·소리)
var merge_dim: Control
var merge_note: Label
var act_merge: Button
var practice_mode := false
var practice_replay := false
enum Practice { KEEP, SWAP, SUMMON, PLACE, UPGRADE, SELECT, MERGE, DONE }
var practice_intro: Control
var practice_step := Practice.KEEP
var practice_cell := NONE
const PRACTICE_ALLY := Vector2i(2, 3)
const PRACTICE_PAIR := {"suit": "♠", "rank": 1, "role": "근접"}
var practice_hint: Control
var merge_yes: Button
const PRACTICE_STEPS := ["1/7  확정", "2/7  교체", "3/7  소환", "4/7  배치", "5/7  강화", "6/7  선택", "7/7  조합", "연습 완료"]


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
	if _road_tex != null:
		if _wall_back == null:
			_wall_back = Meadow.wall_back(_meadow, _road_tex, int(_road_pos.x))
		field.draw_texture_rect(_wall_back, Rect2(0, 0, B.WORLD_W, B.TOP), false)
	for i in stack_heights.size():
		var height := stack_heights[i]
		if height > 0:
			var y := (LAYERS - height) * 3
			_spr_part("wall_all_chips_1", Vector2(i * 12, y), Rect2(i * 12, 0, 12, 20 - y))
	# 남은 더미의 연속 구간만 그려서 빈자리에는 그림자가 남지 않는다.
	if _wall_edge == null:
		_wall_edge = Meadow.wall_edge()
	var first := 0
	for i in range(stack_heights.size() + 1):
		if i < stack_heights.size() and stack_heights[i] > 0:
			continue
		if i > first:
			var region := Rect2(first * 12, 0, (i - first) * 12, _wall_edge.get_height())
			var dst := Rect2(Vector2(region.position.x * S, B.TOP - 2 * S), region.size * S)
			field.draw_texture_rect_region(_wall_edge, dst, region)
		first = i + 1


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
	practice_mode = Game.practice_requested
	practice_replay = Game.practice_replay
	Game.practice_requested = false
	Game.practice_replay = false
	if practice_mode:
		autosave = false
		practice_intro.show()
	if run.is_empty() or not _resume(run):
		new_game()

func _refresh_practice() -> void:
	practice_hint.visible = practice_mode
	if not practice_mode:
		return
	for s in B.ROLES:
		up_btns[s].disabled = practice_step != Practice.UPGRADE or grid[practice_cell.y][practice_cell.x].role != s
	go_btn.disabled = practice_step != Practice.DONE
	if practice_step <= Practice.SUMMON:
		for i in B.HAND_SIZE:
			top_btns[i].disabled = practice_step != Practice.KEEP or i != 1
			bot_btns[i].disabled = practice_step != Practice.SWAP or i != 2
		all_btn.disabled = true
		sum_btn.disabled = practice_step != Practice.SUMMON


# 드래그와 확대 후에도 화면 안에 보이는 길 옆 빈칸을 우선 추천한다.
func _practice_tile() -> Rect2:
	var zone := Rect2(8, 286, 704, 604)
	var origin := field.position + (_off() - cam * cam_s).round()
	var result := Rect2()
	var best := INF
	for row in B.ROWS:
		var left := side_l(row)
		for col in B.COLS:
			if grid[row][col] != null:
				continue
			var tile := _cell_rect(col, row)
			var rect := Rect2(origin + tile.position * cam_s, tile.size * cam_s)
			if not zone.encloses(rect):
				continue
			if row == PRACTICE_ALLY.y and col == PRACTICE_ALLY.x + 1:
				return rect
			var score := rect.get_center().distance_to(zone.get_center())
			if col != left - 1 and col != left:
				score += 800.0
			if score < best:
				best = score
				result = rect
	return result


func _practice_target() -> Control:
	if practice_step < Practice.PLACE and not card_open:
		return card_btn
	match practice_step:
		Practice.KEEP: return top_btns[1]
		Practice.SWAP: return bot_btns[2]
		Practice.SUMMON: return sum_btn
		Practice.UPGRADE: return up_btns[grid[practice_cell.y][practice_cell.x].role]
		Practice.MERGE: return merge_yes if merge_dim.visible else act_merge
		Practice.DONE: return go_btn
	return null


func _practice_copy() -> Array:
	if practice_step < Practice.PLACE and not card_open:
		return ["카드 열기를 누르세요", "맵을 살펴본 뒤 카드로 돌아가세요."]
	match practice_step:
		Practice.KEEP: return ["왼쪽 두 번째 카드의 확정을 누르세요", "같은 숫자 두 장이 원페어예요. 확정한 카드는 교체할 수 없어요."]
		Practice.SWAP: return ["5 아래의 교체를 누르세요", "확정하지 않은 카드는 한 번씩 새 카드로 바꿀 수 있어요."]
		Practice.SUMMON: return ["소환하기를 누르세요", "숫자 2가 한 쌍이라 근접 원페어예요. 높은 족보일수록 강해요."]
		Practice.PLACE: return ["금색 빈칸에 근접 유닛을 놓으세요", "근접은 사거리가 짧아요. 길 옆에 놓으면 적을 자동으로 공격해요."]
		Practice.UPGRADE: return ["근접 강화에 %d칩을 쓰세요" % up_cost("근접"), "근접 유닛 전체의 공격력이 %d%% 올라가요. 수는 그대로예요." % roundi(B.UP_DMG * 100)]
		Practice.SELECT: return ["남길 유닛을 누르세요", "강화 완료! 두 근접 유닛 중 하나를 골라 조합해 보세요."]
		Practice.MERGE:
			if merge_dim.visible:
				return ["조합하기를 누르세요", "한 기를 재료로 써요. 선택한 유닛은 자리와 문양을 유지해요."]
			return ["조합 버튼을 누르세요", "족보와 병과, +단계가 같으면 문양이 달라도 조합할 수 있어요."]
		_:
			if practice_replay:
				return ["연습 종료를 누르세요", "원페어 두 기가 +1 한 기로 합쳐졌어요. 메뉴로 돌아가요."]
			return ["실전 시작을 누르세요", "+1 조합 성공! 새 패로 시작해요. 정비 %d초 후 전투가 시작돼요." % int(B.PREP)]


func _draw_practice_hint() -> void:
	if not practice_mode or practice_intro.visible or help.visible or menu_dim.visible or setting_dim.visible or over.visible:
		return
	var r: Rect2
	if practice_step == Practice.PLACE:
		r = _practice_tile()
	elif practice_step == Practice.SELECT:
		var tile := _cell_rect(practice_cell.x, practice_cell.y)
		var origin := field.position + (_off() - cam * cam_s).round()
		r = Rect2(origin + tile.position * cam_s, tile.size * cam_s)
	else:
		r = _practice_target().get_global_rect()
	if not r.has_area():
		return
	var layer := practice_hint
	var pulse_t := (1.0 + sin(clock * TAU)) * 0.5
	var gold := Table.GOLD.lerp(Color("fff0a4"), pulse_t)
	# 강조 영역만 밝게 남긴다. 조합 확인창은 소모할 유닛을 읽을 수 있게 유지한다.
	var focus := r
	if practice_step == Practice.PLACE:
		var ally := _cell_rect(PRACTICE_ALLY.x, PRACTICE_ALLY.y)
		var origin := field.position + (_off() - cam * cam_s).round()
		var buddy := Rect2(origin + ally.position * cam_s, ally.size * cam_s)
		if absf(buddy.end.x - r.position.x) <= 2 * S * cam_s + 1 and is_equal_approx(buddy.position.y, r.position.y):
			focus = r.merge(buddy)
	if practice_step <= Practice.SWAP and card_open:
		focus = card_boxes[0].get_global_rect().merge(card_boxes[1].get_global_rect())
		focus = focus.merge(r)
	var cut := focus.grow(3).intersection(Rect2(Vector2.ZERO, layer.size))
	if not merge_dim.visible:
		var shade := Color(0.03, 0.02, 0.06, 0.42)
		layer.draw_rect(Rect2(0, 0, layer.size.x, cut.position.y), shade)
		layer.draw_rect(Rect2(0, cut.end.y, layer.size.x, layer.size.y - cut.end.y), shade)
		layer.draw_rect(Rect2(0, cut.position.y, cut.position.x, cut.size.y), shade)
		layer.draw_rect(Rect2(cut.end.x, cut.position.y, layer.size.x - cut.end.x, cut.size.y), shade)
	var copy := _practice_copy()
	layer.draw_rect(Rect2(12, 123, 696, 90), Table.DARK)
	layer.draw_rect(Rect2(14, 125, 692, 86), Table.GOLD, false, 3)
	layer.draw_rect(Rect2(23, 132, 150, 37), Table.GOLD)
	layer.draw_string(font, Vector2(23, 159), PRACTICE_STEPS[practice_step], HORIZONTAL_ALIGNMENT_CENTER, 150, 24, Table.DARK)
	layer.draw_string(font, Vector2(178, 162), copy[0], HORIZONTAL_ALIGNMENT_CENTER, 518, 29, Color.WHITE)
	layer.draw_string(font, Vector2(22, 198), copy[1], HORIZONTAL_ALIGNMENT_CENTER, 676, 22, Table.PAPER)
	layer.draw_rect(r.grow(3), Table.DARK, false, 9)
	layer.draw_rect(r.grow(3), gold, false, 5)
	# 첫 카드는 숫자와 병과를 가리지 않도록 아래에서 가리킨다.
	var gap := 13 + roundf(9 * pulse_t)
	var tip := Vector2(r.get_center().x, r.position.y - gap)
	var angle := 0.0
	if (practice_step == Practice.SWAP and card_open) or (practice_step == Practice.SELECT and r.position.y < 278):
		tip.y = r.end.y + gap
		angle = PI
	elif merge_dim.visible:
		tip = Vector2(r.position.x - gap, r.get_center().y)
		angle = -PI / 2
	layer.draw_set_transform(tip.round(), angle)
	for pad in [3, 0]:
		var ink := Table.DARK if pad else gold
		layer.draw_rect(Rect2(Vector2(-7, -41), Vector2(14,23)).grow(pad), ink)
		for i in 5:
			var half := (5 - i) * 4
			layer.draw_rect(Rect2(Vector2(-half, -23 + i * 5), Vector2(half * 2, 5)).grow(pad), ink)


func _finish_practice() -> void:
	if not practice_mode or practice_step != Practice.DONE:
		return
	practice_mode = false
	SaveData.data.tutorial_done = true
	SaveData.save()
	if practice_replay:
		Game.goto_menu()
		return
	autosave = true
	new_game()


# ================= 판 진행 =================

func new_game() -> void:
	practice_step = Practice.KEEP
	practice_cell = NONE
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
	if practice_mode:
		# 카드 창을 열기 전부터 한 기가 있다. 배치음이나 소환 연출은 재생하지 않는다.
		grid[PRACTICE_ALLY.y][PRACTICE_ALLY.x] = _unit_of(PRACTICE_PAIR, true)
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
	prep_cut = 0.0
	card_st = ["open", "open", "open", "open", "open"]
	if practice_mode:
		# 첫 2만 확정해 두고 두 번째 2는 직접 지키게 한다.
		card_st[0] = "kept"
		hand = [{"v":2,"s":"♠"},{"v":2,"s":"♥"},{"v":5,"s":"♦"},{"v":9,"s":"♣"},{"v":13,"s":"♠"}]
		deck = [{"v":3,"s":"♥"},{"v":6,"s":"♦"},{"v":10,"s":"♣"},{"v":12,"s":"♠"},{"v":14,"s":"♥"}]
	else:
		deck = Poker.make_deck()
		hand = deck.slice(0, B.HAND_SIZE)
		deck = deck.slice(B.HAND_SIZE)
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
	if not autosave or phase != "prep":  # 전투 중 조합은 저장하지 않는다 (이어하기로 같은 라운드 칩을 또 받지 않게)
		return
	SaveData.save_run({"round": round_no, "chips": chips, "wall": wall, "stacks": Array(stack_heights), "lv": lv, "grid": grid,
		"deck": deck, "hand": hand, "card_st": card_st, "pending": pending, "summoned": summoned})


static func _card_of(d) -> Dictionary:
	return {"v": int(d.v), "s": str(d.s)}  # JSON 은 숫자를 실수로 읽어 와서 다시 정수로


static func _unit_of(d, with_cd: bool) -> Dictionary:
	var u := {"suit": str(d.suit), "rank": int(d.rank), "role": str(d.role)}
	if d.has("plus"):
		u["plus"] = clampi(int(d.plus), 0, B.MERGE_MAX)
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
	if practice_mode and not ((practice_step == Practice.KEEP and i == 1 and not swap)
			or (practice_step == Practice.SWAP and i == 2 and swap)):
		return
	if swap:
		hand[i] = deck.pop_front()
		card_st[i] = "swapped"
		if practice_mode and practice_step == Practice.SWAP:
			practice_step = Practice.SUMMON
		_pop(card_boxes[i])
		Sfx.play("swap")
	else:
		card_st[i] = "kept"
		if practice_mode:
			practice_step = Practice.SWAP
		Sfx.play("card")
	render()


func swap_all() -> void:
	if practice_mode or phase != "prep" or summoned:
		return
	for i in B.HAND_SIZE:
		if card_st[i] == "open":
			hand[i] = deck.pop_front()
			card_st[i] = "swapped"
			_pop(card_boxes[i])
	Sfx.play("swap")
	render()


func summon() -> void:
	if phase != "prep" or summoned or (practice_mode and practice_step != Practice.SUMMON):
		return
	var ev := Poker.eval_hand(hand)
	summoned = true
	card_st = card_st.map(func(s): return "kept" if s == "open" else s)
	if not practice_mode:
		SaveData.stat_add("r%d" % ev[0])
		pending.append(Poker.make_unit(hand, ev[0], ev[1]))
	else:
		# 동점 문양 무작위 선택은 실전에서만 사용한다.
		pending.append(PRACTICE_PAIR.duplicate())
		practice_step = Practice.PLACE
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
	if practice_mode:
		_finish_practice()
		return
	if phase != "prep":
		return
	SaveData.stat_add("prep_given", B.PREP)  # 정비 시간: 준 시간 / 쓴 시간 (일찍 시작하면 남은 만큼 안 씀)
	SaveData.stat_add("prep_used", B.PREP - prep_cut - maxf(timer, 0.0))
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
	return {"suit": u.suit, "rank": u.rank, "role": u.role, "plus": u.get("plus", 0), "cd": 0.0, "atk_t": 0.0}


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
		# 숙적 수와 무관하게 일반 적의 등장 순번만으로 외형을 정한다.
		spawn_q.append({"t": 1.0 + i * gap, "boss": false, "suit": "", "o": spawn_q.size(),
			"style": i % COMPANY_STYLES})
	spawn_q.sort_custom(func(a, b): return a.t < b.t or (a.t == b.t and a.o < b.o))


func _spawn(q: Dictionary) -> void:
	var hp: float = enemy_hp(round_no) * (B.BOSS_X[round_no] if q.boss else 1.0)
	var off := -B.ENEMY_OFF + randf() * (2.0 * B.ENEMY_OFF)  # 길 안에서의 좌우 자리 (곡선 중심 기준)
	enemies.append({"x": path_x(B.SPAWN_Y) + off, "off": off, "lane": -1, "y": B.SPAWN_Y, "hp": hp, "max": hp,
		"boss": q.boss, "suit": q.suit, "hit": 0.0, "shard": 0.0, "arm": enemy_armor(round_no, q.boss),
		"style": q.get("style", 0),
		"spd": B.BOSS_SPD if q.boss else B.ENEMY_SPD + randf() * B.ENEMY_SPD_RAND,
		"atk": B.BOSS_ATK if q.boss else B.ENEMY_ATK})


func sell_selected() -> void:
	if practice_mode or phase == "over" or sel_u == NONE:
		return
	var u = grid[sel_u.y][sel_u.x]
	if u == null:
		return
	chips += B.SELL[u.rank]
	grid[sel_u.y][sel_u.x] = null
	sel_u = NONE
	render()


## 조합은 정비·전투 중에 배치된 유닛끼리만 한다 (결정 91). 문양은 달라도 되고 (결정 89) 선택한 유닛의 문양/자리를 유지.
## 재료는 문양이 같은 유닛부터 쓴다 — 숙적 상성에 쓸 다른 문양을 먼저 없애지 않게
func _merge_materials(c: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var others: Array[Vector2i] = []
	if phase == "over" or c == NONE:
		return result
	var u = grid[c.y][c.x]
	if u == null or u.get("plus", 0) >= B.MERGE_MAX:
		return result
	for y in B.ROWS:
		for x in B.COLS:
			var other = grid[y][x]
			if Vector2i(x,y) != c and other != null and other.rank == u.rank and other.role == u.role:
				if other.get("plus", 0) != u.get("plus", 0):
					continue
				if other.suit == u.suit:
					result.append(Vector2i(x,y))
				else:
					others.append(Vector2i(x,y))
	result.append_array(others)
	return result.slice(0, B.MERGE_COUNT - 1)


func _request_merge() -> void:
	var mats := _merge_materials(sel_u)
	if mats.size() != B.MERGE_COUNT - 1:
		return
	var u = grid[sel_u.y][sel_u.x]
	var level: int = u.get("plus", 0)
	var before: float = B.POWER[u.rank] * B.MERGE_POWER[level]
	var after: float = B.POWER[u.rank] * B.MERGE_POWER[level + 1]
	merge_note.text = "%s %s %s +%d  2기 → +%d  1기
재료: %s %d행 %d칸 · 문양 %s 유지
기본 공격력 합: %s → %s" % [
		u.suit, B.RANKS[u.rank], u.role, level, level + 1,
		grid[mats[0].y][mats[0].x].suit, mats[0].y + 1, mats[0].x + 1, u.suit, str(before * B.MERGE_COUNT), str(after)]
	merge_dim.show()


func _confirm_merge() -> void:
	merge_dim.hide()
	var mats := _merge_materials(sel_u)
	if mats.size() != B.MERGE_COUNT - 1 or (practice_mode and practice_step != Practice.MERGE):
		return
	var u = grid[sel_u.y][sel_u.x]
	for c in mats:
		grid[c.y][c.x] = null
	u["plus"] = u.get("plus", 0) + 1
	if phase == "prep":  # 전투 중에는 공격 대기 시간을 그대로 둔다 (조합으로 한 번 더 때리지 않게)
		u.cd = 0.0
		u.atk_t = 0.0
	spark[sel_u] = BASE_SPARK_SEC
	Sfx.play("big")
	show_toast(B.RANKS[u.rank] + " 조합 완료", u.rank)
	if practice_mode:
		practice_step = Practice.DONE
	else:
		_autosave()
	render()


func up_cost(role: String) -> int:
	return B.UP_COST + B.UP_COST_STEP * lv[role]


func upgrade(role: String) -> void:
	if practice_mode and (practice_step != Practice.UPGRADE or grid[practice_cell.y][practice_cell.x].role != role):
		return
	var c := up_cost(role)
	if chips < c:
		return
	chips -= c
	if not practice_mode:
		SaveData.stat_add("ups")
	lv[role] += 1
	if practice_mode:
		sel_u = NONE
		practice_step = Practice.SELECT
		cam = _cell_rect(practice_cell.x, practice_cell.y).get_center() - VIEW / (2 * cam_s)
		_clamp_cam()
	render()


## c = 그 유닛이 선 칸 (NONE 이면 아직 안 놓인 대기 유닛). 특수 칸 보너스를 여기 한 곳에서만 더한다
## — 사거리 원 그림·공격 판정·판매 바 숫자가 늘 같은 값을 쓰게 하려고
func unit_stat(u: Dictionary, c := NONE) -> Dictionary:
	var m: Dictionary = B.ROLE_MOD[u.role]
	var dmg: float = B.POWER[u.rank] * m.dm * B.MERGE_POWER[u.get("plus", 0)]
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
	if practice_mode and practice_step == Practice.SELECT:
		if c == practice_cell or c == PRACTICE_ALLY:
			sel_u = c
			practice_step = Practice.MERGE
			render()
		return
	if practice_mode and practice_step != Practice.PLACE:
		return
	# 길이나 기존 유닛을 눌러도 대기 유닛 선택을 유지한다.
	if practice_mode and (c == null or grid[c.y][c.x] != null):
		return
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
			pending[sel_p] = _unit_of(cell, false)
		else:  # 배치된 유닛을 누르면 그 유닛을 고른다 (다시 눌러 옮기기)
			sel_u = c
			sel_p = -1
			sel_p_pick = false
		render()
		return
	if sel_p >= 0 and sel_p < pending.size():
		grid[c.y][c.x] = _placed(pending[sel_p], c)
		pending.remove_at(sel_p)
		if not practice_mode and phase == "prep" and summoned and pending.is_empty() and timer > B.PLACED_PREP:
			prep_cut = timer - B.PLACED_PREP
			timer = B.PLACED_PREP
			show_toast("전투까지 %d초" % int(timer), 0)
		sel_p = 0 if pending else -1
		sel_p_pick = false
		if practice_mode:
			practice_cell = c
			practice_step = Practice.UPGRADE
			sel_u = c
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
	if merge_dim.visible:  # 조합 확인 중에는 정비 시간도 전투도 멈춘다
		return
	if phase == "prep":  # 정비 시간은 배속과 무관
		if practice_mode:  # 연습판에서는 정비 시간이 흐르지 않는다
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
	if not paused:  # 일시정지: 시간이 멈추고, 조작은 pause_dim 이 막는다 (결정 93)
		merge_clock = fmod(merge_clock + dt, MERGE_FX[0] * MERGE_FX[1])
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
		timer_lbl.text = "연습" if practice_mode else "%d초" % sec
		timer_lbl.add_theme_color_override("font_color", Color("f59a8a") if sec <= 5 else FieldGuide.GOLD)
		go_btn.text = (("연습 종료" if practice_replay else "실전 시작") if practice_step == Practice.DONE else "연습 중") if practice_mode else "시작  ·  %d초" % sec
	elif phase == "wave":
		go_btn.text = "웨이브 중"
		if _hud_signature() != _hud_key:  # 칩·칩벽이 그대로면 글자·색을 매 프레임 다시 쓰지 않는다
			refresh_hud()
	card_btn.modulate = Color.WHITE.lerp(Color(1.6, 1.3, 1.3), (sin(clock * TAU) + 1) / 2) if pulse else Color.WHITE
	if practice_mode:
		practice_hint.queue_redraw()
	field.queue_redraw()


# ================= 카메라 (줌·이동) =================

func _off() -> Vector2:
	return Vector2(maxf(0, (VIEW.x - B.WORLD_W * cam_s) / 2), maxf(0, (VIEW.y - B.WORLD_H * cam_s) / 2))


func _clamp_cam() -> void:
	cam.x = 0.0 if B.WORLD_W * cam_s <= VIEW.x else clampf(cam.x, 0, B.WORLD_W - VIEW.x / cam_s)
	var bar: float = PANEL_Y - act_bar.position.y if act_bar and act_bar.visible else 0.0  # 선택 바에 가린 만큼 더 내려갈 수 있게
	cam.y = clampf(cam.y, 0, maxf(0.0, B.WORLD_H - (VIEW.y - bar) / cam_s))


func _to_world(sp: Vector2) -> Vector2:
	return (sp - _off()) / cam_s + cam


## 줌은 정해진 단계로만 (도트가 고르게 보이도록). sp 화면 위치의 전장 지점을 고정한 채 단계 이동
func _zoom_step(sp: Vector2, delta: int) -> void:
	if practice_mode and practice_step == Practice.SELECT:
		return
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
		if drag.moved and not (practice_mode and practice_step == Practice.SELECT):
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
	Meadow.edge_stones(src)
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
	if _meadow == null:
		_meadow = Meadow.bake(_tex("map_all_floor"))
	f.draw_texture_rect(_meadow, Rect2(0, B.TOP, B.WORLD_W, 510 * S), false)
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
			# 최대 강화 효과는 유닛 뒤에 그려 문양과 등급 장식을 가리지 않는다.
			var maxed: bool = u.get("plus", 0) == B.MERGE_MAX
			var merge_frame := 0
			if maxed:
				# 인접한 칸의 빛이 동시에 깜빡이지 않도록 시작 프레임을 분산한다.
				merge_frame = (_anim(merge_clock, MERGE_FX) + x * 7 + y * 11) % int(MERGE_FX[0])
				_spr("fx_all_merge_aura", o + Vector2(1, -4), 28, 35, merge_frame)
			_spr("fx_all_rank_base", o + Vector2(1, 21), 28, 8, u.rank)
			if maxed:
				_spr("fx_all_merge_ring", o + Vector2(-2, 21), 34, 9, merge_frame)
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
			var style: int = e.style
			var step_frame := _anim(clock + style * 0.07, COMPANY_WALK)
			_spr_mid("enemy_all_company_walk", mid, sz, sz, style * COMPANY_WALK[0] + step_frame, mod)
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
	round_lbl.add_theme_font_size_override("font_size", 25 if boss.is_empty() else 19)
	round_lbl.text = "%d단계  R%d · %s" % [stage_of(round_no), round_no, face]
	if not boss.is_empty():
		round_lbl.text += "\n" + boss
	round_lbl.add_theme_color_override("font_color", UI.TEXT if boss.is_empty() else Color("ffe08a"))
	chip_lbl.text = "%d" % chips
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
		var cost := up_cost(s)
		var info: Array = upgrade_info[s]
		info[0].text = "%s  Lv%d" % [s, lv[s]]
		info[1].text = "%d기" % cnt[s]
		info[2].text = "%d칩" % cost
		info[2].add_theme_color_override("font_color", FieldGuide.GOLD if chips >= cost else Color("f59a8a"))
		up_btns[s].disabled = chips < cost

func render() -> void:
	refresh_hud()
	var prep := phase == "prep"
	var ev := Poker.eval_hand(hand)
	var r: int = ev[0]
	hand_lbl.text = B.RANKS[r]
	var role := Poker.role_of(Poker.key_value(hand, r, ev[1]))
	summon_preview.text = "%s 소환   ·   기본 공격력 %d" % [role, B.POWER[r]]
	card_win.visible = prep and card_open and not summoned
	cw_title.text = "%d 라운드" % round_no
	card_btn.disabled = not prep or summoned
	pulse = prep and not summoned and not card_open
	card_btn.text = "소환 완료" if summoned else "맵 보기" if card_open else "카드 열기 · %s" % B.RANKS[r]
	if not prep:
		card_btn.text = "족보·확률"
		card_btn.disabled = false
	for i in B.HAND_SIZE:
		var c: Dictionary = hand[i]
		var st: String = card_st[i]
		var open := st == "open" and prep and not summoned
		var top: Button = top_btns[i]
		var bot: Button = bot_btns[i]
		top.text = "확정" if open else ("교체됨" if st == "swapped" else "확정됨")
		top.disabled = not open
		bot.disabled = not open
		bot.modulate.a = 1.0 if open else 0.0
		top.add_theme_color_override("font_disabled_color", Color("8fb3f0") if st == "swapped" else Color("7fe0c9"))
		var labels: Array = card_lbls[i]
		labels[0].texture = table.mark(Poker.face(c.v))
		labels[1].texture = table.mark(c.s)
		for glyph in [labels[0], labels[1]]:
			glyph.modulate = FieldGuide.SUIT_INK[c.s]
		labels[2].text = Poker.role_of(c.v)
		var scoring: bool = i in ev[1]
		labels[3].add_theme_stylebox_override("panel", table.frame(
			Table.PAPER if scoring else Color("dcd8c9"),
			Table.GOLD if scoring else Color("94877a"), Vector2.ZERO, true))
	all_btn.text = "남은 %d장 교체" % card_st.count("open") if card_st.has("open") else "교체 완료"
	all_btn.disabled = not prep or summoned or not card_st.has("open")
	sum_btn.disabled = not prep or summoned
	go_btn.disabled = not prep
	for n in tray.get_children():
		n.queue_free()
	tray_scroll.visible = not pending.is_empty()
	if tray_scroll.visible:
		tray.add_child(UI.label("대기", 24))
	sel_lbl.visible = pending.is_empty()
	for i in pending.size():
		var u: Dictionary = pending[i]
		var b := UI.button("", func(): sel_p = i; sel_p_pick = true; sel_u = NONE; render(), Color.TRANSPARENT, Color.WHITE,
			Vector2(16, 16) * S, 14)
		b.icon = UI.tex3("ui_%s_%s%s_mini" % [B.SUIT_EN[u.suit], B.ROLE_EN[u.role], _tier(u.rank)])
		b.expand_icon = false
		var rim := Color.WHITE if i == sel_p else Color.TRANSPARENT
		if u.get("plus", 0) == B.MERGE_MAX:
			rim = Table.GOLD
		var sb := _flat(B.RANK_COL[u.rank], 0, rim, 3, 0)
		for k in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(k, sb)
		tray.add_child(b)
	var su = grid[sel_u.y][sel_u.x] if sel_u != NONE else null
	if su == null and sel_p >= 0 and sel_p < pending.size():
		_fill_act(pending[sel_p], false)  # 대기 줄에서 고른 유닛도 같은 묶음으로 보여 준다
	else:
		_fill_act(su, true)
	if prep and not summoned:
		sel_lbl.text = "교체 가능  ·  %d장" % card_st.count("open") if card_st.has("open") else "교체 완료  ·  소환하기를 누르세요"
	elif not prep:
		sel_lbl.text = "웨이브 중 · 이동·판매·조합 가능"
	else:
		sel_lbl.text = "유닛 선택: 이동·판매·조합"
	_refresh_practice()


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
		_clamp_cam()
		return
	var st := unit_stat(u, sel_u if placed else NONE)  # 놓인 유닛은 특수 칸 보너스까지 보여 준다
	var rc: Color = B.RANK_COL[u.rank]
	# 초상화: idle 시트(24×24 2프레임)의 첫 프레임만 ×3 = 72×72
	act_face.texture = UI.icon3("unit_%s_%s%s_idle" % [B.SUIT_EN[u.suit], B.ROLE_EN[u.role], _tier(u.rank)], 0, 24)
	act_mark.texture = UI.tex3("rankmark_all_%s" % B.TAG[u.rank].to_lower())
	var level: int = u.get("plus", 0)
	var pb := UI.box(rc.darkened(0.6), 0, Table.GOLD if level == B.MERGE_MAX else rc, 3)  # 등급색 테두리로 등급이 보이게
	pb.set_content_margin_all(4)
	act_pic.add_theme_stylebox_override("panel", pb)
	var l2 := "공격 %d · 간격 %.2f초" % [roundi(st.dmg * mult(u, "")), st.iv]
	if st.aoe:
		l2 += " · 범위 %.1f칸" % (st.aoe / B.CELL)
	act_txt.text = "\n".join([
		"[b][color=#%s]%s %s[/color][/b]의 [b][color=#%s]%s[/color][/b] · [color=#%s]%s[/color]" % [
			B.SUIT_COL[u.suit].to_html(false), u.suit, B.KING[u.suit],
			B.ROLE_COL[u.role].to_html(false), u.role, rc.to_html(false), B.RANKS[u.rank] + (" +%d" % level if level else "")],
		l2,
		"사거리 %.1f칸 · %s 적에게 ×%.1f배 · 판매 +%d칩" % [
			st.rng / B.CELL, u.suit, B.RIVAL_X, B.SELL[u.rank]]])
	act_sell.text = "판매 +%d칩" % B.SELL[u.rank]
	act_btns.visible = placed
	act_bar.size.y = ACT_H if placed else ACT_H - 60.0  # 대기 유닛은 버튼이 없으니 낮게 (맨 아래 줄을 가리지 않게)
	act_bar.position.y = PANEL_Y - 2 - act_bar.size.y
	act_sell.disabled = practice_mode
	act_btns.get_child(2).disabled = practice_mode
	act_merge.visible = placed
	var count := _merge_materials(sel_u).size() if placed else 0
	act_merge.disabled = not placed or count != B.MERGE_COUNT - 1 or (practice_mode and practice_step != Practice.MERGE)
	act_merge.text = "조합 %d/%d" % [count + 1, B.MERGE_COUNT] if level < B.MERGE_MAX else "최대 +3"
	if placed and count == 0 and level < B.MERGE_MAX and _has_other_level(u):
		act_merge.text = "단계가 달라요"  # 전장에는 +단계가 안 보여서, 같아 보이는데 안 되는 이유를 알려 준다


## 족보·병과는 같은데 조합 단계만 다른 유닛이 전장에 있는가
func _has_other_level(u: Dictionary) -> bool:
	for row in grid:
		for other in row:
			if other != null and other.rank == u.rank and other.role == u.role and other.get("plus", 0) != u.get("plus", 0):
				return true
	return false


func _sync_top_buttons() -> void:
	speed_btn.text = "%d배속" % speed
	UI.paint(speed_btn, FieldGuide.FELT if speed > 1 else FieldGuide.INK, Color("7fe0c9") if speed > 1 else FieldGuide.PAPER, 8, FieldGuide.LINE)
	table.button(speed_btn, Color("205741") if speed > 1 else Table.WOOD)
	pause_btn.text = "▶" if paused else "⏸"
	UI.paint(pause_btn, Color("7e1f12") if paused else FieldGuide.INK, FieldGuide.PAPER, 8, FieldGuide.LINE)
	table.button(pause_btn, Color("972f1d") if paused else Table.WOOD)
	pause_dim.visible = paused and not menu_dim.visible
	practice_hint.modulate.a = 0.0 if pause_dim.visible else 1.0
	for i in [5, 6]:  # 설정·배속 (족보와 ▶ 만 남긴다)
		(pause_btn.get_parent().get_child(i) as Button).disabled = pause_dim.visible
	if paused:  # 누르고 있던 손가락이 멈춘 뒤 배치로 이어지지 않게
		ptrs.clear()
		drag = null
		pinch = null


# ================= 버튼 =================

func _toggle_cards() -> void:
	if phase == "wave":
		help.open_for(Poker.eval_hand(hand)[0])
	elif phase == "prep" and not summoned:
		card_open = not card_open
		render()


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
	menu_dim.show()
	_sync_top_buttons()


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


## 카드의 숫자와 문양, 병과를 한 줄씩 표시한다.
func _card_face() -> Control:
	var face := Panel.new()
	face.custom_minimum_size = Vector2(120, 180)
	var num := TextureRect.new()
	var suit := TextureRect.new()
	for glyph in [num, suit]:
		glyph.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		glyph.texture_filter = TEXTURE_FILTER_NEAREST
		glyph.mouse_filter = MOUSE_FILTER_IGNORE
	num.position.y = 15
	num.size = Vector2(120, 42)
	suit.position.y = 57
	suit.size = Vector2(120, 72)
	var role := UI.label("", 25, FieldGuide.INK)
	role.position = Vector2(0, 123)
	role.size = Vector2(120, 47)
	for item in [num, suit, role]:
		face.add_child(item)
	card_boxes.append(face)
	card_lbls.append([num, suit, role, face])
	return face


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
	strip.color = Color("1d161b")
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


func _build_draw_window() -> void:
	card_win = PanelContainer.new()
	card_win.add_theme_stylebox_override("panel", table.frame(Color("292027"), Table.BRASS, Vector2(20, 18)))
	_place(card_win, Vector2(12, 218), Vector2(696, 0))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	card_win.add_child(body)

	var header := _hbox(12)
	cw_title = _left("", 32, FieldGuide.PAPER)
	cw_title.add_theme_font_override("font", preload("res://fonts/FourKingsPixel.ttf"))
	cw_title.size_flags_horizontal = SIZE_EXPAND_FILL
	timer_lbl = UI.label("", 30, FieldGuide.GOLD)
	timer_lbl.custom_minimum_size.x = 104
	header.add_child(cw_title)
	header.add_child(timer_lbl)
	var map_button := UI.button("맵 보기", func(): card_open = false; render(),
		FieldGuide.INK, FieldGuide.SILVER, Vector2(144, 72), 26, 8, FieldGuide.LINE)
	header.add_child(map_button)
	body.add_child(header)

	var info := PanelContainer.new()
	info.add_theme_stylebox_override("panel", table.frame(Color("15352c"), Color("49745b"), Vector2(20, 14)))
	var summary := VBoxContainer.new()
	summary.add_theme_constant_override("separation", 5)
	var row := _hbox(8)
	hand_lbl = _left("", 36, FieldGuide.GOLD)
	hand_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(hand_lbl)
	row.add_child(UI.button("족보·확률", func(): help.open_for(Poker.eval_hand(hand)[0]),
		FieldGuide.FELT, FieldGuide.PAPER, Vector2(150, 64), 25, 8))
	summary.add_child(row)
	summon_preview = _left("", 27, FieldGuide.SILVER)
	summary.add_child(summon_preview)
	info.add_child(summary)
	body.add_child(info)

	var cards := _hbox(12)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in B.HAND_SIZE:
		var slot := VBoxContainer.new()
		slot.add_theme_constant_override("separation", 10)
		var top := UI.button("확정", card_act.bind(i, false), Color("1c6b45"),
			FieldGuide.PAPER, Vector2(120, 76), 27, 8)
		top.add_theme_stylebox_override("disabled", UI.box(FieldGuide.NIGHT, 8))
		var bot := UI.button("교체", card_act.bind(i, true), Color("1b3566"),
			FieldGuide.PAPER, Vector2(120, 76), 27, 8, Color("5a8ad6"))
		slot.add_child(top)
		slot.add_child(_card_face())
		slot.add_child(bot)
		top_btns.append(top)
		bot_btns.append(bot)
		cards.add_child(slot)
	body.add_child(cards)
	body.add_child(UI.label("금색 테두리는 현재 족보에 쓰인 카드예요.", 24, FieldGuide.SILVER))

	var actions := _hbox(14)
	all_btn = UI.button("", swap_all, FieldGuide.INK, FieldGuide.PAPER, Vector2(0, 92), 28, 9, FieldGuide.LINE)
	sum_btn = UI.button("소환하기", summon, Color("7e1f12"), FieldGuide.PAPER, Vector2(0, 92), 32, 9, FieldGuide.GOLD)
	for button in [all_btn, sum_btn]:
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		actions.add_child(button)
	body.add_child(actions)
	table.dress(card_win)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = UI.BG
	_place(bg, Vector2.ZERO, Vector2(720, 1280))
	# ---- 상단 HUD ----
	var hud_bg := ColorRect.new()
	hud_bg.color = Color("38241f")
	_place(hud_bg, Vector2.ZERO, Vector2(720, HUD_H))
	var trim := ColorRect.new()
	trim.color = Color("8a6510")
	_place(trim, Vector2(0, HUD_H - S), Vector2(720, S))
	var hud := _hbox(6)
	_place(hud, Vector2(10, 0), Vector2(700, TOP_BAR_H))
	round_lbl = _left("", 25)
	chip_lbl = _left("", 28, FieldGuide.GOLD)
	round_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	hud.add_child(round_lbl)
	hud.add_child(_icon("ui_all_hud", 0, 12))
	chip_lbl.custom_minimum_size.x = 98
	hud.add_child(chip_lbl)
	_build_wall_bar()
	for spec in [["족보", func(): help.open_for(Poker.eval_hand(hand)[0]), 80],
			["⏸", _toggle_pause, 66], ["설정", _open_menu, 80], ["", _toggle_speed, 94]]:
		var b := UI.button(spec[0], spec[1], FieldGuide.INK, FieldGuide.PAPER, Vector2(spec[2], 60), 24, 8, FieldGuide.LINE)
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		hud.add_child(b)
	hud.get_child(5).add_theme_font_override("font", Table.PIXEL)
	table.dress(hud)
	chip_lbl.add_theme_font_override("font", Table.PIXEL)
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
	tray_bg.color = Color("302022")
	_place(tray_bg, Vector2(0, PANEL_Y), Vector2(720, PANEL_H))
	var panel := VBoxContainer.new()
	panel.add_theme_constant_override("separation", 6)
	_place(panel, Vector2(12, PANEL_Y + 3), Vector2(696, 204))
	var zrow := _hbox(8, 52)
	sel_lbl = _left("", 23, FieldGuide.SILVER)
	sel_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	zrow.add_child(sel_lbl)
	tray_scroll = ScrollContainer.new()
	tray_scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	tray_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	tray_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tray = _hbox(8, 48)
	tray_scroll.add_child(tray)
	zrow.add_child(tray_scroll)
	for spec in [["−", -1], ["+", 1]]:
		zrow.add_child(UI.button(spec[0], func(): _zoom_step(VIEW / 2, spec[1]),
			FieldGuide.INK, FieldGuide.PAPER, Vector2(68, 52), 24, 8, FieldGuide.LINE))
	panel.add_child(zrow)
	var ups := _hbox(9, 74)
	for s in B.ROLES:
		var b := UI.button("", upgrade.bind(s), FieldGuide.INK, FieldGuide.PAPER, Vector2(226, 74), 24, 8, FieldGuide.LINE)
		var icon := _icon("ui_all_role12", B.ROLES.find(s), 12)
		icon.position = Vector2(12, 19)
		b.add_child(icon)
		# 아이콘과 독립된 중앙축에 병과와 비용 두 줄을 맞춘다.
		var title := UI.label("", 22, FieldGuide.PAPER)
		b.add_child(title)
		title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		title.offset_right = 0
		title.offset_top = 10
		var details := _hbox(14)
		details.alignment = BoxContainer.ALIGNMENT_CENTER
		details.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(details)
		details.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		details.offset_right = 0
		details.offset_top = 34
		var amount := UI.label("", 21, FieldGuide.SILVER)
		var price := UI.label("", 21, FieldGuide.GOLD)
		details.add_child(amount)
		details.add_child(price)
		upgrade_info[s] = [title, amount, price]
		up_btns[s] = b
		ups.add_child(b)
	panel.add_child(ups)
	var btns := _hbox(12, 66)
	card_btn = UI.button("", _toggle_cards, FieldGuide.INK, FieldGuide.PAPER, Vector2(0, 66), 28, 9, FieldGuide.LINE)
	go_btn = UI.button("", start_wave, Color("1c6b45"), FieldGuide.PAPER, Vector2(0, 66), 29, 9, Color("7fe0c9"))
	for b in [card_btn, go_btn]:
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		btns.add_child(b)
	panel.add_child(btns)
	table.dress(panel)

	_build_draw_window()

	# ---- 선택한 유닛 묶음 (초상화 + 스텟 + 판매) ----
	act_bar = _panel9("sell", Vector2(14, 6))
	_place(act_bar, Vector2(12, PANEL_Y - 2 - ACT_H), Vector2(696, ACT_H))  # 전장 맨 아래에 붙여 패널과 겹치지 않게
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
	act_btns = HBoxContainer.new()
	act_btns.add_theme_constant_override("separation", 8)
	act_btns.size_flags_vertical = SIZE_SHRINK_CENTER
	act_sell = UI.button("", sell_selected, UI.GOLD, Color("222222"), Vector2(216, 54), 22)
	var close := UI.button("닫기", func():
		if not practice_mode:
			sel_u = NONE; render(), Color("3a4258"), Color.WHITE, Vector2(216, 54), 22)
	act_merge = UI.button("", _request_merge, UI.BTN, Color.WHITE, Vector2(216, 54), 22)
	UI.skin(act_merge, "go", Color("efe6cf"), Vector2(8, 2))
	UI.skin(act_sell, "danger", Color("efe6cf"), Vector2(8, 2))
	UI.skin(close, "normal", Color("efe6cf"), Vector2(8, 2))
	act_btns.add_child(act_merge)
	act_btns.add_child(act_sell)
	act_btns.add_child(close)
	for n in [act_pic, act_txt]:
		ab.add_child(n)
	var act_col := VBoxContainer.new()
	act_col.add_child(ab)
	act_col.add_child(act_btns)
	act_bar.add_child(act_col)

	# ---- 일시정지 가림막 (상단 버튼 줄 아래 전부를 덮는다) ----
	pause_dim = ColorRect.new()
	pause_dim.color = Color(0, 0, 0, 0.6)
	pause_dim.visible = false
	_place(pause_dim, Vector2(0, TOP_BAR_H), Vector2(720, 1280 - TOP_BAR_H))
	var pc := VBoxContainer.new()
	pc.alignment = BoxContainer.ALIGNMENT_CENTER
	pc.add_theme_constant_override("separation", 24)
	pc.set_anchors_preset(PRESET_FULL_RECT)
	pause_dim.add_child(pc)
	pc.add_child(UI.label("일시정지", 56))
	for spec in [["계속하기", _toggle_pause, "go"],
			["족보·확률", func(): help.open_for(Poker.eval_hand(hand)[0]), "normal"]]:
		var b := UI.button(spec[0], spec[1], UI.BTN, Color.WHITE, Vector2(300, 76), 30)
		UI.skin(b, spec[2])
		b.size_flags_horizontal = SIZE_SHRINK_CENTER
		pc.add_child(b)

	# ---- 전장 안내 ----
	help = FieldGuide.new()
	_place(help, Vector2.ZERO, Vector2(720, 1280))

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

	# ---- 조합 확인 ----
	m = UI.modal(self, "유닛 조합")
	merge_dim = m[0]
	merge_note = UI.label("", 23, UI.TEXT)
	merge_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m[1].add_child(merge_note)
	merge_yes = UI.button("조합하기", _confirm_merge, UI.BTN, Color.WHITE, Vector2(0, 72), 26)
	var merge_no := UI.button("취소", func(): merge_dim.hide(), UI.BTN, Color.WHITE, Vector2(0, 64), 26)
	UI.skin(merge_yes, "go")
	UI.skin(merge_no)
	m[1].add_child(merge_yes)
	m[1].add_child(merge_no)

	# 화면 위에 그리되 입력은 원래 버튼과 전장이 받는다.
	practice_hint = Control.new()
	_place(practice_hint, Vector2.ZERO, Vector2(720, 1280))
	practice_hint.mouse_filter = MOUSE_FILTER_IGNORE
	practice_hint.draw.connect(_draw_practice_hint)
	practice_hint.hide()

	m = UI.modal(self, "칩벽을 지켜라!")
	practice_intro = m[0]
	for line in ["%d라운드까지 칩벽을 지키면 승리해요.\n적이 벽을 공격해 체력이 0이 되면 패배해요." % B.LAST,
			"매 라운드 카드 5장으로 족보를 만들고\n유닛을 한 기 소환해 길 옆에 배치하세요.",
			"연습 중에는 시간이 흐르지 않아요.\n금색 화살표를 따라 해 보세요."]:
		m[1].add_child(UI.label(line, 25, Table.PAPER))
	var begin := UI.button("카드 5장 받기", practice_intro.hide, UI.BTN, Color.WHITE, Vector2(0, 76), 28)
	UI.skin(begin, "go")
	m[1].add_child(begin)
