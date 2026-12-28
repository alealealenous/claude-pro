# The Little Proof

*Stories of Leo & His Mind*

RPG cerita pixel art (Godot 4.4, target web). Freeplay dengan mission: Leo terdampar dan pelan-pelan membangun hidupnya.

Menambah mission: `scripts/missions.gd` (data), `scripts/story.gd` (teks), pemicunya di `scripts/main.gd`.

Kontrol: panah untuk jalan, A untuk ambil, S untuk lari atau lompat, E atau Esc untuk menu (cuaca, jam, percaya diri, tas, mission; ketuk kartu untuk keterangan). A di depan tenda untuk masuk, A di tikar untuk tidur. Rakit pisau, kapak, dan pancing di meja kerja untuk membuka bambu, tunggul, dan mancing (A di tepi air, A lagi saat tanda seru). Setelah punya kapak, jalan setapak di utara menuju desa keluarga di tengah pulau. Isi kepala Leo sesekali menyela saat bermain dan boleh dijawab. Menu punya tombol Simpan & Keluar; progres juga tersimpan otomatis, termasuk saat bangun tidur.

Di HP, ketukan pertama membuat layar penuh dan mengunci landscape (tidak didukung iPhone, jadi muncul ajakan memutar HP). Progres tersimpan otomatis di browser. Di HP: analog di kiri, tombol A untuk ambil, B untuk lari (tahan) atau lompat (kalau ada rintangan di depan).

- Teks cerita: `scripts/story.gd`
- Sprite dan suara: `python3 tools/make_assets.py`
- Tes tamat: `godot --headless --path . -s tools/playtest.gd`
- Ekspor web: `godot --headless --export-release Web build/web/index.html`
