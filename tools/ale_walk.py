"""Potong sheet jalan samping Ale/Leo dari ChatGPT (4 kolom x 2 baris, magenta, menghadap kiri)."""
from pathlib import Path
from PIL import Image

src = Image.open(Path(__file__).resolve().parent / "art" / "ale_walk.png").convert("RGBA")
W, H = src.size

def is_bg(p):
    return p[0] > 170 and p[2] > 170 and p[1] < 110

src.putdata([(0, 0, 0, 0) if is_bg(p) else p for p in src.get_flattened_data()])

cells = [src.crop((c * W // 4, r * H // 2, (c + 1) * W // 4, (r + 1) * H // 2)) for r in range(2) for c in range(4)]
boxes = [c.getbbox() for c in cells]
SCALE = 43 / max(b[3] - b[1] for b in boxes)
BASE = [max(b[3] for b in boxes[:4]), max(b[3] for b in boxes[4:])]  # garis tanah tiap baris

def small(cell, box, ground):
    """Kecilkan satu frame; kepala jadi patokan tengah, kaki di dasar frame 40x48."""
    head = cell.crop((0, box[1], cell.width, box[1] + 120)).getbbox()
    cx = (head[0] + head[2]) / 2
    big = Image.new("RGBA", (round(40 / SCALE), round(48 / SCALE)), (0, 0, 0, 0))
    big.paste(cell, (round(big.width / 2 - cx), round(big.height - 1 / SCALE - ground)))
    out = big.convert("RGBa").resize((40, 48), Image.BOX).convert("RGBA")
    out.putdata([(r, g, b, 255) if a > 110 else (0, 0, 0, 0) for r, g, b, a in out.get_flattened_data()])
    return out

def swap_legs(img, top=37):
    """Baris bawah dari ChatGPT sama persis: tukar terang-gelap supaya kaki yang di depan bergantian."""
    out = img.copy()
    px = out.load()
    seen, parts = set(), []
    for sy in range(top, 48):  # di bawah celana pendek: betis dan sepatu
        for sx in range(40):
            if (sx, sy) in seen or not px[sx, sy][3] or sum(px[sx, sy][:3]) < 120:
                continue
            todo, part = [(sx, sy)], []
            seen.add((sx, sy))
            while todo:  # satu kaki = pixel yang menyambung tanpa lewat garis tepi
                x, y = todo.pop()
                part.append((x, y))
                for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= n[0] < 40 and top <= n[1] < 48 and n not in seen and px[n][3] and sum(px[n][:3]) >= 120:
                        seen.add(n)
                        todo.append(n)
            parts.append((sum(sum(px[p][:3]) for p in part) / len(part), part))
    if not parts:
        return out
    cut = 430 if top == 37 else (max(v for v, _ in parts) + min(v for v, _ in parts)) / 2
    for light, part in parts:
        factor = 0.72 if light > cut else 1.35  # kaki dekat digelapkan, kaki jauh diterangkan
        for p in part:
            r, g, b, a = px[p]
            px[p] = (min(255, int(r * factor)), min(255, int(g * factor)), min(255, int(b * factor)), a)
    return out

WALK = [small(cells[i], boxes[i], BASE[0]) for i in range(4)]
WALK += [swap_legs(f) for f in WALK]

# ---- depan, belakang, samping (diam) dari lembar baru ----
ref = Image.open(Path(__file__).resolve().parent / "art" / "ale_set.png").convert("RGBA")
ref.putdata([(0, 0, 0, 0) if is_bg(p) else p for p in ref.get_flattened_data()])

def pose(x0, x1):
    img = ref.crop((x0, 775, x1, 1015))
    img = img.crop(img.getbbox())
    w = round(img.width * 43 / img.height)
    out = img.convert("RGBa").resize((w, 43), Image.BOX).convert("RGBA")
    out.putdata([(r, g, b, 255) if a > 110 else (0, 0, 0, 0) for r, g, b, a in out.get_flattened_data()])
    canvas = Image.new("RGBA", (24, 43), (0, 0, 0, 0))
    canvas.paste(out, ((24 - w) // 2, 0), out)
    return canvas

FRONT, BACK, STAND = pose(960, 1150), pose(1150, 1340), pose(1340, 1520)
