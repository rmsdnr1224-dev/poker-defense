class_name Balance
extends RefCounted
## 모든 규칙 수치를 여기 모은다 (= 프로토타입 v4.1 HTML 상수 그대로). 밸런스 조정은 이 파일만 고친다.

# ---------- 카드 / 세계관 ----------
const SUITS := ["♠", "♥", "♣", "♦"]
## 색은 decisions.md 8·9번 (문양 4색 = 카드 글자·유닛·칩벽, 병과 3색)
const SUIT_COL := {"♠": Color("2e5eaa"), "♥": Color("d9412b"), "♣": Color("16a085"), "♦": Color("e8b030")}
const KING := {"♠": "다윗", "♥": "샤를마뉴", "♣": "알렉산더", "♦": "카이사르"}
const RIVAL := {"♠": "골리앗", "♥": "비두킨트", "♣": "다리우스 3세", "♦": "베르킨게토릭스"}
const RIVAL_X := 1.3  # 숙적 상성: 숙적은 자기 상대 왕의 군대(같은 문양)에게 1.3배 피해

# ---------- 병과 ----------
const ROLES := ["근접", "원거리", "마법"]
const ROLE_COL := {"근접": Color("a7b1c2"), "원거리": Color("efe6cf"), "마법": Color("9b5de5")}
const MELEE_MAX := 8  # 2~8 근접
const RANGED_MAX := 12  # 9~Q 원거리 / K~A 마법
## 공격력 배율 dm, 공격 간격 iv(초), 사거리 rng(px), 범위 aoe(px, 마법만)
const ROLE_MOD := {
	"근접": {"dm": 1.6, "iv": 0.8, "rng": 200.0, "aoe": 0.0},
	"원거리": {"dm": 1.1, "iv": 0.8, "rng": 330.0, "aoe": 0.0},
	"마법": {"dm": 0.7, "iv": 1.4, "rng": 430.0, "aoe": 75.0},
}

# ---------- 족보 ----------
const RANKS := ["노페어", "원페어", "투페어", "트리플", "스트레이트", "플러시", "풀하우스", "포카드", "스트레이트 플러시", "로열 스트레이트 플러시"]
const TAG := ["HC", "1P", "2P", "3K", "ST", "FL", "FH", "4K", "SF", "RSF"]
## 패 등급별 기본 공격력과 판매가 — 높은 패일수록 무조건 강함 (등급 역전 없음)
const POWER := [8, 13, 20, 30, 80, 100, 120, 300, 800, 2000]
const SELL := [3, 8, 15, 25, 40, 45, 50, 90, 200, 500]
## 유닛 크기는 모두 같고, 패 등급은 받침·테두리·반짝임으로 구분 (decisions 12번, docs/art/style-guide-v2.md 3-4절)
## 색 뒤 숫자 = 팔레트 번호 (docs/art/poker-defense-38.gpl)
## 받침 주색 / 받침 그늘색 (노페어 → 로열: 나무·돌·동·은·금·금·금·금·보라·빛)
const RANK_COL := [Color("75502f"), Color("6b7385"), Color("c98a62"), Color("d3d8e0"), Color("e8b030"),  # 32 05 35 08 22
	Color("e8b030"), Color("e8b030"), Color("e8b030"), Color("9b5de5"), Color("fff8e7")]  # 22 22 22 25 10
const RANK_SHADE := [Color("4a3322"), Color("454b5a"), Color("8a5a3c"), Color("a7b1c2"), Color("8a6510"),  # 31 04 36 07 21
	Color("8a6510"), Color("8a6510"), Color("8a6510"), Color("cda8f5"), Color("ffe08a")]  # 21 21 21 26 23
## 유닛 테두리 (투명 = 없음): 풀하우스·포카드 금 23 / 스트레이트 플러시 보라 26 / 로열 빛 10(깜빡임)
const RANK_EDGE := [Color.TRANSPARENT, Color.TRANSPARENT, Color.TRANSPARENT, Color.TRANSPARENT, Color.TRANSPARENT,
	Color.TRANSPARENT, Color("ffe08a"), Color("ffe08a"), Color("cda8f5"), Color("fff8e7")]
const EDGE_BLINK_RANK := 9  # 로열은 테두리가 깜빡임
const EDGE_BLINK_SEC := 0.5
## 반짝임 주기(초, 0 = 없음): 포카드 3 / 스트레이트 플러시 1.5 / 로열 0.7
const SPARKLE_SEC := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 3.0, 1.5, 0.7]
const SPARKLE_SHOW := 0.25  # 반짝임 한 번이 보이는 시간
const GEM_RANKS := [5, 6, 7]  # 받침에 문양색 보석 2점 (플러시·풀하우스·포카드)
const CROWN_RANK := 9  # 받침 앞 작은 왕관 (로열)
const BIG_HAND := 3  # 이 등급(트리플) 이상이면 소환 때 화면 번쩍 + 큰 글씨
## 카드 창 확률 표와 족보 창 (카드를 잘 교체했을 때 한 판에 그 패가 나올 대략 확률)
const ODDS := ["14.3%", "46.6%", "23.8%", "8.2%", "2.65%", "2.0%", "2.2%", "0.26%", "0.018%", "0.002%"]
const ODDS_TEXT := ["7판에 1번", "2판에 1번", "4판에 1번", "12판에 1번", "38판에 1번", "50판에 1번", "45판에 1번", "390판에 1번", "5,500판에 1번", "5만 판에 1번"]
const EXAMPLES := ["K♠ 9♥ 7♦ 4♣ 2♥", "8♠ 8♥ K♦ 5♣ 2♠", "8♠ 8♥ 5♦ 5♣ 2♠", "7♠ 7♥ 7♦ K♣ 2♠", "5♠ 6♥ 7♦ 8♣ 9♠", "A♥ J♥ 8♥ 5♥ 2♥", "9♠ 9♥ 9♦ 4♣ 4♠", "Q♠ Q♥ Q♦ Q♣ 3♠", "5♣ 6♣ 7♣ 8♣ 9♣", "10♦ J♦ Q♦ K♦ A♦"]

# ---------- 판 / 라운드 ----------
const LAST := 52  # 52라운드 = 카드 한 벌
const PREP := 30.0  # 정비 시간(초). 배속과 무관하게 실제 시간으로 흐름
const START_CHIPS := 30
const WALL_HP := 100.0
const HAND_SIZE := 5
## 13판마다 숙적: 1명 → 2명 동맹 → 3명 동맹 → 4명 최종전
const BOSS := {13: ["♥"], 26: ["♠", "♦"], 39: ["♥", "♣", "♦"], 52: ["♠", "♥", "♣", "♦"]}
const BOSS_X := {13: 11.0, 26: 26.0, 39: 23.0, 52: 22.0}  # 숙적 체력 = 일반 적 체력 × 배율

# ---------- 웨이브 ----------
const HP_A := 5.0  # 일반 적 체력 = round(A + B×라운드 + C×라운드²)
const HP_B := 3.0
const HP_C := 0.8
const WAVE_BASE := 12  # 일반 라운드 적 수 = min(WAVE_MAX, WAVE_BASE + WAVE_PER_ROUND×라운드)
const WAVE_PER_ROUND := 2
const WAVE_MAX := 30
const BOSS_WAVE := 15  # 숙적 라운드의 일반 적 수
const BOSS_SPAWN_GAP := 2.0  # 숙적은 0초부터 2초 간격, 일반 적은 1초부터 매초
const ENEMY_SPD := 44.0  # 일반 적 이동속도 = 44 + 0~8 랜덤 (px/초)
const ENEMY_SPD_RAND := 8.0
const BOSS_SPD := 22.0
const ENEMY_ATK := 1.0  # 벽 공격(초당) = 기본 + 라운드×ATK_PER_ROUND
const BOSS_ATK := 8.0
const ATK_PER_ROUND := 0.04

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
## 줌 단계 (전장 배율). 화면 720×1280 = 논리 240×427 × 3 이므로 배율 k/3 이면 도트 1개 = 화면 k픽셀(정수)
## 넓게(×2, 전장 거의 전체) / 기본(×3) / 확대(×4) / 크게(×5)
const ZOOM_STEPS := [2.0 / 3.0, 1.0, 4.0 / 3.0, 5.0 / 3.0]
const ZOOM_DEFAULT := 1
const PINCH_STEP := 1.25  # 두 손가락 거리가 이 비율만큼 벌어지거나 좁혀질 때마다 한 단계
