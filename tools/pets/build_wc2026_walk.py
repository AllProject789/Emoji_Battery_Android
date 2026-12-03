"""WC2026 pets → app assets.

1. assets/images/pets/wc2026/<slot>.webp — small looping run-cycle, used as the library
   thumbnail (and as the overlay art on builds that don't send frames).
2. assets/images/pet_frames/wc2026/<slot>_<n>.webp — one still per pose, used by the native
   overlay's sprite mode (PetOverlayView): run 1,2,3,10 · sit 11 · crouch/jump 18,19 ·
   poses 38–42. Climb/fall/drag frames (4–8, 12–14) are left out until the overlay supports them.

Source frames face LEFT; everything is flipped to face RIGHT (the overlay mirrors when walking left).

Run with: tools/.venv/bin/python -I tools/pets/build_wc2026_walk.py
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SRC = Path(__file__).resolve().parent / "wc2026_upload" / "wc2026"
PETS = ROOT / "assets" / "images" / "pets"
PET_FRAMES = ROOT / "assets" / "images" / "pet_frames"


def category(slot: int) -> str:
    """pet_01–06 → WC 2026, pet_07+ → Players."""
    return "wc2026" if slot <= 6 else "players"
RUN_CYCLE = [1, 2, 3, 10]
SPRITE_FRAMES = [1, 2, 3, 10, 11, 18, 19, 38, 39, 40, 41, 42]
THUMB_FRAME_MS = 160  # the reference app's walk swaps pose about every 160 ms


def load(pet_dir: Path, n: int) -> Image.Image:
    return Image.open(pet_dir / f"shime{n}.webp").convert("RGBA").transpose(Image.FLIP_LEFT_RIGHT)


def main():
    thumb_bytes = frame_bytes = 0
    pets = sorted(SRC.glob("pet_*"))
    for pet_dir in pets:
        cat = category(int(pet_dir.name.split("_")[1]))
        thumbs, frames = PETS / cat, PET_FRAMES / cat
        thumbs.mkdir(parents=True, exist_ok=True)
        frames.mkdir(parents=True, exist_ok=True)
        run = [load(pet_dir, n) for n in RUN_CYCLE]
        thumb = thumbs / f"{pet_dir.name}.webp"
        run[0].save(
            thumb, "WEBP", save_all=True, append_images=run[1:], duration=THUMB_FRAME_MS, loop=0, quality=82, method=6
        )
        thumb_bytes += thumb.stat().st_size
        for n in SPRITE_FRAMES:
            dest = frames / f"{pet_dir.name}_{n}.webp"
            load(pet_dir, n).save(dest, "WEBP", quality=82, method=6)
            frame_bytes += dest.stat().st_size
    print(f"Pets: {len(pets)}  thumbs {thumb_bytes / 1e6:.2f} MB  frames {frame_bytes / 1e6:.2f} MB")


if __name__ == "__main__":
    main()
