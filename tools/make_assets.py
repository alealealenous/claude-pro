"""Membuat semua sprite pixel dan suara game. Jalankan: python3 tools/make_assets.py"""
import math, random, struct, wave
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent / "assets"
SPR, SND = ROOT / "sprites", ROOT / "sounds"
SPR.mkdir(parents=True, exist_ok=True)
SND.mkdir(parents=True, exist_ok=True)
random.seed(7)

OUT = (43, 30, 36, 255)
SKIN, HAIR = (232, 178, 132, 255), (58, 40, 36, 255)
SHIRT, PANTS = (200, 90, 72, 255), (66, 80, 120, 255)

def new(w, h):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)

def outline(img):
    out, src = img.copy(), img.load()
    px = out.load()
    for y in range(img.height):
        for x in range(img.width):
            if src[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < img.width and 0 <= ny < img.height and src[nx, ny][3] == 255:
                    px[x, y] = OUT
                    break
    return out

HAIR_HI, SKIN_SH = (104, 72, 60, 255), (206, 146, 108, 255)
JACKET, JACKET_SH = (232, 236, 244, 255), (170, 180, 204, 255)
NEON, SHOE, BLUSH = (56, 214, 226, 255), (48, 44, 62, 255), (232, 130, 112, 255)
WHITE = (255, 255, 255, 255)
W, H = 24, 32

def leo(direction, frame):
    """Leo gaya chibi 24x32: kepala besar, jaket terang bergaris neon."""
    img, d = new(W, H)
    b = 1 if frame else 0
    side = direction in ("left", "right")
    lift = {0: (0, 0), 1: (2, 0), 2: (0, 2)}[frame]
    # kaki dan sepatu
    for x, up in ((8, lift[0]), (13, lift[1])):
        d.rectangle((x, 25, x + 2, 29 - up), fill=PANTS)
        d.rectangle((x, 29 - up, x + 2, 30 - up), fill=SHOE)
        d.point((x + 1, 30 - up), fill=NEON)
    # badan
    d.rectangle((7, 18 + b, 16, 25), fill=JACKET)
    d.rectangle((14, 18 + b, 16, 25), fill=JACKET_SH)
    d.line((7, 25, 16, 25), fill=PANTS)
    if direction == "down":
        d.rectangle((10, 18 + b, 13, 24), fill=SHIRT)
        d.line((9, 19 + b, 9, 24), fill=NEON)
        d.line((14, 19 + b, 14, 24), fill=NEON)
    elif direction == "up":
        d.line((8, 21 + b, 15, 21 + b), fill=NEON)
    else:
        d.line((9, 19 + b, 9, 24), fill=NEON)
    # lengan
    for x in ((11,) if side else (5, 17)):
        d.rectangle((x, 19 + b, x + 1, 22 + b), fill=JACKET_SH if side else JACKET)
        d.rectangle((x, 23 + b, x + 1, 24 + b), fill=SKIN)
    # kepala
    d.rounded_rectangle((4, 4 + b, 19, 18 + b), radius=5, fill=SKIN)
    d.rounded_rectangle((3, 2 + b, 20, 10 + b), radius=4, fill=HAIR)
    d.polygon([(8, 2 + b), (11, b), (12, 2 + b), (16, b), (16, 3 + b)], fill=HAIR)
    d.line((7, 4 + b, 11, 3 + b), fill=HAIR_HI)
    d.point([(13, 4 + b), (14, 4 + b)], fill=HAIR_HI)
    if direction == "up":
        d.rounded_rectangle((3, 2 + b, 20, 16 + b), radius=5, fill=HAIR)
        d.line((7, 5 + b, 11, 4 + b), fill=HAIR_HI)
    elif direction == "down":
        d.polygon([(3, 8 + b), (10, 8 + b), (6, 11 + b), (3, 12 + b)], fill=HAIR)
        d.polygon([(20, 8 + b), (13, 8 + b), (18, 10 + b), (20, 12 + b)], fill=HAIR)
        for x in (7, 14):
            d.rectangle((x, 11 + b, x + 2, 14 + b), fill=OUT)
            d.point((x, 11 + b), fill=WHITE)
        d.point([(5, 15 + b), (6, 15 + b), (17, 15 + b), (18, 15 + b)], fill=BLUSH)
        d.line((11, 16 + b, 12, 16 + b), fill=SKIN_SH)
    else:  # hadap kiri
        d.polygon([(20, 7 + b), (12, 7 + b), (15, 11 + b), (16, 15 + b), (20, 14 + b)], fill=HAIR)
        d.polygon([(3, 8 + b), (9, 8 + b), (4, 11 + b)], fill=HAIR)
        d.rectangle((6, 11 + b, 8, 14 + b), fill=OUT)
        d.point((6, 11 + b), fill=WHITE)
        d.point([(9, 15 + b), (10, 15 + b)], fill=BLUSH)
    img = outline(img)
    return img.transpose(Image.FLIP_LEFT_RIGHT) if direction == "right" else img

sheet, _ = new(W * 3, H * 4)
for row, direction in enumerate(("down", "up", "left", "right")):
    for frame in range(3):
        sheet.paste(leo(direction, frame), (frame * W, row * H))
sheet.save(SPR / "leo.png")
leo("down", 0).rotate(90, expand=True).save(SPR / "leo_lying.png")

def tile(base, specks, n):
    img = Image.new("RGBA", (16, 16), base)
    px = img.load()
    for _ in range(n):
        px[random.randrange(16), random.randrange(16)] = random.choice(specks)
    return img

tile((232, 208, 150, 255), [(214, 186, 128, 255), (244, 226, 176, 255)], 22).save(SPR / "sand.png")
tile((110, 164, 80, 255), [(92, 144, 68, 255), (134, 186, 92, 255)], 34).save(SPR / "grass.png")
sea = tile((64, 132, 176, 255), [(76, 148, 190, 255)], 16)
ImageDraw.Draw(sea).line((3, 5, 7, 5), fill=(150, 204, 222, 255))
ImageDraw.Draw(sea).line((9, 12, 13, 12), fill=(150, 204, 222, 255))
sea.save(SPR / "sea.png")

palm, d = new(48, 56)
d.line((23, 54, 25, 20), fill=(140, 96, 60, 255), width=5)
for y in range(24, 54, 5):
    d.line((22, y, 26, y), fill=(108, 72, 46, 255))
leaf, dark = (80, 150, 74, 255), (54, 116, 62, 255)
for pts, c in ([(25, 20), (4, 16), (2, 30), (12, 22)], dark), ([(25, 20), (46, 16), (46, 30), (36, 22)], dark), \
              ([(25, 20), (10, 4), (3, 12), (16, 14)], leaf), ([(25, 20), (38, 3), (47, 10), (34, 13)], leaf), \
              ([(25, 20), (20, 2), (28, 1), (30, 12)], leaf):
    d.polygon(pts, fill=c)
d.ellipse((21, 18, 25, 23), fill=(120, 80, 48, 255))
d.ellipse((26, 19, 30, 24), fill=(120, 80, 48, 255))
outline(palm).save(SPR / "palm.png")

wood, d = new(16, 12)
d.line((2, 9, 13, 3), fill=(150, 104, 62, 255), width=3)
d.line((3, 4, 12, 9), fill=(120, 80, 48, 255), width=2)
outline(wood).save(SPR / "wood.png")

stone, d = new(16, 12)
d.polygon([(2, 9), (4, 4), (9, 2), (13, 5), (14, 9), (9, 10)], fill=(140, 140, 150, 255))
d.polygon([(4, 5), (9, 3), (11, 5), (7, 6)], fill=(178, 178, 188, 255))
outline(stone).save(SPR / "stone.png")

fiber, d = new(16, 14)
for x1, y1 in ((2, 4), (5, 1), (8, 2), (11, 1), (14, 5)):
    d.line((8, 12, x1, y1), fill=(96, 160, 72, 255), width=2)
outline(fiber).save(SPR / "leaf.png")

def tent(built):
    img, d = new(48, 36)
    if built:
        d.polygon([(3, 32), (24, 4), (45, 32)], fill=(98, 146, 74, 255))
        d.polygon([(24, 4), (45, 32), (30, 32)], fill=(74, 116, 62, 255))
        d.polygon([(17, 32), (24, 17), (31, 32)], fill=(52, 36, 34, 255))
        for y in (13, 21, 27):
            d.line((24 - (y - 4) * 3 // 4, y, 20, y), fill=(130, 176, 90, 255))
        d.line((20, 1, 27, 9), fill=(150, 104, 62, 255), width=2)
        d.line((28, 1, 21, 9), fill=(150, 104, 62, 255), width=2)
        return outline(img)
    for x in range(4, 44, 5):
        d.line((x, 32, x + 2, 32), fill=(150, 104, 62, 255))
    for x, y in ((5, 26), (41, 26), (23, 20)):
        d.line((x, y, x, y + 5), fill=(150, 104, 62, 255), width=2)
    return img

tent(True).save(SPR / "tent.png")
tent(False).save(SPR / "tent_spot.png")

wreck, d = new(40, 22)
d.polygon([(2, 8), (30, 4), (38, 12), (30, 19), (8, 18)], fill=(120, 80, 52, 255))
for y in (9, 13, 16):
    d.line((5, y, 33, y - 2), fill=(88, 58, 40, 255))
d.polygon([(14, 2), (20, 1), (19, 9)], fill=(214, 206, 190, 255))
outline(wreck).save(SPR / "wreck.png")

def bubble(draw_icon, name):
    img, d = new(16, 16)
    d.ellipse((1, 0, 14, 12), fill=(250, 246, 232, 255))
    d.polygon([(6, 12), (9, 12), (7, 15)], fill=(250, 246, 232, 255))
    img = outline(img)
    draw_icon(ImageDraw.Draw(img))
    img.save(SPR / f"emote_{name}.png")

BLUE, RED, GOLD = (70, 130, 200, 255), (206, 70, 60, 255), (226, 160, 30, 255)
bubble(lambda d: (d.polygon([(7, 2), (5, 7), (10, 7), (8, 2)], fill=BLUE), d.ellipse((5, 5, 10, 10), fill=BLUE)), "sad")
bubble(lambda d: (d.polygon([(8, 2), (9, 5), (12, 6), (9, 7), (8, 10), (6, 7), (3, 6), (6, 5)], fill=GOLD)), "happy")
bubble(lambda d: (d.rectangle((7, 2, 8, 7), fill=RED), d.rectangle((7, 9, 8, 10), fill=RED)), "shock")
bubble(lambda d: [d.rectangle((x, 6, x + 1, 7), fill=OUT) for x in (4, 7, 10)], "think")

RATE = 22050

def save(name, samples):
    with wave.open(str(SND / f"{name}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32000)) for s in samples))

def voice(dur, f0, f1, vol=0.5, breath=0.0, shape=(1.0, 0.5, 0.3, 0.15)):
    """Suara gumaman: nada meluncur dari f0 ke f1 dengan beberapa harmonik."""
    out, phase, n = [], 0.0, int(dur * RATE)
    for i in range(n):
        t = i / n
        phase += 2 * math.pi * (f0 + (f1 - f0) * t) / RATE
        env = min(1, t / 0.12, (1 - t) / 0.35)
        s = sum(a * math.sin(phase * (k + 1)) for k, a in enumerate(shape)) / sum(shape)
        out.append(env * vol * (s + breath * random.uniform(-1, 1) * (1 - t)))
    return out

save("blip_leo", voice(0.065, 230, 260, 0.45))
save("blip_mind", voice(0.09, 130, 112, 0.5, shape=(1.0, 0.7, 0.2, 0.3)))
save("huhh", voice(0.75, 250, 120, 0.6, breath=0.22))
save("hyahh", voice(0.12, 240, 280, 0.45, breath=0.25) + voice(0.42, 310, 480, 0.75, breath=0.08))
save("hmm", voice(0.55, 170, 190, 0.45, shape=(1.0, 0.25)))
save("hah", voice(0.3, 420, 300, 0.6, breath=0.3))
save("pickup", voice(0.06, 520, 620, 0.4, shape=(1.0,)) + voice(0.09, 780, 900, 0.4, shape=(1.0,)))
save("build", [s for f in (330, 415, 494, 660) for s in voice(0.14, f, f, 0.5, shape=(1.0, 0.3))])

n, low, sea_s = RATE * 6, 0.0, []
for i in range(n):
    low += 0.04 * (random.uniform(-1, 1) - low)
    swell = 0.35 + 0.65 * math.sin(math.pi * (i / n)) ** 2
    sea_s.append(low * swell * min(1, i / 2000, (n - i) / 2000) * 1.6)
save("waves", sea_s)
print("aset selesai")
