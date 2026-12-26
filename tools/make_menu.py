#!/usr/bin/env python3
# Membuat gambar menu, lambang kerajaan, dan musik tenang (butuh numpy + Pillow)
import math, random, wave
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

random.seed(14)
W, H = 1280, 720
stops = [(0, (28, 30, 66)), (0.35, (112, 62, 96)), (0.55, (226, 126, 74)), (0.68, (250, 190, 108))]
ys = np.arange(H) / H
sky = np.stack([np.interp(ys, [s for s, _ in stops], [c[i] for _, c in stops]) for i in range(3)], 1)
img = Image.fromarray(np.repeat(sky[:, None, :], W, 1).astype(np.uint8))
glow = Image.new("L", (W, H))
ImageDraw.Draw(glow).ellipse((730, 290, 1010, 570), fill=170)
img.paste((255, 214, 130), (0, 0), glow.filter(ImageFilter.GaussianBlur(70)))
d = ImageDraw.Draw(img)
d.ellipse((815, 375, 925, 485), fill=(255, 232, 170))

def ridge(base, peaks, color):
    pts = [(0, H)]
    for x in range(0, W + 16, 16):
        y = base - max(h * max(0, 1 - abs(x - px) / w) ** 1.4 for px, h, w in peaks)
        pts.append((x, y + random.uniform(-5, 5)))
    d.polygon(pts + [(W, H)], fill=color)

ridge(500, [(250, 230, 380), (1150, 160, 300)], (112, 72, 100))
ridge(520, [(520, 120, 260), (1000, 90, 240)], (76, 52, 80))
d.rectangle((0, 510, W, H), fill=(58, 48, 82))
for _ in range(650):
    y = random.uniform(515, H)
    x = random.gauss(870, 20 + (y - 510) * 0.5) if random.random() < 0.55 else random.uniform(0, W)
    d.line((x, y, x + random.uniform(8, 46), y), fill=(214, 142, 96) if abs(x - 870) < 180 else (96, 76, 112), width=2)
dark = (30, 19, 34)
d.polygon([(880, H), (930, 570), (1000, 545), (W, 530), (W, H)], fill=dark)
for i in range(6):  # candi bertingkat
    w, y = 250 - i * 36, 545 - i * 34
    d.rectangle((1100 - w // 2, y - 28, 1100 + w // 2, y), fill=dark)
    d.rectangle((1100 - w // 2 - 8, y - 34, 1100 + w // 2 + 8, y - 28), fill=dark)
    for x in (1100 - w // 2, 1100 + w // 2):
        d.polygon([(x - 9, y - 34), (x, y - 62), (x + 9, y - 34)], fill=dark)
d.pieslice((1068, 305, 1132, 380), 180, 360, fill=dark)
d.line((1100, 310, 1100, 268), fill=dark, width=6)
d.polygon([(0, H), (0, 590), (220, 620), (390, H)], fill=dark)
for bx, by, top, lean in [(80, 640, 300, 40), (190, 660, 400, -20)]:  # pohon kelapa
    tx = bx + lean
    d.line((bx, by, bx + lean * 0.3, (by + top) / 2, tx, top), fill=dark, width=14, joint="curve")
    for a in range(-200, 40, 34):
        r = math.radians(a)
        mid = (tx + math.cos(r) * 65, top + math.sin(r) * 50)
        end = (tx + math.cos(r) * 125, top + math.sin(r) * 40 + 50)
        d.polygon([(tx, top), (mid[0], mid[1] - 10), end, (mid[0], mid[1] + 14)], fill=dark)
d.polygon([(520, 590), (710, 590), (680, 615), (550, 615)], fill=dark)  # perahu
d.line((615, 590, 615, 500), fill=dark, width=5)
d.polygon([(620, 505), (690, 575), (620, 578)], fill=(150, 64, 52))
img.save("art/menu_bg.png")

def emblem(name, bg):
    im = Image.new("RGBA", (512, 512))
    e = ImageDraw.Draw(im)
    gold = (240, 196, 84)
    e.ellipse((12, 12, 500, 500), fill=bg, outline=gold, width=22)
    if name == "majapahit":  # surya
        pts = [(256 + math.cos(i * math.pi / 8) * (190 if i % 2 == 0 else 100), 256 + math.sin(i * math.pi / 8) * (190 if i % 2 == 0 else 100)) for i in range(16)]
        e.polygon(pts, fill=gold)
        e.ellipse((196, 196, 316, 316), fill=bg)
    elif name == "sriwijaya":  # kapal
        e.polygon([(90, 310), (422, 310), (360, 390), (150, 390)], fill=gold)
        e.polygon([(264, 90), (400, 285), (264, 285)], fill=gold)
        e.polygon([(240, 130), (130, 285), (240, 285)], fill=gold)
    elif name == "mataram":  # stupa
        for i, w in enumerate((330, 250, 170)):
            e.rectangle((256 - w // 2, 350 - i * 55, 256 + w // 2, 395 - i * 55), fill=gold)
        e.pieslice((196, 165, 316, 300), 180, 360, fill=gold)
        e.line((256, 180, 256, 90), fill=gold, width=20)
    else:  # kujang
        e.polygon([(290, 80), (350, 200), (300, 250), (340, 320), (270, 380), (225, 430), (180, 410), (232, 355), (210, 270), (225, 170)], fill=gold)
    im.resize((128, 128), Image.LANCZOS).save("art/lambang_%s.png" % name)

for n, c in [("majapahit", (150, 36, 28)), ("sriwijaya", (110, 34, 100)), ("mataram", (150, 92, 24)), ("sunda", (30, 100, 56))]:
    emblem(n, c)

# musik tenang: gamelan lembut berlaras mirip slendro, menyambung mulus
SR, BEAT, N = 22050, 1.2, 32
out = np.zeros(int(SR * BEAT * N))
def note(at, f, dur, amp, attack=0.02):
    t = np.arange(int(SR * dur)) / SR
    env = np.minimum(1, t / attack) * np.exp(-t * 4 / dur) * np.minimum(1, (dur - t) / 0.2)
    s = np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * f * 2.01 * t) + 0.08 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 3)
    np.add.at(out, (np.arange(len(t)) + int(at * SR)) % len(out), s * env * amp)
scale = [220 * 2 ** (c / 1200) for c in (0, 240, 480, 720, 960, 1200, 1440, 1680)]
melody = [0,2,3,None, 5,3,2,None, 3,4,5,7, 5,None,3,None, 2,3,5,None, 6,5,3,2, 0,None,2,3, 2,None,0,None]
for i, m in enumerate(melody):
    if m is not None:
        note(i * BEAT, scale[m], 3.6, 0.2)
    if i % 8 == 0:
        note(i * BEAT, 55, 8.0, 0.35, 0.3)
    if i % 4 == 0:
        for k in (0, 3):
            note(i * BEAT, scale[(k + [0, 1, 2, 0][i // 4 % 4])] / 2, 6.0, 0.08, 1.5)
out *= 0.55 / np.abs(out).max()
with wave.open("audio/tenang.wav", "wb") as f:
    f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
    f.writeframes((out * 32767).astype("<i2").tobytes())
