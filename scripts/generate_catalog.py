#!/usr/bin/env python3
"""Generate + validate the battery catalog JSON from images/batteries/.

    python3 scripts/generate_catalog.py            # write catalog/
    python3 scripts/generate_catalog.py --check    # validate only (exit 1 on problems)

Layout produced (mirrors LoveSticker_AD):
    catalog/manifest.json                 versions + list of category files
    catalog/batteries/<category>.json     every battery with its raw GitHub image URL
Images: images/batteries/<category>/b_NN.webp (WebP, keep each file small, ~10-30 KB).
Standard library only.
"""

from __future__ import annotations

import argparse
import datetime as dt
import hashlib
import json
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OWNER, REPO, BRANCH = "AllProject789", "Emoji_Battery_Android", "main"
RAW_BASE = f"https://raw.githubusercontent.com/{OWNER}/{REPO}/{BRANCH}/"
IMAGES = ROOT / "images" / "batteries"
CATALOG = ROOT / "catalog"
MAX_BYTES = 300 * 1024


def webp_size(data: bytes) -> tuple[int, int] | None:
    """(width, height) of a WebP file, or None when it is not a valid WebP."""
    if len(data) < 30 or data[:4] != b"RIFF" or data[8:12] != b"WEBP":
        return None
    chunk = data[12:16]
    if chunk == b"VP8X":
        w = 1 + int.from_bytes(data[24:27], "little")
        h = 1 + int.from_bytes(data[27:30], "little")
        return w, h
    if chunk == b"VP8L":
        b = struct.unpack("<I", data[21:25])[0]
        return 1 + (b & 0x3FFF), 1 + ((b >> 14) & 0x3FFF)
    if chunk == b"VP8 ":
        w, h = struct.unpack("<HH", data[26:30])
        return w & 0x3FFF, h & 0x3FFF
    return None


def build() -> tuple[dict, dict[str, dict], list[str]]:
    config = json.loads((ROOT / "scripts" / "categories.json").read_text())["categories"]
    problems: list[str] = []
    known = {c["id"] for c in config}
    for d in sorted(p.name for p in IMAGES.iterdir() if p.is_dir()):
        if d not in known:
            problems.append(f"folder images/batteries/{d} is not listed in scripts/categories.json")

    files: dict[str, dict] = {}
    entries = []
    total = 0
    for c in config:
        cid = c["id"]
        folder = IMAGES / cid
        if not folder.is_dir():
            problems.append(f"missing folder images/batteries/{cid}")
            continue
        items = []
        for img in sorted(folder.glob("*.webp")):
            data = img.read_bytes()
            size = webp_size(data)
            if size is None:
                problems.append(f"not a WebP: {img.relative_to(ROOT)}")
                continue
            if len(data) > MAX_BYTES:
                problems.append(f"too large ({len(data)} B): {img.relative_to(ROOT)}")
            rel = img.relative_to(ROOT).as_posix()
            items.append({
                "id": f"battery_{cid}_{img.stem.split('_')[-1]}",
                "file": img.name,
                "image_url": RAW_BASE + rel,
                "width": size[0],
                "height": size[1],
                "bytes": len(data),
                "sha256": hashlib.sha256(data).hexdigest(),
            })
        others = [p.name for p in folder.iterdir() if p.is_file() and p.suffix != ".webp" and p.name != ".DS_Store"]
        problems += [f"non-WebP file ignored: images/batteries/{cid}/{n}" for n in others]
        rel_file = f"catalog/batteries/{cid}.json"
        files[rel_file] = {"schema_version": 1, "id": cid, "title": c["title"], "batteries": items}
        entries.append({"id": cid, "title": c["title"], "count": len(items), "file": rel_file})
        total += len(items)

    now = dt.datetime.now(dt.timezone.utc).replace(microsecond=0)
    manifest = {
        "schema_version": 1,
        "catalog_version": now.strftime("%Y.%m.%d-%H%M%S"),
        "generated_at": now.isoformat().replace("+00:00", "Z"),
        "raw_base_url": RAW_BASE,
        "total_categories": len(entries),
        "total_batteries": total,
        "categories": entries,
    }
    return manifest, files, problems


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--check", action="store_true", help="validate only, write nothing")
    args = ap.parse_args()

    manifest, files, problems = build()
    for p in problems:
        print("PROBLEM:", p)
    print(f"{manifest['total_categories']} categories, {manifest['total_batteries']} batteries")
    if problems:
        print("NOT READY")
        return 1
    if args.check:
        print("READY")
        return 0

    out = CATALOG / "batteries"
    out.mkdir(parents=True, exist_ok=True)
    for stale in out.glob("*.json"):
        if f"catalog/batteries/{stale.name}" not in files:
            stale.unlink()
    for rel, body in files.items():
        (ROOT / rel).write_text(json.dumps(body, indent=2, ensure_ascii=False) + "\n")
    (CATALOG / "manifest.json").write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n")
    print("wrote catalog/manifest.json +", len(files), "category files")
    return 0


if __name__ == "__main__":
    sys.exit(main())
