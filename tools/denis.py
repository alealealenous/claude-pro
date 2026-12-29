"""Potong Denis (15 ekspresi, 3 pose) dari lembar referensi dan buat frame jalan/larinya.
Jalankan sebelum ale_faces.py dan leo_from_ref.py."""
from pathlib import Path
from PIL import Image, ImageDraw
import gait

ROOT = Path(__file__).resolve().parent
OUT = ROOT / "leo_test"
(OUT / "denis").mkdir(parents=True, exist_ok=True)
CLEAR = (0, 0, 0, 0)
FW, FH = 40, 48
NAMES = ["senyum", "ketawa", "semangat", "pede", "kaget", "bingung", "mikir", "cengengesan", "malu", "marah",
         "capek", "panik", "pusing", "nangis", "makan"]

ref = Image.open(ROOT / "art" / "denis_sheet.png").convert("RGBA")
px = ref.load()
background = {(x, y) for y in range(ref.height) for x in range(ref.width)
              if px[x, y][0] > 180 and px[x, y][2] > 180 and px[x, y][1] < 80}
fringe = []  # sisa magenta hanya di tepi, supaya warna ungu di dalam gambar tidak ikut berubah
for x, y in background:
    for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
        if 0 <= nx < ref.width and 0 <= ny < ref.height and (nx, ny) not in background:
            r, g, b, _ = px[nx, ny]
            if r > 90 and b > 90 and g < min(r, b) * 0.55:
                fringe.append((nx, ny))
for p in background:
    px[p] = CLEAR
for p in fringe:
    px[p] = (30, 14, 32, 255)

# ---- wajah dialog ----
COLS, ROWS = [0, 345, 630, 920, 1215, 1536], [0, 252, 496, 752]
for i, name in enumerate(NAMES):
    cell = ref.crop((COLS[i % 5], ROWS[i // 5], COLS[i % 5 + 1], ROWS[i // 5 + 1]))
    bottom = cell.getbbox()[3]
    left, _, right, _ = cell.crop((0, bottom - 16, cell.width, bottom)).getbbox()
    canvas = Image.new("RGBA", (320, 248), CLEAR)
    canvas.paste(cell, (160 - (left + right) // 2, 248 - bottom), cell)
    canvas.resize((256, 198), Image.LANCZOS).save(OUT / "denis" / (name + ".png"))

# ---- sprite di dunia ----
def figures(box):
    """Potongan tiap sosok dalam satu baris, dipisah kolom kosong."""
    area = ref.crop(box)
    alpha = area.getchannel("A")
    used = [alpha.crop((x, 0, x + 1, area.height)).getbbox() is not None for x in range(area.width)]
    out, start = [], None
    for x, filled in enumerate(used + [False]):
        if filled and start is None:
            start = x
        elif not filled and start is not None:
            if x - start > 30:
                part = area.crop((start, 0, x, area.height))
                out.append(part.crop(part.getbbox()))
            start = None
    return out

front, back, side = figures((955, 775, 1536, 1015))
SCALE = 41 / max(front.height, back.height, side.height)  # tinggi Denis 41 pixel, sedikit di bawah Ale

def shrink(img):
    small = img.resize((round(img.width * SCALE), round(img.height * SCALE)), Image.BOX)
    small.putdata([(r, g, b, 255) if a > 110 else CLEAR for r, g, b, a in small.get_flattened_data()])
    return small

front, back, side = shrink(front), shrink(back), shrink(side)

def cell(img, dy=0):
    out = Image.new("RGBA", (FW, FH), CLEAR)
    out.paste(img, ((FW - img.width) // 2, FH - 1 - img.height + dy), img)
    return out

def step(img, i, high):
    """Depan dan belakang: lompat kecil, satu kaki ditekuk lebih tinggi."""
    base, hip, mid = cell(img), FH - 10, FW // 2
    left = [0, high, high, 1, 0, 2, 2, 0][i]
    right = [0, 2, 2, 0, 0, high, high, 1][i]
    bob = [0, -3, -3, 0, 0, -3, -3, 0][i]
    out = Image.new("RGBA", (FW, FH), CLEAR)
    for x0, x1, up in ((0, mid, left), (mid, FW, right)):
        leg = base.crop((x0, hip - 3, x1, FH))
        out.paste(leg, (x0, hip - 3 - up), leg)
    body = base.crop((0, 0, FW, hip))
    out.paste(body, (0, bob), body)
    return out

# ---- samping (menghadap kiri): kaki dan tangan digambar per frame ----
LINE = (30, 14, 32, 255)
_shorts = sorted((front.getpixel((x, y)) for x in range(front.width) for y in range(30, 34)
                  if front.getpixel((x, y))[3] and abs(front.getpixel((x, y))[0] - front.getpixel((x, y))[2]) < 16
                  and 110 < sum(front.getpixel((x, y))[:3]) < 260), key=sum)  # abu gelap, bukan kulit atau garis tepi
SHORTS = _shorts[len(_shorts) // 2]  # warna celana asli dari gambar
SHORTS_FAR = tuple(int(c * 0.7) for c in SHORTS[:3]) + (255,)
SKIN, SKIN_FAR = (246, 166, 104, 255), (184, 116, 76, 255)
SHIRT, STRIPE = (244, 232, 220, 255), (164, 36, 52, 255)
OX, OY = (FW - side.width) // 2, FH - 1 - side.height
HIP, SHOULDER = (9.5, 29), (9.5, 21)
STRIDE = 1.1  # langkah Denis dilebarkan karena badannya kecil
SANDAL = side.crop((3, 37, 13, 41)).resize((7, 3), Image.NEAREST)

def outlined(layer):
    out = layer.copy()
    for x in range(FW):
        for y in range(FH):
            if not layer.getpixel((x, y))[3] and any(
                    0 <= nx < FW and 0 <= ny < FH and layer.getpixel((nx, ny))[3]
                    for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))):
                out.putpixel((x, y), LINE)
    return out

def thick(d, p0, p1, colour, width):
    steps = int(max(abs(p1[0] - p0[0]), abs(p1[1] - p0[1]))) * 2 + 1
    for i in range(steps + 1):
        x = round(OX + p0[0] + (p1[0] - p0[0]) * i / steps - width / 2)
        y = round(OY + p0[1] + (p1[1] - p0[1]) * i / steps - width / 2)
        d.rectangle((x, y, x + width - 1, y + width - 1), fill=colour)

THIGH, SHIN, GROUND = 5, 5, 38

def leg(mode, i, hip_y, far):
    layer = Image.new("RGBA", (FW, FH), CLEAR)
    d = ImageDraw.Draw(layer)
    knee, ankle = gait.joints(mode, i, THIGH, SHIN)
    hip = (HIP[0], hip_y)
    knee, ankle = (HIP[0] + knee[0], hip_y + knee[1]), (HIP[0] + ankle[0], hip_y + ankle[1])
    thick(d, knee, ankle, SKIN_FAR if far else SKIN, 3)
    thick(d, hip, knee, SHORTS_FAR if far else SHORTS, 4)
    layer = outlined(layer)
    sandal = SANDAL.copy()
    if far:
        sandal.putdata([(int(r * 0.6), int(g * 0.6), int(b * 0.6), a) for r, g, b, a in sandal.get_flattened_data()])
    layer.paste(sandal, (round(OX + ankle[0] - 4.5), round(OY + ankle[1])), sandal)
    return layer

def arm(swing, raised, far, bob):
    layer = Image.new("RGBA", (FW, FH), CLEAR)
    d = ImageDraw.Draw(layer)
    start = (SHOULDER[0], SHOULDER[1] + bob)
    elbow = (start[0] + swing * 0.45 + (1.5 if raised else 0), start[1] + 4)
    hand = (start[0] + swing - (1.5 if raised else 0), start[1] + 8 - raised - abs(swing) * 0.25)
    thick(d, start, elbow, STRIPE if far else SHIRT, 3)
    if not far:
        thick(d, (start[0], start[1] + 2), (start[0], start[1] + 2), STRIPE, 2)
    thick(d, elbow, hand, SKIN_FAR if far else SKIN, 3)
    return outlined(layer)

def make_torso():
    """Badan tanpa kaki dan tanpa lengan bawaan (ditambal garis-garis baju)."""
    body = side.crop((0, 0, side.width, 30))
    for y in range(19, 28):  # baju dicat ulang bergaris rapi, garis tepinya dibiarkan
        for x in range(body.width):
            r, g, b, al = body.getpixel((x, y))
            if al and r + g + b > 130:
                body.putpixel((x, y), STRIPE if y % 3 == 0 else SHIRT)
    out = Image.new("RGBA", (FW, FH), CLEAR)
    out.paste(body, (OX, OY), body)
    return out

TORSO = make_torso()
# pola dari rekaman referensi: injak, lompat kecil (dua kaki di udara), tahan, mendarat rapat; lalu ganti kaki
CYCLE = {
    "walk": {"x": [-5, -8, -7, -2, 5, 8, 7, 2], "lift": [0, 4, 4, 0, 1, 5, 5, 1], "bob": [0, -3, -3, 0, 0, -3, -3, 0], "lean": 0},
    "run": {"x": [-6, -9, -8, -2, 6, 9, 8, 2], "lift": [0, 5, 5, 0, 1, 6, 6, 1], "bob": [1, -4, -4, 0, 1, -4, -4, 0], "lean": 1},
}

def left_side(mode, i):
    hip_y = gait.hip_height(mode, i, GROUND, THIGH, SHIN)
    bob, running = round(hip_y - (GROUND - THIGH - SHIN)), mode == "run"
    lean = 1 if running else 0
    swing = lambda k: -gait.POSES[mode][k % 8][0] * (0.11 if running else 0.11)
    out = arm(swing(i + 4), 2 if running else 0, True, bob)
    for part in (leg(mode, i + 4, hip_y, True), leg(mode, i, hip_y, False)):
        out = Image.alpha_composite(out, part)
    top = Image.new("RGBA", (FW, FH), CLEAR)
    top.paste(TORSO, (-lean, bob), TORSO)
    out = Image.alpha_composite(out, top)
    return Image.alpha_composite(out, arm(swing(i) - lean / 2, 2 if running else 0, False, bob))

def bend(img, depth):
    base = cell(img)
    out = base.crop((0, FH - 9, FW, FH))
    full = Image.new("RGBA", (FW, FH), CLEAR)
    full.paste(out, (0, FH - 9), out)
    top = base.crop((0, 0, FW, FH - 9))
    full.paste(top, (0, depth), top)
    return full

# kolom: diam, jalan 7, lari 7, ambil 4   baris: bawah, atas, kiri, kanan
N = 8
COUNT = 1 + N * 2 + 4
sheet = Image.new("RGBA", (FW * COUNT, FH * 4), CLEAR)
for row, direction in enumerate(("down", "up", "left", "right")):
    if direction in ("down", "up"):
        img = front if direction == "down" else back
        cells = [cell(img)] + [step(img, i, 3) for i in range(N)] + [step(img, i, 5) for i in range(N)] + [bend(img, d) for d in (2, 5, 5, 2)]
    else:
        mirror = (lambda c: c) if direction == "left" else (lambda c: c.transpose(Image.FLIP_LEFT_RIGHT))
        stand = side if direction == "left" else side.transpose(Image.FLIP_LEFT_RIGHT)
        cells = [cell(stand)] + [mirror(left_side(m, i)) for m in ("walk", "run") for i in range(N)]
        cells += [bend(stand, d) for d in (2, 5, 5, 2)]
    for col, c in enumerate(cells):
        sheet.paste(c, (col * FW, row * FH))
sheet.save(OUT / "denis_sheet.png")
print("denis selesai")
