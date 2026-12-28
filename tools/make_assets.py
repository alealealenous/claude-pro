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

# ---- Leo: 48x64, tampil setengah ukuran di game supaya detailnya halus ----
HAIR_HI, HAIR_MID, HAIR_SH = (128, 90, 70, 255), (84, 58, 50, 255), (46, 31, 30, 255)
SKIN_HI, SKIN_SH = (246, 204, 164, 255), (206, 146, 108, 255)
JACKET, JACKET_SH, JACKET_HI = (228, 232, 242, 255), (166, 176, 202, 255), (250, 252, 255, 255)
PANTS_SH, SHIRT_SH = (46, 56, 90, 255), (158, 66, 56, 255)
NEON, SHOE, BLUSH = (56, 214, 226, 255), (48, 44, 62, 255), (234, 138, 118, 255)
IRIS, WHITE = (96, 62, 52, 255), (255, 255, 255, 255)
W, H = 48, 64
WALK = RUN = 6
COLS = 1 + WALK + RUN  # diam, jalan, lari

def limb(d, pts, color, width):
    d.line(pts, fill=color, width=width, joint="curve")
    r = width / 2 - 0.5
    for x, y in pts:
        d.ellipse((x - r, y - r, x + r, y + r), fill=color)

def shoe(d, x, y, forward):
    d.rounded_rectangle((x - 4 - (2 if forward < 0 else 0), y - 2, x + 3 + (2 if forward > 0 else 0), y + 2), radius=2, fill=SHOE)
    d.line((x - 2, y + 1, x + 2, y + 1), fill=NEON)

def eye(d, x, y):
    d.rounded_rectangle((x, y, x + 4, y + 7), radius=2, fill=OUT)
    d.rectangle((x + 1, y + 4, x + 3, y + 6), fill=IRIS)
    d.rectangle((x + 1, y + 1, x + 2, y + 2), fill=WHITE)
    d.point((x + 3, y + 5), fill=WHITE)

def head_front(d, y, back):
    d.ellipse((8, 22 + y, 13, 28 + y), fill=SKIN)
    d.ellipse((35, 22 + y, 40, 28 + y), fill=SKIN)
    d.rounded_rectangle((11, 9 + y, 36, 35 + y), radius=11, fill=SKIN)
    d.ellipse((9, 3 + y, 38, 27 + y), fill=HAIR)
    if back:
        d.rounded_rectangle((10, 8 + y, 37, 32 + y), radius=11, fill=HAIR)
        d.arc((14, 7 + y, 33, 30 + y), 190, 300, fill=HAIR_MID, width=3)
        d.line((23, 30 + y, 24, 33 + y), fill=HAIR_SH)
    else:
        # poni menyamping dan jambang
        d.polygon([(10, 14 + y), (27, 10 + y), (22, 17 + y), (16, 19 + y), (13, 24 + y), (10, 26 + y)], fill=HAIR)
        d.polygon([(27, 10 + y), (37, 14 + y), (37, 26 + y), (34, 22 + y), (33, 18 + y), (26, 16 + y)], fill=HAIR)
        for x in (15, 28):
            d.line((x, 20 + y, x + 4, 20 + y), fill=HAIR_SH)
            eye(d, x, 22 + y)
        d.ellipse((12, 29 + y, 16, 31 + y), fill=BLUSH)
        d.ellipse((31, 29 + y, 35, 31 + y), fill=BLUSH)
        d.point([(23, 29 + y), (24, 29 + y)], fill=SKIN_SH)
        d.line((22, 32 + y, 25, 32 + y), fill=SHIRT_SH)
        d.point([(21, 31 + y), (26, 31 + y)], fill=SKIN_SH)
    d.polygon([(19, 4 + y), (23, y), (25, 4 + y), (31, 1 + y), (31, 6 + y)], fill=HAIR)
    d.arc((13, 6 + y, 30, 20 + y), 200, 290, fill=HAIR_HI, width=2)
    d.line((27, 7 + y, 31, 9 + y), fill=HAIR_MID, width=2)

def head_side(d, x, y):
    """Hadap kiri."""
    d.rounded_rectangle((11 + x, 9 + y, 35 + x, 35 + y), radius=11, fill=SKIN)
    d.point([(10 + x, 27 + y), (10 + x, 28 + y)], fill=SKIN)
    d.ellipse((10 + x, 3 + y, 39 + x, 28 + y), fill=HAIR)
    d.polygon([(11 + x, 14 + y), (24 + x, 13 + y), (15 + x, 18 + y), (11 + x, 22 + y)], fill=HAIR)
    d.polygon([(23 + x, 14 + y), (39 + x, 14 + y), (37 + x, 31 + y), (30 + x, 33 + y), (29 + x, 22 + y)], fill=HAIR)
    d.ellipse((26 + x, 23 + y, 31 + x, 29 + y), fill=SKIN)
    d.point((28 + x, 26 + y), fill=SKIN_SH)
    d.line((14 + x, 20 + y, 18 + x, 20 + y), fill=HAIR_SH)
    eye(d, 14 + x, 22 + y)
    d.ellipse((18 + x, 29 + y, 22 + x, 31 + y), fill=BLUSH)
    d.line((14 + x, 31 + y, 16 + x, 31 + y), fill=SHIRT_SH)
    d.polygon([(21 + x, 4 + y), (25 + x, y), (27 + x, 4 + y), (34 + x, 2 + y), (33 + x, 7 + y)], fill=HAIR)
    d.arc((14 + x, 6 + y, 32 + x, 20 + y), 210, 300, fill=HAIR_HI, width=2)

def leo_side(d, mode, i):
    run = mode == "run"
    if mode == "idle":
        phases, lean, bob = None, 0, 0
    else:
        p = 2 * math.pi * i / (RUN if run else WALK)
        phases, lean = (p, p + math.pi), -4 if run else -1
        bob = -round(abs(math.sin(p)) * 3) if run else round(abs(math.sin(p)))

    def leg(ph, color, x_shift):
        hip = (24 + x_shift, 49 + bob)
        if ph is None:
            foot = (hip[0], 60)
            limb(d, [hip, foot], color, 5)
        else:
            swing = math.sin(ph) * (0.95 if run else 0.5)
            bend = max(0.0, math.cos(ph)) * (1.5 if run else 0.8)
            knee = (hip[0] - 6 * math.sin(swing), hip[1] + 6 * math.cos(swing))
            foot = (knee[0] - 6 * math.sin(swing - bend), min(60, knee[1] + 6 * math.cos(swing - bend)))
            limb(d, [hip, knee, foot], color, 5)
        shoe(d, round(foot[0]), round(foot[1]), -1)

    def arm(ph, color, x_shift):
        top = (24 + x_shift + lean, 40 + bob)
        swing = 0 if ph is None else -math.sin(ph) * (1.1 if run else 0.55)
        elbow = (top[0] - 5 * math.sin(swing), top[1] + 5 * math.cos(swing))
        fore = swing + (1.4 if run else 0.2)
        hand = (elbow[0] - 5 * math.sin(fore), elbow[1] + 5 * math.cos(fore))
        limb(d, [top, elbow, hand], color, 4)
        d.ellipse((hand[0] - 2, hand[1] - 2, hand[0] + 2, hand[1] + 2), fill=SKIN)

    far, near = phases[::-1] if phases else (None, None)
    arm(far, JACKET_SH, 2)
    leg(far, PANTS_SH, 2)
    d.polygon([(18 + lean, 37 + bob), (30 + lean, 37 + bob), (29, 51 + bob), (19, 51 + bob)], fill=JACKET)
    d.polygon([(27 + lean, 37 + bob), (30 + lean, 37 + bob), (29, 51 + bob), (26, 51 + bob)], fill=JACKET_SH)
    d.line((20 + lean, 38 + bob, 20, 49 + bob), fill=NEON)
    d.line((19, 50 + bob, 29, 50 + bob), fill=PANTS_SH, width=2)
    leg(near, PANTS, -1)
    head_side(d, lean, bob)
    arm(near, JACKET, 0)

def leo_front(d, mode, i, back):
    run = mode == "run"
    p = 0 if mode == "idle" else 2 * math.pi * i / (RUN if run else WALK)
    s = 0 if mode == "idle" else math.sin(p)
    bob = 0 if mode == "idle" else (-round(abs(s) * 3) if run else round(abs(s)))
    amp = 6 if run else 3
    for x, lift in ((20, max(0, s) * amp), (28, max(0, -s) * amp)):
        foot = 60 - round(lift)
        limb(d, [(x, 49 + bob), (x, foot)], PANTS if x < 24 else PANTS_SH, 6)
        shoe(d, x, foot, 0)
    for side, sw in ((-1, s), (1, -s)):
        x = 24 + side * 10
        hand = (x + side * (1 if run else 2), (47 if run else 50) + bob + round(sw * (4 if run else 2)))
        limb(d, [(x - side, 40 + bob), hand], JACKET if side < 0 else JACKET_SH, 4)
        d.ellipse((hand[0] - 2, hand[1] - 1, hand[0] + 2, hand[1] + 3), fill=SKIN)
    d.rounded_rectangle((16, 36 + bob, 32, 51 + bob), radius=4, fill=JACKET)
    d.rectangle((28, 39 + bob, 32, 49 + bob), fill=JACKET_SH)
    d.line((17, 39 + bob, 17, 48 + bob), fill=JACKET_HI)
    if back:
        d.line((17, 43 + bob, 31, 43 + bob), fill=NEON, width=2)
    else:
        d.polygon([(21, 36 + bob), (27, 36 + bob), (26, 49 + bob), (22, 49 + bob)], fill=SHIRT)
        d.line((20, 37 + bob, 21, 49 + bob), fill=NEON)
        d.line((28, 37 + bob, 27, 49 + bob), fill=NEON)
    d.line((17, 50 + bob, 31, 50 + bob), fill=PANTS_SH, width=2)
    head_front(d, bob, back)

def leo(direction, mode, i=0):
    img, d = new(W, H)
    if direction in ("left", "right"):
        leo_side(d, mode, i)
    else:
        leo_front(d, mode, i, direction == "up")
    padded, _ = new(W, H + 4)  # ruang di atas supaya rambut tidak terpotong saat melompat lari
    padded.paste(img, (0, 4))
    img = outline(padded)
    return img.transpose(Image.FLIP_LEFT_RIGHT) if direction == "right" else img

sheet, _ = new(W * COLS, (H + 4) * 4)
for row, direction in enumerate(("down", "up", "left", "right")):
    frames = [("idle", 0)] + [("walk", i) for i in range(WALK)] + [("run", i) for i in range(RUN)]
    for col, (mode, i) in enumerate(frames):
        sheet.paste(leo(direction, mode, i), (col * W, row * (H + 4)))
sheet.save(SPR / "leo.png")
leo("down", "idle").rotate(90, expand=True).save(SPR / "leo_lying.png")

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

def log_h():
    img, d = new(32, 14)
    d.rounded_rectangle((1, 3, 30, 11), radius=4, fill=(132, 90, 56, 255))
    d.line((4, 5, 24, 5), fill=(166, 118, 74, 255))
    d.line((6, 9, 27, 9), fill=(100, 66, 44, 255))
    d.ellipse((24, 3, 30, 11), fill=(196, 154, 104, 255))
    d.ellipse((26, 5, 28, 9), fill=(150, 108, 70, 255))
    return outline(img)

log_h().save(SPR / "log_h.png")
log_h().rotate(90, expand=True).save(SPR / "log_v.png")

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
save("jump", voice(0.16, 260, 520, 0.6, breath=0.2))
save("pickup", voice(0.06, 520, 620, 0.4, shape=(1.0,)) + voice(0.09, 780, 900, 0.4, shape=(1.0,)))
save("build", [s for f in (330, 415, 494, 660) for s in voice(0.14, f, f, 0.5, shape=(1.0, 0.3))])

n, low, sea_s = RATE * 6, 0.0, []
for i in range(n):
    low += 0.04 * (random.uniform(-1, 1) - low)
    swell = 0.35 + 0.65 * math.sin(math.pi * (i / n)) ** 2
    sea_s.append(low * swell * min(1, i / 2000, (n - i) / 2000) * 1.6)
save("waves", sea_s)
print("aset selesai")
