# Leo: Pulau Antah Berantah

RPG cerita pixel art (Godot 4.4, target web). Bab 1: Leo terdampar dan membangun tenda pertamanya.

Kontrol: WASD/panah untuk jalan, Spasi/E untuk ambil, Shift/K untuk lari atau lompat. Di HP: analog di kiri, tombol A untuk ambil, B untuk lari (tahan) atau lompat (kalau ada rintangan di depan).

- Teks cerita: `scripts/story.gd`
- Sprite dan suara: `python3 tools/make_assets.py`
- Tes tamat: `godot --headless --path . -s tools/playtest.gd`
- Ekspor web: `godot --headless --export-release Web build/web/index.html`
