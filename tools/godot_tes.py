"""Siapkan proyek tes Godot: salin sprite sheet dan buat SpriteFrames (bisa dibuka di editor Godot)."""
import shutil

FW, FH = 40, 48
ANIMS = [("idle", 0, 1, 1.0, True), ("walk", 1, 8, 12.0, True), ("run", 9, 8, 16.0, True), ("pick", 17, 4, 8.0, False)]
DIRS = ["down", "up", "left", "right"]

for name, sheet in (("ale", "leo_sheet.png"), ("ode", "ode_sheet.png"), ("sam", "sam_sheet.png"), ("thea", "thea_sheet.png")):
    shutil.copy(f"tools/leo_test/{sheet}", f"tools/godot_tes/{name}.png")
    subs, anims = [], []
    for row, direction in enumerate(DIRS):
        for anim, first, count, fps, loop in ANIMS:
            if anim == "walk" and direction in ("left", "right"):
                fps = 8.0  # jalan samping lebih pelan
            frames = []
            for col in range(first, first + count):
                key = f"f_{row}_{col}"
                subs.append(f'[sub_resource type="AtlasTexture" id="{key}"]\natlas = ExtResource("1")\n'
                            f'region = Rect2({col * FW}, {row * FH}, {FW}, {FH})\n')
                frames.append(f'{{"duration": 1.0, "texture": SubResource("{key}")}}')
            anims.append(f'{{"frames": [{", ".join(frames)}], "loop": {str(loop).lower()}, '
                         f'"name": &"{anim}_{direction}", "speed": {fps}}}')
    text = (f'[gd_resource type="SpriteFrames" load_steps={len(subs) + 2} format=3]\n\n'
            f'[ext_resource type="Texture2D" path="res://{name}.png" id="1"]\n\n' + "\n".join(subs)
            + f'\n[resource]\nanimations = [{", ".join(anims)}]\n')
    open(f"tools/godot_tes/{name}.tres", "w").write(text)
print("godot_tes siap")
