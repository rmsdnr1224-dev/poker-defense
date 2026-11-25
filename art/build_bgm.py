"""배경음 1차 합성기 (자체 제작, 저작권 없음). 실행: python art/build_bgm.py → game/assets/bgm/{menu,battle}.wav
외부 곡으로 바꾸려면 같은 이름의 wav 로 덮어쓰면 된다. 루프: 소리가 끝을 넘으면 처음으로 되감아 겹쳐서 이음새가 안 들린다."""
import math, struct, wave, os
R = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "bgm")
os.makedirs(OUT, exist_ok=True)

def hz(m): return 440.0 * 2 ** ((m - 69) / 12)

def render(bpm, bars, prog, drum, vol):
    beat = 60.0 / bpm; n = int(R * beat * 4 * bars); buf = [0.0] * n
    def add(start, f, dur, amp, decay, harm):
        for i in range(int(R * dur)):
            t = i / R
            s = sum(a * math.sin(2 * math.pi * f * k * t) for k, a in harm) * amp * math.exp(-decay * t) * min(1.0, i / 60)
            buf[(int(start * R) + i) % n] += s  # 끝을 넘으면 처음으로 (루프 이음새)
    for b in range(bars):
        root, ch = prog[b * len(prog) // bars]  # (낮은 근음 MIDI, 화음 MIDI 3개)
        t0 = b * 4 * beat
        add(t0, hz(root - 12), 4 * beat * 1.05, 0.5, 0.35, [(1, 1.0), (2, 0.2)])  # 낮은 지속음
        for j in range(8):  # 8분 아르페지오 (류트풍: 빨리 줄어드는 소리)
            note = ch[[0, 1, 2, 1, 2, 1, 0, 1][j]] + 12
            add(t0 + j * beat / 2, hz(note), 1.4, 0.22, 3.2, [(1, 1.0), (2, 0.35), (3, 0.15)])
        if drum:  # 북 같은 저음: 1·3박
            for q in (0, 2):
                add(t0 + q * beat, 70.0, 0.3, 0.9, 12.0, [(1, 1.0)])
    pk = max(abs(x) for x in buf)
    return [x / pk * vol for x in buf]

def save(name, s):
    with wave.open(os.path.join(OUT, name + ".wav"), "w") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, x)) * 32000)) for x in s))
    print(name, round(len(s) / R, 1), "sec")

# A 에올리안: Am - F - C - G - Am - F - E(→Am 으로 돌아감) 대신 마지막을 첫 화음(Am)으로 끝낸다
Am = (45, (57, 60, 64)); F = (41, (53, 57, 60)); C = (48, (55, 60, 64)); G = (43, (55, 59, 62))
prog = [Am, F, C, G, Am, F, G, Am]
save("menu", render(66, 8, prog, False, 0.5))     # 66bpm 8마디 ≈ 29초
save("battle", render(92, 12, prog + [Am, F, C, Am], True, 0.55))  # 92bpm 12마디 ≈ 31초
