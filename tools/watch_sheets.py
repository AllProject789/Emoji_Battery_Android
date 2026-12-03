#!/usr/bin/env python3
"""Watch tools/sheets/ and auto-slice sprite sheets dropped there from the ChatGPT app.

Run (from repo root):  tools/.venv/bin/python tools/watch_sheets.py
One-shot (no loop):    tools/.venv/bin/python tools/watch_sheets.py --once

File name decides where the slices go (see docs/codex/CHATGPT_APP.md):
  batteries_<category>.png  3x4 -> assets/images/batteries/<category>/b_01..12.png (512x256)
  emojis_<category>.png     3x4 -> assets/images/emojis/<category>/e_01..12.png    (256x256)
  troll.png                 3x4 -> assets/images/troll/t_01..12.png                (512x256)
  animations.png            2x3 -> assets/images/animations/a_01..06.png           (256x256)
  stickers_<category>.png   3x4 -> assets/images/stickers/<category>/s_01..12.png  (256x256)
  notch.png                 2x4 -> assets/images/notch/n_01..08.png                (256x256)
  backgrounds.png           6x2 -> assets/images/backgrounds/bg_01..12.png         (1080x140, full bleed)
Processed sheets move to tools/sheets/done/.
"""
import os
import re
import shutil
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHEETS = os.path.join(ROOT, "tools", "sheets")
DONE = os.path.join(SHEETS, "done")
SLICE = os.path.join(ROOT, "tools", "slice_sheet.py")
CATEGORIES = {
    "trending", "cute", "animal", "halloween", "football", "kpop", "food",
    "fruit", "love", "nature", "bunnies", "ocean", "sweets", "space", "dino", "christmas", "gta6", "ninja",
}
STICKER_CATEGORIES = {"chibi", "love", "festival", "sports", "pets", "gta6"}


def plan(name: str):
    stem = os.path.splitext(name)[0].lower()
    m = re.fullmatch(r"(batteries|emojis)_([a-z0-9]+)", stem)
    if m and m.group(2) in CATEGORIES:
        kind, cat = m.groups()
        if kind == "batteries":
            return (3, 4, f"assets/images/batteries/{cat}", "b_", ["--key-green", "--size", "512x256"])
        return (3, 4, f"assets/images/emojis/{cat}", "e_", ["--key-green", "--size", "256x256"])
    m = re.fullmatch(r"stickers_([a-z0-9]+)", stem)
    if m and m.group(1) in STICKER_CATEGORIES:
        return (3, 4, f"assets/images/stickers/{m.group(1)}", "s_", ["--key-green", "--size", "256x256"])
    return {
        "troll": (3, 4, "assets/images/troll", "t_", ["--key-green", "--size", "512x256"]),
        "animations": (2, 3, "assets/images/animations", "a_", ["--key-green", "--size", "256x256"]),
        "notch": (2, 4, "assets/images/notch", "n_", ["--key-green", "--size", "256x256"]),
        "backgrounds": (6, 2, "assets/images/backgrounds", "bg_", ["--no-trim", "--size", "1080x140"]),
        # More wallpaper variants: backgrounds2 -> bg_13..24, backgrounds3 -> bg_25..36 (then register in mock_catalog).
        "backgrounds2": (6, 2, "assets/images/backgrounds", "bg_", ["--no-trim", "--size", "1080x140", "--start", "13"]),
        "backgrounds3": (6, 2, "assets/images/backgrounds", "bg_", ["--no-trim", "--size", "1080x140", "--start", "25"]),
    }.get(stem)


def process_once() -> int:
    os.makedirs(DONE, exist_ok=True)
    n = 0
    for name in sorted(os.listdir(SHEETS)):
        path = os.path.join(SHEETS, name)
        if not os.path.isfile(path) or not name.lower().endswith((".png", ".jpg", ".jpeg", ".webp")):
            continue
        p = plan(name)
        if p is None:
            print(f"[skip] {name}: unknown name (see docs/codex/CHATGPT_APP.md)", flush=True)
            continue
        # Wait until the file stops growing (still downloading/copying).
        size = -1
        while size != os.path.getsize(path):
            size = os.path.getsize(path)
            time.sleep(1)
        rows, cols, out, prefix, extra = p
        cmd = [sys.executable, SLICE, path, str(rows), str(cols), os.path.join(ROOT, out), prefix, *extra]
        print(f"[slice] {name} -> {out}", flush=True)
        r = subprocess.run(cmd, capture_output=True, text=True)
        if r.returncode != 0:
            print(f"[error] {name}: {r.stderr.strip()}", flush=True)
            continue
        shutil.move(path, os.path.join(DONE, name))
        n += 1
    return n


def main() -> None:
    os.makedirs(SHEETS, exist_ok=True)
    if "--once" in sys.argv:
        process_once()
        return
    print(f"[watch] {SHEETS}", flush=True)
    while True:
        process_once()
        time.sleep(5)


if __name__ == "__main__":
    main()
