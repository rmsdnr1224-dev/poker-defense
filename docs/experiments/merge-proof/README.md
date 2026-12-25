# 조합 규칙 증명 실험 (AnTT)

게임과는 분리된 실험이다. 게임 빌드에는 쓰이지 않는다.

[Rattle](https://github.com/anthropics/rattle)이 규칙과 증명을 적는 데 쓰는 증명 검사기 AnTT로 조합 규칙을 옮겨 적고 증명했다. Rattle 컴파일러 자체는 빌드에 12코어·32GB로 4~6시간이 필요해 쓰지 않았다. 그래서 Rattle 프로그램은 만들지 않았고, 규칙만 다뤘다.

원본은 `codex/merge-plus-practice` 브랜치 d84036e의 `game.gd`(`_merge_materials`, `_confirm_merge`)와 `balance.gd`(`MERGE_*`)다.

## 증명한 것

아래 1~5는 합치는 수, 최대 단계, 전장 크기가 얼마든 성립한다.

| 정리 (`src/Proofs.antt`) | 뜻 |
|---|---|
| `units_drop` | 조합에 성공하면 유닛이 정확히 재료 수만큼 줄고, 실패하면 전장이 그대로다 |
| `originals_kept` | 유닛이 복제되거나 사라지지 않는다. 강화 유닛을 원본 수로 풀어 세면 문양·족보·병과별 수가 조합 전후로 같다 |
| `capped_merges` | 몇 번을 조합해도 최대 단계를 넘지 않는다 |
| `each_cell` | 고른 칸은 같은 유닛이 한 단계 오르고, 재료 칸은 비고, 나머지 칸은 그대로다 |
| `merge_works` | 재료가 충분하고 최대 단계 미만이면 조합이 반드시 된다 |

`src/Balance.antt`는 유닛 한 기의 한 대 피해를 "합치기 전 두 기의 피해 합"과 비교한다. 방어력과 최소 피해 25%를 넣은 식이다.

- +1은 두 기의 합과 같고, 방어력이 있으면 같거나 더 세다.
- +2는 방어력이 얼마든 +1 두 기의 합보다 세질 수 없다. +3은 +2 두 기의 합보다 항상 약하다.
- 3기 조합으로 바꾸면 방어력이 없을 때 +1부터 모든 단계가 합보다 약하다. 방어력이 있을 때는 증명하지 않았다.

## 증명하지 않은 것

- 실제 GDScript. 사람이 옮겨 적은 규칙만 증명했으므로 코드가 바뀌면 `src/Rules.antt`도 고쳐야 한다.
- 정비 시간 조건, 연습판 조건, 저장, 화면, 전투.

## 다시 돌리기

```sh
git clone https://github.com/anthropics/rattle
(cd rattle/antt && cargo build --release -p antt -p antt-core)   # 4코어에서 약 18분
ANTT_REPO=$PWD/rattle/antt ./check.sh
```

확인에 쓴 Rattle 커밋은 3237c1496bb7566637d2bacf51c67d8c984d4e56이다. `check.sh`는 규칙을 일부러 다섯 가지로 망가뜨려 증명이 거부되는지도 확인한다. 3기로 바꾸려면 `src/Rules.antt`의 `MATERIALS`를 2로 고친다.
