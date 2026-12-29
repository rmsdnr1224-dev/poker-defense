class_name Balance
extends RefCounted
## 모든 규칙 수치를 여기 모은다 (= 프로토타입 v4.1 HTML 상수 그대로). 밸런스 조정은 이 파일만 고친다.

# ---------- 카드 / 세계관 ----------
const SUITS := ["♠", "♥", "♣", "♦"]
## 색은 decisions.md 8·9번 (문양 4색 = 카드 글자·유닛·칩벽, 병과 3색)
const SUIT_COL := {"♠": Color("2e5eaa"), "♥": Color("d9412b"), "♣": Color("16a085"), "♦": Color("e8b030")}
const KING := {"♠": "다윗", "♥": "샤를마뉴", "♣": "알렉산더", "♦": "카이사르"}
const RIVAL := {"♠": "골리앗", "♥": "비두킨트", "♣": "다리우스 3세", "♦": "베르킨게토릭스"}
## 숙적 칭호 (결정 7: '악당'이 아니라 '위대한 숙적'). 등장 리본 둘째 줄
const RIVAL_TITLE := {"♠": "가드의 거인", "♥": "작센의 늑대", "♣": "왕 중의 왕", "♦": "갈리아의 왕"}
const RIVAL_X := 1.3  # 숙적 상성: 숙적은 자기 상대 왕의 군대(같은 문양)에게 1.3배 피해

## 에셋 파일 이름용 영문 (docs/art/style-guide-v2.md 7-1 이름 규칙)
const SUIT_EN := {"♠": "spade", "♥": "heart", "♣": "club", "♦": "diamond"}
const SUIT_I := {"♠": 0, "♥": 1, "♣": 2, "♦": 3}  # 문양 아이콘 시트 프레임 순서
const BOSS_EN := {"♠": "goliath", "♥": "widukind", "♣": "darius", "♦": "vercingetorix"}

# ---------- 병과 ----------
const ROLES := ["근접", "원거리", "마법"]
const ROLE_EN := {"근접": "melee", "원거리": "ranged", "마법": "magic"}
const ROLE_COL := {"근접": Color("a7b1c2"), "원거리": Color("efe6cf"), "마법": Color("9b5de5")}
const MELEE_MAX := 8  # 2~8 근접
const RANGED_MAX := 12  # 9~Q 원거리 / K~A 마법
## 공격력 배율 dm, 공격 간격 iv(초), 사거리 rng(px), 범위 aoe(px, 마법만)
## 사거리 기준(결정 74): 자동 배치가 병과별로 길에서 0·1·2칸 떨어진 자리를 쓰고, 그 자리에서
## 길 반대쪽 적(좌우 흔들림 ±50 포함)까지 거리가 측정값 185 / 275 / 392px이다 (굽은 길 곡선 기준).
## 그래서 190 / 280 / 400 = 각 병과가 '자기 자리의 길'만 덮는 하한. 더 줄이면 유닛이 길에 닿지 않는다
## (실측: 170/240/320 으로 줄였더니 봇이 라운드 1에서 전멸했다)
## 하한만 쓰니 여유가 5~8px뿐이어서 라운드 40~52 를 못 버텼다 → 215 / 305 / 420 (결정 77).
## 흔들림 ±20 기준 필요 사거리 155/245/362 대비 여유 약 60px, 결정 72 시절 200/330/430보다는 좁다
const ROLE_MOD := {
	"근접": {"dm": 1.6, "iv": 0.8, "rng": 215.0, "aoe": 0.0},
	"원거리": {"dm": 1.1, "iv": 0.8, "rng": 305.0, "aoe": 0.0},
	"마법": {"dm": 1.0, "iv": 1.6, "rng": 420.0, "aoe": 75.0},
}
const RNG_PER_RANK := 10.0  # 패 한 등급당 사거리 +10px (노페어 +0 ~ 로열 +90 = +1칸)

# ---------- 족보 ----------
const RANKS := ["노페어", "원페어", "투페어", "트리플", "스트레이트", "플러시", "풀하우스", "포카드", "스트레이트 플러시", "로열 스트레이트 플러시"]
const TAG := ["HC", "1P", "2P", "3K", "ST", "FL", "FH", "4K", "SF", "RSF"]
## 패 등급별 기본 공격력과 판매가 — 높은 패일수록 무조건 강함 (등급 역전 없음)
const POWER := [8, 13, 20, 30, 80, 100, 120, 300, 800, 2000]
const SELL := [3, 8, 15, 25, 40, 45, 50, 90, 200, 500]
## 유닛 크기는 모두 같고, 패 등급은 받침·테두리·반짝임으로 구분 (decisions 12번, docs/art/style-guide-v2.md 3-4절)
## 받침 색 (노페어 → 로열). 팔레트 docs/art/poker-defense.gpl: 31 05 39 08 23 40 41 42 43 10
const RANK_COL := [Color("4a3322"), Color("6b7385"), Color("b87333"), Color("d3d8e0"), Color("ffe08a"),
	Color("6fe3f2"), Color("f27bc0"), Color("ffffff"), Color("2a1840"), Color("fff8e7")]
const PLATE_LINE := Color("1c1f28")  # 받침 타원 1px 외곽선 (팔레트 02)
## 테두리: 0~3 없음 / 4~7 받침색 / 8 두 색 교대 / 9 문양 4색 순환
const EDGE_FROM := 4
const SF_EDGE := [Color("6fe3f2"), Color("f27bc0")]
const SF_EDGE_SEC := 0.5
const RSF_EDGE_SEC := 0.25  # ♠→♥→♣→♦ (SUITS 순서) 한 색씩
## 반짝임 주기(초, 0 = 없음): 스트레이트 4 / 플러시 3 / 풀하우스 2 / 포카드 1.5 / SF 1 / 로열 0.5
const SPARKLE_SEC := [0.0, 0.0, 0.0, 0.0, 4.0, 3.0, 2.0, 1.5, 1.0, 0.5]
const SPARKLE_COL := Color("fff8e7")
const SPARKLE_SHOW := 0.32  # 반짝임 한 번이 보이는 시간 (4프레임 × 80ms)
const BIG_HAND := 3  # 이 등급(트리플) 이상이면 소환 때 화면 번쩍 + 큰 글씨
## 카드 창 확률 표와 족보 창 (카드를 잘 교체했을 때 한 판에 그 패가 나올 대략 확률)
const ODDS := ["14.3%", "46.6%", "23.8%", "8.2%", "2.65%", "2.0%", "2.2%", "0.26%", "0.018%", "0.002%"]
const ODDS_TEXT := ["7판에 1번", "2판에 1번", "4판에 1번", "12판에 1번", "38판에 1번", "50판에 1번", "45판에 1번", "390판에 1번", "5,500판에 1번", "5만 판에 1번"]
const EXAMPLES := ["K♠ 9♥ 7♦ 4♣ 2♥", "8♠ 8♥ K♦ 5♣ 2♠", "8♠ 8♥ 5♦ 5♣ 2♠", "7♠ 7♥ 7♦ K♣ 2♠", "5♠ 6♥ 7♦ 8♣ 9♠", "A♥ J♥ 8♥ 5♥ 2♥", "9♠ 9♥ 9♦ 4♣ 4♠", "Q♠ Q♥ Q♦ Q♣ 3♠", "5♣ 6♣ 7♣ 8♣ 9♣", "10♦ J♦ Q♦ K♦ A♦"]

# ---------- 판 / 라운드 ----------
const LAST := 52  # 52라운드 = 카드 한 벌
const PREP := 30.0  # 정비 시간(초). 배속과 무관하게 실제 시간으로 흐름
const PLACED_PREP := 3.0  # 소환한 유닛을 모두 배치하면 남은 정비 시간을 이만큼으로 줄인다 (결정 92)
const START_CHIPS := 30
const WALL_HP := 100.0
const HAND_SIZE := 5
const MERGE_COUNT := 2
const MERGE_POWER := [1.0, 2.0, 4.5, 10.0]  # 결정 88: 한 단계 위 1기가 아래 단계 2기의 합보다 약하지 않게
const MERGE_MAX := 3
## 13판마다 숙적: 1명 → 2명 동맹 → 3명 동맹 → 4명 최종전
const BOSS := {13: ["♥"], 26: ["♠", "♦"], 39: ["♥", "♣", "♦"], 52: ["♠", "♥", "♣", "♦"]}
## 숙적 체력 = 일반 적 체력 × 배율. 결정 80: 잡몹 체력을 약 2배로 올리고 배율을 낮춰 '보스만 벽'이 되지 않게
## (이전: 13 11 / 26 20 / 39 21 / 52 25 — 봇 60판의 죽음이 전부 숙적 라운드에서만 나왔다)
## 결정 81: 26·39는 낮추고 52만 올림 (4/5/6/7 → 4/4.5/5/11). 60판 39통과 18.3%→28.3%(목표 25~30%),
## 클리어 8.3%→0%, 사망 최다 구간이 숙적 랩에서 27~38 잡몹 구간으로 옮겨감
## 결정 90: 문양 무관 조합(결정 89)으로 쉬워진 만큼 26·39만 올림 (4.5/5 → 8/7). 잡몹 체력을 올리면 강한 덱도 같이 막혀서 숙적만 조정
const BOSS_X := {13: 4.0, 26: 8.0, 39: 7.0, 52: 11.0}

# ---------- 웨이브 ----------
const HP_A := 2.0  # 일반 적 체력 = round(A + B×라운드 + C×라운드²)
const HP_B := 2.0
const HP_C := 2.0
## 결정 80: 적 수·방어력도 라운드마다 오른다 (약한 덱은 보스 전에 잡몹에게 무너지게)
## 적 수 = COUNT_BASE + COUNT_PER_ROUND × 라운드. 웨이브 길이는 WAVE_SEC 로 고정, 수가 늘면 더 촘촘히 나온다
const COUNT_BASE := 40
const COUNT_PER_ROUND := 1.0
const WAVE_SEC := 60.0
## 방어력 = 라운드 × ARMOR_PER_ROUND (숙적은 × BOSS_ARMOR_X). 한 대 피해 = max(공격력 − 방어력, 공격력 × MIN_DMG)
## 고정값 차감이라 약한 패(노페어·원페어)일수록 손해가 크다 → 약한 덱이 잡몹에서부터 밀린다
const ARMOR_PER_ROUND := 0.3
const BOSS_ARMOR_X := 2.0
const MIN_DMG := 0.25
const BOSS_SPAWN_GAP := 2.0  # 숙적은 0초부터 2초 간격, 일반 적은 1초부터 매초
## 적이 길 안에서 좌우로 흔들리는 폭 (결정 75: ±50 → ±20). 좁히면 필요 사거리가 185/275/392 → 155/245/362로
## 내려가 지금 사거리(190/280/400)에 여유 35px가 생기고, 적이 곡선 중심을 따라 흐른다
const ENEMY_OFF := 20.0
const ENEMY_SPD := 44.0  # 일반 적 이동속도 = 44 + 0~8 랜덤 (px/초)
const ENEMY_SPD_RAND := 8.0
const BOSS_SPD := 22.0
## 벽 공격(초당): 잡몹 60마리 동시 공격 120초, 숙적 1명 10초 (벽 100 기준).
const ENEMY_ATK := WALL_HP / (60.0 * 120.0)
const BOSS_ATK := WALL_HP / 10.0

# ---------- 경제 / 업그레이드 ----------
const KILL_CHIP := 1  # 일반 적 처치 = 1 + floor(라운드/8)
const KILL_CHIP_DIV := 8
const BOSS_CHIP := 30  # 숙적 처치 = 30 + 라운드
const CLEAR_CHIP := 10  # 라운드 클리어 = 10 + 라운드
const UP_COST := 25  # 업그레이드 비용 = 25 + 20×레벨
const UP_COST_STEP := 20
const UP_DMG := 0.2  # 레벨당 공격력 +20%

# ---------- 맵 ----------
const CELL := 90.0
const SIDE := 3  # 길 한쪽 칸 수
const COLS := 6
const ROWS := 16
const TOP := 60.0
const WALL_Y := 56.0
const PATH_L := 270.0
const PATH_R := 450.0
const WORLD_W := 720.0
const WORLD_H := TOP + ROWS * CELL + 90.0
const SPAWN_Y := WORLD_H - 30.0
## 길 중심선 제어값 (단위: 칸). 마지막 한 줄과 출현 구간은 직선.
const PATH_BEND := 5.5
const PATH_END := 15.0
const PATH_SWING := 1.2
const PATH_W := 2  # 길 너비(칸)
## 특수 칸 (자리 고정). 높은 지대 = 그 칸 유닛 사거리 +1칸 / 좁은 길목 = 그 칸 유닛 피해 +20%
const HIGH := [Vector2i(4, 1), Vector2i(2, 6), Vector2i(1, 10), Vector2i(3, 13)]
const NARROW := [Vector2i(3, 4), Vector2i(4, 7), Vector2i(1, 12), Vector2i(2, 14)]
const HIGH_RNG := 90.0  # = CELL, 사거리 +1칸
const NARROW_DMG := 0.2  # 피해 +20%
## 줌 단계 (전장 배율). 화면 720×1280 = 논리 240×427 × 3 이므로 배율 k/3 이면 도트 1개 = 화면 k픽셀(정수)
## 넓게(×2, 전장 거의 전체) / 기본(×3) / 확대(×4) / 크게(×5)
const ZOOM_STEPS := [2.0 / 3.0, 1.0, 4.0 / 3.0, 5.0 / 3.0]
const ZOOM_DEFAULT := 1
const PINCH_STEP := 1.25  # 두 손가락 거리가 이 비율만큼 벌어지거나 좁혀질 때마다 한 단계

# ---------- 스프라이트 재생 값 (보이는 것만. 전투 계산·피해 시점과 무관) ----------
## 결정 42: 유닛 대기 2프레임 × 400ms, 공격 2프레임 × 240ms, 타격은 2번째 프레임
const IDLE_MS := 0.4
const ATK_MS := 0.24
## 적·숙적 2프레임 (style-guide-v2 4-4: 걷기 150ms, 숙적 공격 120ms. 태그는 walk+attack, 결정 45)
const WALK_MS := 0.15
const BOSS_ATK_MS := 0.12
## 이펙트 [프레임 수, 프레임당 초] (style-guide-v2 5-7, 터짐 빛은 ui-spec 5장)
const FX_SLASH := [4, 0.06]
const FX_RING := [5, 0.06]
const FX_SHARD := [4, 0.06]
const FX_SPARKLE := [4, 0.08]
const FX_BURST := [4, 0.08]
const FX_ARROW_SEC := 0.12  # 화살은 1프레임, 날아가 보이는 시간 (꼬리는 코드 선)
const SHARD_EVERY := 0.3  # 벽을 때리는 적 하나가 칩 파편을 튀기는 간격
const RIBBON_SEC := 3.0  # 숙적 등장 리본이 떠 있는 시간
## 배치·이동 중에만 표시하는 1도트 격자
const GRID_LINE := Color("7fe0c940")
