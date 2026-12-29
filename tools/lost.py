"""Siapkan aset game pembukaan LOST (tools/lost/): latar, figuran, benda kenangan, suara, dan sprite crew.
Jalankan setelah crew.py, ale_faces.py, leo_from_ref.py:  python3 tools/lost.py"""
import math, random, shutil, struct, wave
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent
SRC, OUT = ROOT / "leo_test", ROOT / "lost" / "a"
CLEAR = (0, 0, 0, 0)
for sub in ("bg", "spr", "face", "item", "amb"):
    (OUT / sub).mkdir(parents=True, exist_ok=True)

# ---- sprite dan wajah crew ----
for who, sheet in (("leo", "leo_sheet"), ("ode", "ode_sheet"), ("sam", "sam_sheet"), ("thea", "thea_sheet")):
    shutil.copy(SRC / f"{sheet}.png", OUT / "spr" / f"{who}.png")
    (OUT / "face" / who).mkdir(exist_ok=True)
    for f in (SRC / ("faces" if who == "leo" else who)).glob("*.png"):
        shutil.copy(f, OUT / "face" / who / f.name)

# ---- figuran (diam, hadap depan) ----
LINE = (30, 16, 30, 255)

def person(name, skin, hair, top, bottom, long_hair=False, height=43, cap=None, mustache=False):
    img = Image.new("RGBA", (40, 48), CLEAR)
    d = ImageDraw.Draw(img)
    def box(x0, y0, x1, y1, c):
        d.rectangle((x0 - 1, y0 - 1, x1 + 1, y1 + 1), fill=LINE)
        d.rectangle((x0, y0, x1, y1), fill=c)
    if long_hair:
        box(11, 12, 28, 30, hair)
    box(15, 38, 18, 45, bottom); box(21, 38, 24, 45, bottom)
    box(14, 45, 18, 46, (70, 48, 40, 255)); box(21, 45, 25, 46, (70, 48, 40, 255))
    box(12, 27, 14, 36, top); box(25, 27, 27, 36, top)
    box(12, 36, 14, 37, skin); box(25, 36, 27, 37, skin)
    box(15, 26, 24, 38, top)
    box(13, 12, 26, 24, skin)
    box(12, 7, 27, 13, hair)
    d.rectangle((12, 13, 14, 18), fill=hair); d.rectangle((25, 13, 27, 18), fill=hair)
    for x in (16, 22):
        d.rectangle((x, 17, x + 1, 19), fill=(50, 30, 30, 255))
    if mustache:
        d.rectangle((16, 22, 23, 23), fill=hair)
    if cap:
        box(12, 5, 27, 11, cap)
    if height != 43:
        k = height / 43
        small = img.resize((round(40 * k), round(48 * k)), Image.NEAREST)
        img = Image.new("RGBA", (40, 48), CLEAR)
        img.paste(small, ((40 - small.width) // 2, 48 - small.height))
    img.save(OUT / "spr" / f"{name}.png")

person("magdalena", (214, 158, 118, 255), (150, 142, 140, 255), (116, 140, 96, 255), (104, 78, 62, 255), long_hair=True)
person("berto", (150, 96, 68, 255), (44, 34, 34, 255), (70, 108, 140, 255), (72, 66, 60, 255), mustache=True)
person("pam", (240, 196, 160, 255), (60, 40, 44, 255), (196, 120, 130, 255), (90, 70, 80, 255), long_hair=True, height=33)
person("yaneer", (224, 170, 130, 255), (36, 30, 32, 255), (84, 100, 62, 255), (60, 70, 48, 255), cap=(70, 86, 52, 255))
person("melanie", (244, 206, 170, 255), (150, 110, 80, 255), (170, 110, 120, 255), (96, 72, 90, 255), long_hair=True)
person("pierre", (232, 186, 150, 255), (50, 40, 40, 255), (74, 78, 90, 255), (46, 48, 58, 255), mustache=True)
person("pramuka", (222, 168, 128, 255), (40, 30, 30, 255), (150, 118, 74, 255), (96, 72, 48, 255), cap=(176, 60, 50, 255))

# ---- latar tampak atas miring (ala RPG 16-bit), digambar 1x lalu ditampilkan 2x ----
W, H = 320, 180

def canvas(colour, w=W, h=H):
    img = Image.new("RGB", (w, h), colour)
    return img, ImageDraw.Draw(img)

def speckle(d, box, colour, n, size=1, seed=1):
    r = random.Random(seed)
    for _ in range(n):
        x, y = r.randrange(box[0], box[2]), r.randrange(box[1], box[3])
        d.rectangle((x, y, x + size - 1, y + size - 1), fill=colour)

def shadow(img, box):
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rectangle(box, fill=70)
    img.paste((20, 12, 26), (0, 0), mask)

def grass(d, w, h, base=(112, 164, 80), seed=2):
    d.rectangle((0, 0, w, h), fill=base)
    light, dark = tuple(min(255, c + 18) for c in base), tuple(max(0, c - 18) for c in base)
    speckle(d, (0, 0, w, h), light, w * h // 160, 2, seed)
    speckle(d, (0, 0, w, h), dark, w * h // 200, 2, seed + 1)

def tree(img, x, y, r=16, c=(52, 112, 66)):
    """Pohon dilihat dari atas: bayangan, batang, tajuk bulat bertingkat."""
    d = ImageDraw.Draw(img)
    shadow(img, (x - r + 4, y - 4, x + r + 2, y + 4))
    d.rectangle((x - 3, y - 10, x + 3, y), fill=(92, 62, 44))
    top = y - r - 8
    for k, shade in ((1.0, -26), (0.82, 0), (0.45, 26)):
        rr, off = int(r * k), int(r * (1 - k) * 0.5)
        d.ellipse((x - rr - off, top - rr - off, x + rr - off, top + rr - off), fill=tuple(max(0, min(255, v + shade)) for v in c))

def house(img, x, y, w, wall, roof, lit=False, roof_h=34, wall_h=24):
    """Rumah: atap terlihat dari atas, dinding depan di bawahnya. (x, y) = sudut kiri bawah."""
    d = ImageDraw.Draw(img)
    shadow(img, (x + 4, y - 2, x + w + 8, y + 6))
    top = y - wall_h - roof_h
    d.rectangle((x, y - wall_h, x + w, y), fill=wall, outline=(56, 36, 34))
    d.rectangle((x - 5, top, x + w + 5, y - wall_h + 2), fill=roof, outline=(56, 36, 34))
    mid = top + roof_h // 2
    d.rectangle((x - 5, top, x + w + 5, mid), fill=tuple(min(255, c + 24) for c in roof))
    for row in range(top + 6, y - wall_h, 6):
        d.line((x - 4, row, x + w + 4, row), fill=tuple(max(0, c - 22) for c in roof))
    d.line((x - 5, mid, x + w + 5, mid), fill=(56, 36, 34), width=2)
    d.rectangle((x + w // 2 - 6, y - 17, x + w // 2 + 6, y), fill=(84, 52, 40))
    glass = (255, 216, 124) if lit else (126, 178, 198)
    for wx in (x + 6, x + w - 18):
        d.rectangle((wx, y - 18, wx + 12, y - 8), fill=glass, outline=(84, 52, 40))

def save(img, name):
    img.save(OUT / "bg" / f"{name}.png")

# ---------- Zakrya: peta 480x272, adegan warung ada di kiri atas ----------
MW, MH = 480, 272
img, d = canvas((156, 122, 98), MW, MH)
speckle(d, (0, 0, MW, MH), (140, 108, 88), 1400, 2, 4)
for y in range(84, MH, 14):  # ubin trotoar
    for x in range((y // 14 % 2) * 10, MW, 20):
        d.line((x, y, x + 18, y), fill=(128, 98, 82))
d.rectangle((0, 186, MW, 232), fill=(76, 70, 84))  # jalan raya
speckle(d, (0, 186, MW, 232), (88, 82, 96), 500, 1, 5)
for x in range(6, MW, 34):
    d.rectangle((x, 208, x + 16, 209), fill=(224, 204, 150))
for x in (150, 372):
    for k in range(6):
        d.rectangle((x, 189 + k * 7, x + 30, 192 + k * 7), fill=(214, 208, 200))
for x, w, wall, roof, lit in ((6, 62, (188, 150, 120), (92, 74, 128), True), (78, 70, (150, 160, 170), (150, 84, 70), True),
                              (330, 66, (196, 168, 120), (70, 110, 112), True), (408, 66, (170, 130, 140), (120, 80, 110), False)):
    house(img, x, 80, w, wall, roof, lit, 46, 30)
d = ImageDraw.Draw(img)
# warung: tenda bergaris dari atas dan meja
shadow(img, (170, 70, 318, 92))
d.rectangle((168, 30, 312, 84), fill=(108, 66, 52), outline=(56, 36, 34))
for i, x in enumerate(range(166, 312, 16)):
    d.rectangle((x, 16, x + 15, 58), fill=(206, 74, 62) if i % 2 else (240, 224, 196))
    d.polygon([(x, 58), (x + 15, 58), (x + 8, 66)], fill=(206, 74, 62) if i % 2 else (240, 224, 196))
d.rectangle((176, 78, 304, 92), fill=(176, 122, 78), outline=(84, 52, 40))
for x in (188, 212, 236, 260, 284):
    d.ellipse((x, 80, x + 10, 87), fill=(232, 222, 202), outline=(150, 110, 80))
for x, y in ((200, 100), (258, 100)):
    d.ellipse((x, y, x + 12, y + 7), fill=(110, 76, 58), outline=(70, 46, 36))
for x, y in ((156, 92), (326, 180), (40, 182), (456, 180), (120, 250), (300, 252)):
    d.ellipse((x - 9, y - 18, x + 9, y), fill=(255, 224, 150)); d.ellipse((x - 5, y - 14, x + 5, y - 4), fill=(255, 248, 210))
    d.rectangle((x - 1, y, x + 1, y + 12), fill=(48, 40, 56))
for x, y in ((24, 168), (60, 166), (410, 170), (446, 168), (30, 270), (200, 270), (380, 270), (460, 268)):
    tree(img, x, y, 13)
save(img, "zakrya")

# ---------- camp Zamaru ----------
def camp(night):
    img, d = canvas((0, 0, 0))
    grass(d, W, H, (44, 74, 62) if night else (112, 160, 82))
    d.ellipse((70, 70, 250, 190), fill=(96, 84, 66) if night else (170, 142, 100))
    speckle(d, (90, 96, 232, 170), (78, 68, 54) if night else (150, 124, 86), 240, 2)
    d.rectangle((0, 0, W, 16), fill=(60, 64, 84) if night else (128, 120, 108))  # tebing
    for x in range(0, W, 13):
        d.line((x, 2, x + 5, 15), fill=(44, 48, 66) if night else (100, 94, 86), width=2)
    leaf = (26, 56, 50) if night else (48, 108, 66)
    for x, y in ((14, 56), (38, 44), (10, 100), (30, 140), (16, 176), (306, 52), (284, 42), (310, 100), (292, 146), (304, 178), (120, 40), (204, 38)):
        tree(img, x, y, 17, leaf)
    d = ImageDraw.Draw(img)
    for x, c in ((50, (196, 92, 60)), (224, (70, 110, 150))):
        dim = tuple(v // 2 + 20 for v in c) if night else c
        shadow(img, (x + 4, 90, x + 52, 100))
        d.polygon([(x, 94), (x + 10, 56), (x + 38, 56), (x + 48, 94)], fill=dim, outline=(40, 30, 40))
        d.line((x + 24, 56, x + 24, 94), fill=(40, 30, 40))
        d.polygon([(x + 16, 94), (x + 24, 70), (x + 32, 94)], fill=(36, 28, 40))
    for x, y in ((148, 92), (172, 92), (150, 106), (170, 106), (160, 88), (160, 110)):
        d.ellipse((x - 4, y - 3, x + 4, y + 3), fill=(130, 126, 130))
    d.line((150, 102, 170, 94), fill=(110, 70, 44), width=4); d.line((150, 94, 170, 102), fill=(96, 60, 38), width=4)
    if night:
        for i, c in enumerate(((255, 120, 60), (255, 176, 70), (255, 232, 140))):
            d.polygon([(150 + i * 3, 100), (160, 76 + i * 8), (170 - i * 3, 100)], fill=c)
    return img

save(camp(False), "camp"); save(camp(True), "camp_malam")

# ---------- Berbuza: sawah petak ----------
def paddy(sad):
    img, d = canvas((0, 0, 0))
    grass(d, W, H, (110, 122, 92) if sad else (124, 166, 76))
    water, stalk = ((124, 134, 140), (150, 158, 104)) if sad else ((108, 172, 182), (198, 216, 96))
    for gx, gy in ((8, 8), (80, 8), (152, 8), (8, 50), (80, 50), (152, 50)):
        d.rectangle((gx, gy, gx + 64, gy + 36), fill=water, outline=(120, 90, 62), width=2)
        for y in range(gy + 9, gy + 36, 8):
            for x in range(gx + 7, gx + 62, 9):
                d.line((x, y, x - 2, y - 5), fill=stalk); d.line((x, y, x + 2, y - 5), fill=stalk)
    d.rectangle((0, 94, W, H), fill=(140, 116, 92) if sad else (176, 138, 92))
    speckle(d, (0, 96, W, H), (120, 98, 78) if sad else (156, 120, 80), 330, 2)
    d.rectangle((224, 0, 240, 96), fill=(140, 116, 92) if sad else (176, 138, 92))
    house(img, 248, 82, 62, (176, 132, 90), (132, 70, 52), sad)
    for x, y in ((300, 140), (22, 176), (296, 178)):
        tree(img, x, y, 15, (74, 100, 70) if sad else (52, 112, 66))
    return img

save(paddy(False), "berbuza")
img = paddy(True); d = ImageDraw.Draw(img)
shadow(img, (58, 122, 86, 132))
d.rectangle((60, 118, 84, 130), fill=(150, 150, 156), outline=(80, 80, 90)); d.ellipse((60, 100, 84, 124), fill=(176, 176, 182), outline=(80, 80, 90))
d.rectangle((71, 105, 73, 121), fill=(96, 96, 104)); d.rectangle((65, 110, 79, 112), fill=(96, 96, 104))
d.rectangle((58, 132, 86, 152), fill=(116, 90, 70))
speckle(d, (60, 134, 84, 150), (232, 140, 160), 40, 2)
save(img, "berbuza_duka")

# ---------- pesisir ----------
def waves(d, box, colour, n, seed=8):
    r = random.Random(seed)
    for _ in range(n):
        x, y = r.randrange(box[0], box[2] - 8), r.randrange(box[1], box[3])
        d.line((x, y, x + 6, y), fill=colour)

img, d = canvas((60, 82, 112)); waves(d, (0, 0, W, 116), (130, 154, 182), 120)
d.rectangle((0, 116, W, H), fill=(126, 112, 98))
d.line((0, 116, W, 116), fill=(196, 208, 220), width=3)
speckle(d, (0, 120, W, H), (108, 96, 86), 300, 2)
shadow(img, (130, 112, 196, 128))
d.ellipse((128, 98, 194, 126), fill=(122, 78, 50), outline=(60, 38, 28)); d.ellipse((138, 104, 184, 120), fill=(92, 58, 40))
d.ellipse((148, 105, 172, 119), fill=(226, 220, 204)); d.ellipse((164, 108, 172, 116), fill=(214, 150, 116))
r = random.Random(9)
for _ in range(240):
    x, y = r.randrange(W), r.randrange(H)
    d.line((x, y, x - 3, y + 7), fill=(182, 198, 216))
save(img, "laut_hujan")

img, d = canvas((232, 206, 150)); speckle(d, (0, 0, W, H), (214, 188, 134), 700, 2)
d.polygon([(206, 0), (W, 0), (W, H), (262, H), (236, 120), (248, 70)], fill=(62, 142, 182))
d.line([(206, 0), (248, 70), (236, 120), (262, H)], fill=(236, 246, 244), width=4)
waves(d, (262, 0, W, H), (170, 220, 230), 40)
house(img, 24, 92, 66, (150, 116, 90), (90, 120, 110))
d = ImageDraw.Draw(img)
for x in (112, 150):  # jemuran jaring
    d.rectangle((x, 44, x + 2, 78), fill=(96, 66, 46))
for y in range(48, 72, 5):
    d.line((114, y, 150, y + 3), fill=(120, 130, 130))
d.ellipse((180, 100, 214, 116), fill=(122, 78, 50), outline=(60, 38, 28))
for x, y in ((14, 160), (300 - 120, 40)):
    tree(img, x, y, 14, (66, 130, 80))
save(img, "makissar")

img, d = canvas((88, 72, 130)); waves(d, (0, 0, W, H), (240, 160, 120), 190)
d.ellipse((204, 18, 262, 44), fill=(255, 190, 120)); waves(d, (190, 20, 280, 60), (255, 222, 150), 30, 3)
shadow(img, (106, 70, 162, H))
d.rectangle((100, 56, 154, H), fill=(140, 96, 62), outline=(70, 46, 32))
for y in range(62, H, 9):
    d.line((101, y, 153, y), fill=(104, 70, 46))
for y in (58, 100, 142):
    for x in (96, 152):
        d.rectangle((x, y, x + 6, y + 12), fill=(84, 54, 38), outline=(50, 32, 24))
save(img, "dermaga")

# ---------- dalam ruangan: dinding belakang di atas, lantai dilihat dari atas ----------
def room(wall, floor, board):
    img, d = canvas(floor)
    for y in range(52, H, 11):
        d.line((0, y, W, y), fill=board)
        for x in range((y // 11 % 3) * 24, W, 72):
            d.line((x, y, x, y + 11), fill=board)
    d.rectangle((0, 0, W, 50), fill=wall)
    d.rectangle((0, 46, W, 52), fill=(84, 56, 46))
    d.rectangle((0, 0, 8, H), fill=(60, 40, 40)); d.rectangle((W - 9, 0, W, H), fill=(60, 40, 40))
    return img, d

def window(d, x, night):
    d.rectangle((x, 10, x + 36, 38), fill=(36, 42, 84) if night else (152, 208, 234), outline=(96, 62, 46), width=2)
    d.line((x + 18, 10, x + 18, 38), fill=(96, 62, 46), width=2)

def bed(img, x, y, blanket):
    d = ImageDraw.Draw(img)
    shadow(img, (x + 3, y + 3, x + 33, y + 55))
    d.rectangle((x, y, x + 30, y + 52), fill=(120, 82, 58), outline=(60, 40, 32))
    d.rectangle((x + 3, y + 4, x + 27, y + 16), fill=(230, 226, 214))
    d.rectangle((x + 3, y + 18, x + 27, y + 49), fill=blanket)

img, d = room((150, 134, 122), (128, 94, 70), (108, 78, 58))
for x in (40, 142, 244):
    window(d, x, True)
for x in (18, 56, 236, 274):
    bed(img, x, 58, (120, 128, 156))
save(img, "panti")

for night in (False, True):
    img, d = room((100, 78, 98) if night else (200, 154, 118), (92, 66, 58) if night else (158, 110, 76), (76, 54, 50) if night else (136, 94, 66))
    window(d, 34, night)
    d.ellipse((76, 88, 244, 168), fill=(108, 66, 80) if night else (180, 98, 92), outline=(230, 200, 160))
    shadow(img, (222, 66, 298, 96))
    d.rectangle((220, 28, 292, 90), fill=(130, 90, 62), outline=(70, 46, 34))  # alat tenun
    for x in range(226, 288, 6):
        d.line((x, 32, x, 68), fill=(230, 216, 188))
    d.rectangle((226, 68, 286, 84), fill=(188, 110, 116))
    bed(img, 16, 62, (170, 90, 96))
    d = ImageDraw.Draw(img)
    d.rectangle((110, 54, 158, 72), fill=(130, 90, 62), outline=(70, 46, 34)); d.ellipse((128, 54, 140, 64), fill=(232, 222, 202))
    save(img, "rumah_malam" if night else "rumah")

# ---------- toko bahan bangunan ----------
img, d = canvas((172, 148, 116)); speckle(d, (0, 0, W, H), (150, 128, 100), 800, 2)
house(img, 22, 90, 120, (150, 100, 72), (96, 102, 118), False, 46, 32)
d = ImageDraw.Draw(img)
d.rectangle((52, 66, 112, 90), fill=(54, 40, 40))
for row in range(4):
    for i in range(4):
        x, y = 176 + i * 24 + (row % 2) * 6, 24 + row * 13
        shadow(img, (x + 3, y + 3, x + 23, y + 13))
        ImageDraw.Draw(img).rounded_rectangle((x, y, x + 20, y + 11), 3, fill=(182, 176, 166), outline=(110, 104, 100))
d = ImageDraw.Draw(img)
for y in range(82, 100, 4):
    d.line((186, y, 296, y), fill=(112, 118, 134), width=2)
for x, y in ((24, 130), (40, 156), (270, 130), (286, 152)):
    d.ellipse((x, y, x + 22, y + 14), fill=(168, 160, 150), outline=(108, 100, 94))
save(img, "toko")

# ---------- makam pahlawan ----------
img, d = canvas((0, 0, 0)); grass(d, W, H, (108, 144, 90))
d.rectangle((140, 0, 180, H), fill=(178, 168, 150))
for y in range(6, H, 12):
    d.line((141, y, 179, y), fill=(150, 142, 128))
for y in (36, 70, 104):
    for x in list(range(24, 128, 30)) + list(range(194, 300, 30)):
        d.rectangle((x, y, x + 14, y + 18), fill=(128, 108, 84))
        d.rectangle((x + 2, y - 12, x + 12, y + 2), fill=(212, 214, 218), outline=(110, 112, 122))
        d.rectangle((x + 6, y - 16, x + 8, y - 13), fill=(196, 62, 56))
shadow(img, (154, 116, 190, 146))
d = ImageDraw.Draw(img)
d.rectangle((152, 122, 184, 150), fill=(120, 100, 80), outline=(80, 64, 52))
d.rectangle((156, 100, 180, 124), fill=(228, 230, 234), outline=(100, 102, 112)); d.ellipse((156, 90, 180, 112), fill=(228, 230, 234))
d.rectangle((163, 108, 173, 110), fill=(120, 120, 130))
speckle(d, (152, 140, 184, 150), (240, 200, 90), 16, 2)
for x, y in ((12, 56), (12, 130), (308, 56), (308, 130), (60, 178), (262, 178)):
    tree(img, x, y, 16)
save(img, "makam")

# ---- benda kenangan 48x48 ----
def item(name, draw):
    img = Image.new("RGBA", (48, 48), CLEAR)
    draw(ImageDraw.Draw(img))
    img.save(OUT / "item" / f"{name}.png")

def watch(d):
    d.ellipse((20, 2, 28, 10), outline=(236, 190, 80), width=2)
    d.ellipse((7, 8, 41, 42), fill=(236, 190, 80), outline=LINE)
    d.ellipse((11, 12, 37, 38), fill=(248, 242, 224), outline=(150, 110, 40))
    for a in range(12):
        x, y = 24 + 11 * math.sin(a * math.pi / 6), 25 - 11 * math.cos(a * math.pi / 6)
        d.point((round(x), round(y)), fill=LINE)
    d.line((24, 25, 16, 25), fill=LINE, width=2)  # jarum pendek ke 9
    d.line((24, 25, 24, 14), fill=LINE, width=1)  # jarum panjang ke 12

def beanie(d):
    d.ellipse((8, 8, 40, 44), fill=(150, 40, 52), outline=LINE)
    d.rectangle((6, 28, 42, 48), fill=CLEAR)
    d.rectangle((7, 26, 41, 36), fill=(122, 30, 44), outline=LINE)
    for x in range(11, 40, 5):
        d.line((x, 27, x, 35), fill=(94, 22, 34))
    d.rectangle((31, 29, 37, 33), fill=(230, 214, 180))

def book(d):
    d.rectangle((9, 7, 39, 41), fill=(44, 62, 110), outline=LINE)
    d.rectangle((13, 9, 37, 39), outline=(90, 116, 170))
    d.rectangle((36, 9, 40, 39), fill=(240, 232, 210))
    d.rectangle((17, 16, 31, 18), fill=(240, 212, 130)); d.rectangle((19, 22, 29, 23), fill=(240, 212, 130))

def sweater(d):
    d.polygon([(16, 8), (32, 8), (44, 18), (40, 30), (35, 26), (35, 42), (13, 42), (13, 26), (8, 30), (4, 18)], fill=(238, 224, 196), outline=LINE)
    d.arc((19, 3, 29, 14), 0, 180, fill=(190, 170, 140), width=2)
    for x in range(17, 33, 5):
        for y in range(18, 38, 4):
            d.line((x, y, x + 2, y + 2), fill=(206, 188, 156))

for name, fn in (("arloji", watch), ("beanie", beanie), ("buku", book), ("sweater", sweater)):
    item(name, fn)

# ---- suara latar (loop pendek, dibuat sendiri) ----
RATE = 22050

def write(name, samples):
    fade = RATE // 20
    for i in range(fade):  # ujung dihaluskan supaya loop tidak berbunyi klik
        samples[i] *= i / fade
        samples[-1 - i] *= i / fade
    with wave.open(str(OUT / "amb" / f"{name}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))

def noise(seconds, smooth, gain, swell=0.0, seed=2):
    r, last, out = random.Random(seed), 0.0, []
    for i in range(int(RATE * seconds)):
        last += (r.uniform(-1, 1) - last) * smooth
        out.append(last * gain * (1 - swell + swell * math.sin(i / RATE * 1.6) ** 2))
    return out

def blips(base, notes, gain, length, seed=3):
    r = random.Random(seed)
    for start, freq in notes:
        for i in range(int(RATE * length)):
            j = int(start * RATE) + i
            if j < len(base):
                base[j] += math.sin(2 * math.pi * freq * i / RATE) * gain * (1 - i / (RATE * length)) * min(1, i / 200)
    return base

write("kota", blips(noise(8, 0.04, 0.35, 0.4), [(1.2, 392), (1.35, 392), (4.8, 330), (6.4, 523)], 0.07, 0.14))
write("gunung", blips(noise(8, 0.02, 0.45, 0.8), [(1.0, 2300), (1.15, 2700), (5.2, 2100), (5.34, 2500)], 0.05, 0.1))
r = random.Random(7)
write("api", blips(noise(8, 0.03, 0.2), [(r.uniform(0, 7.9), r.uniform(900, 3200)) for _ in range(90)], 0.06, 0.012))
write("laut", noise(9, 0.06, 0.55, 0.9))
write("hujan", noise(6, 0.45, 0.22))
melody = [(0.0, 440), (0.9, 523), (1.8, 494), (2.7, 392), (3.9, 440), (4.8, 349), (5.7, 330), (7.2, 392), (8.4, 440)]
pad = blips(blips([0.0] * int(RATE * 10), melody, 0.16, 1.6), [(0.0, 220), (2.7, 196), (4.8, 174.6), (7.2, 220)], 0.09, 2.6)
write("kenangan", pad)
tune = [(i * 0.5, f) for i, f in enumerate([392, 440, 523, 440, 587, 523, 440, 392, 330, 392, 440, 523, 494, 440, 392, 392]) if i % 8 != 7]
santai = blips([0.0] * int(RATE * 8), tune, 0.12, 0.7)
santai = blips(santai, [(i, f) for i, f in enumerate([131, 175, 196, 147, 131, 175, 196, 131])], 0.11, 0.8)
write("santai", santai)
print("aset LOST siap")

# ---- efek suara percakapan dan jalanan (dibuat sendiri) ----
def tone(seconds, freq, gain, slide=0.0, wobble=0.0, attack=0.005):
    n, out, phase = int(RATE * seconds), [], 0.0
    for i in range(n):
        t = i / RATE
        phase += 2 * math.pi * (freq + slide * t + wobble * math.sin(t * 30)) / RATE
        out.append(math.sin(phase) * gain * min(1, t / attack) * (1 - i / n))
    return out

def join(*parts, gap=0.0):
    out = []
    for p in parts:
        out += p + [0.0] * int(RATE * gap)
    return out

for who, freq in (("leo", 320), ("ode", 430), ("sam", 250), ("thea", 560)):
    write(f"blip_{who}", tone(0.055, freq, 0.22) + [0.0] * 1500)
write("kaget", join(tone(0.32, 420, 0.35, slide=1500), tone(0.15, 900, 0.2)))
write("tanya", join(tone(0.12, 520, 0.25), tone(0.22, 700, 0.25, slide=300), gap=0.03))
write("ketawa", join(*[tone(0.09, f, 0.25, slide=-600) for f in (700, 760, 660, 600)], gap=0.04))
write("tegang", [a + b + c for a, b, c in zip(tone(2.2, 62, 0.35, attack=0.4), tone(2.2, 93, 0.2, attack=0.6), tone(2.2, 311, 0.05, wobble=4, attack=0.8))])
write("lembut", join(tone(0.3, 523, 0.18), tone(0.5, 659, 0.18), gap=0.02))
write("piring", join(tone(0.18, 2400, 0.14), tone(0.25, 3100, 0.1), gap=0.09))
write("bel", [a + b for a, b in zip(tone(1.1, 1318, 0.14), tone(1.1, 1976, 0.07))])
r = random.Random(21)
motor, last = [], 0.0
for i in range(int(RATE * 3.2)):
    t = i / RATE
    env = math.exp(-((t - 1.6) ** 2) / 0.45)
    last += (r.uniform(-1, 1) - last) * 0.12
    motor.append(env * (0.14 * (1 if math.sin(2 * math.pi * (84 - 9 * t) * t) > 0 else -1) + last * 0.5))
write("motor", motor)
drone = blips([0.0] * int(RATE * 9), [(0.0, 110), (2.25, 104), (4.5, 98), (6.75, 104)], 0.16, 2.4)
write("misteri", blips(drone, [(0.6, 440), (1.6, 415), (2.9, 440), (4.1, 523), (5.2, 494), (6.4, 415), (7.6, 392)], 0.09, 1.3))
print("efek suara siap")
