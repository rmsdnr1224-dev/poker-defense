# -*- coding: utf-8 -*-
"""게임에 실제로 쓰이는 글자만 남겨 폰트를 줄인다 (웹 첫 접속 용량 절감).

원본: assets_src/fonts/   결과: game/fonts/
글자 수집: game/**/*.gd 의 문자열 리터럴 + game/assets/credits.txt + *.tscn + ASCII

NanumGothic 은 OFL 의 Reserved Font Name("Nanum", "NanumGothic" 등)이 걸려 있어
수정본(서브셋)은 그 이름을 쓸 수 없다 → 이름을 바꿔서 내보낸다.
NotoSansSymbols2 는 Reserved Font Name 이 없어 이름 그대로 둔다.

실행: python game/tools/subset_fonts.py
"""
import io, os, re, sys

from fontTools.ttLib import TTFont
from fontTools.subset import Subsetter, Options

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "assets_src", "fonts")
DST = os.path.join(ROOT, "game", "fonts")

# 코드에 안 보이지만 화면에 나올 수 있는 글자 (숫자·기호·문장부호)
EXTRA = (
    "".join(chr(c) for c in range(0x20, 0x7F))
    + "←↑→↓●○◆◇■□▲△▼▽★☆♠♥♦♣▶◀⏸⏵…·—–‘’“”×÷±≤≥≠°％"
)

LIT = re.compile(r'"(?:[^"\\]|\\.)*"', re.S)


def read(path):
    return io.open(path, encoding="utf-8", errors="replace").read()


def collect():
    chars = set(EXTRA)
    used = []
    for base, _, files in os.walk(os.path.join(ROOT, "game")):
        if os.sep + ".godot" in base or os.sep + "build" in base:
            continue
        for fn in files:
            p = os.path.join(base, fn)
            if fn.endswith(".gd"):
                for lit in LIT.findall(read(p)):
                    chars.update(lit[1:-1])
                used.append(p)
            elif fn.endswith((".tscn", ".tres")) or fn == "credits.txt":
                chars.update(read(p))
                used.append(p)
    chars.discard("\n")
    chars.discard("\r")
    chars.discard("\t")
    return chars, used


def rename(font, family, style):
    full = "%s %s" % (family, style)
    ps = full.replace(" ", "")
    for rec in font["name"].names:
        nid = rec.nameID
        if nid == 1:
            rec.string = family
        elif nid == 2:
            rec.string = style
        elif nid == 3:
            rec.string = ps
        elif nid == 4:
            rec.string = full
        elif nid == 6:
            rec.string = ps
        elif nid in (16, 17):
            rec.string = family if nid == 16 else style


def shrink(src_name, dst_name, chars, family=None, style="Bold"):
    src, dst = os.path.join(SRC, src_name), os.path.join(DST, dst_name)
    font = TTFont(src, recalcTimestamp=False)  # 저장할 때 시각을 다시 쓰지 않게
    opts = Options()
    opts.ignore_missing_unicodes = True
    opts.name_IDs = ["*"]
    opts.name_legacy = True
    opts.notdef_outline = True
    opts.drop_tables += ["DSIG"]
    sub = Subsetter(options=opts)
    sub.populate(unicodes=[ord(c) for c in chars])
    sub.subset(font)
    if family:
        rename(font, family, style)
    # 돌릴 때마다 바이트가 달라지지 않게 내부 시각을 고정한다 (git 에 의미 없는 차이가 안 남도록)
    font["head"].created = font["head"].modified = 0
    font.save(dst)
    return os.path.getsize(src), os.path.getsize(dst), dst


def covered(path):
    f = TTFont(path)
    out = set()
    for table in f["cmap"].tables:
        out.update(table.cmap.keys())
    return out


def main():
    chars, used = collect()
    print("글자 %d자, 파일 %d개에서 수집" % (len(chars), len(used)))

    results = [
        shrink("NanumGothic-Bold.ttf", "PokerDefenseSans-Bold.ttf", chars,
               family="PokerDefense Sans", style="Bold"),
        shrink("NotoSansSymbols2-Regular.ttf", "NotoSansSymbols2-Regular.ttf", chars),
    ]
    before = after = 0
    for a, b, p in results:
        print("  %-34s %8d -> %7d bytes" % (os.path.basename(p), a, b))
        before += a
        after += b
    print("합계 %d -> %d bytes (%.1fMB 절감)" % (before, after, (before - after) / 1048576.0))

    # 확인: 모든 글자가 두 폰트 중 하나에는 있어야 한다 (없으면 네모로 나온다)
    have = set()
    for _, _, p in results:
        have |= covered(p)
    missing = sorted(c for c in chars if ord(c) not in have)
    if missing:
        print("경고: 원본에 없던 글자 %d자 (원본 폰트가 지원하지 않음): %s"
              % (len(missing), "".join(missing[:60])))
    else:
        print("확인: 수집한 글자 전부 포함됨")
    return 0


if __name__ == "__main__":
    sys.exit(main())
