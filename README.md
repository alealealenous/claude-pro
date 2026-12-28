# Siege of Whispers

*A Story of Battle of Mind*

RPG cerita pixel art (Godot 4.4, target web). Freeplay dengan mission: Leo terdampar dan pelan-pelan membangun hidupnya.

Menambah mission: `scripts/missions.gd` (data), `scripts/story.gd` (teks), pemicunya di `scripts/main.gd`.

Kontrol: panah untuk jalan, A untuk ambil, S untuk lari atau lompat, E atau Esc untuk menu (cuaca, jam, percaya diri, tas, mission). Progres tersimpan otomatis di browser. Di HP: analog di kiri, tombol A untuk ambil, B untuk lari (tahan) atau lompat (kalau ada rintangan di depan).

- Teks cerita: `scripts/story.gd`
- Sprite dan suara: `python3 tools/make_assets.py`
- Tes tamat: `godot --headless --path . -s tools/playtest.gd`
- Ekspor web: `godot --headless --export-release Web build/web/index.html`
