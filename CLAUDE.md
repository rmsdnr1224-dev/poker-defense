# 포커디펜스 — 작업 규칙 (총괄 관리, 2026-11-25 개정)

세로 모바일 도트 디펜스 게임. Godot 4.7.2 프로젝트는 `game/`.
규칙·수치·화면의 정답: `docs/poker-defense-design.md`, `docs/prototype-v4-source.html`, 수치는 `game/scripts/balance.gd`.

## 사용량 절약 규칙 (근욱 님 지시 — 가장 중요)
1. **혼자 순서대로** 일한다. 에이전트 팀·팀원 만들지 않는다. 서브에이전트를 부를 때 **name(이름)을 붙이지 않고**, 모델은 `sonnet`으로 지정한다 (이름을 붙이면 팀원으로 떠서 사용량이 커진다).
2. **멈추지 않고 계속한다** (근욱 님 지시). 백로그 '대기'를 위에서부터 하나씩 끝까지 진행한다. 단 **항목 3개마다** 보고서 갱신·커밋을 하고, 대기 항목이 없거나 전부 막힘이면 그때 멈춘다. 사용 한도에 걸리면 한도가 풀린 뒤 이어서 한다.
3. **항목마다 서브에이전트 1개(Sonnet)**에게 맡긴다. 서브에이전트에는 항목 내용·관련 파일 경로·완료 기준만 짧게 준다. 메인 대화는 백로그와 결과 요약만 본다 (긴 출력·파일 내용을 메인으로 가져오지 않는다).
4. 긴 문서는 통째로 읽지 않는다: `decisions.md`, `docs/art/references.md`, `docs/art/style-guide-v2.md`, `docs/archive/*`는 필요한 부분만 검색해서 읽는다.
5. 결정 기록은 **게임 규칙·구조에 영향이 있는 것만** `docs/decisions.md`에 한 줄로. 작은 선택은 커밋 메시지로 충분.
6. 검수는 한 번(만든 쪽이 스스로). 2차 검수·검수 시트 추가 제작은 하지 않는다.
7. 밸런스 테스트는 수치나 전투 코드를 바꾼 경우에만 100판.

## 작업 순서 (매 실행)
1. `git status` — 미커밋 작업이 있으면 그것부터 마무리·커밋
2. `docs/backlog.md`에서 위에서부터 '대기' 항목을 하나씩
3. 항목마다: 서브에이전트에 맡김 → `game/tools/check.ps1` 통과 확인(코드 수정 시) → 커밋(한국어 메시지) → 백로그 상태 '완료(날짜·커밋)'
4. 막히면 '막힘(이유)'으로 바꾸고 다음 항목
5. 항목 3개마다 `docs/보고.md` 맨 위에 5줄 이내 보고 (끝낸 일 / 참고 레퍼런스 / 막힌 것 / 폰 테스트 주소) 후 커밋하고 **다음 항목으로 계속**

## 하지 않는 것
- 게임 규칙·수치 변경 (제안은 보고서에), 프로그램 설치, 계정 생성·로그인·결제·스토어 작업
- `docs/backlog.md`의 '막힘' 항목 시작
- 비밀 정보 커밋: API 키·토큰·비밀번호·서명 키·유료 에셋 원본·개인정보. **저장소는 공개(public)** 이므로 올라가는 순간 사고다 (`README.md` 「보안 / 반입 금지」)

## 아트 규칙
- 도트, 팔레트 `docs/art/poker-defense.gpl` 43색만. 제작 도구 `art/build_sprites.py` (격자 txt → `game/assets/` PNG)
- 실제 출시 게임 레퍼런스를 참고. **레퍼런스 검색은 에셋 묶음당 1번**, `docs/art/references.md`에 한 줄 기록, 보고서에 "참고: 게임 — 참고한 점"
- UI 화면은 https://interfaceingame.com 에서 해당 분류 먼저 확인 (시작 화면=Menu, 설정=Settings, 전장 HUD=In game, 확인 창·일시정지=Overlay, 첫 실행 안내=Tutorial, 게임 끝=Game over, 기록=Stats·Progress / 테마 Medieval·Fantasy, 장르 Strategy)
- 참고는 기법까지만: 트레이싱·캐릭터/로고/UI 복제·원본 이미지 저장소 반입 금지. 이미지 생성 AI 금지

## 외부 에셋 (소리·아이콘 등) 라이선스 규칙
| 사이트 | 사용 범위 |
|---|---|
| kenney.nl | CC0, 자유 사용 (로고 제외) |
| game-icons.net | CC BY 3.0, 출처 표기 필수 |
| opengameart.org | CC0·CC BY만 |
| freesound.org | CC0·CC BY만 (BY-NC 금지). 로그인 필요하면 받지 말고 보고서에 '근욱 님 다운로드 요청'으로 |
| freemusicarchive.org | CC0·CC BY만 (NC·ND·SA 금지) |
| spriters-resource.com | 보기 전용. 다운로드·반입 금지 |
| mixamo.com | 사용 안 함 |
- 받은 파일은 원본을 `assets_src/external/<사이트>/`에, 게임용은 `game/assets/`에. 모두 `docs/credits.md`에 기록 (파일 / 원본 이름 / 작가 / 링크 / 라이선스 / 수정 여부)

## 개발 환경
- Godot: `D:\gamedev\_tools\Godot_v4.7.2-stable_win64_console.exe`
- 검사 `game/tools/check.ps1`, 폰 테스트 `game/tools/play.ps1`(빌드+서버+터널, 주소는 출력됨), 밸런스 `game/tools/balance_test.ps1`

## GPT(Codex)와 협업 규칙 (2026-12-16 추가)
- 두 에이전트(Claude Code·GPT/Codex)가 같은 저장소에서 일한다. **같은 파일을 동시에 고치지 않는 것**이 유일한 중요 규칙.
- 항목을 시작할 때 `docs/backlog.md`의 상태를 **'진행중(claude 2026-12-16)'** 처럼 이름·날짜로 바꾸고 바로 커밋. 다른 에이전트가 '진행중'인 항목은 건드리지 않는다.
- 작업 전 `git status`에 **내가 고치지 않은 미커밋 변경**이 있으면 그건 상대 쪽 작업이다. 건드리지도, 커밋하지도 않는다 (이 규칙이 '작업 순서 1번'보다 우선).
- 커밋 메시지 앞에 누가 했는지 표시하지 않는다 (git author로 충분). 커밋은 작게, 자주 — 상대가 끼어들 틈을 준다.
- 규칙 파일은 `CLAUDE.md` 하나가 정답. `AGENTS.md`는 이 파일을 가리키기만 한다.
