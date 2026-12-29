"""Potong 15 ekspresi Ale dari lembar referensi dan buat halaman coba dialog.
Jalankan: python3 tools/ale_faces.py  (hasil: tools/leo_test/faces/ dan dialog.html)"""
import base64, io, json
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent
OUT = ROOT / "leo_test"
(OUT / "faces").mkdir(parents=True, exist_ok=True)
ref = Image.open(ROOT / "art" / "ale_set.png").convert("RGBA")
data = json.loads((ROOT / "art" / "ekspresi.json").read_text())

px = ref.load()
for y in range(ref.height):
    for x in range(ref.width):
        r, g, b, _ = px[x, y]
        if r > 170 and b > 170 and g < 90:
            px[x, y] = (0, 0, 0, 0)
        elif r > 90 and b > 90 and g < min(r, b) * 0.5:  # sisa magenta di tepi
            px[x, y] = (30, 14, 32, 255)

COLS, ROWS = [0, 345, 618, 920, 1215, 1536], [0, 253, 497, 753]
faces = {}
URUTAN = ["senyum", "ketawa", "semangat", "pede", "kaget", "bingung", "mikir", "malu", "lega", "marah",
          "sedih", "panik", "pusing", "nangis", "ngantuk"]  # urutan di lembar baru
for i, name in enumerate(URUTAN):
    cell = ref.crop((COLS[i % 5], ROWS[i // 5], COLS[i % 5 + 1], ROWS[i // 5 + 1]))
    bottom = cell.getbbox()[3]
    left, _, right, _ = cell.crop((0, bottom - 25, cell.width, bottom)).getbbox()  # bahu (lembar baru: celana pendek)
    canvas = Image.new("RGBA", (326, 252), (0, 0, 0, 0))
    canvas.paste(cell, (163 - (left + right) // 2, 252 - bottom), cell)  # bahu selalu di tempat yang sama
    faces[name] = canvas.resize((256, 198), Image.LANCZOS)
    faces[name].save(OUT / "faces" / (name + ".png"))

faces["serius"] = faces["senyum"]  # lembar baru tidak punya wajah serius khusus
faces["serius"].save(OUT / "faces" / "serius.png")

def uri(img):
    buf = io.BytesIO()
    img.save(buf, "PNG")
    return "data:image/png;base64," + base64.b64encode(buf.getvalue()).decode()

page = (ROOT / "ale_dialog_page.html").read_text()
ode = {f.stem: uri(Image.open(f)) for f in sorted((OUT / "ode").glob("*.png"))}
page = page.replace("__FACES__", json.dumps({n: uri(f) for n, f in faces.items()})).replace("__ODE__", json.dumps(ode))
page = page.replace("__SAM__", json.dumps({f.stem: uri(Image.open(f)) for f in sorted((OUT / "sam").glob("*.png"))}))
page = page.replace("__RULES__", json.dumps(data["aturan"]))
page = page.replace("__THEA__", json.dumps({f.stem: uri(Image.open(f)) for f in sorted((OUT / "thea").glob("*.png"))}))
(OUT / "dialog.html").write_text(page)
print("wajah:", len(faces))
