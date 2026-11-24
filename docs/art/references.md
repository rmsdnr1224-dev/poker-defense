# 아트 레퍼런스 기록

근거: 결정 39~41 (2026-11-24 21:21 근욱 님 지시) — 모든 아트는 실제 출시 게임 레퍼런스를 찾아 참고하고, 에셋별로 여기에 기록하고, 보고에도 적는다.
금지(결정 40): **트레이싱·캐릭터/로고/UI 복제·원본 이미지의 저장소 반입**. 참고는 **스타일·기법 분석까지**만 하고, 이 파일에는 링크와 "무엇을 배웠는지"만 남긴다.

| 적용 에셋 | 참고한 게임·자료 | 참고한 점 | 우리 작업에 반영 | 출처 |
|---|---|---|---|---|
| A2 유닛 12종 (몸체 3종 × 왕 4색) | **Wargroove** (Chucklefish, 2019) 개발 인터뷰 | 진영별 **팔레트 스왑**으로 같은 유닛을 여러 색으로 내보냄. "모든 유닛이 **모든 색에서** 보기 좋은지 팀이 일일이 확인했다"는 점 | 몸체 격자는 3개만 그리고 `R/S/T` 자리표시자를 문양 4색으로 전개. 네 왕 전부를 `_contact_units_x3.png` 한 장에 모아 **4색 동시 검수**하는 절차를 도구에 넣음 | [gamedeveloper.com](https://www.gamedeveloper.com/design/an-inside-look-at-i-wargroove-s-i-wicked-design-choices) |
| A2 유닛 24×24 비율·생략 | **Slynyrd, Pixelblog 47 — Tiny Pixels** (픽셀아트 기법 글) | 작은 스프라이트는 "기본 가독성에 필요한 것만" 남기고 디테일을 덜어낸다. 애니메이션은 **1px만 움직여도** 자세 변화·고개 돌림이 읽힌다 | 얼굴은 눈 1px 2개만. 대기 프레임을 **상체 1px 내림**으로만 구성(멜리·원거리), 마법은 구슬 맥동 | [slynyrd.com](https://www.slynyrd.com/blog/2023/11/26/pixelblog-47-tiny-pixels) |
| A2 유닛 외곽선·실루엣 | **Advance Wars** (GBA) 16×16 유닛 스프라이트에 대한 픽셀아트 개발자 토론 (비공식·포럼) | 작은 유닛은 **진한 외곽선**을 두르고 **칸 안에서 최대한 크게** 그린다. 채도가 낮으면 배경에 묻힌다는 비판도 있음 | 외곽선 02 `#1C1F28` 1px를 도구가 자동으로 두름. 그림을 22×22 영역에 꽉 채움. 펠트 배경(`#1E3B33`) 위에서 ♣ 청록 유닛이 묻히지 않는지 검수 시트로 확인 | [pixeljoint 포럼](https://pixeljoint.com/Forum/forum_posts.asp?TID=18841) |
| A1 도트 파이프라인 | **Wargroove** 개발 인터뷰 | Aseprite 파일을 그대로 엔진에 넣어 **프레임 길이·태그**를 아티스트가 쥐고 감 | 우리는 Aseprite GUI를 못 쓰므로 같은 역할을 `art/pixel/*.txt` + `art/build_sprites.py`가 맡음(동작=파일, 프레임=`---`) | 위와 같음 |
| A1 정수 배율 규칙 | **Kingdom: Two Crowns** (Raw Fury) 픽셀아트 인터뷰 | "픽셀아트는 임의의 배율로 확대할 수 없다(일관성이 깨진다)" — UI·글자 크기를 맞추는 데 공이 든다 | 논리 240×427 × **정수 배율**(결정 12)과 줌 ×2~×5 정수 단계를 그대로 지킴. 도구는 1배 원본만 내보냄 | [gamedeveloper.com](https://www.gamedeveloper.com/design/-i-kingdom-two-crowns-i-and-the-practical-intersection-of-pixel-art-and-roguelike-design) |

| A3 숙적 4명 48×48 (크기 설계) | 픽셀아트 실루엣 QA 글 — "**주인공·졸개·보스의 크기 관계 자체가 실루엣 정보**", 스프라이트를 **순검정으로 채워** 알아볼 수 있는지 보는 검사 / Hollow Knight 보스 크기에 대한 분석(핸드드로잉이라 픽셀 사례는 아님) | 크기 차이를 **디자인 요소로** 다루고, 검정 채우기로 검사한다 | 유닛 24·적 16·숙적 48을 **칸 30 논리px 격자 위 한 줄**로 세운 `_contact_scale_x3.png`와, 같은 그림을 전부 검게 칠한 `_contact_silhouette_x3.png`를 도구가 자동 출력하게 함. 숙적 4명이 검정만으로 구분되는 것을 확인 | [freegamesprites](https://freegamesprites.com/pt/news/sprite-silhouette-test-character-readability), [bugnet.io](https://bugnet.io/blog/how-to-make-pixel-art-that-reads-clearly) |
| A3 숙적 공격 2프레임 | **Severed**(Drinkbox Studios) 개발 이야기 | "공격 예고(tell)를 아주 넉넉하게" 주고, 공격을 모을 때 적이 **커지거나 시각적으로 조밀해진다** | 공격 1프레임 = 무기를 크게 치켜든 예비동작(예고), 2프레임 = 타격. 2프레임뿐이라 1프레임을 통째로 예고에 씀 | [gamedeveloper.com](https://www.gamedeveloper.com/art/creating-terrifying-memorable-2d-monsters) |
| A3 일반 적·숙적 색·외곽선 | **Guacamelee**(Drinkbox Studios) | 난전에서 적이 묻히지 않게 **또렷한 외곽선과 색**을 준다 | 일반 적은 회색 `#8D99AE` 단색 + 자동 외곽선(플레이어 유닛의 문양 4색과 섞이지 않음), 숙적은 **문양 어둠 톤**(채도 낮춤·결정 7) + 금속 장식 | 위와 같음 |
| A3 일반 적 걷기 2프레임 | 픽셀 워크사이클 기법 글 (itch.io) | 한 발을 **1px 들고** 다른 발은 디딘 상태로 두 프레임을 번갈아 쓴다 | 16×16 적의 2프레임 = 왼발만 1px 들기(발 위치·피벗은 고정) | [itch.io 블로그](https://itch.io/blog/526535/pixel-art-walk-cycle-animation) |

| A4 바닥 타일 30×30 변형 3종 | 타일 반복 깨기에 대한 픽셀아트 가이드·개발자 토론 (Slynyrd 'Top Down Tiles', gamedev.net) | 같은 바닥을 **조금씩 다르게 3장** 만들어 **무작위로 섞어** 깐다. 눈에 띄는 덩어리를 서로 붙이지 않는다. **실제 보는 크기로 축소해** 반복이 보이는지 확인한다 | 펠트 27·28·29로 점 무늬만 다른 변형 3장(`map_all_floor` 3프레임). 덩어리 없이 1~3px 점만 흩뿌림. 검수는 ×8이 아니라 실제 배율 ×3 시트로 | [slynyrd.com](https://www.slynyrd.com/blog/2019/8/27/pixelblog-20-top-down-tiles), [gamedev.net](https://gamedev.net/forums/topic/652513-side-scroller-level-textures/5125523/) |
| A4 근접 베기 이펙트 16×16 | 'Slash Shape Fundamentals' 튜토리얼 (jasontomlee) | 큰 호는 **베기의 절정 순간**이라 1~2프레임만 존재한다. 호의 곡률은 **팔이 휘두른 궤적**을 따른다. 예비동작 프레임이 무게를 준다 | 4프레임 중 1프레임만 가는 호(예비), 2~3프레임이 굵은 호(절정), 4프레임은 흐려지며 사라짐. 호의 방향은 유닛 공격 2프레임의 칼 궤적(오른쪽 아래)과 같은 쪽 | [itch.io 개발 글](https://jasontomlee.itch.io/slashfx/devlog/629732/tutorial-2-slash-shape-fundamentals) |

| A5 UI(버튼·창 9-slice·카드·시작 화면) | **못 찾음** — 웹 검색 한도(5시간)에 걸려 레퍼런스를 찾지 못한 채 제작했다 | — | 대신 우리 문서 안의 근거만 썼다: `style-guide-v2` 5-3·5-4·6의 수치와 결정 5 '왕의 작전 탁자'(나무+금 테두리, 펠트 안쪽). **다음 차례에 실제 게임(카지노·카드 게임의 도트 UI)을 찾아 이 줄을 채워야 한다** | — |

## 확인 못 함 / 다음에 찾아볼 것
- **카드 4색 덱의 실제 사례**(Balatro, 온라인 포커의 4색 덱 등): A5 카드 작업 때 찾아본다. 지금 문양 4색(결정 9)은 자체 결정이고 실제 게임 레퍼런스로 검증하지 않았다.
- **타워디펜스 유닛의 등급·강화 표시**(Plants vs. Zombies의 고깔·양동이처럼 크기 대신 **덧붙이는 물건**으로 표시): A4 등급 받침 작업 때 찾아본다.
- Kingdom Rush·Plants vs. Zombies의 실제 스프라이트 크기 수치: 공개 자료를 못 찾음(에셋 추출 자료는 저작권상 쓰지 않음).
- A2 유닛은 **1차 격자를 그린 뒤** 위 레퍼런스를 찾아 확인하는 순서가 됐다(결정 39가 작업 중에 추가됨). **A3부터는 그리기 전에 찾았다.**
- 숙적 4명의 역사 고증 자료(비늘 갑옷·늑대 가죽·날개 투구·키다리스의 실제 생김새): 이번엔 `style-guide-v1` 2-2의 콘셉트 메모만 보고 그렸다. A5 숙적 초상 32×32 때 박물관·백과 자료로 한 번 확인하는 편이 좋겠다.
