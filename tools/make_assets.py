"""Membuat semua sprite pixel dan suara game. Jalankan: python3 tools/make_assets.py"""
import math, random, struct, wave
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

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
WALK = RUN = 8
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
    amp = 6 if run else 4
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

tile((62, 112, 66, 255), [(48, 92, 56, 255), (82, 134, 72, 255)], 60).save(SPR / "jungle.png")

def small(name, w, h, fn, line=True):
    img, d = new(w, h)
    fn(d)
    (outline(img) if line else img).save(SPR / f"{name}.png")

def shell(d):
    d.pieslice((2, 2, 13, 14), 180, 360, fill=(246, 198, 186, 255))
    for x in (4, 7, 10):
        d.line((7, 8, x, 3), fill=(214, 140, 140, 255))

small("shell", 16, 11, shell)
small("starfish", 14, 14, lambda d: d.polygon([(7, 1), (9, 5), (13, 5), (10, 8), (11, 12), (7, 10), (3, 12), (4, 8), (1, 5), (5, 5)], fill=(236, 134, 70, 255)))
small("tuft", 12, 9, lambda d: [d.line((6, 8, x, y), fill=(80, 138, 60, 255)) for x, y in ((1, 3), (4, 1), (8, 0), (11, 4))], False)

def flower(d):
    d.line((6, 6, 6, 11), fill=(70, 128, 58, 255))
    for x, y in ((6, 2), (3, 5), (9, 5), (6, 7)):
        d.ellipse((x - 2, y - 2, x + 2, y + 2), fill=(240, 236, 250, 255))
    d.rectangle((5, 4, 7, 5), fill=(240, 190, 50, 255))

small("flower", 13, 13, flower)

def bush(d):
    for box, c in (((2, 8, 14, 20), (62, 118, 62, 255)), ((10, 3, 24, 19), (78, 140, 70, 255)), ((19, 9, 30, 20), (62, 118, 62, 255))):
        d.ellipse(box, fill=c)
    for x, y in ((8, 11), (16, 7), (23, 13)):
        d.point([(x, y), (x + 1, y)], fill=(140, 190, 96, 255))

small("bush", 32, 22, bush)

def sheet2(name, w, h, fn):
    img, _ = new(w * 2, h)
    for f in range(2):
        one, d = new(w, h)
        fn(d, f)
        img.paste(outline(one), (f * w, 0))
    img.save(SPR / f"{name}.png")

def bird(d, f):
    d.ellipse((3, 5, 11, 11), fill=(236, 238, 244, 255))
    d.ellipse((2, 2, 7, 7), fill=(236, 238, 244, 255))
    d.polygon([(2, 4), (0, 5), (2, 6)], fill=(232, 160, 50, 255))
    d.point((4, 4), fill=OUT)
    if f:
        d.polygon([(6, 7), (12, 0), (10, 8)], fill=(150, 164, 190, 255))
    else:
        d.polygon([(6, 7), (13, 8), (9, 10)], fill=(150, 164, 190, 255))
        d.line((6, 11, 6, 12), fill=(232, 160, 50, 255))

sheet2("bird", 14, 13, bird)

def crab(d, f):
    d.ellipse((3, 3, 12, 9), fill=(214, 84, 60, 255))
    for x in (1, 13):
        d.ellipse((x - 1, 1 + f, x + 1, 4 + f), fill=(214, 84, 60, 255))
    for x in (4, 6, 9, 11):
        d.line((x, 9, x + (-1 if (x + f) % 2 else 1), 11), fill=(170, 60, 46, 255))
    d.point([(6, 4), (9, 4)], fill=OUT)

sheet2("crab", 15, 12, crab)

def worm(d, f):
    d.ellipse((1, 8, 14, 13), fill=(196, 160, 104, 255))
    pts = [(7, 10), (5 + f * 3, 7), (9 - f * 3, 4), (7 + f, 2)]
    d.line(pts, fill=(226, 130, 140, 255), width=2)

sheet2("worm", 16, 14, worm)

def fire(d, f):
    d.line((3, 19, 17, 16), fill=(120, 80, 48, 255), width=3)
    d.line((3, 16, 17, 19), fill=(150, 104, 62, 255), width=3)
    d.polygon([(5, 16), (7 - f, 7), (9, 11), (11 + f, 2), (14, 10), (15 + f, 8), (15, 16)], fill=(236, 122, 40, 255))
    d.polygon([(8, 16), (10 + f, 8), (13, 16)], fill=(250, 214, 80, 255))

sheet2("fire", 20, 21, fire)
small("fire_spot", 20, 14, lambda d: [d.ellipse((x - 2, y - 2, x + 2, y + 1), fill=(140, 140, 150, 255)) for x, y in ((4, 7), (8, 3), (13, 3), (16, 7), (12, 11), (7, 11))])
small("hole", 12, 8, lambda d: (d.ellipse((1, 1, 10, 6), fill=(178, 146, 98, 255)), d.ellipse((3, 2, 8, 5), fill=(84, 62, 44, 255))), False)
small("fish", 14, 9, lambda d: (d.ellipse((1, 2, 9, 7), fill=(240, 164, 74, 255)), d.polygon([(8, 4), (13, 1), (13, 8)], fill=(240, 164, 74, 255)), d.point((3, 4), fill=OUT)))
small("splash", 16, 8, lambda d: [d.line(l, fill=(206, 236, 246, 255)) for l in ((2, 6, 5, 6), (10, 6, 13, 6), (5, 4, 3, 1), (10, 4, 12, 1), (7, 3, 7, 0))], False)

for suffix, base, specks in (("autumn", (176, 140, 68, 255), [(196, 112, 52, 255), (150, 120, 56, 255)]),
                              ("winter", (214, 224, 236, 255), [(236, 242, 250, 255), (192, 206, 224, 255)])):
    tile(base, specks, 34).save(SPR / f"grass_{suffix}.png")
    dark = tuple(int(c * 0.72) for c in base[:3]) + (255,)
    tile(dark, specks, 40).save(SPR / f"jungle_{suffix}.png")

def chicken(d, f):
    d.ellipse((3, 5, 12, 12), fill=(250, 244, 232, 255))
    d.polygon([(10, 6), (15, 3), (13, 9)], fill=(230, 220, 204, 255))
    d.ellipse((2, 2, 7, 8), fill=(250, 244, 232, 255))
    d.rectangle((3, 0, 5, 2), fill=(214, 70, 60, 255))
    d.polygon([(2, 4), (0, 5), (2, 6)], fill=(236, 164, 50, 255))
    d.point((4, 4), fill=OUT)
    for x in (6, 9):
        d.line((x, 12, x + (1 if f and x == 6 else 0), 14), fill=(236, 164, 50, 255))

sheet2("chicken", 16, 16, chicken)

def duck(d, f):
    d.ellipse((3, 6, 14, 12), fill=(150, 108, 74, 255))
    d.polygon([(12, 7), (16, 5), (13, 10)], fill=(120, 86, 60, 255))
    d.ellipse((2, 2, 8, 8), fill=(58, 128, 92, 255))
    d.line((4, 8, 7, 8), fill=(240, 240, 240, 255))
    d.polygon([(2, 4), (0, 6), (3, 6)], fill=(240, 180, 40, 255))
    d.point((4, 4), fill=OUT)
    for x in (7, 10):
        d.line((x, 12, x + (1 if f and x == 7 else 0), 14), fill=(236, 140, 40, 255))

sheet2("duck", 17, 16, duck)

def heart(d):
    d.ellipse((4, 3, 8, 7), fill=RED)
    d.ellipse((7, 3, 11, 7), fill=RED)
    d.polygon([(4, 6), (11, 6), (8, 10)], fill=RED)

bubble(heart, "heart")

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
save("pickup", voice(0.07, 520, 660, 0.7, shape=(1.0,)) + voice(0.12, 880, 1180, 0.7, shape=(1.0, 0.2)))

def step(seed_tone):
    """Langkah di pasir: desis pendek yang teredam."""
    low, out, n = 0.0, [], int(0.09 * RATE)
    for i in range(n):
        low += seed_tone * (random.uniform(-1, 1) - low)
        out.append(low * min(1, i / 60) * (1 - i / n) ** 2 * 1.5)
    return out

save("step1", step(0.22))
save("step2", step(0.16))
save("splash", step(0.5) + step(0.3))
save("cluck", voice(0.07, 620, 480, 0.45, breath=0.3) + [0.0] * 900 + voice(0.1, 700, 430, 0.5, breath=0.3))
rain, low = [], 0.0
for i in range(RATE * 3):
    low += 0.5 * (random.uniform(-1, 1) - low)
    rain.append(low * 0.45 * min(1, i / 1500, (RATE * 3 - i) / 1500))
save("rain", rain)
save("mission", [s for f in (523, 659, 784, 1047) for s in voice(0.11, f, f, 0.5, shape=(1.0, 0.25))])
save("build", [s for f in (330, 415, 494, 660) for s in voice(0.14, f, f, 0.5, shape=(1.0, 0.3))])

n, low, sea_s = RATE * 6, 0.0, []
for i in range(n):
    low += 0.04 * (random.uniform(-1, 1) - low)
    swell = 0.35 + 0.65 * math.sin(math.pi * (i / n)) ** 2
    sea_s.append(low * swell * min(1, i / 2000, (n - i) / 2000) * 1.6)
save("waves", sea_s)

# debur ombak: gemuruh yang memuncak lalu mendesis surut
n, low, crash = int(RATE * 2.2), 0.0, []
for i in range(n):
    t = i / n
    low += (0.1 + 0.35 * t) * (random.uniform(-1, 1) - low)
    env = (t / 0.12) if t < 0.12 else (1 - (t - 0.12) / 0.88) ** 2
    crash.append(low * env * 1.5)
save("crash", crash)
print("aset selesai")

# ---- ikon antarmuka 16x16 ----
ICONS = SPR / "icons"
ICONS.mkdir(exist_ok=True)

def icon(name, fn, line=True):
    img, d = new(16, 16)
    fn(d)
    (outline(img) if line else img).save(ICONS / f"{name}.png")

def fit(name, src, box=None):
    """Ikon dari sprite yang sudah ada, dikecilkan ke 16x16."""
    s = Image.open(SPR / f"{src}.png")
    if box:
        s = s.crop(box)
    s = s.crop(s.getbbox())
    if max(s.size) > 16:
        r = 16 / max(s.size)
        s = s.resize((max(1, round(s.width * r)), max(1, round(s.height * r))), Image.NEAREST)
    img, _ = new(16, 16)
    img.paste(s, ((16 - s.width) // 2, (16 - s.height) // 2))
    img.save(ICONS / f"{name}.png")

for name in ("wood", "stone", "leaf", "shell"):
    fit(name, name)
fit("tent", "tent", None)
fit("fire", "fire", (0, 0, 20, 21))
fit("crab", "crab", (0, 0, 15, 12))
fit("friend", "chicken", (0, 0, 16, 16))
fit("worm", "worm", (0, 0, 16, 14))

BROWN, CREAM, GREY = (150, 104, 62, 255), (246, 232, 196, 255), (150, 160, 184, 255)
SUN, CLOUD, DROP = (246, 190, 50, 255), (232, 236, 246, 255), (80, 150, 220, 255)
icon("paper", lambda d: (d.polygon([(3, 2), (12, 3), (11, 13), (8, 11), (5, 14), (3, 12)], fill=CREAM), [d.line((5, y, 9, y), fill=BROWN) for y in (5, 7, 9)]))
icon("letter", lambda d: (d.rounded_rectangle((5, 5, 11, 14), radius=2, fill=(120, 196, 170, 255)), d.rectangle((7, 2, 9, 5), fill=(120, 196, 170, 255)), d.rectangle((7, 1, 9, 2), fill=BROWN), d.rectangle((6, 8, 10, 11), fill=CREAM)))
icon("food", lambda d: (d.ellipse((2, 4, 11, 11), fill=(232, 150, 80, 255)), d.polygon([(10, 7), (14, 3), (14, 12)], fill=(232, 150, 80, 255)), d.point((4, 7), fill=OUT)))
icon("bag", lambda d: (d.arc((5, 1, 10, 7), 180, 360, fill=BROWN, width=2), d.rounded_rectangle((2, 5, 13, 14), radius=3, fill=(196, 84, 70, 255)), d.rectangle((6, 8, 9, 10), fill=SUN)))
icon("list", lambda d: (d.rectangle((3, 2, 12, 13), fill=CREAM), [(d.point((5, y), fill=RED), d.line((7, y, 10, y), fill=BROWN)) for y in (5, 8, 11)]))
icon("close", lambda d: (d.line((3, 3, 12, 12), fill=RED, width=3), d.line((12, 3, 3, 12), fill=RED, width=3)))
icon("sun", lambda d: (d.ellipse((5, 5, 10, 10), fill=SUN), [d.line(l, fill=SUN) for l in ((7, 1, 7, 3), (7, 12, 7, 14), (1, 7, 3, 7), (12, 7, 14, 7), (3, 3, 4, 4), (11, 11, 12, 12), (3, 12, 4, 11), (11, 4, 12, 3))]))
def cloud(d, y=0):
    for box in ((1, 6, 8, 11), (4, 3, 11, 11), (8, 6, 14, 11)):
        d.ellipse((box[0], box[1] + y, box[2], box[3] + y), fill=CLOUD)
icon("cloud", cloud)
icon("rain", lambda d: (cloud(d, -2), [d.line((x, 11, x - 1, 14), fill=DROP) for x in (5, 8, 11)]))
icon("snow", lambda d: (cloud(d, -2), [d.rectangle((x, y, x + 1, y + 1), fill=(255, 255, 255, 255)) for x, y in ((3, 11), (7, 13), (11, 11))]))
icon("spring", lambda d: ([d.ellipse((x - 3, y - 3, x + 2, y + 2), fill=(248, 170, 190, 255)) for x, y in ((8, 5), (5, 8), (11, 8), (6, 12), (10, 12))], d.ellipse((6, 7, 9, 10), fill=SUN)))
icon("summer", lambda d: ([d.ellipse((x - 2, y - 2, x + 2, y + 2), fill=SUN) for x, y in ((8, 3), (8, 12), (3, 8), (12, 8), (4, 4), (11, 4), (4, 11), (11, 11))], d.ellipse((5, 5, 10, 10), fill=(120, 80, 48, 255))))
icon("autumn", lambda d: (d.polygon([(8, 1), (10, 5), (14, 5), (12, 9), (13, 12), (8, 11), (3, 12), (4, 9), (2, 5), (6, 5)], fill=(214, 110, 46, 255)), d.line((8, 8, 8, 14), fill=BROWN)))
icon("winter", lambda d: [d.line(l, fill=(210, 236, 255, 255)) for l in ((7, 2, 7, 13), (2, 7, 13, 7), (3, 3, 12, 12), (12, 3, 3, 12))])
icon("star", lambda d: d.polygon([(8, 1), (10, 6), (14, 6), (11, 9), (12, 14), (8, 11), (4, 14), (5, 9), (2, 6), (6, 6)], fill=SUN))
icon("heart", lambda d: (d.ellipse((2, 3, 8, 9), fill=RED), d.ellipse((7, 3, 13, 9), fill=RED), d.polygon([(2, 7), (13, 7), (8, 13), (7, 13)], fill=RED)))
icon("no", lambda d: (d.ellipse((2, 2, 13, 13), fill=RED), d.ellipse((5, 5, 10, 10), fill=CREAM), d.line((4, 11, 11, 4), fill=RED, width=2)))
icon("calendar", lambda d: (d.rectangle((2, 3, 13, 13), fill=CREAM), d.rectangle((2, 3, 13, 6), fill=RED), [d.rectangle((x, y, x + 1, y + 1), fill=BROWN) for x in (4, 7, 10) for y in (8, 11)]))

# ---- dalam tenda: kamar 320x180 (tampil dua kali lipat) ----
def tent_room():
    img = Image.new("RGBA", (320, 180), (14, 10, 18, 255))
    d = ImageDraw.Draw(img)
    frame, frame_hi = (138, 75, 34, 255), (217, 138, 61, 255)
    d.rectangle((76, 14, 243, 157), fill=frame)
    d.rectangle((78, 16, 241, 155), fill=frame_hi)
    d.rectangle((82, 20, 237, 151), fill=OUT)
    # dinding kain
    d.rectangle((83, 21, 236, 66), fill=(112, 146, 92, 255))
    for x in range(83, 237, 22):
        d.rectangle((x, 21, x + 10, 66), fill=(102, 134, 84, 255))
        for y in range(24, 64, 6):
            d.point([(x + 11, y), (x + 11, y + 1)], fill=(160, 190, 128, 255))
    for x in (83, 159, 234):
        d.rectangle((x, 21, x + 2, 68), fill=(130, 90, 56, 255))
    d.rectangle((83, 67, 236, 71), fill=(150, 104, 62, 255))
    d.line((83, 72, 236, 72), fill=(84, 56, 36, 255))
    # lantai tanah padat
    d.rectangle((83, 73, 236, 150), fill=(176, 134, 88, 255))
    for _ in range(520):
        x, y = random.randrange(83, 236), random.randrange(73, 150)
        d.point([(x, y), (x + 1, y)], fill=random.choice([(160, 118, 76, 255), (192, 152, 104, 255)]))
    # pintu keluar
    d.rectangle((144, 151, 175, 157), fill=(176, 134, 88, 255))
    d.rectangle((141, 150, 143, 157), fill=frame)
    d.rectangle((176, 150, 178, 157), fill=frame)
    img.save(SPR / "tent_room.png")

tent_room()

def mat(d):
    d.rounded_rectangle((2, 2, 29, 39), radius=3, fill=(120, 164, 74, 255))
    for x in range(5, 28, 5):
        d.line((x, 4, x + 2, 37), fill=(90, 134, 58, 255))
        d.line((x + 2, 4, x + 3, 37), fill=(152, 190, 96, 255))
    d.rounded_rectangle((6, 4, 25, 12), radius=3, fill=(232, 208, 150, 255))
    d.line((8, 8, 23, 8), fill=(200, 170, 112, 255))

small("mat", 32, 42, mat)

def lamp(d):
    d.arc((4, 1, 15, 12), 180, 360, fill=(150, 160, 184, 255))
    d.rectangle((6, 6, 13, 8), fill=(70, 130, 110, 255))
    d.rectangle((5, 9, 14, 17), fill=(255, 226, 130, 255))
    d.rectangle((9, 11, 10, 15), fill=(255, 250, 220, 255))
    d.line((5, 9, 5, 17), fill=(150, 160, 184, 255))
    d.line((14, 9, 14, 17), fill=(150, 160, 184, 255))
    d.rectangle((4, 18, 15, 22), fill=(70, 130, 110, 255))

small("lamp", 20, 24, lamp)

icon("sleep", lambda d: (d.pieslice((2, 2, 13, 13), 40, 320, fill=SUN), d.ellipse((6, 2, 15, 11), fill=(0, 0, 0, 0))))

# ---- musik per momen ----
def note(freq, dur, vol, shape=(1.0, 0.25, 0.08), decay=2.5):
    out, n = [], int(dur * RATE)
    for i in range(n):
        t = i / RATE
        env = min(1.0, t / 0.02) * math.exp(-decay * t) * min(1.0, (dur - t) / 0.05)
        out.append(env * vol * sum(a * math.sin(2 * math.pi * freq * (k + 1) * t) for k, a in enumerate(shape)))
    return out

def hz(semi):
    return 220.0 * 2 ** (semi / 12.0)

def song(name, beat, chords, melody, lead_vol=0.3, pad_vol=0.12, decay=2.2, pulse=False):
    """chords: satu akor per 4 ketuk. melody: (ketuk_mulai, nada, panjang_ketuk)."""
    total = int(len(chords) * 4 * beat * RATE)
    mix = [0.0] * total

    def put(at, samples):
        start = int(at * RATE)
        for i, s in enumerate(samples):
            mix[(start + i) % total] += s

    for c, chord in enumerate(chords):
        for semi in chord:
            put(c * 4 * beat, note(hz(semi - 12), 4 * beat, pad_vol, (1.0, 0.15), 0.5))
        for k in range(8 if pulse else 4):
            step = beat / 2 if pulse else beat
            put(c * 4 * beat + k * step, note(hz(chord[0] - 24 if pulse else chord[k % len(chord)]), step, pad_vol * (1.4 if pulse else 0.8), decay=7))
    for at, semi, length in melody:
        put(at * beat, note(hz(semi), length * beat + 0.2, lead_vol, decay=decay))
    save(name, mix)

# siang: cerah dan santai
song("music_day", 0.5, [(3, 7, 10), (10, 14, 17), (12, 15, 19), (8, 12, 15)],
     [(0, 19, 1), (1, 22, 1), (2, 24, 2), (4, 22, 1.5), (5.5, 17, 0.5), (6, 19, 2), (8, 24, 1), (9, 22, 1), (10, 19, 2), (12, 15, 1), (13, 17, 1), (14, 19, 2)])
# malam: pelan dan sunyi
song("music_night", 0.8, [(0, 3, 7), (-4, 0, 3), (3, 7, 10), (-2, 2, 5)],
     [(0, 19, 3), (4, 15, 3), (8, 22, 2), (10, 19, 2), (12, 17, 4)], lead_vol=0.24, decay=1.2)
# tegang: suara di kepala
song("music_tense", 0.34, [(0, 3, 6), (1, 4, 7), (0, 3, 6), (-1, 2, 5)],
     [(3, 18, 1), (7, 19, 1), (11, 18, 1), (13, 15, 1), (15, 14, 1)], lead_vol=0.16, pad_vol=0.14, pulse=True)
# di dalam tenda: hangat
song("music_cozy", 0.65, [(3, 7, 10), (-4, 0, 3), (-2, 2, 5), (3, 7, 10)],
     [(1, 15, 1), (2, 19, 2), (5, 17, 1), (6, 15, 2), (9, 14, 1), (10, 17, 2), (13, 19, 3)], lead_vol=0.24)
# menang: semangat
song("music_happy", 0.36, [(3, 7, 10), (8, 12, 15), (10, 14, 17), (3, 7, 10)],
     [(0, 15, 1), (1, 19, 1), (2, 22, 2), (4, 24, 1), (5, 22, 1), (6, 20, 2), (8, 22, 1), (9, 26, 1), (10, 29, 2), (12, 27, 4)], decay=3)

# ---- alat dan bahan baru ----
BAMBOO, BAMBOO_HI, STEEL = (132, 176, 80, 255), (176, 210, 112, 255), (160, 164, 176, 255)

def bamboo(d):
    for x, top in ((4, 6), (10, 2), (16, 9)):
        d.rectangle((x, top, x + 3, 34), fill=BAMBOO)
        d.line((x + 1, top, x + 1, 34), fill=BAMBOO_HI)
        for y in range(top + 6, 34, 8):
            d.line((x, y, x + 3, y), fill=(92, 128, 56, 255))
        d.polygon([(x + 3, top + 4), (x + 8, top), (x + 5, top + 6)], fill=(96, 150, 70, 255))

small("bamboo", 24, 36, bamboo)

def vine(d):
    d.ellipse((2, 6, 21, 18), fill=(52, 104, 66, 255))
    for x in (5, 10, 15):
        d.arc((x - 4, 2, x + 4, 16), 180, 360, fill=(150, 190, 90, 255), width=2)
        d.ellipse((x - 1, 9, x + 2, 12), fill=(96, 160, 80, 255))

small("vine", 24, 20, vine)

def stump(d):
    d.rectangle((3, 6, 18, 15), fill=(120, 80, 50, 255))
    d.ellipse((3, 2, 18, 10), fill=(196, 154, 104, 255))
    d.ellipse((7, 4, 14, 8), outline=(150, 108, 70, 255))
    d.line((2, 15, 6, 12), fill=(120, 80, 50, 255), width=2)

small("stump", 22, 17, stump)

def bench(d):
    d.rectangle((3, 8, 28, 12), fill=(166, 118, 74, 255))
    d.line((3, 8, 28, 8), fill=(196, 154, 104, 255))
    for x in (5, 24):
        d.rectangle((x, 13, x + 2, 19), fill=(120, 80, 50, 255))
    d.polygon([(9, 4), (13, 2), (15, 7), (10, 7)], fill=(150, 150, 160, 255))
    d.line((17, 6, 26, 4), fill=(120, 80, 48, 255), width=2)

small("bench", 32, 21, bench)

icon("knife", lambda d: (d.polygon([(13, 1), (14, 4), (8, 10), (6, 8)], fill=STEEL), d.line((7, 9, 3, 13), fill=BROWN, width=3), d.line((5, 8, 8, 11), fill=(196, 84, 70, 255))))
icon("axe", lambda d: (d.line((4, 14, 11, 3), fill=BROWN, width=2), d.polygon([(8, 2), (13, 1), (15, 7), (11, 8), (10, 5)], fill=STEEL)))
icon("rod", lambda d: (d.line((2, 14, 13, 2), fill=BAMBOO, width=2), d.line((13, 2, 13, 10), fill=CREAM), d.arc((10, 8, 14, 13), 0, 180, fill=STEEL)))
icon("bamboo", lambda d: (d.rectangle((3, 3, 6, 14), fill=BAMBOO), d.rectangle((9, 1, 12, 12), fill=BAMBOO), [d.line((x, y, x + 3, y), fill=(92, 128, 56, 255)) for x, y in ((3, 8), (9, 6))]))
icon("vine", lambda d: (d.arc((2, 3, 13, 13), 0, 360, fill=(120, 170, 80, 255), width=2), d.arc((5, 6, 11, 11), 0, 360, fill=(96, 140, 66, 255), width=1)))
icon("fish", lambda d: (d.ellipse((2, 5, 11, 11), fill=(110, 170, 220, 255)), d.polygon([(10, 8), (14, 4), (14, 12)], fill=(90, 140, 200, 255)), d.point((4, 7), fill=OUT)))
save("chop", [s * 1.6 for s in voice(0.12, 180, 90, 0.6, breath=0.5)])

# ---- layar judul: huruf pixel, pemandangan senja, ikon zoom ----
GLYPHS = {
	"A": "01110 10001 10001 11111 10001 10001 10001", "D": "11110 10001 10001 10001 10001 10001 11110",
	"E": "11111 10000 10000 11110 10000 10000 11111", "F": "11111 10000 10000 11110 10000 10000 10000",
	"H": "10001 10001 10001 11111 10001 10001 10001", "I": "11111 00100 00100 00100 00100 00100 11111",
	"L": "10000 10000 10000 10000 10000 10000 11111", "M": "10001 11011 10101 10101 10001 10001 10001",
	"N": "10001 11001 10101 10011 10001 10001 10001", "O": "01110 10001 10001 10001 10001 10001 01110",
	"P": "11110 10001 10001 11110 10000 10000 10000", "R": "11110 10001 10001 11110 10100 10010 10001",
	"S": "01111 10000 10000 01110 00001 00001 11110", "T": "11111 00100 00100 00100 00100 00100 00100",
	"&": "01100 10010 10100 01000 10101 10010 01101", " ": "000 000 000 000 000 000 000",
}

def word(text, scale, top, bottom, edge=3):
    """Tulisan pixel dengan gradasi, garis tepi tebal, dan bayangan."""
    rows = [GLYPHS[c].split() for c in text]
    width = sum(len(r[0]) + 1 for r in rows) - 1
    w, h = width * scale + edge * 2, 7 * scale + edge * 2 + 4
    mask = Image.new("L", (w, h), 0)
    md, x = ImageDraw.Draw(mask), edge
    for r in rows:
        for gy, line in enumerate(r):
            for gx, bit in enumerate(line):
                if bit == "1":
                    md.rectangle((x + gx * scale, edge + gy * scale, x + (gx + 1) * scale - 1, edge + (gy + 1) * scale - 1), fill=255)
        x += (len(r[0]) + 1) * scale
    fat = mask.filter(ImageFilter.MaxFilter(edge * 2 + 1))
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    img.paste((24, 12, 36, 160), (0, 4), fat)
    img.paste((52, 26, 48, 255), (0, 0), fat)
    fill = Image.new("RGBA", (w, h))
    fd = ImageDraw.Draw(fill)
    for y in range(h):
        k = min(1.0, max(0.0, (y - edge) / (7 * scale - 1)))
        fd.line((0, y, w, y), fill=tuple(int(a + (b - a) * k) for a, b in zip(top, bottom)) + (255,))
    fd.rectangle((0, edge, w, edge + max(1, scale // 2) - 1), fill=(255, 250, 220, 255))
    img.paste(fill, (0, 0), mask)
    return img

def title_logo():
    big = word("THE LITTLE PROOF", 5, (255, 228, 140), (232, 130, 62))
    sub_ = word("STORIES OF LEO & HIS MIND", 2, (235, 224, 255), (170, 146, 236), 2)
    big.save(SPR / "title_logo.png")
    sub_.save(SPR / "title_sub.png")

def title_scene():
    w, h, horizon = 480, 180, 116
    img = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(img)
    stops = [(0, (20, 16, 52)), (48, (70, 40, 106)), (80, (164, 70, 120)), (100, (232, 112, 94)), (horizon, (255, 188, 104))]
    def sky_at(y):
        for (a, ca), (b, cb) in zip(stops, stops[1:]):
            if y <= b:
                k = (y - a) / (b - a)
                return tuple(int(p + (q - p) * k) for p, q in zip(ca, cb))
        return stops[-1][1]
    for y in range(horizon):
        for x in range(w):
            jitter = ((x * 2 + y * 3) % 4) - 1.5  # dithering halus
            d.point((x, y), fill=sky_at(max(0, min(horizon, int(y + jitter * 1.6)))) + (255,))
    for i in range(110):
        x, y = random.randrange(w), random.randrange(56)
        d.point((x, y), fill=(255, 250, 230, 255 if i % 3 == 0 else 150))
    d.pieslice((206, horizon - 26, 258, horizon + 26), 180, 360, fill=(255, 226, 150, 255))
    d.pieslice((216, horizon - 17, 248, horizon + 17), 180, 360, fill=(255, 244, 200, 255))
    for cx, cy, cw in ((196, 88, 26), (300, 70, 36), (420, 90, 46)):
        d.ellipse((cx - cw, cy - 4, cx + cw, cy + 4), fill=(222, 120, 130, 255))
        d.ellipse((cx - cw // 2, cy - 9, cx + cw // 3, cy + 2), fill=(240, 146, 134, 255))
    d.polygon([(292, horizon), (330, 92), (350, 97), (372, 74), (396, 90), (420, 84), (466, horizon)], fill=(66, 36, 86, 255))
    d.polygon([(322, horizon), (362, 100), (398, 104), (448, 96), (480, horizon)], fill=(46, 28, 66, 255))
    for px_, py in ((330, 94), (408, 88), (444, 98)):
        d.line((px_, horizon, px_ + 3, py), fill=(36, 20, 52, 255), width=2)
        for dx, dy in ((-11, 3), (-8, -5), (1, -8), (10, -4), (12, 4)):
            d.line((px_ + 3, py, px_ + 3 + dx, py + dy), fill=(36, 20, 52, 255), width=2)
    for y in range(horizon, h):
        k = (y - horizon) / (h - horizon)
        d.line((0, y, w, y), fill=(int(120 - 90 * k), int(78 - 40 * k), int(128 - 40 * k), 255))
    # pantai di kiri bawah
    d.polygon([(0, 140), (60, 146), (130, 152), (188, 163), (222, h), (0, h)], fill=(142, 92, 84, 255))
    d.polygon([(0, 148), (70, 154), (140, 162), (190, h), (0, h)], fill=(112, 70, 74, 255))
    d.line([(0, 140), (60, 146), (130, 152), (188, 163), (222, h)], fill=(255, 210, 170, 255), width=2)
    for i in range(70):
        x, y = random.randrange(0, 180), random.randrange(152, h)
        d.point((x, y), fill=(160, 108, 92, 255))
    # tenda dan batang pohon
    d.polygon([(96, 154), (120, 128), (146, 156)], fill=(90, 62, 82, 255), outline=(30, 16, 38, 255))
    d.polygon([(112, 155), (120, 140), (129, 156)], fill=(40, 22, 44, 255))
    d.line((120, 128, 146, 156), fill=(255, 170, 110, 255))
    d.rectangle((143, 166, 178, 172), fill=(66, 40, 52, 255), outline=(30, 16, 38, 255))
    # Leo duduk membelakangi, menatap laut
    d.ellipse((151, 138, 171, 157), fill=(40, 24, 34, 255))
    d.polygon([(154, 139), (160, 133), (164, 140)], fill=(40, 24, 34, 255))
    d.polygon([(149, 169), (152, 156), (170, 156), (174, 169)], fill=(150, 156, 190, 255), outline=(30, 16, 38, 255))
    d.line((170, 156, 174, 169), fill=(255, 190, 130, 255))
    d.line((171, 145, 170, 152), fill=(255, 190, 130, 255))
    d.line((155, 160, 167, 160), fill=(56, 214, 226, 255))
    img.save(SPR / "title_bg.png")

title_logo()
title_scene()
def lens(d, plus):
    d.line((9, 9, 14, 14), fill=OUT, width=3)
    d.ellipse((1, 1, 11, 11), fill=(206, 232, 244, 255), outline=OUT)
    d.line((4, 6, 8, 6), fill=OUT)
    if plus:
        d.line((6, 4, 6, 8), fill=OUT)

icon("zoom_in", lambda d: lens(d, True))
icon("zoom_out", lambda d: lens(d, False))
song("music_title", 0.72, [(3, 7, 10), (-2, 2, 5), (-4, 0, 3), (-2, 2, 5)],
     [(0, 22, 2), (2, 19, 1), (3, 17, 1), (4, 14, 3), (8, 15, 2), (10, 19, 1), (11, 22, 1), (12, 26, 3)], lead_vol=0.26, decay=1.3)

# ---- keluarga di tengah pulau ----
def villager(name, cloth, cloth_sh, hair, extra=None):
    img = leo("down", "idle")
    swap = {JACKET: cloth, JACKET_SH: cloth_sh, JACKET_HI: cloth, NEON: (170, 140, 80, 255), SHIRT: cloth_sh, SHIRT_SH: cloth_sh,
            HAIR: hair[0], HAIR_HI: hair[1], HAIR_MID: hair[0], HAIR_SH: hair[2], SHOE: (150, 108, 74, 255),
            SKIN: (190, 134, 92, 255), SKIN_HI: (212, 158, 112, 255), SKIN_SH: (160, 108, 74, 255), PANTS: (126, 100, 66, 255), PANTS_SH: (98, 76, 50, 255)}
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            if px[x, y] in swap:
                px[x, y] = swap[px[x, y]]
    if extra:
        extra(ImageDraw.Draw(img))
    img.save(SPR / (name + ".png"))

def beard(d):
    d.polygon([(16, 35), (20, 38), (28, 38), (32, 35), (29, 43), (24, 45), (19, 43)], fill=(84, 74, 70, 255))

def long_hair(d):
    for x0 in (6, 35):
        d.rectangle((x0, 22, x0 + 6, 46), fill=(46, 30, 28, 255), outline=OUT)
    d.ellipse((19, 0, 29, 9), fill=(46, 30, 28, 255), outline=OUT)

villager("karu", (158, 122, 80, 255), (122, 92, 60, 255), ((70, 62, 60, 255), (128, 120, 116, 255), (50, 44, 44, 255)), beard)
villager("sani", (176, 92, 78, 255), (136, 68, 60, 255), ((46, 30, 28, 255), (90, 60, 50, 255), (34, 22, 22, 255)), long_hair)
villager("nilo", (110, 150, 92, 255), (82, 116, 70, 255), ((40, 26, 24, 255), (84, 56, 44, 255), (30, 20, 20, 255)))

def hut(d):
    d.rectangle((8, 26, 55, 52), fill=(150, 108, 70, 255), outline=OUT)
    for x in range(14, 55, 7):
        d.line((x, 27, x, 51), fill=(120, 84, 56, 255))
    d.rectangle((26, 34, 38, 52), fill=(60, 36, 34, 255), outline=OUT)
    d.polygon([(0, 30), (32, 2), (63, 30)], fill=(196, 164, 92, 255), outline=OUT)
    for k in range(1, 6):
        d.line((32, 4, k * 11 - 2, 29), fill=(164, 132, 70, 255))

small("hut", 64, 54, hut)

def patch(d):
    d.rectangle((1, 2, 46, 25), fill=(120, 84, 56, 255))
    for y in (7, 15, 23):
        for x in range(6, 46, 9):
            d.ellipse((x - 2, y - 4, x + 2, y), fill=(110, 170, 84, 255))

small("patch", 48, 28, patch)
icon("village", lambda d: (d.rectangle((4, 8, 11, 14), fill=BROWN), d.polygon([(1, 8), (8, 2), (15, 8)], fill=(196, 164, 92, 255)), d.rectangle((7, 10, 9, 14), fill=OUT)))
icon("teach", lambda d: (d.rectangle((2, 3, 13, 12), fill=CREAM), d.line((5, 10, 7, 5), fill=OUT), d.line((7, 5, 9, 10), fill=OUT), d.line((6, 8, 8, 8), fill=OUT)))
icon("fishmom", lambda d: (d.ellipse((2, 5, 11, 11), fill=(110, 170, 220, 255)), d.polygon([(10, 8), (14, 4), (14, 12)], fill=(90, 140, 200, 255)), d.point((4, 7), fill=OUT)))
icon("roof", lambda d: (d.polygon([(1, 10), (8, 2), (15, 10)], fill=(196, 164, 92, 255)), d.line((4, 9, 8, 4), fill=BROWN), d.line((8, 4, 12, 9), fill=BROWN), d.rectangle((4, 11, 11, 13), fill=BROWN)))
