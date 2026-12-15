# 외부 에셋 크레딧

| 게임 안 파일 | 원본 이름 | 작가 | 링크 | 라이선스 | 수정 여부 |
|---|---|---|---|---|---|
| game/assets/bgm/menu.ogg | peasantry.ogg (Peasant Theme) | nihilocrat | https://opengameart.org/content/peasant-theme | CC0 | 없음 (파일명만 변경) |
| game/assets/bgm/battle.ogg | Medieval fair loop.ogg | Woli34 | https://opengameart.org/content/medieval-fair-loop | CC0 | 없음 (파일명만 변경) |
| game/fonts/PokerDefenseSans-Bold.ttf | NanumGothic-Bold.ttf (나눔고딕 Bold) | NHN Corporation | https://hangeul.naver.com/font | OFL 1.1 | **있음** — 쓰는 글자만 남긴 서브셋. OFL 의 Reserved Font Name("Nanum" 계열) 때문에 수정본은 그 이름을 쓸 수 없어 `PokerDefense Sans` 로 변경 |
| game/fonts/NotoSansSymbols2-Regular.ttf | 같음 | Noto Project Authors | https://github.com/notofonts/symbols | OFL 1.1 | **있음** — 쓰는 글자만 남긴 서브셋 (Reserved Font Name 이 없어 이름은 유지) |


효과음 `game/assets/sfx/*.wav` 은 외부 에셋이 아니라 자체 합성입니다 (`art/build_sfx.py`, 저작권 없음).

배경음은 위 표의 OpenGameArt CC0 곡입니다 (원본은 `assets_src/external/opengameart.org/`).

글꼴 원본은 `assets_src/fonts/` 에 있고, 서브셋은 `game/tools/subset_fonts.py` 로 다시 만듭니다.
OFL 전문은 `game/fonts/OFL-NanumGothic.txt` · `game/fonts/OFL-NotoSansSymbols2.txt` 로 게임에 함께 배포됩니다.
