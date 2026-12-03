"""Build an upload-ready WebP pet pack + catalog.json from the locally-held
wc2026_assets folder (our own downloaded files, not a live third-party API call).

Run with: tools/.venv/bin/python -I <this file>
"""
import json
import re
import zipfile
from pathlib import Path

from PIL import Image

SRC = Path.home() / "Downloads" / "wc2026_assets"
OUT = Path(__file__).resolve().parent / "wc2026_upload"
CATEGORY_ID = "wc2026"
CATEGORY_NAME = "WC 2026"

# Shared across every pet (confirmed identical numbering in all 31 zips).
FRAME_ROLES = {
    "run": [1, 2, 3, 10],
    "sit": [11],
    "climb": [12, 13, 14],
    "fall": [4],
    "drag": [5, 6, 7, 8],
    "crouchJump": [18, 19],
    "action": [38, 39, 40, 41, 42, 43, 44, 45, 46],
}
ALL_FRAME_NUMS = sorted({n for ns in FRAME_ROLES.values() for n in ns})


def pairs():
    """Each pet = one zip (frames) + one sibling png (preview), matched by the
    numeric id prefix before the first underscore."""
    zips = sorted(SRC.glob("*.zip"))
    out = []
    for z in zips:
        pid = z.name.split("_")[0]
        pngs = list(SRC.glob(f"{pid}_*.png"))
        if len(pngs) != 1:
            print(f"skip {z.name}: expected 1 sibling png, found {len(pngs)}")
            continue
        out.append((pid, z, pngs[0]))
    return out


def to_webp(src_img: Image.Image, dest: Path, quality: int = 82) -> int:
    dest.parent.mkdir(parents=True, exist_ok=True)
    src_img.convert("RGBA").save(dest, "WEBP", quality=quality, method=6)
    return dest.stat().st_size


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    cat_dir = OUT / CATEGORY_ID
    cat_dir.mkdir(parents=True, exist_ok=True)

    pets = []
    total_before = 0
    total_after = 0
    for i, (pid, zpath, preview_path) in enumerate(pairs(), start=1):
        slot = f"pet_{i:02d}"
        pet_dir = cat_dir / slot
        pet_dir.mkdir(parents=True, exist_ok=True)

        total_before += preview_path.stat().st_size
        with Image.open(preview_path) as im:
            total_after += to_webp(im, pet_dir / "preview.webp")

        with zipfile.ZipFile(zpath) as zf:
            names = {
                int(m.group(1)): n
                for n in zf.namelist()
                if (m := re.match(r"shime(\d+)\.png$", n))
            }
            missing = [n for n in ALL_FRAME_NUMS if n not in names]
            if missing:
                print(f"{slot} ({pid}): missing frames {missing}")
            for num in ALL_FRAME_NUMS:
                if num not in names:
                    continue
                with zf.open(names[num]) as fh:
                    total_before += zf.getinfo(names[num]).file_size
                    with Image.open(fh) as im:
                        im.load()
                        total_after += to_webp(im, pet_dir / f"shime{num}.webp")

        pets.append(
            {
                "id": slot,
                "sourceId": pid,
                "name": f"Player {i:02d}",  # placeholder — rename before upload
                "preview": f"{CATEGORY_ID}/{slot}/preview.webp",
                "framesBase": f"{CATEGORY_ID}/{slot}/",
                "frameExt": "webp",
                "frames": {role: nums for role, nums in FRAME_ROLES.items()},
                "isPremium": False,
            }
        )

    catalog = {
        "version": 1,
        "categories": [
            {
                "id": CATEGORY_ID,
                "name": CATEGORY_NAME,
                "pets": pets,
            }
        ],
    }
    (OUT / "catalog.json").write_text(json.dumps(catalog, indent=2))

    print(f"Pets packed: {len(pets)}")
    print(f"Size before: {total_before / 1_000_000:.2f} MB")
    print(f"Size after:  {total_after / 1_000_000:.2f} MB")
    print(f"Output: {OUT}")


if __name__ == "__main__":
    main()
