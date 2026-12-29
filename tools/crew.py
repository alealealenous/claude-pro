"""Potong anggota LOST crew selain Leo: ekspresi (<nama>_faces.png) dan sprite dunia (<nama>_set.png)."""
from pathlib import Path
from PIL import Image
from ale_walk import swap_legs

ROOT = Path(__file__).resolve().parent
OUT = ROOT / "leo_test"
CLEAR = (0, 0, 0, 0)
FW, FH = 40, 48

# tinggi sprite, batas kolom/baris lembar ekspresi, dan nama ekspresi sesuai urutan di lembar
CREW = {
    "ode": {"height": 41, "cols": [0, 345, 650, 940, 1228, 1536], "rows": [0, 254, 497, 752],
            "faces": ["pede", "ketawa", "kaget", "pusing", "marah", "bingung", "makan", "semangat", "senyum", "panik",
                      "capek", "malu", "mikir", "nangis", "cengengesan"]},
    "sam": {"height": 42, "mole": True, "cols": [0, 345, 618, 920, 1215, 1536], "rows": [0, 254, 498, 753],
            "faces": ["serius", "ketawa", "semangat", "senyum", "kaget", "bingung", "analisa", "baca", "cengengesan",
                      "marah", "capek", "malu", "mikir", "panik", "pede"]},
    "thea": {"height": 41, "clean": True, "cols": [0, 345, 632, 920, 1213, 1536], "rows": [0, 254, 498, 753], "cols_row2": 612,
             "faces": ["senyum", "ketawa", "semangat", "lega", "kaget", "bingung", "serius", "baca", "cengengesan",
                       "marah", "capek", "malu", "mikir", "panik", "pede"]},
}

def figures(sheet_ref, box):
    """Potongan tiap sosok dalam satu baris, dipisah kolom kosong."""
    area = sheet_ref.crop(box)
    alpha = area.getchannel("A")
    used = [alpha.crop((x, 0, x + 1, area.height)).getbbox() is not None for x in range(area.width)]
    out, start = [], None
    for x, filled in enumerate(used + [False]):
        if filled and start is None:
            start = x
        elif not filled and start is not None:
            if x - start > 30:
                part = area.crop((start, 0, x, area.height))
                out.append(part.crop((0, 0, part.width, area.height)))
            start = None
    return out

def row(sheet_ref, box, height):
    """Kecilkan satu baris dengan skala yang sama: kepala di tengah, garis tanah di dasar frame."""
    parts = figures(sheet_ref, box)
    boxes = [p.getbbox() for p in parts]
    ground = max(b[3] for b in boxes)
    scale = height / max(b[3] - b[1] for b in boxes)
    out = []
    for part, b in zip(parts, boxes):
        head = part.crop((0, b[1], part.width, b[1] + (b[3] - b[1]) // 3)).getbbox()
        big = Image.new("RGBA", (round(FW / scale), round(FH / scale)), CLEAR)
        big.paste(part, (round(big.width / 2 - (head[0] + head[2]) / 2), round(big.height - 1 / scale - ground)))
        small = big.convert("RGBa").resize((FW, FH), Image.BOX).convert("RGBA")
        small.putdata([(r, g, b_, 255) if a > 110 else CLEAR for r, g, b_, a in small.get_flattened_data()])
        out.append(small)
    return out

def walk_cycle(frames):
    half = [frames[i] for i in (0, 1, 3, 6)]  # melangkah lebar, menapak, kaki belakang naik, maju
    return half + [swap_legs(f, 40) for f in half]

def step(img, i, high):
    """Depan dan belakang: lompat kecil, satu kaki ditekuk lebih tinggi."""
    hip, mid = FH - 10, FW // 2
    left = [0, high, high, 1, 0, 2, 2, 0][i]
    right = [0, 2, 2, 0, 0, high, high, 1][i]
    bob = [0, -3, -3, 0, 0, -3, -3, 0][i]
    out = Image.new("RGBA", (FW, FH), CLEAR)
    for x0, x1, up in ((0, mid, left), (mid, FW, right)):
        leg = img.crop((x0, hip - 3, x1, FH))
        out.paste(leg, (x0, hip - 3 - up), leg)
    body = img.crop((0, 0, FW, hip))
    out.paste(body, (0, bob), body)
    return out

def bend(img, depth):
    """Ambil barang: badan turun, kaki tetap."""
    out = Image.new("RGBA", (FW, FH), CLEAR)
    out.alpha_composite(img.crop((0, FH - 8, FW, FH)), (0, FH - 8))
    out.alpha_composite(img.crop((0, 0, FW, FH - 8)), (0, depth))
    return out


MOLE = (62, 30, 34, 255)

def mole(img, side):
    """Tahi lalat di pipi KIRI tokoh: tampak di depan (sisi kanan layar) dan saat hadap kiri."""
    img = img.copy()
    y = img.getbbox()[1] + (15 if side == "front" else 16)  # setinggi pipi, di bawah kacamata
    if side == "front":
        x = FW // 2 + 3
    else:  # dihitung dari ujung wajah, supaya ikut posisi kepala tiap frame
        x = min(x for x in range(FW) if img.getpixel((x, y))[3] and img.getpixel((x, y))[0] > 180
                and img.getpixel((x, y))[1] > 120) + 3
    img.putpixel((x, y), MOLE)
    return img

def despill(img, reach=3):
    """Buang rona ungu sisa latar magenta, hanya di dekat tepi gambar."""
    px = img.load()
    edge = [(x, y) for y in range(img.height) for x in range(img.width) if not px[x, y][3]]
    seen = set(edge)
    for _ in range(reach):
        grown = []
        for x, y in edge:
            for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if 0 <= n[0] < img.width and 0 <= n[1] < img.height and n not in seen:
                    seen.add(n)
                    grown.append(n)
                    r, g, b, a = px[n]
                    if r > g + 35 and b > g + 35:
                        px[n] = (40, 20, 26, a)
        edge = grown

def split(img, info):
    """Pisahkan lembar ekspresi per gambar utuh, supaya rambut tetangga tidak ikut terpotong masuk."""
    px = img.load()
    cells = [Image.new("RGBA", img.size, CLEAR) for _ in range(15)]
    seen = set()
    for sy in range(info["rows"][-1]):
        for sx in range(img.width):
            if (sx, sy) in seen or not px[sx, sy][3]:
                continue
            todo, part = [(sx, sy)], []
            seen.add((sx, sy))
            while todo:
                x, y = todo.pop()
                part.append((x, y))
                for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= n[0] < img.width and 0 <= n[1] < info["rows"][-1] and n not in seen and px[n][3]:
                        seen.add(n)
                        todo.append(n)
            if len(part) < 60:
                continue
            cx, cy = sum(p[0] for p in part) / len(part), sum(p[1] for p in part) / len(part)
            row_i = max(i for i in range(3) if info["rows"][i] <= cy)
            cols = list(info["cols"])
            if row_i == 1:
                cols[2] = info.get("cols_row2", cols[2])
            target = cells[row_i * 5 + max(i for i in range(5) if cols[i] <= cx)]
            for p in part:
                target.putpixel(p, px[p])
    return cells

def faces(who, info):
    (OUT / who).mkdir(parents=True, exist_ok=True)
    ref = Image.open(ROOT / "art" / (who + "_faces.png")).convert("RGBA")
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

    COLS, ROWS = info["cols"], info["rows"]
    if info.get("clean"):
        despill(ref)
        parts = split(ref, info)
    for i, name in enumerate(info["faces"]):
        if info.get("clean"):
            cell = parts[i].crop(parts[i].getbbox())
        else:
            cell = ref.crop((COLS[i % 5], ROWS[i // 5], COLS[i % 5 + 1], ROWS[i // 5 + 1]))
        bottom = cell.getbbox()[3]
        left, _, right, _ = cell.crop((0, bottom - 16, cell.width, bottom)).getbbox()
        canvas = Image.new("RGBA", (330, 255), CLEAR)
        canvas.paste(cell, (165 - (left + right) // 2, 255 - bottom), cell)
        canvas.resize((256, 198), Image.LANCZOS).save(OUT / who / (name + ".png"))


def world(who, info):
    sheet_ref = Image.open(ROOT / "art" / (who + "_set.png")).convert("RGBA")
    sheet_ref.putdata([CLEAR if p[0] > 170 and p[2] > 170 and p[1] < 110 else p for p in sheet_ref.get_flattened_data()])
    if info.get("clean"):
        despill(sheet_ref, 2)
    height = info["height"]
    poses = row(sheet_ref, (0, 0, 1536, 378), height)
    front, stand_left, back, stand_right = poses
    WALK = {"left": walk_cycle(row(sheet_ref, (0, 400, 1536, 678), height)),
            "right": walk_cycle(row(sheet_ref, (0, 695, 1536, 1000), height))}
    STAND = {"left": stand_left, "right": stand_right}
    if info.get("mole"):
        front = mole(front, "front")
        STAND["left"] = mole(STAND["left"], "left")
        WALK["left"] = [mole(f, "left") for f in WALK["left"]]
    FRAMES = [("idle", 0)] + [("walk", i) for i in range(8)] + [("run", i) for i in range(8)] + [("pick", i) for i in range(4)]
    sheet = Image.new("RGBA", (FW * len(FRAMES), FH * 4), CLEAR)
    for line, direction in enumerate(("down", "up", "left", "right")):
        for col, (mode, i) in enumerate(FRAMES):
            side = direction in WALK
            img = STAND[direction] if side else (front if direction == "down" else back)
            if mode == "pick":
                frame = bend(img, [2, 5, 5, 2][i])
            elif mode == "idle":
                frame = img
            else:
                frame = WALK[direction][i] if side else step(img, i, 5 if mode == "walk" else 6)
            sheet.paste(frame, (col * FW, line * FH))
    sheet.save(OUT / (who + "_sheet.png"))
    print(who, "selesai")

for who, info in CREW.items():
    faces(who, info)
    world(who, info)
