# -*- coding: utf-8 -*-
"""안드로이드 아이콘과 구글플레이 등록 그림을 기존 도트 원본에서 만든다 (새로 그리지 않음).

실행: python art/build_store_assets.py   (Pillow 필요)
결과: game/assets/android/ (앱 아이콘), art/store/ (스토어 등록용)
"""
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UI = os.path.join(ROOT, "game", "assets", "ui")
APP = os.path.join(ROOT, "game", "assets", "android")
STORE = os.path.join(ROOT, "art", "store")
os.makedirs(APP, exist_ok=True)
os.makedirs(STORE, exist_ok=True)

icon = Image.open(os.path.join(UI, "ui_all_appicon.png")).convert("RGBA")
BG = icon.getpixel((0, 0))


def on_bg(size, scale):
    out = Image.new("RGBA", (size, size), BG)
    big = icon.resize((24 * scale, 24 * scale), Image.NEAREST)
    out.paste(big, ((size - big.width) // 2,) * 2)
    return out


on_bg(192, 8).save(os.path.join(APP, "icon_192.png"))
on_bg(512, 21).save(os.path.join(STORE, "icon_512.png"))

# 적응형 아이콘 432px: 가운데 지름 264px 만 항상 보인다 → 방패(19x20)를 9배로
shield = icon.copy()
shield.putdata([(0, 0, 0, 0) if p == BG else p for p in icon.get_flattened_data()])
shield = shield.crop(shield.getbbox())
shield = shield.resize((shield.width * 9, shield.height * 9), Image.NEAREST)
pos = ((432 - shield.width) // 2, (432 - shield.height) // 2)
fg = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
fg.paste(shield, pos)
fg.save(os.path.join(APP, "adaptive_fg_432.png"))
Image.new("RGBA", (432, 432), BG).save(os.path.join(APP, "adaptive_bg_432.png"))
mono = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
mono.paste(Image.new("RGBA", shield.size, (255, 255, 255, 255)), pos, shield.getchannel("A"))
mono.save(os.path.join(APP, "adaptive_mono_432.png"))

# 대표 이미지 1024x500: 시작 화면 그림의 유닛(오른쪽)을 어둠으로 흘리고 제목 글자(왼쪽)를 얹는다
title = Image.open(os.path.join(UI, "ui_all_battle_title.png")).convert("RGB")
feat = Image.new("RGB", (1024, 500), BG[:3])
fade = Image.new("L", (660, 500), 255)
for x in range(200):
    fade.paste(x * 255 // 200, (x, 0, x + 1, 500))
feat.paste(title.crop((30, 345, 690, 845)), (364, 0), fade)
text = title.crop((120, 50, 600, 325))
mask = text.convert("RGB").getchannel("R").point(lambda v: 255 if v > 120 else 0)
mask.paste(0, (212, 140, 264, 275))  # 글자 사이의 꽃
mask.paste(0, (385, 60, 480, 275))  # 글자 오른쪽 풀숲·장식 선
mask.paste(0, (0, 60, 98, 110))  # 왼쪽 장식 선
mask.paste(0, (377, 240, 385, 275))
feat.paste(text, (10, 112), mask)
feat.save(os.path.join(STORE, "feature_1024x500.png"))
