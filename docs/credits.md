# 외부 에셋 크레딧

| 게임 안 파일 | 원본 이름 | 작가 | 링크 | 라이선스 | 수정 여부 |
|---|---|---|---|---|---|
| game/assets/bgm/menu.ogg | peasantry.ogg (Peasant Theme) | nihilocrat | https://opengameart.org/content/peasant-theme | CC0 | 없음 (파일명만 변경) |
| game/assets/bgm/battle.ogg | Medieval fair loop.ogg | Woli34 | https://opengameart.org/content/medieval-fair-loop | CC0 | 없음 (파일명만 변경) |
| game/fonts/PokerDefenseSans-Bold.ttf | NanumGothic-Bold.ttf (나눔고딕 Bold) | NHN Corporation | https://hangeul.naver.com/font | OFL 1.1 | **있음** — 쓰는 글자만 남긴 서브셋. OFL 의 Reserved Font Name("Nanum" 계열) 때문에 수정본은 그 이름을 쓸 수 없어 `PokerDefense Sans` 로 변경 |
| game/fonts/NotoSansSymbols2-Regular.ttf | 같음 | Noto Project Authors | https://github.com/notofonts/symbols | OFL 1.1 | **있음** — 쓰는 글자만 남긴 서브셋 (Reserved Font Name 이 없어 이름은 유지) |
| game/assets/sfx/btn.ogg | click_002.ogg (Interface Sounds) | Kenney Vleugels | https://kenney.nl/assets/interface-sounds | CC0 | 없음 (파일명만 변경) |
| game/assets/sfx/card.ogg | card-slide-1.ogg (Casino Audio) | Kenney Vleugels | https://kenney.nl/assets/casino-audio | CC0 | 없음 (파일명만 변경) |
| game/assets/sfx/swap.ogg | card-shove-1.ogg (Casino Audio) | Kenney Vleugels | https://kenney.nl/assets/casino-audio | CC0 | 없음 (파일명만 변경) |
| game/assets/sfx/place.ogg | chip-lay-1.ogg (Casino Audio) | Kenney Vleugels | https://kenney.nl/assets/casino-audio | CC0 | 없음 (파일명만 변경) |
| game/assets/sfx/summon.ogg | confirmation_001.ogg (Interface Sounds) | Kenney Vleugels | https://kenney.nl/assets/interface-sounds | CC0 | 없음 (파일명만 변경) |
| game/assets/sfx/big.ogg | impactBell_heavy_000.ogg (Impact Sounds) | Kenney Vleugels | https://kenney.nl/assets/impact-sounds | CC0 | 없음 (파일명만 변경) |
| game/assets/sfx/boss.ogg | impactMetal_heavy_000.ogg (Impact Sounds) | Kenney Vleugels | https://kenney.nl/assets/impact-sounds | CC0 | 없음 (파일명만 변경) |
| game/assets/sfx/over.ogg | bong_001.ogg (Interface Sounds) | Kenney Vleugels | https://kenney.nl/assets/interface-sounds | CC0 | 없음 (파일명만 변경) |
| game/fonts/FourKingsPixel.ttf | 같음 (art/preview/ 사본 포함) | 이 프로젝트에서 자체 제작 (GPT) | - | 자체 제작 | - |


효과음은 위 표의 kenney.nl CC0 음원(ogg) 8개입니다. 원본 zip 3개는 `assets_src/external/kenney.nl/` 에 그대로 두었습니다.
유닛 공격 소리 4개(`slash` `arrow` `magic` `hit`)는 자체 합성 wav 를 그대로 씁니다 (`art/build_sfx.py`, 저작권 없음).
kenney 음원으로 바꿔 봤으나 합성음이 더 낫다는 판단(2026-12-16). `hit` 은 칩벽 피격에도 함께 쓰입니다.

배경음은 위 표의 OpenGameArt CC0 곡입니다 (원본은 `assets_src/external/opengameart.org/`).

글꼴 원본은 `assets_src/fonts/` 에 있고, 서브셋은 `game/tools/subset_fonts.py` 로 다시 만듭니다.
OFL 전문은 `game/fonts/OFL-NanumGothic.txt` · `game/fonts/OFL-NotoSansSymbols2.txt` 로 게임에 함께 배포됩니다.
