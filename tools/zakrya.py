"""Potong gambar Zakrya (latar, hero duduk/jalan, NPC, kendaraan) untuk game pembukaan.
Jalankan: python3 tools/zakrya.py  ->  tools/lost/a/zk/*.png"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = Path(__file__).parent
ART, ZK, OUT = ROOT / "art", ROOT / "art" / "zakrya", ROOT / "lost" / "a" / "zk"
OUT.mkdir(parents=True, exist_ok=True)


def key(path, kind):
    """Buang latar polos. magenta/green: per warna; white/black: hanya yang tersambung ke tepi."""
    if kind == "alpha":  # latar sudah transparan dari sananya
        rgba = np.array(Image.open(path).convert("RGBA"))
        rgba[..., 3] = np.where(rgba[..., 3] > 127, 255, 0)
        return Image.fromarray(rgba, "RGBA")
    img = np.array(Image.open(path).convert("RGB")).astype(int)
    r, g, b = img[..., 0], img[..., 1], img[..., 2]
    if kind == "magenta":
        back = (r > 170) & (b > 170) & (g < 110)
    elif kind == "green":
        back = (g > 170) & (r < 130) & (b < 130)
    else:
        near = (img.min(axis=2) > 236) if kind == "white" else (img.max(axis=2) < 17)
        label = ndimage.label(near)[0]
        edge = np.unique(np.concatenate([label[0], label[-1], label[:, 0], label[:, -1]]))
        back = np.isin(label, edge[edge > 0])
    solid = ndimage.binary_opening(~back, iterations=1)
    rgb = img.copy()
    if kind in ("magenta", "green"):  # buang rona sisa di tepi
        rim = solid & ~ndimage.binary_erosion(solid, iterations=3)
        if kind == "green":
            rgb[..., 1] = np.where(rim, np.minimum(g, np.maximum(r, b)), g)
        else:
            spill = rim & (r > g + 40) & (b > g + 40)
            rgb[spill] = (40, 18, 30)
    if kind == "black":  # garis luar hitam ikut terbuang, gambar ulang
        ring = ndimage.binary_dilation(solid, iterations=5) & ~solid
        rgb[ring] = (18, 10, 16)
        solid = solid | ring
    return Image.fromarray(np.dstack([rgb, solid * 255]).astype(np.uint8), "RGBA")


# garis bangku bawaan tiap pose, dijiplak dari potongan yang diperbesar: (x awal, y awal, skala), titik-titik
STOOLS = {
    "leo": [(80, 440, 2.70, 0, [95,345, 165,345, 185,375, 215,400, 228,420, 235,505, 232,545, 218,585, 215,665, 108,665, 100,450, 92,440]),
            (80, 440, 2.70, 0, [710,345, 640,345, 610,380, 580,410, 568,440, 565,505, 575,545, 590,585, 595,665, 700,665, 705,455, 712,440]),
            (80, 440, 2.70, 0, [388,385, 412,385, 412,450, 388,450])],
    "sam": [(200, 400, 2.70, 813, [852,262, 940,260, 965,290, 982,335, 1000,385, 1002,440, 1012,470, 1000,520, 992,640, 875,640, 875,395, 852,380]),
            (200, 400, 2.70, 813, [1540,262, 1470,260, 1445,292, 1428,335, 1416,385, 1413,440, 1402,470, 1405,520, 1408,640, 1515,640, 1515,395, 1540,380])],
    "ode": [(1490, 400, 2.70, 1599, [1765,250, 1850,232, 1895,256, 1955,270, 2080,277, 2180,292, 2212,305, 2222,350, 2212,520, 2212,640, 1765,640])],
    "thea": [(1040, 340, 2.75, 0, [268,350, 320,354, 370,378, 440,386, 520,376, 580,352, 612,318, 700,322, 700,665, 285,665, 288,560, 285,470, 266,455])],
    "mhs1": [(200, 260, 2.75, 913, [1340,348, 1392,327, 1470,318, 1560,292, 1600,292, 1640,320, 1640,595, 1335,595, 1328,560, 1345,480, 1338,420])],
    "mhs2": [(590, 780, 2.75, 1690, [1855,250, 1925,250, 2000,268, 2070,285, 2112,300, 2125,335, 2140,400, 2145,450, 2150,500, 2150,570, 1855,570])],
}


def unstool(sheet, *who, shift=(0, 0)):
    """Hapus bangku bawaan gambar duduk hanya di dalam garis jiplakan, badan tokoh tidak disentuh."""
    out = sheet.copy()
    draw = ImageDraw.Draw(out)
    for name in who:
        for x0, y0, f, origin, pts in STOOLS[name]:
            draw.polygon([(x0 + (pts[i] - origin) / f - shift[0], y0 + pts[i + 1] / f - shift[1])
                          for i in range(0, len(pts), 2)], fill=(0, 0, 0, 0))
    a = np.array(out)
    label, n = ndimage.label(a[..., 3] > 0)  # serpihan
    sizes = ndimage.sum(np.ones_like(label), label, range(1, n + 1))
    a[..., 3][np.isin(label, [i + 1 for i, s in enumerate(sizes) if s < 1500])] = 0
    return Image.fromarray(a, "RGBA")


def figures(sheet, box, count):
    """Ambil `count` sosok dari satu baris, kiri ke kanan. Tanda kecil (!, uap) dibuang."""
    area = sheet.crop(box)
    a = np.array(area)
    label, n = ndimage.label(a[..., 3] > 0)
    sizes = ndimage.sum(np.ones_like(label), label, range(1, n + 1))
    keep = np.isin(label, [i + 1 for i, s in enumerate(sizes) if s > sizes.max() * 0.08])
    a[..., 3] *= keep
    used = keep.any(axis=0)
    parts, start = [], None
    for x, on in enumerate(list(used) + [False]):
        if on and start is None:
            start = x
        elif not on and start is not None:
            parts.append([start, x])
            start = None
    while len(parts) > count:
        i = min(range(len(parts) - 1), key=lambda i: parts[i + 1][0] - parts[i][1])
        parts[i:i + 2] = [[parts[i][0], parts[i + 1][1]]]
    assert len(parts) == count, (box, len(parts), count)
    clean = Image.fromarray(a, "RGBA")
    out = []
    for x0, x1 in parts:
        piece = clean.crop((x0, 0, x1, clean.height))
        out.append(piece.crop(piece.getbbox()))
    return out


def save(pieces, names, height, centre_head=False):
    """Satu skala untuk satu kelompok; kerapatan piksel sama dengan latar, kaki di dasar."""
    scale = height / max(p.height for p in pieces)
    for piece, name in zip(pieces, names):
        if centre_head:  # pusatkan di kepala supaya langkah tidak bergoyang
            head = piece.crop((0, 0, piece.width, piece.height // 3)).getbbox()
            mid = (head[0] + head[2]) / 2
            half = int(max(mid, piece.width - mid)) + 1
            wide = Image.new("RGBA", (half * 2, piece.height))
            wide.paste(piece, (int(half - mid), 0))
            piece = wide
        small = piece.convert("RGBa").resize((round(piece.width * scale), round(piece.height * scale)), Image.LANCZOS)
        small.convert("RGBA").save(OUT / f"{name}.png")


mirror = lambda im: im.transpose(Image.FLIP_LEFT_RIGHT)
full = lambda im: (0, 0, im.width, im.height)
HERO = 86

latar = Image.open(ZK / "latar.webp").convert("RGBA")
# meja tengah cuma punya dua bangku: salin satu bangku ke sisi belakang meja
shape = Image.new("L", latar.size, 0)
ImageDraw.Draw(shape).polygon([(807, 652), (825, 647), (852, 659), (852, 668), (843, 671), (843, 697), (830, 697), (829, 674),
                               (820, 670), (820, 689), (807, 688), (807, 664), (805, 660)], fill=255)
bench = Image.new("RGBA", latar.size)
bench.paste(latar, (0, 0), shape)
table = Image.new("L", latar.size, 0)
ImageDraw.Draw(table).polygon([(817, 612), (860, 594), (864, 591), (880, 589), (935, 611), (935, 621), (875, 643), (817, 622)], fill=255)
for dx, dy in ((17, -70), (83, -70)):
    moved = Image.new("RGBA", latar.size)
    moved.paste(bench, (dx, dy), bench)
    moved.paste((0, 0, 0, 0), (0, 0), table)  # bangku ada di belakang meja
    latar.alpha_composite(moved)
latar.convert("RGB").save(OUT / "latar.png")

# hero duduk
for who, file, kind in (("ode", "duduk_ode.webp", "alpha"),
                        ("thea", "duduk_thea.webp", "alpha")):
    sheet = key(ZK / file, kind)
    poses = figures(unstool(sheet, who), full(sheet), 4)
    save(poses, [f"{who}_sit_{n}" for n in ("front", "back", "left", "right")], HERO)

# hero berdiri dan jalan
for who in ("ode", "thea"):
    sheet = key(ART / f"{who}_set.png", "magenta")
    stand = figures(sheet, (0, 0, 1536, 378), 4)
    save([stand[0], stand[2]], [f"{who}_front", f"{who}_back"], HERO)
    for side, box in (("l", (0, 395, 1536, 675)), ("r", (0, 700, 1536, 1000))):
        save(figures(sheet, box, 8), [f"{who}_{side}{i}" for i in range(8)], HERO, True)
# Leo dan Sam gaya taktik klasik: empat arah serong, jalan 6 langkah, duduk
def no_mole(piece):
    """Buang tahi lalat (titik gelap kecil yang dikelilingi kulit) sebelum gambar dicerminkan."""
    a = np.array(piece.convert("RGBA")).astype(int)
    skin = (a[..., 0] > 200) & (a[..., 1] > 130) & (a[..., 3] > 200)
    dots, n = ndimage.label(ndimage.binary_fill_holes(skin) & ~skin)
    found = []
    for i in range(1, n + 1):
        ys, xs = np.where(dots == i)
        h, w = np.ptp(ys) + 1, np.ptp(xs) + 1
        if 4 <= len(ys) <= 60 and max(h, w) <= 9 and a[ys, xs, :3].mean() < 130 and 0.3 < ys.mean() / len(a) < 0.6:
            found.append((ys.mean(), i))
    if not found:
        return piece
    spot = ndimage.binary_dilation(dots == max(found)[1], iterations=2)  # yang paling bawah
    a[spot, :3] = np.median(a[skin, :3], axis=0).astype(int)
    print("tahi lalat dihapus di", [int(v.mean()) for v in np.where(spot)])
    return Image.fromarray(a.astype(np.uint8))


for who in ("leo", "sam"):
    sheet = key(ART / f"{who}_fft.webp", "magenta")
    row = lambda top, bottom, n: figures(sheet, (0, top, sheet.width, bottom), n)
    save(row(0, 262, 4), [f"{who}_front_l", f"{who}_front", f"{who}_back_l", f"{who}_back"], HERO)
    down, up = row(262, 515, 6), row(515, 765, 6)  # turun menghadap kiri, naik menghadap kanan
    save(down, [f"{who}_l{i}" for i in range(6)], HERO, True)
    save([mirror(no_mole(s) if who == "sam" else s) for s in down], [f"{who}_r{i}" for i in range(6)], HERO, True)
    save(up, [f"{who}_ur{i}" for i in range(6)], HERO, True)
    save([mirror(s) for s in up], [f"{who}_ul{i}" for i in range(6)], HERO, True)
    sit = row(765, sheet.height, 4)
    save(sit, [f"{who}_sit_{n}" for n in ("left", "right", "back", "back_r")], HERO)
    # hadap meja: Leo ke kanan bawah, Sam ke kiri bawah
    save(sit[1:2] if who == "leo" else sit[0:1], [f"{who}_sit_front"], HERO)

# NPC lewat
sheet = key(ZK / "npc_jalan.webp", "green")
h = sheet.height
for who, top, bottom in (("kakek", 0, 0.32), ("kurir", 0.345, 0.645), ("karyawati", 0.67, 1.0)):
    row = figures(sheet, (0, int(h * top), sheet.width, int(h * bottom)), 6)
    save(row[2:], [f"{who}_l{i}" for i in range(4)], HERO, True)
    save([mirror(s) for s in row[2:]], [f"{who}_r{i}" for i in range(4)], HERO, True)

sheet = key(ZK / "ibu_warung.webp", "green")
save(figures(sheet, full(sheet), 5), [f"ibu_{n}" for n in ("front", "left", "right", "masak", "sapa")], HERO)

sheet = key(ZK / "mahasiswa.webp", "green")
for who, top, bottom in (("mhs1", 0, 0.5), ("mhs2", 0.5, 1.0)):
    y0 = int(sheet.height * top)
    one = unstool(sheet.crop((0, y0, sheet.width, int(sheet.height * bottom))), who, shift=(0, y0))
    row = figures(one, full(one), 3)
    save(row, [f"{who}_{n}" for n in ("left", "right", "ketik")], 86)

sheet = key(ZK / "kendaraan.webp", "green")
top = figures(sheet, (0, 0, sheet.width, sheet.height // 2), 2)
save(top, ["motor_naik", "motor_turun"], 114)
low = figures(sheet, (0, sheet.height // 2, sheet.width, sheet.height), 2)
save(low[:1], ["mobil_turun"], 128)
print("aset Zakrya siap:", len(list(OUT.glob("*.png"))), "gambar")
