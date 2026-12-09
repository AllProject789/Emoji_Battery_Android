#!/usr/bin/env python3
"""Generate + validate the catalog JSON from images/.

    python3 scripts/generate_catalog.py            # write catalog/
    python3 scripts/generate_catalog.py --check    # validate only (exit 1 on problems)

Sections come from scripts/categories.json (batteries, stickers, notch, ...).
Layout produced (mirrors LoveSticker_AD):
    catalog/manifest.json                 versions + every section and its category files
    catalog/<kind>/<category>.json        items with their raw GitHub image URL
    catalog/<kind>.json                   flat sections (e.g. notch)
Images: images/<kind>/<category>/<prefix>_NN.webp, or images/<kind>/<prefix>_NN.webp when flat.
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
CATALOG = ROOT / "catalog"
MAX_BYTES = 300 * 1024
IGNORED = {".DS_Store", ".gitkeep"}
ORDER_PATH = ROOT / 'scripts' / 'item_order.json'
ITEM_ORDER = json.loads(ORDER_PATH.read_text()) if ORDER_PATH.exists() else {}
IMAGE_REV_PATH = ROOT / 'scripts' / 'image_rev.json'
IMAGE_REV = json.loads(IMAGE_REV_PATH.read_text()) if IMAGE_REV_PATH.exists() else {}
TRENDING_PATH = ROOT / 'scripts' / 'trending.json'
TRENDING = json.loads(TRENDING_PATH.read_text()) if TRENDING_PATH.exists() else None


def webp_info(data: bytes) -> tuple[int, int, bool] | None:
    """(width, height, animated) of a WebP file, or None when it is not a valid WebP."""
    if len(data) < 30 or data[:4] != b"RIFF" or data[8:12] != b"WEBP":
        return None
    chunk = data[12:16]
    if chunk == b"VP8X":
        animated = bool(data[20] & 0x02)
        return 1 + int.from_bytes(data[24:27], "little"), 1 + int.from_bytes(data[27:30], "little"), animated
    if chunk == b"VP8L":
        b = struct.unpack("<I", data[21:25])[0]
        return 1 + (b & 0x3FFF), 1 + ((b >> 14) & 0x3FFF), False
    if chunk == b"VP8 ":
        w, h = struct.unpack("<HH", data[26:30])
        return w & 0x3FFF, h & 0x3FFF, False
    return None


def scan(folder: Path, id_base: str, problems: list[str], full_stem: bool = False) -> list[dict]:
    items = []
    category_path = folder.relative_to(ROOT / 'images').as_posix()
    ordered = ITEM_ORDER.get(category_path, [])
    ranks = {name: i for i, name in enumerate(ordered)}
    if len(ranks) != len(ordered):
        problems.append(f'duplicate order entries: {category_path}')
    for name in ordered:
        if not (folder / name).is_file():
            problems.append(f'missing ordered file: {category_path}/{name}')
    for img in sorted(folder.glob("*.webp"), key=lambda p: (ranks.get(p.name, len(ranks)), p.name)):
        data = img.read_bytes()
        info = webp_info(data)
        rel = img.relative_to(ROOT).as_posix()
        if info is None:
            problems.append(f"not a WebP: {rel}")
            continue
        if len(data) > MAX_BYTES:
            problems.append(f"too large ({len(data)} B): {rel}")
        items.append({
            "id": f"{id_base}_{img.stem if full_stem else img.stem.split('_')[-1]}",
            "file": img.name,
            "image_url": RAW_BASE + rel,
            "width": info[0],
            "height": info[1],
            "animated": info[2],
            "bytes": len(data),
            "sha256": hashlib.sha256(data).hexdigest(),
        })
    for p in folder.iterdir():
        if p.is_file() and p.suffix != ".webp" and p.name not in IGNORED:
            problems.append(f"non-WebP file: {p.relative_to(ROOT).as_posix()}")
    return items


def build() -> tuple[dict, dict[str, dict], list[str]]:
    config = json.loads((ROOT / "scripts" / "categories.json").read_text())["sections"]
    problems: list[str] = []
    files: dict[str, dict] = {}
    sections = []
    for sec in config:
        kind, prefix = sec["kind"], sec["id_prefix"]
        full_stem = sec.get("id_from") == "stem"
        base = ROOT / "images" / kind
        if not base.is_dir():
            problems.append(f"missing folder images/{kind}")
            continue
        if sec.get("flat"):
            items = scan(base, prefix, problems, full_stem)
            rel_file = f"catalog/{kind}.json"
            files[rel_file] = {"schema_version": 1, "kind": kind, "title": sec.get("title", kind), "items": items}
            sections.append({"kind": kind, "flat": True, "total": len(items), "file": rel_file})
            continue
        known = {c["id"] for c in sec["categories"]}
        for d in sorted(p.name for p in base.iterdir() if p.is_dir()):
            if d not in known:
                problems.append(f"folder images/{kind}/{d} is not listed in scripts/categories.json")
        entries, total = [], 0
        for c in sec["categories"]:
            folder = base / c["id"]
            if not folder.is_dir():
                problems.append(f"missing folder images/{kind}/{c['id']}")
                continue
            items = scan(folder, f"{prefix}_{c['id']}", problems, full_stem)
            rel_file = f"catalog/{kind}/{c['id']}.json"
            files[rel_file] = {"schema_version": 1, "kind": kind, "id": c["id"], "title": c["title"], "items": items}
            entry = {"id": c["id"], "title": c["title"], "count": len(items), "file": rel_file}
            if c.get("retired"):
                entry["retired"] = True
            entries.append(entry)
            total += len(items)
        sections.append({"kind": kind, "total": total, "categories": entries})

    now = dt.datetime.now(dt.timezone.utc).replace(microsecond=0)
    manifest = {
        "schema_version": 2,
        "catalog_version": now.strftime("%Y.%m.%d-%H%M%S"),
        "generated_at": now.isoformat().replace("+00:00", "Z"),
        "raw_base_url": RAW_BASE,
        "totals": {s["kind"]: s["total"] for s in sections},
        "sections": sections,
    }
    return manifest, files, problems


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--check", action="store_true", help="validate only, write nothing")
    args = ap.parse_args()

    manifest, files, problems = build()
    for p in problems:
        print("PROBLEM:", p)
    print(", ".join(f"{k}: {v}" for k, v in manifest["totals"].items()))
    if problems:
        print("NOT READY")
        return 1
    if args.check:
        print("READY")
        return 0

    for stale in CATALOG.rglob("*.json"):
        rel = stale.relative_to(ROOT).as_posix()
        if rel not in ("catalog/manifest.json", "catalog/app_index.json") and rel not in files:
            stale.unlink()
    for rel, body in files.items():
        out = ROOT / rel
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(json.dumps(body, indent=2, ensure_ascii=False) + "\n")
    (CATALOG / "manifest.json").write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n")
    # File list for the app's AssetIndex (discovery of pets/stickers/frames without bundling them).
    # Copy it to the app as assets/config/remote_index.json after every change.
    index = sorted(
        "assets/" + item["image_url"][len(RAW_BASE):] for body in files.values() for item in body["items"]
    )
    # Category titles/order per kind, so the app can show NEW categories without an app update.
    titles = {
        sec["kind"]: [{"id": c["id"], "title": c["title"]} for c in sec.get("categories", []) if not c.get("retired")]
        for sec in manifest["sections"]
        if "categories" in sec
    }
    (CATALOG / "app_index.json").write_text(
        json.dumps({
            "catalog_version": manifest["catalog_version"], "categories": titles, "files": index,
            "trending": TRENDING,
            "image_rev": IMAGE_REV.get("rev", 0), "image_rev_dirs": IMAGE_REV.get("dirs", []),
            "item_order": {
                f'assets/images/{category}/': [f'assets/images/{category}/{name}' for name in names]
                for category, names in ITEM_ORDER.items()
            },
        }) + "\n"
    )
    print("wrote catalog/manifest.json + app_index.json +", len(files), "files")
    return 0


if __name__ == "__main__":
    sys.exit(main())
