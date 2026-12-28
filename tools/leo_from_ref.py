"""Potong Leo dari gambar referensi (3 pose) jadi sprite sheet dan halaman tes.
Jalankan: python3 tools/leo_from_ref.py  (hasil: tools/leo_test/)"""
import base64, io
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent
OUT = ROOT / "leo_test"
BLOCK = 12.2          # ukuran satu pixel asli di gambar referensi
FW, FH = 40, 48       # ukuran satu frame
CLEAR = (0, 0, 0, 0)

ref = Image.open(ROOT / "art" / "leo_ref.webp").convert("RGB")

def is_bg(p):
    return p[0] > 170 and p[2] > 170 and p[1] < 110

def cut(left, top=79, width=298, height=525):
    """Ambil warna tengah tiap blok (median), supaya noise kompresi hilang."""
    w, h = round(width / BLOCK), round(height / BLOCK)
    img = Image.new("RGBA", (w, h), CLEAR)
    for x in range(w):
        for y in range(h):
            cx, cy = left + (x + 0.5) * width / w, top + (y + 0.5) * height / h
            sample = [ref.getpixel((int(cx) + i, int(cy) + j)) for i in range(-3, 4) for j in range(-3, 4)]
            colour = tuple(sorted(c[k] for c in sample)[len(sample) // 2] for k in range(3))
            r, g, b = colour
            if not is_bg(colour) and r > 80 and b > 80 and g < min(r, b) * 0.55:  # sisa magenta di tepi jadi garis gelap
                colour = (24, 10, 28)
            if not is_bg(colour):
                img.putpixel((x, y), colour + (255,))
    return img

front, back, side = cut(232), cut(847, width=292), cut(1457, width=293)

def frame(parts):
    """parts: [(gambar, dx, dy)] ditumpuk berurutan; Leo berdiri di dasar frame."""
    out = Image.new("RGBA", (FW, FH), CLEAR)
    for img, dx, dy in parts:
        layer = Image.new("RGBA", (FW, FH), CLEAR)
        layer.paste(img, ((FW - 24) // 2 + dx, FH - 43 - 1 + dy), img)
        out = Image.alpha_composite(out, layer)
    return out

def only(img, box):
    part = Image.new("RGBA", img.size, CLEAR)
    part.paste(img.crop(box), box[:2])
    return part

def without(img, *boxes):
    part = img.copy()
    for box in boxes:
        part.paste(Image.new("RGBA", (box[2] - box[0], box[3] - box[1]), CLEAR), box[:2])
    return part

# ---- depan dan belakang: kaki diangkat bergantian, tangan mengayun ----
LEG_TOP = 36
L_LEG, R_LEG = (0, LEG_TOP - 3, 12, 43), (12, LEG_TOP - 3, 24, 43)  # 3 baris tumpang tindih, biar tidak putus
L_ARM, R_ARM = (0, 26, 5, 37), (19, 26, 24, 37)

def facing(img, left_up, right_up, arm, bob):
    body = without(img, (0, LEG_TOP, 24, 43), (0, 28, 5, 37), (19, 28, 24, 37))
    return frame([(only(img, L_LEG), 0, -left_up), (only(img, R_LEG), 0, -right_up),
                  (body, 0, bob), (only(img, L_ARM), 0, bob + arm), (only(img, R_ARM), 0, bob - arm)])

# ---- samping: kaki digeser miring dari pinggul, kaki jauh lebih gelap ----
HIP = 35
SHOE = 39  # mulai baris ini sepatu digeser utuh, supaya solnya rata dan tetap menghadap depan

def leg(swing, lift, shade):
    out = Image.new("RGBA", (FW, FH), CLEAR)
    ox, oy = (FW - 24) // 2, FH - 44
    for y in range(HIP - 2, 43):  # 2 baris cadangan supaya tidak putus saat badan naik
        k = max(0.0, min(1.0, (y - HIP) / (SHOE - HIP)))
        dx = round(swing * k)
        dy = round(lift * k)
        for x in range(24):
            r, g, b, a = side.getpixel((x, y))
            if a and 0 <= ox + x + dx < FW:
                out.putpixel((ox + x + dx, oy + y - dy), (int(r * shade), int(g * shade), int(b * shade), 255))
    return out

def profile(swing, lift_near, lift_far, bob, lean=0):
    # kaki yang sedang terangkat ditekuk sedikit ke belakang, biar sepatunya tidak terlihat bertumpuk
    back_near = 3 if swing == 0 and lift_near > lift_far else 0
    back_far = 3 if swing == 0 and lift_far > lift_near else 0
    out = Image.alpha_composite(leg(-swing + back_far, lift_far, 0.72), leg(swing + back_near, lift_near, 1.0))
    torso = only(side, (0, 0, 24, HIP + 1))
    return Image.alpha_composite(out, frame([(torso, -lean, bob)]))

WALK = [(0, 1), (1, 2), (0, 3), (0, 1), (0, 0), (0, 0), (0, 0), (0, 0)]
STEPS = [1, 2, 3, 2, 1, 0, 0, 0]

def down_up(img, mode, i):
    if mode == "idle":
        return frame([(img, 0, 0)])
    lift = 2 if mode == "walk" else 4
    left = [0, 1, lift, 1, 0, 0, 0, 0][i]
    right = [0, 0, 0, 0, 0, 1, lift, 1][i]
    arm = [0, 1, 1, 1, 0, -1, -1, -1][i] * (1 if mode == "walk" else 2)
    bob = [0, -1, -1, 0, 0, -1, -1, 0][i] * (1 if mode == "walk" else 2)
    return facing(img, left, right, arm, bob)

def left_side(mode, i):
    if mode == "idle":
        return frame([(side, 0, 0)])
    reach, up, lean = (4, 1, 0) if mode == "walk" else (7, 3, 2)
    swing = round(reach * [-1, -0.6, 0, 0.6, 1, 0.6, 0, -0.6][i])
    near = up if i == 2 else (up // 2 if i in (1, 3) else 0)
    far = up if i == 6 else (up // 2 if i in (5, 7) else 0)
    bob = [0, -1, -1, 0, 0, -1, -1, 0][i] * (1 if mode == "walk" else 2)
    return profile(swing, near, far, bob, lean)

def bend(img, depth):
    """Gerakan ambil barang: badan turun, kaki tetap."""
    return frame([(only(img, (0, LEG_TOP, 24, 43)), 0, 0), (only(img, (0, 0, 24, LEG_TOP)), 0, depth)])

FRAMES = [("idle", 0)] + [("walk", i) for i in range(8)] + [("run", i) for i in range(8)] + [("pick", i) for i in range(4)]
DEPTH = [2, 5, 5, 2]

def build(direction):
    out = []
    for mode, i in FRAMES:
        if direction in ("down", "up"):
            img = front if direction == "down" else back
            out.append(bend(img, DEPTH[i]) if mode == "pick" else down_up(img, mode, i))
        else:
            cell = bend(side, DEPTH[i]) if mode == "pick" else left_side(mode, i)
            out.append(cell.transpose(Image.FLIP_LEFT_RIGHT) if direction == "right" else cell)
    return out

sheet = Image.new("RGBA", (FW * len(FRAMES), FH * 4), CLEAR)
for row, direction in enumerate(("down", "up", "left", "right")):
    for col, cell in enumerate(build(direction)):
        sheet.paste(cell, (col * FW, row * FH))
OUT.mkdir(exist_ok=True)
sheet.save(OUT / "leo_sheet.png")
data = io.BytesIO()
sheet.save(data, "PNG")
page = (ROOT / "leo_test_page.html").read_text().replace("__SHEET__", base64.b64encode(data.getvalue()).decode())
(OUT / "index.html").write_text(page)
print("leo_test selesai", front.size)
