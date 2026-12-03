"""Animal pets (from ~/Desktop/data/{1,2,3}/<n>.png, 24 poses each) -> assets/images/pets/animal + pet_frames/animal.
Same layout as build_wc2026_walk.py. Source frames face LEFT; flipped to face RIGHT.
Run: tools/.venv/bin/python -I tools/pets/build_animal_pack.py [data_dir]"""
import sys
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SRC = Path(sys.argv[1] if len(sys.argv) > 1 else Path.home() / "Desktop" / "data")
PETS = ROOT / "assets/images/pets/animal"
FRAMES = ROOT / "assets/images/pet_frames/animal"
RUN_CYCLE = [1, 2, 3, 10]
SPRITE_FRAMES = [1, 2, 3, 10, 11, 18, 19, 38, 39, 40, 41, 42]

def load(d, n):
    return Image.open(SRC / str(d) / f"{n}.png").convert("RGBA").transpose(Image.FLIP_LEFT_RIGHT)

PETS.mkdir(parents=True, exist_ok=True); FRAMES.mkdir(parents=True, exist_ok=True)
for d in (1, 2, 3):
    name = f"animal_{d:02d}"
    run = [load(d, n) for n in RUN_CYCLE]
    run[0].save(PETS / f"{name}.webp", "WEBP", save_all=True, append_images=run[1:], duration=160, loop=0, quality=82, method=6)
    for n in SPRITE_FRAMES:
        load(d, n).save(FRAMES / f"{name}_{n}.webp", "WEBP", quality=82, method=6)
print("done")
