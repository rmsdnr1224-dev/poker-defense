# 포커디펜스 백로그 (총괄 관리)

최종 갱신: 2026-11-25 19:10 (사용량 절약 개편 — 끝난 항목은 `docs/archive/backlog-2026-11-25.md`)
- 위에서부터 '대기'를 하나씩 계속 진행, 3개마다 보고·커밋 (CLAUDE.md 규칙)
- 상태: 대기 / 완료(날짜·커밋) / 막힘(이유). 작은 후속 일은 맨 아래 '제안'에

## 대기 (위에서부터)
1. [코딩] A6 UI 연결 마무리 — 지금 `game/scripts/*.gd`에 미커밋 작업이 있음. 이어서 카드 창·버튼·HUD·시작 화면을 도트 에셋으로, 받침은 PNG로(코드 타원 제거). 완료 기준: 폰에서 도형이 하나도 안 보이고 check.ps1 통과 — 완료(2026-11-25·아래 커밋)
2. [코딩] 설정 저장(시작 배속·확인 창) + 일시정지 화면 정리 + 설정 안에 '크레딧' 화면(내용은 `docs/credits.md`) — 완료(2026-11-25·아래 커밋). 설정 저장·확인 창은 이미 있었음
3. [코딩] 효과음 1차 — 완료(2026-11-25·47eff05). 외부 다운로드가 막혀 `art/build_sfx.py`로 자체 합성(저작권 없음). 나중에 같은 이름 wav로 덮어쓰면 교체됨
4. [코딩] 높은 패 연출 — 완료(2026-11-25·아래 커밋). 흔들림(소환·숙적 등장)·족보 글자 팝·받침 반짝임·중앙 터짐 빛. 폰 눈 확인은 아직
5. [코딩] 첫 실행 안내 3단계 — 완료(2026-11-25·아래 커밋). 설정에 '안내 다시 보기'. 폰 눈 확인은 아직
6. [코딩] 플레이 기록(로컬) — 완료(2026-11-25·아래 커밋). 설정 '기록 보기'. 긴 목록이 폰 화면에 다 들어가는지 눈 확인 필요
7. [코딩] 배경음 1차 — 완료(2026-11-25·아래 커밋). 다운로드가 막혀 `art/build_bgm.py`로 임시 2곡 자체 합성(시작 화면 29초·전투 31초, 루프). 실제 CC0 곡으로 바꾸는 건 '제안'의 근욱 님 요청 참고. 귀로 들어본 확인 필요
8. [아트] 기존 UI 아이콘을 game-icons.net·interfaceingame.com과 비교, 더 읽기 쉬운 형태면 도트로 다시 그리고 출처 기록 — 완료(2026-11-25)
9. [코딩] 안드로이드 내보내기 점검 — 완료(2026-11-25·아래 커밋). `docs/android-export.md`. 템플릿은 있고 **JDK 17·Android SDK·빌드 템플릿·Android 프리셋·디버그 키스토어가 없어 APK는 못 만듦** (근욱 님 설치 필요)
10. [코딩] 성능 점검 — 완료(2026-11-26·아래 커밋). `docs/perf.md`: step 평균 0.21ms(예산의 1%, 여유), 웹 42.3MB·gzip 12.5MB. 폰트 서브셋은 fonttools 설치 허락 필요

11. [아트] **등급 장식 덧그림 10종** (근욱 님 2026-11-26 지시, 결정 61): 유닛 12종은 그대로 두고 등급마다 위에 얹는 장식 24×24 투명 PNG 10장 — 지금은 받침 색·테두리로만 등급이 보여 원페어와 트리플이 똑같이 생겼다는 지적
12. [코딩] 11번 덧그림을 전장에 연결 (유닛 스프라이트 위에 등급 덧그림 그리기, 대기 줄 미니 아이콘·초상화에도 반영)
13. [아트] **티어별 실루엣 36장** (11·12번 다음): 등급을 3티어(노페어~트리플 / 스트레이트~풀하우스 / 포카드 이상)로 묶어 몸통 자체를 다시 그림

## 총괄 담당 (팀은 하지 않음)
- 밸런스 차이 조사: Godot 봇 클리어 1%·39 통과 10% vs 목표 2~3%·25~30% (결정 57)

## 막힘 — 근욱 님 결정 필요 (시작하지 말 것)
- 수익 모델 (광고 SDK·결제) / 게임 이름 / 스팀(PC 가로 화면) 출시 여부 / 출시 일정

## 제안
- 효과음 품질 올리기(선택): 지금은 자체 합성이라 소리가 단순함. 더 좋게 하려면 kenney.nl의 Casino Audio·Impact Sounds·Interface Sounds zip(CC0)을 `assets_src/external/kenney.nl/`에 넣어 주시면 같은 이름(`btn·card·swap·summon·big·slash·arrow·magic·hit·boss·over`)으로 `game/assets/sfx/`에 덮어쓰고 credits에 기록하겠습니다.
- 배경음 후보(opengameart, 검색 요약 기준, 받기 전 각 페이지 라이선스 재확인): 시작 화면 = [Medieval: The Bard's Tale](https://opengameart.org/content/medieval-the-bards-tale)(RandomMind, CC0, 루프 wav) / 전투 = [Medieval: King's Feast](https://opengameart.org/content/medieval-kings-feast)(CC0, 루프) 또는 [Medieval fair [Loop]](https://opengameart.org/content/medieval-fair-loop)(Woli34, CC0). 예비: [Market Day](https://opengameart.org/content/medieval-market-day)(CC0), [Dragon Tail Tavern](https://opengameart.org/content/dragon-tail-tavern)(CC BY 4.0, 출처 표기 필요). 카지노풍은 못 찾음.
