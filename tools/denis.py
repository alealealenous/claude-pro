"""Potong Denis (15 ekspresi, 7 frame jalan samping, 3 pose) dari lembar referensi.
Jalankan sebelum ale_faces.py dan leo_from_ref.py."""
from pathlib import Path
from PIL import Image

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

walk = figures((0, 775, 930, 1015))
poses = figures((955, 775, 1536, 1015))
SCALE = 41 / max(p.height for p in poses)  # tinggi Denis 41 pixel, sedikit di bawah Ale

def shrink(img, scale=SCALE):
    small = img.resize((round(img.width * scale), round(img.height * scale)), Image.BOX)
    small.putdata([(r, g, b, 255) if a > 110 else CLEAR for r, g, b, a in small.get_flattened_data()])
    return small

# gambar jalannya lebih kecil dari pose diam, jadi diskalakan sendiri; frame pertama pose berdiri, dibuang
WALK_SCALE = 40 / max(f.height for f in walk[1:])
walk, (front, back, side) = [shrink(f, WALK_SCALE) for f in walk[1:]], [shrink(p) for p in poses]

def cell(img, dy=0):
    out = Image.new("RGBA", (FW, FH), CLEAR)
    out.paste(img, ((FW - img.width) // 2, FH - 1 - img.height + dy), img)
    return out

def step(img, i, lift):
    """Depan dan belakang: kaki diangkat bergantian."""
    base, hip, mid = cell(img), FH - 10, FW // 2
    left = [2, lift, 2, 0, 0, 0][i]
    right = [0, 0, 0, 2, lift, 2][i]
    out = Image.new("RGBA", (FW, FH), CLEAR)
    for x0, x1, up in ((0, mid, left), (mid, FW, right)):
        leg = base.crop((x0, hip - 3, x1, FH))
        out.paste(leg, (x0, hip - 3 - up), leg)
    body = base.crop((0, 0, FW, hip))
    out.paste(body, (0, -1 if i % 3 == 1 else 0), body)
    return out

def bend(img, depth):
    base = cell(img)
    out = base.crop((0, FH - 9, FW, FH))
    full = Image.new("RGBA", (FW, FH), CLEAR)
    full.paste(out, (0, FH - 9), out)
    top = base.crop((0, 0, FW, FH - 9))
    full.paste(top, (0, depth), top)
    return full

# kolom: diam, jalan 7, lari 7, ambil 4   baris: bawah, atas, kiri, kanan
N = len(walk)
COUNT = 1 + N * 2 + 4
sheet = Image.new("RGBA", (FW * COUNT, FH * 4), CLEAR)
for row, direction in enumerate(("down", "up", "left", "right")):
    if direction in ("down", "up"):
        img = front if direction == "down" else back
        cells = [cell(img)] + [step(img, i, 3) for i in range(N)] + [step(img, i, 5) for i in range(N)] + [bend(img, d) for d in (2, 5, 5, 2)]
    else:
        # gambar jalan menghadap kanan, pose samping menghadap kiri
        mirror = (lambda c: c.transpose(Image.FLIP_LEFT_RIGHT)) if direction == "left" else (lambda c: c)
        stand = side if direction == "left" else side.transpose(Image.FLIP_LEFT_RIGHT)
        cells = [cell(stand)] + [mirror(cell(f)) for f in walk] + [mirror(cell(f, -1 if i % 2 else 0)) for i, f in enumerate(walk)]
        cells += [bend(stand, d) for d in (2, 5, 5, 2)]
    for col, c in enumerate(cells):
        sheet.paste(c, (col * FW, row * FH))
sheet.save(OUT / "denis_sheet.png")
print("denis: jalan", len(walk), "frame")
