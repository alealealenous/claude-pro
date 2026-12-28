# Leo: Pulau Antah Berantah

RPG cerita pixel art (Godot 4.4, target web). Bab 1: Leo terdampar dan membangun tenda pertamanya.

Kontrol: WASD/panah untuk jalan, Shift untuk lari, Spasi/E untuk aksi. Di HP: geser sisi kiri layar (dorong penuh untuk lari), tombol A untuk aksi.

- Teks cerita: `scripts/story.gd`
- Sprite dan suara: `python3 tools/make_assets.py`
- Tes tamat: `godot --headless --path . -s tools/playtest.gd`
- Ekspor web: `godot --headless --export-release Web build/web/index.html`
