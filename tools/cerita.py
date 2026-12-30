"""Blog cerita LOST: bikin gambar adegan dan halaman di tools/cerita/. Jalankan: python3 tools/cerita.py"""
from pathlib import Path
from html import escape
from PIL import Image, ImageDraw

ROOT = Path(__file__).parent
ART = ROOT / "lost/a/zk"
OUT = ROOT / "cerita"
OUT.mkdir(exist_ok=True)

COVERS = [  # sama dengan scene.gd: [garis kaki, titik-titik]
    (645, [817,612,860,594,864,591,880,589,935,611,935,621,932,622,931,642,918,642,917,628,882,642,881,685,868,685,866,642,835,630,835,650,821,650,820,624,817,622]),
    (778, [757,608,778,608,786,622,784,644,772,650,773,768,780,780,754,780,761,766,762,650,751,644,749,622]),
]
CAST = [("ode_sit_right", 829, 685), ("leo_sit_front", 846, 614), ("sam_sit_front", 912, 614),
        ("thea_sit_left", 924, 677), ("ibu_sapa", 920, 492), ("mhs1_left", 739, 600), ("mhs2_right", 646, 610)]


def scene(extra=()):
    back = Image.open(ART / "latar.png").convert("RGBA")
    layers = []
    for name, x, y in CAST + list(extra):
        layers.append((y, Image.open(ART / f"{name}.png").convert("RGBA"), x, y))
    for foot, flat in COVERS:
        mask = Image.new("L", back.size, 0)
        ImageDraw.Draw(mask).polygon(flat, fill=255)
        piece = Image.new("RGBA", back.size)
        piece.paste(back, (0, 0), mask)
        layers.append((foot, piece, None, None))
    out = back.copy()
    for _, img, x, y in sorted(layers, key=lambda a: a[0]):
        out.alpha_composite(img, (0, 0) if x is None else (int(x - img.width / 2), int(y - img.height)))
    return out.convert("RGB")


def shot(img, box, name):
    crop = img.crop(box)
    crop = crop.resize((1200, round(1200 * crop.height / crop.width)), Image.LANCZOS)
    crop.save(OUT / name, quality=86)


street = scene([("kurir_l0", 1180, 650), ("kakek_r0", 960, 730)])
shot(street, (0, 0, 1672, 941), "zakrya.jpg")
table = scene()
shot(table, (660, 500, 1100, 740), "meja.jpg")
shot(table, (760, 280, 1180, 540), "warung.jpg")
shot(street, (380, 330, 1340, 870), "sore.jpg")
Image.open(ART / "title.jpg").convert("RGB").save(OUT / "sampul.jpg", quality=86)
for who in ("leo", "ode", "sam", "thea"):
    Image.open(ART / f"{who}_front.png").save(OUT / f"{who}.png")

NAME = {"L": "Leo", "O": "Ode", "S": "Sam", "T": "Thea"}
# "p" narasi, "img" gambar, sisanya dialog (persis naskah Scene 1)
STORY = [
    ("img", "zakrya.jpg", "Zakrya, suatu sore di tengah gerimis"),
    ("p", "Gerimis belum juga berhenti. Lampu-lampu toko di Zakrya mulai menyala, motor dan mobil lewat membelah jalan yang basah, dan dari teras warung terdengar suara ibu penjual: “Tambah lagi mienya, Mas?”"),
    ("p", "Di satu meja kayu di pinggir jalan, empat sahabat duduk berdekatan. Leo, Ode, Sam, dan Thea."),
    ("img", "meja.jpg", "Meja yang sama, sore yang sama"),
    ("O", "Eh, gue mau nanya sesuatu."),
    ("S", "Kalau pertanyaan lo aneh lagi, gue nggak mau jawab."),
    ("O", "Belum juga nanya, udah ditolak."),
    ("T", "Yaudah, cepetan. Apaan?"),
    ("O", "Menurut kalian, Induza itu sebenarnya negara kaya atau bukan, sih?"),
    ("S", "Pertanyaan macam apa itu?"),
    ("O", "Ya lihat aja. Katanya negara kita kaya. Hutan luas, laut luas, tanah subur, tambang di mana-mana. Tapi kok hidup orang-orang masih susah?"),
    ("p", "Pertanyaan itu menggantung sebentar. Sebuah mobil lewat, lalu Thea yang duluan menyambar."),
    ("T", "Nah, itu yang jadi masalah. Kita punya banyak sumber daya, tapi siapa yang sebenarnya menikmati semuanya?"),
    ("L", "Mungkin selama ini kita cuma diajarin kalau Induza itu kaya."),
    ("S", "Secara geografis, Induza memang punya potensi sumber daya alam yang besar. Tapi kekayaan alam nggak otomatis bikin masyarakatnya sejahtera."),
    ("O", "Bahasa lo kalau ngomong kayak buku pelajaran."),
    ("T", "Wkwk, tapi ada benarnya."),
    ("L", "Kadang gue mikir, apa kita benar-benar kehilangan sesuatu dari negara ini?"),
    ("O", "Kehilangan apa?"),
    ("L", "Gue juga nggak tahu."),
    ("img", "warung.jpg", "Warung tempat mereka biasa nongkrong"),
    ("p", "Thea mencondongkan badan. Suaranya diturunkan, seperti takut ada yang ikut mendengar."),
    ("T", "Ngomong-ngomong, kalian udah dengar rumor yang lagi ramai?"),
    ("O", "Rumor apaan? Jangan bilang ada diskon makanan."),
    ("T", "Katanya ada istana tersembunyi di Hutan Abran."),
    ("O", "HAH? Istana?"),
    ("S", "Rumor nggak jelas lagi."),
    ("T", "Katanya istana itu milik keluarga presiden. Ada yang bilang di dalamnya tersimpan banyak harta."),
    ("O", "Kalau beneran ada, kita harus ke sana!"),
    ("S", "Dan kalau ternyata cuma rumor?"),
    ("O", "Ya minimal kita pulang bawa pengalaman."),
    ("L", "Atau nggak pulang sama sekali."),
    ("O", "Lo kalau ngomong jangan bikin suasana jadi horor, bisa nggak?"),
    ("img", "sore.jpg", "Hari mulai gelap"),
    ("end", "Di sebuah negeri yang dikenal karena kekayaan alamnya, ada sesuatu yang perlahan menghilang."),
    ("end", "Namun, tidak semua orang menyadarinya. Dan tidak semua orang berani mempertanyakannya."),
]

body = []
for item in STORY:
    kind = item[0]
    if kind == "img":
        body.append(f'<figure><img src="{item[1]}" alt="{escape(item[2])}" loading="lazy"><figcaption>{escape(item[2])}</figcaption></figure>')
    elif kind in ("p", "end"):
        body.append(f'<p class="{kind}">{escape(item[1])}</p>')
    else:
        who = NAME[kind].lower()
        body.append(f'<div class="say {who}"><img src="{who}.png" alt=""><div><b>{NAME[kind]}</b>{escape(item[1])}</div></div>')

PAGE = """<!doctype html>
<html lang="id"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>The Lost of Induza · Episode 1</title>
<style>
body{margin:0;background:#14101a;color:#eee3d2;font:18px/1.7 Georgia,serif}
header img{display:block;width:100%;max-height:70vh;object-fit:cover}
main{max-width:680px;margin:auto;padding:0 18px 60px}
h1{font-size:30px;line-height:1.25;margin:28px 0 4px;color:#f4c76a}
.sub{color:#a89a88;margin:0 0 28px;font-style:italic}
figure{margin:32px 0}figure img{width:100%;border-radius:10px;display:block}
figcaption{font-size:14px;color:#a89a88;text-align:center;margin-top:8px}
.say{display:flex;gap:12px;align-items:flex-start;margin:14px 0}
.say img{width:46px;height:58px;object-fit:cover;object-position:top;background:#2a2233;border-radius:8px;flex:none}
.say div{background:#221c2b;border-radius:10px;padding:8px 14px;font:16px/1.55 system-ui,sans-serif}
.say b{display:block;font-size:13px}
.leo b{color:#7fc4ff}.ode b{color:#ff8b8b}.sam b{color:#c9a3ff}.thea b{color:#ffc2d6}
.end{text-align:center;font-style:italic;color:#f4c76a;font-size:19px}
footer{text-align:center;color:#a89a88;font-size:14px;border-top:1px solid #33293d;margin-top:40px;padding-top:20px}
a{color:#f4c76a}
</style></head><body>
<header><img src="sampul.jpg" alt="The Lost of Induza"></header>
<main>
<h1>Episode 1: Pertanyaan di Warung Zakrya</h1>
<p class="sub">The Lost of Induza</p>
{ISI}
<footer><p>Bersambung ke Episode 2: Camp Gunung Zamaru.</p>
<p><a href="../lost/">Main versi game Zakrya</a></p>
<p>Created by Ale with ♥ in Bekasi City</p></footer>
</main></body></html>
"""
(OUT / "index.html").write_text(PAGE.replace("{ISI}", "\n".join(body)), encoding="utf-8")
