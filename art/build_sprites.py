"""격자 txt -> 게임용 PNG 시트 빌드 (백로그 A1).

사용법:  python art/build_sprites.py
입력:    art/pixel/*.txt       (기호 격자. 기호표는 docs/art/pixel-symbols.md)
출력:    game/assets/<종류>/*.png   동작별 가로 한 줄 시트 (1배 원본)
         art/preview/*_x8.png       8배 확대 검수용
         art/preview/_contact_units_x3.png  유닛 전체를 칸 30 논리px·화면 배율 3으로 본 검수 시트

규격 근거: docs/art/style-guide-v2.md 1-3·4-6·7-1, docs/decisions.md 12·15·33
빌드 후 자체 검사(크기·투명·팔레트 밖 색·사방 1px 여백)를 자동으로 돌린다.
"""

from pathlib import Path
import sys
from PIL import Image

sys.stdout.reconfigure(encoding="utf-8", errors="replace")  # 콘솔 코드페이지 무관하게 한글 출력

ROOT = Path(__file__).resolve().parent.parent
GPL = ROOT / "docs" / "art" / "poker-defense.gpl"
PIXEL = ROOT / "art" / "pixel"
PREVIEW = ROOT / "art" / "preview"
ASSETS = ROOT / "game" / "assets"

# 기호 = 팔레트 순서. 0~9 -> 팔레트 01~10, a~z -> 11~36, A~G -> 37~43. '.' = 투명
SYMBOLS = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFG"
TRANSPARENT = "."

# 문양 자리표시자: R = 문양 어둠, S = 문양 기본, T = 문양 밝음, '*' = 5x5 문양 기호 자리
SUIT_RAMP = {"spade": "abd", "heart": "efg", "club": "hij", "diamond": "klm"}
SUIT_ORDER = ["spade", "heart", "club", "diamond"]  # ui_all_suits_5x5.txt 프레임 순서
MARK_INK = "9"  # 문양 기호 색 = 10 빛 (style-guide-v2 3-1)
OUTLINE = "1"   # 02 외곽선
OUTLINE_DIRECTIVE = "# 외곽선 자동"  # txt에 이 줄이 있으면 1px 외곽선을 자동으로 두른다

FOLDER = {"unit": "units", "rankmark": "units", "enemy": "enemies", "boss": "bosses",
          "ui": "ui", "card": "cards", "fx": "fx", "map": "map", "wall": "map"}
# 종류별 허용 캔버스 크기 (style-guide-v2 1-3)
SIZE = {"unit": [(24, 24)], "rankmark": [(24, 24)], "enemy": [(16, 16)],
        "boss": [(48, 48), (48, 56)]}
MARGIN = {"unit": 1, "boss": 1}  # 사방 1px 비움 (등급 테두리 셰이더 자리)

FELT = (30, 59, 51)        # 28 펠트 — 미리보기 배경 (전장 바닥색)
NIGHT = (14, 16, 20)       # 01 밤 — 프레임 구분선
FELT_LIGHT = (46, 85, 70)  # 29 펠트 밝음 — 칸 격자


def load_palette():
    """poker-defense.gpl -> {기호: (r,g,b)}"""
    cols = []
    for line in GPL.read_text(encoding="utf-8").splitlines():
        if not line or line.startswith(("GIMP", "Name:", "Columns:", "#")):
            continue
        p = line.split()
        cols.append((int(p[0]), int(p[1]), int(p[2])))
    assert len(cols) == len(SYMBOLS), f"팔레트가 {len(cols)}색 — 기호표는 {len(SYMBOLS)}색 기준"
    return dict(zip(SYMBOLS, cols))


PAL = load_palette()


def parse(path):
    """txt -> [프레임], 프레임 = 같은 길이의 문자열 목록. '#' 주석, '---' 프레임 구분."""
    frames, cur = [], []
    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.rstrip()
        if line.startswith("#") or not line.strip():
            continue
        if set(line.strip()) == {"-"}:
            if cur:
                frames.append(cur)
                cur = []
            continue
        cur.append(line)
    if cur:
        frames.append(cur)
    assert frames, f"{path.name}: 프레임이 없음"
    w = max(len(r) for f in frames for r in f)
    out = []
    for f in frames:
        out.append([r.ljust(w, TRANSPARENT) for r in f])
    h = len(out[0])
    for i, f in enumerate(out):
        assert len(f) == h, f"{path.name}: {i + 1}번 프레임 높이가 {len(f)} (1번은 {h})"
    return out


def suit_masks():
    """ui_all_suits_5x5.txt에서 문양별 5x5 마스크를 읽어 온다 (기호 모양의 단일 출처)."""
    frames = parse(PIXEL / "ui_all_suits_5x5.txt")
    assert len(frames) == 4, "ui_all_suits_5x5.txt는 프레임 4개(♠♥♣♦)"
    masks = {}
    for suit, f in zip(SUIT_ORDER, frames):
        assert len(f) == 5 and len(f[0]) == 5, "문양 기호는 5x5"
        masks[suit] = [[c != TRANSPARENT for c in row] for row in f]
    return masks


def apply_suit(frames, suit, masks, name):
    """R/S/T 자리표시자를 문양 램프로, '*' 5x5 블록을 문양 기호로 바꾼다."""
    dark, base, light = SUIT_RAMP[suit]
    out = []
    for frame in frames:
        grid = [list(r) for r in frame]
        stars = [(y, x) for y, r in enumerate(grid) for x, c in enumerate(r) if c == "*"]
        if stars:
            y0 = min(y for y, _ in stars)
            x0 = min(x for _, x in stars)
            assert len(stars) == 25 and max(y for y, _ in stars) == y0 + 4 \
                and max(x for _, x in stars) == x0 + 4, f"{name}: '*' 문양 자리는 5x5 꽉 찬 블록이어야 함"
            for y, x in stars:
                grid[y][x] = MARK_INK if masks[suit][y - y0][x - x0] else "S"
        trans = {"R": dark, "S": base, "T": light}
        out.append(["".join(trans.get(c, c) for c in row) for row in grid])
    return out


def add_outline(frames):
    """바깥 1px 외곽선을 두른다 (상하좌우 4방향, 대각선 없음 — style-guide-v2 4-3 3단계)."""
    out = []
    for f in frames:
        h, w = len(f), len(f[0])
        g = [list(r) for r in f]
        for y in range(h):
            for x in range(w):
                if f[y][x] != TRANSPARENT:
                    continue
                if any(0 <= y + dy < h and 0 <= x + dx < w
                       and f[y + dy][x + dx] not in (TRANSPARENT, OUTLINE)
                       for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    g[y][x] = OUTLINE
        out.append(["".join(r) for r in g])
    return out


def render(frames, name):
    """프레임들을 가로 한 줄 시트 PNG로 저장하고 (경로, 폭, 높이, 장수)를 돌려준다."""
    kind = name.split("_")[0]
    h, w = len(frames[0]), len(frames[0][0])
    img = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, frame in enumerate(frames):
        for y, row in enumerate(frame):
            for x, c in enumerate(row):
                if c == TRANSPARENT:
                    continue
                assert c in PAL, f"{name}: {y + 1}행 {x + 1}열의 '{c}'는 기호표에 없음"
                img.putpixel((i * w + x, y), PAL[c] + (255,))
    out = ASSETS / FOLDER.get(kind, "misc") / f"{name}.png"
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out)
    save_preview(img, w, len(frames), name)
    return out, w, h, len(frames)


def save_preview(sheet, fw, n, name, scale=8):
    bg = Image.new("RGBA", (sheet.width * scale, sheet.height * scale), FELT + (255,))
    bg.alpha_composite(sheet.resize((sheet.width * scale, sheet.height * scale), Image.NEAREST))
    for i in range(1, n):  # 프레임 구분선
        for y in range(bg.height):
            bg.putpixel((i * fw * scale, y), NIGHT + (255,))
    PREVIEW.mkdir(parents=True, exist_ok=True)
    bg.save(PREVIEW / f"{name}_x8.png")


def contact_units(scale=3, cell=30):
    """유닛 첫 프레임을 칸 30 논리px·배율 3(실제 화면 크기)으로 모아 본다. 행=병과, 열=왕."""
    roles = ["melee", "ranged", "magic"]
    sheets = {}
    for suit in SUIT_ORDER:
        for role in roles:
            p = ASSETS / "units" / f"unit_{suit}_{role}_idle.png"
            if p.exists():
                sheets[(suit, role)] = Image.open(p).convert("RGBA")
    if not sheets:
        return None
    c = cell * scale
    img = Image.new("RGBA", (c * 4, c * 3), FELT + (255,))
    for gx in range(4):  # 칸 격자
        for y in range(img.height):
            img.putpixel((gx * c, y), FELT_LIGHT + (255,))
    for gy in range(3):
        for x in range(img.width):
            img.putpixel((x, gy * c), FELT_LIGHT + (255,))
    for (suit, role), sh in sheets.items():
        fw = sh.height  # 정사각 프레임
        first = sh.crop((0, 0, fw, sh.height)).resize((fw * scale, sh.height * scale), Image.NEAREST)
        gx, gy = SUIT_ORDER.index(suit), roles.index(role)
        img.alpha_composite(first, (gx * c + (c - first.width) // 2, gy * c + (c - first.height) - scale))
    PREVIEW.mkdir(parents=True, exist_ok=True)
    out = PREVIEW / "_contact_units_x3.png"
    img.save(out)
    return out


def contact_scale(scale=3, cell=30):
    """유닛·일반 적·숙적을 한 줄에 나란히 — 칸 30 논리px 격자 위에서 크기 비교 (실제 화면 배율 3)."""
    want = [("units", "unit_heart_melee_idle"), ("enemies", "enemy_all_soldier_walk"),
            ("bosses", "boss_spade_goliath_walk"), ("bosses", "boss_heart_widukind_walk"),
            ("bosses", "boss_diamond_vercingetorix_walk"), ("bosses", "boss_club_darius_walk")]
    got = [(f, Image.open(ASSETS / d / f"{f}.png").convert("RGBA"))
           for d, f in want if (ASSETS / d / f"{f}.png").exists()]
    if not got:
        return None
    pad, base = 4, 52
    wide = sum(sh.height + pad for _, sh in got) + pad
    wide = -(-wide // cell) * cell  # 칸 단위로 올림
    img = Image.new("RGBA", (wide * scale, (base + 4) * scale), FELT + (255,))
    for gx in range(0, wide * scale, cell * scale):  # 배치 칸 격자
        for y in range(img.height):
            img.putpixel((gx, y), FELT_LIGHT + (255,))
    for x in range(img.width):  # 바닥선
        img.putpixel((x, base * scale), FELT_LIGHT + (255,))
    cx = pad
    for _, sh in got:
        fw = sh.height
        f0 = sh.crop((0, 0, fw, sh.height)).resize((fw * scale, sh.height * scale), Image.NEAREST)
        img.alpha_composite(f0, (cx * scale, base * scale - f0.height))
        cx += fw + pad
    out = PREVIEW / "_contact_scale_x3.png"
    img.save(out)
    # 실루엣 검사: 전부 검게 칠해도 무엇인지 알아볼 수 있어야 한다 (references.md 참고)
    sil = img.copy()
    px = sil.load()
    base_rgb = FELT + (255,)
    grid_rgb = FELT_LIGHT + (255,)
    for y in range(sil.height):
        for x in range(sil.width):
            if px[x, y] not in (base_rgb, grid_rgb):
                px[x, y] = NIGHT + (255,)
    sil.save(PREVIEW / "_contact_silhouette_x3.png")
    return out


def nine_slice(img, w, h, m):
    """9-slice를 실제 쓰는 크기로 늘려 본다 (모서리 m px 고정, 가운데만 늘어남). 검수 전용."""
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    sw, sh = img.size
    for (sx0, sx1, dx0, dx1) in ((0, m, 0, m), (m, sw - m, m, w - m), (sw - m, sw, w - m, w)):
        for (sy0, sy1, dy0, dy1) in ((0, m, 0, m), (m, sh - m, m, h - m), (sh - m, sh, h - m, h)):
            part = img.crop((sx0, sy0, sx1, sy1))
            if dx1 > dx0 and dy1 > dy0:
                out.paste(part.resize((dx1 - dx0, dy1 - dy0), Image.NEAREST), (dx0, dy0))
    return out


def contact_ui(scale=3):
    """A5 UI를 실제 화면 배율 3으로 한 장에 모은다. 9-slice는 실제 쓰는 크기로 늘려서 보여 준다."""
    def load(folder, name):
        p = ASSETS / folder / f"{name}.png"
        return Image.open(p).convert("RGBA") if p.exists() else None

    img = Image.new("RGBA", (300 * scale, 156 * scale), FELT + (255,))

    def put(im, x, y):
        if im:
            img.alpha_composite(im.resize((im.width * scale, im.height * scale), Image.NEAREST),
                                (x * scale, y * scale))

    def strip(sheet, fw, x, y, gap=3):
        if not sheet:
            return x
        for i in range(sheet.width // fw):
            put(sheet.crop((i * fw, 0, (i + 1) * fw, sheet.height)), x, y)
            x += fw + gap
        return x + 6

    put(load("cards", "card_all_front"), 4, 4)
    put(load("cards", "card_all_back"), 50, 4)
    put(load("ui", "ui_all_logo_frame"), 96, 4)
    for i, nm in enumerate(["normal", "go", "danger", "press"]):          # 버튼: 64x20으로 늘림
        b = load("ui", f"ui_all_btn_{nm}")
        if b:
            put(nine_slice(b, 64, 20, 4), 4 + i * 68, 64)
    for i, nm in enumerate(["card", "confirm", "sell"]):                   # 패널: 60x40으로 늘림
        p = load("ui", f"ui_all_panel_{nm}")
        if p:
            put(nine_slice(p, 60, 40, 6), 4 + i * 66, 90)
    strip(load("ui", "ui_all_suits_7x7"), 7, 206, 96, 4)                   # ♠♥♣♦ 7x7 (모양 비교)
    strip(load("ui", "ui_all_suits_5x5"), 5, 206, 112, 6)                  # 같은 줄 아래 5x5
    x = strip(load("ui", "ui_all_hud"), 12, 4, 136)
    x = strip(load("ui", "ui_all_role12"), 12, x, 136)
    x = strip(load("ui", "ui_all_role8"), 8, x, 140)
    strip(load("ui", "ui_all_medal"), 12, x, 136)
    out = PREVIEW / "_contact_ui_x3.png"
    img.save(out)
    return out


def contact_a7(scale=3):
    """A7 검수: 리본에 초상을 얹은 모습 + 초상 4명 + 터짐 빛 4프레임 (실제 화면 배율 3)."""
    def load(folder, name):
        p = ASSETS / folder / f"{name}.png"
        return Image.open(p).convert("RGBA") if p.exists() else None

    rib = load("ui", "ui_all_boss_ribbon")
    faces = [(s, load("ui", f"ui_{s}_{n}_face")) for s, n in
             [("spade", "goliath"), ("heart", "widukind"),
              ("diamond", "vercingetorix"), ("club", "darius")]]
    burst = load("fx", "fx_all_burst")
    if not rib:
        return None
    img = Image.new("RGBA", (270 * scale, 158 * scale), FELT + (255,))

    def put(im, x, y):
        if im:
            img.alpha_composite(im.resize((im.width * scale, im.height * scale), Image.NEAREST),
                                (x * scale, y * scale))

    put(rib, 35, 6)                       # 리본
    put(faces[0][1], 41, 4)               # 초상이 리본 위아래로 2px 넘치게 (ui-spec.md 좌표)
    for i, (_, f) in enumerate(faces):    # 초상 4명
        put(f, 35 + i * 40, 44)
    if burst:
        for i in range(burst.width // 64):
            put(burst.crop((i * 64, 0, (i + 1) * 64, 64)), 2 + i * 67, 86)
    out = PREVIEW / "_contact_a7_x3.png"
    img.save(out)
    return out


def contact_icon():
    """앱 아이콘 검수: 24x24 원본을 실제 쓰는 크기로 키워 나란히 (전부 정수배라 안 흐려진다)."""
    p = ASSETS / "ui" / "ui_all_appicon.png"
    if not p.exists():
        return None
    ic = Image.open(p).convert("RGBA")
    sizes = [24, 48, 72, 96, 192]
    pad = 8
    img = Image.new("RGBA", (sum(sizes) + pad * (len(sizes) + 1), 192 + pad * 2), (44, 48, 60, 255))
    x = pad
    for s in sizes:
        img.alpha_composite(ic.resize((s, s), Image.NEAREST), (x, img.height - pad - s))
        x += s + pad
    out = PREVIEW / "_contact_appicon.png"
    img.save(out)
    return out


def derive_minis(win=(4, 4, 20, 20)):
    """대기 줄용 16x16 미니 아이콘 12장 — 유닛 대기 1프레임에서 얼굴·방패 부분만 잘라 낸다.
    (축소하지 않는다 — style-guide-v2 5-3). 유닛 격자를 고치면 자동으로 따라 바뀐다."""
    made = []
    for p in sorted((ASSETS / "units").glob("unit_*_idle.png")):
        sh = Image.open(p).convert("RGBA")
        icon = sh.crop(win)
        out = ASSETS / "ui" / (p.stem.replace("unit_", "ui_").replace("_idle", "_mini") + ".png")
        icon.save(out)
        save_preview(icon, icon.width, 1, out.stem)
        made.append(out)
    return made


def contact_rank(scale=3, cell=30):
    """등급 받침 10개를 유닛 발밑에 깔아 한 줄로 비교 (실제 화면 배율 3). 피벗: 유닛 (12,22), 받침 (14,4)."""
    bp = ASSETS / "fx" / "fx_all_rank_base.png"
    up = ASSETS / "units" / "unit_heart_melee_idle.png"
    if not (bp.exists() and up.exists()):
        return None
    base, unit = Image.open(bp).convert("RGBA"), Image.open(up).convert("RGBA")
    bw = 28
    n = base.width // bw
    img = Image.new("RGBA", (cell * n * scale, cell * scale), FELT + (255,))
    for gx in range(0, img.width, cell * scale):
        for y in range(img.height):
            img.putpixel((gx, y), FELT_LIGHT + (255,))
    u0 = unit.crop((0, 0, unit.height, unit.height))
    for i in range(n):
        cx, baseline = i * cell + cell // 2, 27
        b = base.crop((i * bw, 0, (i + 1) * bw, base.height))
        img.alpha_composite(b.resize((bw * scale, base.height * scale), Image.NEAREST),
                            ((cx - 14) * scale, (baseline - 4) * scale))
        img.alpha_composite(u0.resize((u0.width * scale, u0.height * scale), Image.NEAREST),
                            ((cx - 12) * scale, (baseline - 22) * scale))
    out = PREVIEW / "_contact_rank_x3.png"
    img.save(out)
    return out


RANK_TAGS = ["hc", "1p", "2p", "3k", "st", "fl", "fh", "4k", "sf", "rsf"]


def contact_rankmark(scale=3, cell=30):
    """등급 장식 덧그림 10장 대조 시트. 윗줄 = 받침+유닛+덧그림 (실제 화면 배율 3),
    아랫줄 = 같은 그림을 12px로 줄여 다시 키운 것 (멀리서 구분되는지 확인용)."""
    up = ASSETS / "units" / "unit_heart_melee_idle.png"
    bp = ASSETS / "fx" / "fx_all_rank_base.png"
    marks = [(t, ASSETS / "units" / f"rankmark_all_{t}.png") for t in RANK_TAGS]
    if not (up.exists() and all(p.exists() for _, p in marks)):
        return None
    unit = Image.open(up).convert("RGBA")
    u0 = unit.crop((0, 0, unit.height, unit.height))
    base = Image.open(bp).convert("RGBA") if bp.exists() else None
    bw = 28
    img = Image.new("RGBA", (cell * len(marks) * scale, cell * 2 * scale), FELT + (255,))
    for gx in range(0, img.width, cell * scale):
        for y in range(img.height):
            img.putpixel((gx, y), FELT_LIGHT + (255,))
    for i, (_, p) in enumerate(marks):
        cx, baseline = i * cell + cell // 2, 27
        # 한 칸을 논리 좌표로 먼저 합성해 두고, 원래 크기 / 12px 축소를 둘 다 보여 준다
        cellimg = Image.new("RGBA", (cell, cell), (0, 0, 0, 0))
        if base:
            cellimg.alpha_composite(base.crop((i * bw, 0, (i + 1) * bw, base.height)),
                                    (cell // 2 - 14, baseline - 4))
        cellimg.alpha_composite(u0, (cell // 2 - 12, baseline - 22))
        cellimg.alpha_composite(Image.open(p).convert("RGBA"), (cell // 2 - 12, baseline - 22))
        img.alpha_composite(cellimg.resize((cell * scale, cell * scale), Image.NEAREST),
                            (i * cell * scale, 0))
        far = cellimg.resize((cell // 2, cell // 2), Image.BOX)  # 24px 그림 -> 12px
        img.alpha_composite(far.resize((cell * scale, cell * scale), Image.NEAREST),
                            (i * cell * scale, cell * scale))
    PREVIEW.mkdir(parents=True, exist_ok=True)
    out = PREVIEW / "_contact_rankmark_x3.png"
    img.save(out)
    return out


def verify(path, w, h, n):
    """자체 검사: 시트 크기, 팔레트 밖 색 없음, 반투명 없음, 종류별 캔버스·여백 규격."""
    kind = path.name.split("_")[0]
    img = Image.open(path).convert("RGBA")
    assert img.size == (w * n, h), f"{path.name}: 크기 {img.size} != {(w * n, h)}"
    if kind in SIZE:
        assert (w, h) in SIZE[kind], f"{path.name}: 프레임 {w}x{h}는 {kind} 규격 {SIZE[kind]}이 아님"
    rgbs = set(PAL.values())
    opaque = 0
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = img.getpixel((x, y))
            assert a in (0, 255), f"{path.name}: ({x},{y}) 반투명 픽셀 (도트는 켜고 끄기만)"
            if a:
                opaque += 1
                assert (r, g, b) in rgbs, f"{path.name}: ({x},{y}) 팔레트 밖 색 #{r:02X}{g:02X}{b:02X}"
    # 등급 덧그림만 예외: 노페어는 '장식 없음' = 완전 투명 1장이 정답
    assert opaque or kind == "rankmark", f"{path.name}: 전부 투명"
    m = MARGIN.get(kind)
    warn = []
    if m:
        for i in range(n):
            box = [(x, y) for y in range(h) for x in range(w)
                   if img.getpixel((i * w + x, y))[3]]
            assert min(x for x, _ in box) >= m and max(x for x, _ in box) <= w - 1 - m \
                and min(y for _, y in box) >= m and max(y for _, y in box) <= h - 1 - m, \
                f"{path.name}: {i + 1}번 프레임이 사방 {m}px 여백을 침범 (등급 테두리 자리)"
            if max(y for _, y in box) != h - 1 - m:
                warn.append(f"{path.name}: {i + 1}번 프레임 발밑이 y={h - 1 - m}에 닿지 않음 (피벗 어긋남 주의)")
    return opaque, warn


def main():
    txts = sorted(PIXEL.glob("*.txt"))
    if not txts:
        print(f"입력 없음: {PIXEL}")
        return 1
    masks = suit_masks()
    built, warns = [], []
    for t in txts:
        frames = parse(t)
        if OUTLINE_DIRECTIVE in t.read_text(encoding="utf-8"):
            frames = add_outline(frames)
        if "_any_" in t.stem:
            jobs = [(t.stem.replace("_any_", f"_{s}_"), apply_suit(frames, s, masks, t.stem))
                    for s in SUIT_ORDER]
        else:
            jobs = [(t.stem, frames)]
        for name, fr in jobs:
            path, w, h, n = render(fr, name)
            opaque, warn = verify(path, w, h, n)
            warns += warn
            built.append((path, w, h, n, opaque))
            print(f"  {path.relative_to(ROOT)}  {w}x{h} x{n}프레임  칠한 픽셀 {opaque}")
    minis = derive_minis()
    print(f"\n{len(txts)}개 txt -> {len(built)}장 시트 + 파생 미니 아이콘 {len(minis)}장. "
          "검사 통과 (크기·투명·팔레트·여백).")
    for c in (contact_units(), contact_scale(), contact_rank(), contact_rankmark(),
              contact_ui(), contact_a7(), contact_icon()):
        if c:
            print(f"검수 시트: {c.relative_to(ROOT)}")
    for w in warns:
        print(f"  [주의] {w}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
