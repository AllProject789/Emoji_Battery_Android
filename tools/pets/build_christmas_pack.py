"""Pack Desktop/data's Christmas pets using only poses supported by PetOverlayView.

Run: tools/.venv/bin/python tools/pets/build_christmas_pack.py [source_dir]
Keeps source PNGs untouched. UI uses the separate static first-frame preview.
"""
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
RUN = [1, 2, 3, 10]
POSES = RUN + [11, 18, 19, 38, 39, 40, 41, 42]


def main():
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.home() / "Desktop/data"
    folders = sorted((p for p in source.iterdir() if p.is_dir() and p.name.isdecimal()), key=lambda p: int(p.name))
    if not folders:
        raise ValueError(f"No numbered pet folders in {source}")
    # Validate everything before writing any output.
    for folder in folders:
        for pose in POSES:
            with Image.open(folder / f"{pose}.png") as image:
                image.verify()
    pets = ROOT / "assets/images/pets/christmas"
    frames = ROOT / "assets/images/pet_frames/christmas"
    pets.mkdir(parents=True, exist_ok=True)
    frames.mkdir(parents=True, exist_ok=True)
    for folder in folders:
        name = f"christmas_{int(folder.name):02d}"
        images = {}
        for pose in POSES:
            with Image.open(folder / f"{pose}.png") as image:
                # Source faces left; native sprite movement expects right-facing art.
                images[pose] = image.convert("RGBA").transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            images[pose].save(frames / f"{name}_{pose}.webp", "WEBP", quality=82, method=6)
        images[RUN[0]].save(
            pets / f"{name}.webp", "WEBP", save_all=True,
            append_images=[images[pose] for pose in RUN[1:]], duration=160,
            loop=0, quality=82, method=6,
        )
    size = sum(p.stat().st_size for directory in (pets, frames) for p in directory.glob("*.webp"))
    print(f"Packed {len(folders)} Christmas pets, {len(POSES)} supported poses each; {size / 1e6:.2f} MB")


if __name__ == "__main__":
    main()
