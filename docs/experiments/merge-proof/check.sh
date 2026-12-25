#!/usr/bin/env bash
# 증명을 검사하고, 규칙을 일부러 망가뜨린 사본은 거부되는지 확인한다.
# 사용법: ANTT_REPO=<rattle 저장소 절대 경로>/antt ./check.sh
set -u
here=$(cd "$(dirname "$0")" && pwd)
: "${ANTT_REPO:?rattle 저장소의 antt 폴더를 ANTT_REPO 로 지정}"
antt=$ANTT_REPO/target/release/antt
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

copy() { # 이름
  mkdir -p "$work/$1"
  cp -r "$here/src" "$work/$1/src"
  printf '{"name": "poker_merge", "mounts": {"std": "%s/lib", "native": "%s/lib/native"}, "native-extensions": ["nat"]}\n' \
    "$ANTT_REPO" "$ANTT_REPO" > "$work/$1/antt-project.json"
}
run() { (cd "$work/$1" && "$antt" check src) > "$work/$1/log" 2>&1; }

copy ok
if run ok; then echo "통과: 원래 규칙의 모든 증명"; else cat "$work/ok/log"; exit 1; fi

fail=0
mutant() { # 이름, 설명, 원문, 바꾼 글
  copy "$1"
  python3 -I - "$work/$1/src/Rules.antt" "$3" "$4" <<'P' || { echo "바꿀 곳을 못 찾음: $2"; fail=1; return; }
import sys
path, old, new = sys.argv[1:]
text = open(path).read()
assert text.count(old) == 1
open(path, "w").write(text.replace(old, new))
P
  run "$1"
  code=$?
  if [ $code -eq 1 ]; then
    echo "거부됨(정상): $2 — $(grep -oE 'merge\.Proofs\.[A-Za-z_]+|Proofs\.antt:[0-9]+' "$work/$1/log" | sort -u | head -3 | tr '\n' ' ')"
  else
    echo "문제: '$2' 를 거르지 못함 (종료 코드 $code)"; fail=1
  fi
}
mutant m1 "+3 유닛도 조합됨" "cond (ltb u.plus max)" "cond (ltb u.plus (suc max))"
mutant m2 "문양이 달라도 재료가 됨" "eqb v.suit u.suit && " ""
mutant m3 "자기 자신을 재료로 셈" "not (eqb i c) && same v u" "same v u"
mutant m4 "재료를 지우지 않음(복제)" "erase is (set g i none)" "erase is g"
mutant m5 "한 번에 두 단계 오름" "plus = suc u.plus" "plus = suc (suc u.plus)"
exit $fail
