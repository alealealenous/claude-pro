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

# ---- samping: kaki dan tangan digambar per frame supaya benar-benar berayun ----
from PIL import ImageDraw
import gait

LINE = (16, 8, 24, 255)
PANTS, PANTS_FAR = (38, 66, 118, 255), (18, 28, 56, 255)
SHIN_NEAR, SHIN_FAR = (74, 118, 180, 255), (32, 50, 88, 255)  # betis lebih terang, biar lututnya kebaca
SLEEVE, SLEEVE_FAR = (236, 238, 246, 255), (160, 166, 190, 255)
CYAN, SKIN, SKIN_FAR = (36, 196, 232, 255), (255, 208, 176, 255), (206, 150, 122, 255)
OX, OY = (FW - 24) // 2, FH - 44          # posisi sprite 24x43 di dalam frame
HIP_X, HIP_Y, SHOULDER = 12, 33, (12, 23)
SHOE_IMG = side.crop((6, 39, 16, 43))

def outlined(layer):
    """Beri garis tepi 1 pixel di sekeliling bagian tubuh."""
    out = layer.copy()
    for x in range(FW):
        for y in range(FH):
            if layer.getpixel((x, y))[3]:
                continue
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if 0 <= nx < FW and 0 <= ny < FH and layer.getpixel((nx, ny))[3]:
                    out.putpixel((x, y), LINE)
                    break
    return out

def thick(d, points, colour, width):
    """Garis tebal dari kotak-kotak kecil, supaya tetap tajam."""
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        steps = int(max(abs(x1 - x0), abs(y1 - y0))) * 2 + 1
        for i in range(steps + 1):
            x = round(OX + x0 + (x1 - x0) * i / steps - width / 2)
            y = round(OY + y0 + (y1 - y0) * i / steps - width / 2)
            d.rectangle((x, y, x + width - 1, y + width - 1), fill=colour)

THIGH, SHIN, GROUND = 6.2, 6.2, 39

def leg(mode, i, hip_y, far):
    layer = Image.new("RGBA", (FW, FH), CLEAR)
    d = ImageDraw.Draw(layer)
    knee, ankle = gait.joints(mode, i, THIGH, SHIN)
    hip = (HIP_X, hip_y)
    knee, ankle = (HIP_X + knee[0], hip_y + knee[1]), (HIP_X + ankle[0], hip_y + ankle[1])
    colour = PANTS_FAR if far else PANTS
    thick(d, [hip, knee], colour, 4)
    thick(d, [knee, ankle], SHIN_FAR if far else SHIN_NEAR, 3)
    if not far:  # tambalan cyan di lutut, biar tekukannya kebaca
        thick(d, [(knee[0] - 0.5, knee[1])] * 2, CYAN, 2)
    layer = outlined(layer)
    shoe = SHOE_IMG.copy()
    if far:
        shoe.putdata([(int(r * 0.65), int(g * 0.65), int(b * 0.65), a) for r, g, b, a in shoe.get_flattened_data()])
    layer.paste(shoe, (round(OX + ankle[0] - 6), round(OY + ankle[1])), shoe)
    return layer

def arm(swing, raised, far, bob):
    layer = Image.new("RGBA", (FW, FH), CLEAR)
    d = ImageDraw.Draw(layer)
    sx, sy = SHOULDER[0], SHOULDER[1] + bob
    elbow = (sx + swing * 0.45 + (1.5 if raised else 0), sy + 4)
    hand = (sx + swing - (1.5 if raised else 0), sy + 8 - raised - abs(swing) * 0.25)
    thick(d, [(sx, sy), elbow, hand], SLEEVE_FAR if far else SLEEVE, 3)
    if not far:
        thick(d, [elbow, elbow], CYAN, 2)
    thick(d, [(hand[0], hand[1] + 1.5)] * 2, SKIN_FAR if far else SKIN, 3)
    return outlined(layer)

def torso():
    """Badan tanpa kaki dan tanpa lengan bawaan (ditambal warna jaket)."""
    body = only(side, (0, 0, 24, 30))
    for y in range(22, 33):
        for x in range(9, 15):
            if body.getpixel((x, y))[3]:
                colour = SLEEVE if y < 29 and x < 13 else (SLEEVE_FAR if y < 30 else PANTS)
                body.putpixel((x, y), colour)
    return body

TORSO = torso()

# pola dari rekaman referensi: injak, lompat kecil (dua kaki di udara), tahan, mendarat rapat; lalu ganti kaki
CYCLE = {
    "walk": {"x": [-5, -8, -7, -2, 5, 8, 7, 2], "lift": [0, 4, 4, 0, 1, 5, 5, 1], "bob": [0, -3, -3, 0, 0, -3, -3, 0], "lean": 0},
    "run": {"x": [-6, -9, -8, -2, 6, 9, 8, 2], "lift": [0, 5, 5, 0, 1, 6, 6, 1], "bob": [1, -4, -4, 0, 1, -4, -4, 0], "lean": 1},
}

def left_side(mode, i):
    if mode == "idle":
        return frame([(side, 0, 0)])
    hip_y = gait.hip_height(mode, i, GROUND, THIGH, SHIN)
    bob, running = round(hip_y - (GROUND - THIGH - SHIN)), mode == "run"
    lean = 1 if running else 0
    swing = lambda k: -gait.POSES[mode][k % 8][0] * (0.11 if running else 0.11)
    out = arm(swing(i + 4), 2 if running else 0, True, bob)
    out = Image.alpha_composite(out, leg(mode, i + 4, hip_y, True))
    out = Image.alpha_composite(out, leg(mode, i, hip_y, False))
    out = Image.alpha_composite(out, frame([(TORSO, -lean, bob)]))
    return Image.alpha_composite(out, arm(swing(i) - lean / 2, 2 if running else 0, False, bob))

def down_up(img, mode, i):
    if mode == "idle":
        return frame([(img, 0, 0)])
    high = 5 if mode == "walk" else 6
    left = [0, high, high, 1, 0, 2, 2, 0][i]
    right = [0, 2, 2, 0, 0, high, high, 1][i]
    arm = [0, 2, 2, 0, 0, -2, -2, 0][i] * (1 if mode == "walk" else 2)
    return facing(img, left, right, arm, CYCLE[mode]["bob"][i])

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
page = page.replace("__DENIS__", base64.b64encode((OUT / "denis_sheet.png").read_bytes()).decode())
(OUT / "index.html").write_text(page)
print("leo_test selesai", front.size)
