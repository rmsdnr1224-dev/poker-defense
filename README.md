# 포커 디펜스: 네 왕 (Poker Defense: Four Kings)

패를 뽑아 병사를 소환하는 세로 모바일 도트 디펜스 게임. Godot 4.7.2.

스타크래프트 유즈맵 '포커디펜스'에서 출발해, 카드 5장을 뽑아 족보를 맞추고 그 족보만큼 강한 유닛을 전장에 배치하는 구조입니다.

- 설계 문서: `docs/poker-defense-design.md`
- 웹 프로토타입(정답지): `docs/prototype-v4-source.html`
- 수치: `game/scripts/balance.gd`
- 작업 규칙: `CLAUDE.md`

---

## ⚠️ 저작권 / 라이선스 (Copyright & License)

**Copyright © 2026 Keunuk Jeong. All rights reserved.**

**이 저장소에는 의도적으로 어떤 오픈소스 라이선스도 부여하지 않았습니다.**
소스가 공개되어 있다는 사실이 사용 허락을 뜻하지 않습니다. 명시적인 서면 허락 없이는
복제, 수정, 2차적 저작물 제작, 배포, 공중송신, 상업적·비상업적 이용 모두 허용되지 않습니다.
GitHub에서 보고 읽는 것(그리고 GitHub 이용약관이 허용하는 포크·열람)만 가능합니다.

**No license is granted. This is deliberate.**
This source code is publicly *visible*, not publicly *licensed*. No permission is given to
use, copy, modify, merge, publish, distribute, sublicense, create derivative works from, or
sell any part of this repository. All rights not expressly granted are reserved. Viewing the
code on GitHub (and the forking/viewing that GitHub's own Terms of Service permit) is the
only permitted use. For any other use, including AI/ML training on this repository's
contents, contact the copyright holder for written permission.

문의 / Inquiries: GitHub Issues

### 이 저작권 표시가 적용되지 않는 것 (Third-party assets)

위 표시는 **이 프로젝트가 직접 만든 코드·도트·설계 문서**에만 적용됩니다.
아래는 각자의 라이선스를 따르며, 그 라이선스가 우선합니다.

| 종류 | 출처 | 라이선스 |
|---|---|---|
| 효과음 8개 | kenney.nl | CC0 |
| 배경음 2곡 | opengameart.org | CC0 |
| 글꼴 (나눔고딕 Bold 서브셋 → `PokerDefense Sans`, Noto Sans Symbols 2 서브셋) | NHN / Noto Project | OFL 1.1 |
| 엔진 | Godot Engine | MIT |

전체 목록·작가·링크·수정 여부는 `docs/credits.md`, OFL 전문은 `game/fonts/OFL-*.txt` 에 있습니다.

---

## 보안 / 반입 금지 (Never commit)

이 저장소는 **공개(public)** 입니다. 아래는 절대 커밋하지 않습니다.

- API 키, 토큰, 비밀번호, 서명 키 (`*.keystore` `*.jks` `*.pem` `*.p12` `.env`)
- 스토어 계정 정보, `export_credentials.cfg`
- 유료 에셋 원본, 라이선스상 재배포가 금지된 파일
- 개인정보가 담긴 파일

`.gitignore` 가 흔한 경로를 막아 두지만, **최종 책임은 커밋 전 `git status` 확인**입니다.
실수로 올렸다면 파일을 지우는 것만으로는 부족합니다 — 키를 **즉시 폐기·재발급**하세요
(git 히스토리에 남고, 공개 저장소는 수 분 안에 스캔·수집됩니다).

---

## 개발

| 용도 | 명령 |
|---|---|
| 검사 | `game/tools/check.ps1` |
| 폰 테스트 (빌드+서버+터널) | `game/tools/play.ps1` |
| 밸런스 100판 | `game/tools/balance_test.ps1` |

Godot 4.7.2 필요. 진행 상황은 `docs/보고.md`, 할 일은 `docs/backlog.md`.
