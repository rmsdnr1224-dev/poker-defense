"""효과음 1차 합성기 (자체 제작, 저작권 없음). 실행: python art/build_sfx.py → game/assets/sfx/*.wav
Kenney 등 외부 소리로 바꾸려면 같은 이름의 wav 로 덮어쓰면 된다."""
import math, random, struct, wave, os
R = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "sfx")
os.makedirs(OUT, exist_ok=True)
random.seed(7)

def tone(f0, f1, dur, vol=0.5, kind="sin", noise=0.0, decay=4.0):
    n = int(R * dur); out = []; ph = 0.0
    for i in range(n):
        t = i / n
        ph += 2 * math.pi * (f0 + (f1 - f0) * t) / R
        s = math.sin(ph) if kind == "sin" else (1.0 if math.sin(ph) > 0 else -1.0) * 0.6
        s = s * (1 - noise) + (random.random() * 2 - 1) * noise
        out.append(s * vol * math.exp(-decay * t) * min(1.0, i / 40))
    return out

def seq(*parts):
    r = []
    for p in parts: r += p
    return r

def save(name, s):
    with wave.open(os.path.join(OUT, name + ".wav"), "w") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, x)) * 32000)) for x in s))

save("btn", tone(900, 700, 0.05, 0.4, "sq", decay=6))
save("card", tone(1200, 500, 0.07, 0.4, noise=0.5, decay=8))
save("swap", seq(tone(500, 900, 0.06, 0.4, noise=0.3), tone(900, 500, 0.06, 0.4, noise=0.3)))
save("summon", tone(300, 900, 0.25, 0.5, "sq", decay=2.5))
save("big", seq(*[tone(f, f, 0.12, 0.5, "sq", decay=2) for f in (523, 659, 784, 1047)]))
# 유닛 배치: 나무 탁자에 말을 놓는 느낌 (짧은 딱 + 낮은 쿵)
save("place", seq(tone(420, 260, 0.05, 0.45, "sq", noise=0.25, decay=9),
                  tone(180, 120, 0.09, 0.5, noise=0.35, decay=10)))
save("slash", tone(2500, 800, 0.1, 0.45, noise=0.8, decay=6))
save("arrow", tone(1800, 900, 0.09, 0.35, decay=5))
save("magic", tone(400, 1200, 0.25, 0.4, decay=3))
save("hit", tone(180, 60, 0.12, 0.5, noise=0.4, decay=7))
save("boss", seq(tone(110, 110, 0.35, 0.6, "sq", decay=2), tone(147, 147, 0.5, 0.6, "sq", decay=2)))
save("over", seq(*[tone(f, f, 0.2, 0.5, "sq", decay=3) for f in (392, 330, 262, 196)]))
