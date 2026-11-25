# 포커디펜스 백로그 (총괄 관리)

최종 갱신: 2026-11-25 19:10 (사용량 절약 개편 — 끝난 항목은 `docs/archive/backlog-2026-11-25.md`)
- 위에서부터 '대기'를 하나씩 계속 진행, 3개마다 보고·커밋 (CLAUDE.md 규칙)
- 상태: 대기 / 완료(날짜·커밋) / 막힘(이유). 작은 후속 일은 맨 아래 '제안'에

## 대기 (위에서부터)
1. [코딩] A6 UI 연결 마무리 — 지금 `game/scripts/*.gd`에 미커밋 작업이 있음. 이어서 카드 창·버튼·HUD·시작 화면을 도트 에셋으로, 받침은 PNG로(코드 타원 제거). 완료 기준: 폰에서 도형이 하나도 안 보이고 check.ps1 통과 — 완료(2026-11-25·아래 커밋)
2. [코딩] 설정 저장(시작 배속·확인 창) + 일시정지 화면 정리 + 설정 안에 '크레딧' 화면(내용은 `docs/credits.md`) — 완료(2026-11-25·아래 커밋). 설정 저장·확인 창은 이미 있었음
3. [코딩] 효과음 1차: 재생 함수·볼륨, 설정에 효과음·배경음 켜기/끄기. 소리는 kenney.nl 오디오 팩(CC0) 우선, 부족하면 freesound CC0. 카드 넘김·교체·소환·높은 패 터짐·공격 3종·칩벽 피격·숙적 등장·버튼·게임 끝
4. [코딩] 높은 패 연출: 스트레이트 이상 소환 시 화면 흔들림·글자 확대·받침 반짝임 + 족보 터짐 빛 에셋(이미 있음)
5. [코딩] 첫 실행 안내 3단계(카드 고르기 → 소환·배치 → 시작), 설정에 다시 보기
6. [코딩] 플레이 기록(로컬): 도달 라운드·클리어·패 등급 수·업그레이드 수·배속 비율·정비 시간 사용량. 설정에 '기록 보기'. 서버 전송 없음
7. [코딩] 배경음 1차: freemusicarchive·opengameart의 CC0/CC BY 곡 중 중세·카지노 분위기 2곡(시작 화면·전투). 못 찾으면 후보 목록만 보고
8. [아트] 기존 UI 아이콘을 game-icons.net·interfaceingame.com과 비교, 더 읽기 쉬운 형태면 도트로 다시 그리고 출처 기록 — 완료(2026-11-25)
9. [코딩] 안드로이드 내보내기 점검: 템플릿·SDK 유무 확인, 없으면 설치 없이 필요 목록만. 있으면 테스트 APK
10. [코딩] 성능 점검: 52라운드 끝 무렵 최대 부하 프레임, 웹 첫 로딩 크기(폰트 서브셋)

## 총괄 담당 (팀은 하지 않음)
- 밸런스 차이 조사: Godot 봇 클리어 1%·39 통과 10% vs 목표 2~3%·25~30% (결정 57)

## 막힘 — 근욱 님 결정 필요 (시작하지 말 것)
- 수익 모델 (광고 SDK·결제) / 게임 이름 / 스팀(PC 가로 화면) 출시 여부 / 출시 일정

## 제안
- 소리·음악 파일 확보 — 막힘(다운로드 차단: kenney.nl 403, 변환 도구 없음). 근욱 님 다운로드 요청: kenney.nl의 Casino Audio·Impact Sounds·Interface Sounds zip(CC0)을 `assets_src/external/kenney.nl/`에 넣어 주기. wav 그대로 사용 가능(Godot가 읽음). 받으면 아트 쪽이 골라 `game/assets/sfx/`에 복사·credits 기록.
- 배경음 후보(opengameart, 검색 요약 기준, 받기 전 각 페이지 라이선스 재확인): 시작 화면 = [Medieval: The Bard's Tale](https://opengameart.org/content/medieval-the-bards-tale)(RandomMind, CC0, 루프 wav) / 전투 = [Medieval: King's Feast](https://opengameart.org/content/medieval-kings-feast)(CC0, 루프) 또는 [Medieval fair [Loop]](https://opengameart.org/content/medieval-fair-loop)(Woli34, CC0). 예비: [Market Day](https://opengameart.org/content/medieval-market-day)(CC0), [Dragon Tail Tavern](https://opengameart.org/content/dragon-tail-tavern)(CC BY 4.0, 출처 표기 필요). 카지노풍은 못 찾음.
