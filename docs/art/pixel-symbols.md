# 도트 제작 도구 — 기호표와 격자 파일 형식 (백로그 A1)

작성: 아트 팀원 / 2026-11-24 / 근거: 결정 12·15·33·34, `style-guide-v2.md` 1-3·4-6·7-1
도구: `art/build_sprites.py` (Pillow 12.3.0, 설치돼 있는 것 그대로 씀)

## 1. 쓰는 법

```
python art/build_sprites.py
```

| 경로 | 내용 | git |
|---|---|---|
| `art/pixel/*.txt` | **원본**. 기호로 그린 격자 | 포함 |
| `game/assets/<종류>/*.png` | 게임용 시트 (1배 원본, 동작별 가로 한 줄) | 포함 |
| `art/preview/*_x8.png` | 8배 확대 검수용 (펠트 배경, 프레임 구분선) | 포함 |
| `art/preview/_contact_units_x3.png` | 유닛 전체를 **칸 30 논리px · 화면 배율 3**으로 모아 본 검수 시트 (행=병과, 열=왕) | 포함 |

`art/pixel/`을 고치고 다시 돌리면 끝. 스크립트가 빌드 뒤 **자체 검사**를 돌린다 — 프레임 크기, 종류별 캔버스 규격(유닛 24×24 등), 반투명 픽셀 없음, **팔레트 43색 밖 색 없음**, 유닛·숙적의 사방 1px 여백(등급 테두리 자리) 침범 없음. 하나라도 틀리면 `AssertionError`로 멈추고 파일·행·열을 찍는다. 발밑이 피벗 줄(유닛 y=22)에 닿지 않으면 `[주의]`로 알린다.

## 2. 격자 파일 형식

```
# 주석 줄 (무시)
# 외곽선 자동   <- 이 줄이 있으면 1px 외곽선(02 #1C1F28)을 자동으로 두른다
---            프레임 구분 (하이픈만 있는 줄)
.              투명
그 외 1글자    팔레트 색 1개 (아래 표)
```

- **외곽선은 손으로 그리지 않는다.** `# 외곽선 자동`을 넣고 **속만 칠하면** 도구가 상하좌우 1px 외곽선을 두른다(대각선 없음 — `style-guide-v2` 4-3 3단계와 같은 방식). 외곽선이 1px 자라므로 **그림은 y·x 2~21 안에** 그린다(유닛 기준). 안쪽 경계선(selout)은 램프의 어두운 색으로 직접 칠한다.

- 파일 이름이 그대로 PNG 이름이 된다 (`style-guide-v2` 7-1 규칙): `unit_heart_melee_idle.txt` → `game/assets/units/unit_heart_melee_idle.png`
- 종류 앞부분으로 폴더가 정해진다: `unit→units` `enemy→enemies` `boss→bosses` `ui→ui` `card→cards` `fx→fx` `map`·`wall→map`
- 짧은 줄은 오른쪽을 투명으로 채운다. 프레임끼리 높이는 같아야 한다.
- **피벗은 발밑 가운데** (결정 15). 그림을 캔버스 아래쪽에 붙여 그린다 — 유닛 24×24면 발이 y=22줄(위에서 23번째)에 닿게.

### 2-1. 문양 4색 자동 전개 (`_any_`)
몸체는 병과로 3종, 왕(문양)별로는 **색과 기호만** 바뀐다(`style-guide-v2` 3-1). 그래서 격자는 한 번만 그리고 네 왕으로 전개한다.

| 자리표시자 | 뜻 | ♠ | ♥ | ♣ | ♦ |
|---|---|---|---|---|---|
| `R` | 문양 어둠 | `a` | `e` | `h` | `k` |
| `S` | 문양 기본 | `b` | `f` | `i` | `l` |
| `T` | 문양 밝음 | `d` | `g` | `j` | `m` |
| `*` | **5×5 문양 기호 자리** (정확히 5×5 블록) | ♠ | ♥ | ♣ | ♦ |

- 파일 이름에 `_any_`가 들어가면 `spade / heart / club / diamond` **4장으로 전개**된다.
  예: `unit_any_melee_idle.txt` → `unit_spade_melee_idle.png` … `unit_diamond_melee_idle.png`
- `*` 블록에는 `art/pixel/ui_all_suits_5x5.txt`의 문양 모양이 찍힌다. 기호 픽셀은 **빛 `9`**, 빈 곳은 문양 기본색(`S`)이 된다. → 문양 모양을 고치려면 그 파일 하나만 고치면 유닛 12종·UI가 같이 바뀐다.

## 3. 기호표 (팔레트 43색, `docs/art/poker-defense.gpl`)

규칙 한 줄: **`0`~`9` = 팔레트 01~10, `a`~`z` = 11~36, `A`~`G` = 37~43, `.` = 투명.**
(팔레트 파일의 순서가 그대로 기호 순서다. 스크립트가 `.gpl`을 읽어 만들기 때문에 손으로 맞출 일이 없다.)

| 기호 | 팔레트 | 헥스 |
|---|---|---|
| `0` | 01 night | `#0E1014` |
| `1` | 02 outline | `#1C1F28` |
| `2` | 03 ink | `#2C303C` |
| `3` | 04 iron_dark | `#454B5A` |
| `4` | 05 iron | `#6B7385` |
| `5` | 06 foe_grey | `#8D99AE` |
| `6` | 07 steel_melee | `#A7B1C2` |
| `7` | 08 silver | `#D3D8E0` |
| `8` | 09 ivory_ranged | `#EFE6CF` |
| `9` | 10 light | `#FFF8E7` |
| `a` | 11 spade_dark | `#1B3566` |
| `b` | 12 spade | `#2E5EAA` |
| `c` | 13 spade_mid | `#5A8AD6` |
| `d` | 14 spade_light | `#8FB3F0` |
| `e` | 15 heart_dark | `#7E1F12` |
| `f` | 16 heart | `#D9412B` |
| `g` | 17 heart_light | `#F59A8A` |
| `h` | 18 club_dark | `#0B5A4A` |
| `i` | 19 club | `#16A085` |
| `j` | 20 club_light | `#7FE0C9` |
| `k` | 21 diamond_dark | `#8A6510` |
| `l` | 22 diamond | `#E8B030` |
| `m` | 23 diamond_light | `#FFE08A` |
| `n` | 24 magic_dark | `#4A2878` |
| `o` | 25 magic | `#9B5DE5` |
| `p` | 26 magic_light | `#CDA8F5` |
| `q` | 27 felt_dark | `#12261F` |
| `r` | 28 felt | `#1E3B33` |
| `s` | 29 felt_light | `#2E5546` |
| `t` | 30 wood_darkest | `#2A1C12` |
| `u` | 31 wood_dark | `#4A3322` |
| `v` | 32 wood | `#75502F` |
| `w` | 33 wood_light | `#A07444` |
| `x` | 34 skin_light | `#F2C8A0` |
| `y` | 35 skin | `#C98A62` |
| `z` | 36 skin_dark | `#8A5A3C` |
| `A` | 37 go_dark | `#1C6B45` |
| `B` | 38 go | `#2FA36B` |
| `C` | 39 rank_bronze | `#B87333` |
| `D` | 40 rank_crystal | `#6FE3F2` |
| `E` | 41 rank_rose | `#F27BC0` |
| `F` | 42 rank_platinum | `#FFFFFF` |
| `G` | 43 rank_obsidian | `#2A1840` |

자주 쓰는 것: 외곽선 `1`, 근접 강철 `6`, 원거리 상아 `8`, 마법 보라 `o`, 피부 `x y z`, 나무 `u v w`, 금 `k l m`, 문양 기호 `9`.
`C`~`G`(39~43)는 **등급 전용 색**이라 유닛·UI 그림에 쓰지 않는다 (`style-guide-v2` 2장).

## 4. 왜 Aseprite가 아니라 txt인가
- 결정 16은 `.aseprite` 원본을 `art/src/`에 둔다고 했지만, 팀(에이전트)은 Aseprite GUI를 쓸 수 없다. txt 격자는 **git에서 한 픽셀 단위로 차이를 볼 수 있고**(리뷰가 쉽다), 팔레트 밖 색이 애초에 들어갈 수 없다.
- 나중에 사람이 Aseprite로 손보고 싶으면, 빌드된 PNG를 열어 `poker-defense.gpl`을 불러오면 그대로 이어서 작업할 수 있다. 그때는 txt를 버리고 `.aseprite`를 원본으로 삼는다(팀장 판단).
