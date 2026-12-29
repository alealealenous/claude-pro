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


def unstool(sheet):
    """Buang bangku bawaan gambar duduk: bidang berwarna kayu di bagian bawah beserta garis luarnya."""
    a = np.array(sheet)
    rgb, solid = a[..., :3].astype(int), a[..., 3] > 0
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    ys = np.where(solid.any(axis=1))[0]
    low = np.zeros_like(solid)
    low[int(ys[0] + (ys[-1] - ys[0]) * 0.66):] = True
    wood = solid & low & (r >= 70) & (r <= 215) & (r - g >= 28) & (g - b >= 12) & (b < 115) & (g * 100 < r * 73)
    label, n = ndimage.label(ndimage.binary_opening(wood, iterations=1))
    sizes = ndimage.sum(np.ones_like(label), label, range(1, n + 1))
    wood = np.isin(label, [i + 1 for i, s in enumerate(sizes) if s > 400])
    dark = solid & (rgb.max(axis=2) < 46)
    body = solid & ~dark & ~ndimage.binary_dilation(wood, iterations=2)
    gone = (dark & low & ~ndimage.binary_dilation(body, iterations=13)) | wood
    # pinggiran bangku yang tipis: warna kayu/antara di sekitar bidang yang sudah dibuang
    fringe = solid & low & ndimage.binary_dilation(wood, iterations=14) & (r - g >= 14) & (g - b >= 4) & (g * 100 < r * 78) & (r < 200)
    a[..., 3][gone | fringe] = 0
    left = a[..., 3] > 0
    a[..., 3][low & left & ~ndimage.binary_opening(left, iterations=4)] = 0
    rest = a[..., 3] > 0  # serpihan sisa garis
    label, n = ndimage.label(rest)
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
    """Satu skala untuk satu kelompok; gambar disimpan 2x ukuran dunia, kaki di dasar."""
    scale = height * 2 / max(p.height for p in pieces)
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
HERO = 102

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
for who, file, kind in (("leo", "duduk_leo.jpg", "black"), ("ode", "duduk_ode.webp", "alpha"),
                        ("sam", "duduk_sam.webp", "alpha"), ("thea", "duduk_thea.webp", "alpha")):
    if who == "sam":  # tahi lalat hanya di pipi kiri: hapus dari pose hadap kanan
        src = np.array(Image.open(ZK / file).convert("RGBA")).astype(int)
        h, w = src.shape[:2]
        x0, x1, y0, y1 = int(w * 0.835), int(w * 0.885), int(h * 0.355), int(h * 0.42)
        area = src[y0:y1, x0:x1, :3]
        skin = (area[..., 0] > 200) & (area[..., 1] > 140)
        dots, n = ndimage.label(~skin)
        for i in range(1, n + 1):
            ys, xs = np.where(dots == i)
            if len(ys) < 260 and ys.min() > 0 and xs.min() > 0 and ys.max() < area.shape[0] - 1 and xs.max() < area.shape[1] - 1:
                spot = ndimage.binary_dilation(dots == i, iterations=2)
                area[spot] = np.median(area[skin], axis=0).astype(int)
                print("tahi lalat kanan dihapus:", len(ys), "px")
        tmp = OUT / "_sam.png"
        Image.fromarray(src.astype(np.uint8)).save(tmp)
        sheet = key(tmp, kind)
        tmp.unlink()
    else:
        sheet = key(ZK / file, kind)
    poses = figures(unstool(sheet), full(sheet), 4)
    save(poses, [f"{who}_sit_{n}" for n in ("front", "back", "left", "right")], HERO)

# hero berdiri dan jalan
for who in ("ode", "sam", "thea"):
    sheet = key(ART / f"{who}_set.png", "magenta")
    stand = figures(sheet, (0, 0, 1536, 378), 4)
    save([stand[0], stand[2]], [f"{who}_front", f"{who}_back"], HERO)
    for side, box in (("l", (0, 395, 1536, 675)), ("r", (0, 700, 1536, 1000))):
        save(figures(sheet, box, 8), [f"{who}_{side}{i}" for i in range(8)], HERO, True)
sheet = key(ART / "ale_set.png", "magenta")
stand = figures(sheet, (955, 772, 1536, 1020), 3)
save(stand[:2], ["leo_front", "leo_back"], HERO)
walk = key(ART / "ale_walk.png", "magenta")
steps = [figures(walk, (0, y, 1536, y + 512), 4) for y in (0, 512)]
steps = steps[0] + steps[1]
save(steps, [f"leo_l{i}" for i in range(8)], HERO, True)
save([mirror(s) for s in steps], [f"leo_r{i}" for i in range(8)], HERO, True)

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
    one = unstool(sheet.crop((0, int(sheet.height * top), sheet.width, int(sheet.height * bottom))))
    row = figures(one, full(one), 3)
    save(row, [f"{who}_{n}" for n in ("left", "right", "ketik")], 100)

sheet = key(ZK / "kendaraan.webp", "green")
top = figures(sheet, (0, 0, sheet.width, sheet.height // 2), 2)
save(top, ["motor_naik", "motor_turun"], 114)
low = figures(sheet, (0, sheet.height // 2, sheet.width, sheet.height), 2)
save(low[:1], ["mobil_turun"], 128)
print("aset Zakrya siap:", len(list(OUT.glob("*.png"))), "gambar")
