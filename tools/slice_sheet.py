#!/usr/bin/env python3
"""Slice a sprite sheet into equal cells, trim, and save transparent PNGs.

Usage:
  python3 tools/slice_sheet.py SHEET ROWS COLS OUT_DIR PREFIX [--key-green] [--no-trim] [--size WxH]

Example:
  python3 tools/slice_sheet.py tools/sheets/trending.png 3 4 assets/images/batteries/trending b_ --key-green
  -> assets/images/batteries/trending/b_01.png ... b_12.png  (row-major order)

--key-green  makes a flat green (#00FF00-ish) background transparent.
--size WxH   pads/fits each output onto a fixed transparent canvas (e.g. 512x256).
Requires Pillow:  pip install pillow
"""
import argparse
import os

from PIL import Image, ImageDraw, ImageOps


def key_green(img: Image.Image) -> Image.Image:
    img = img.convert("RGBA")
    # Only remove green connected to the sheet background. The old global
    # threshold erased charge segments and desaturated green characters.
    pixels = list(img.getdata())
    mask = Image.new("L", img.size)
    mask.putdata([255 if g > 150 and r < 120 and b < 120 else 0
                  for r, g, b, a in pixels])
    # Each sheet has uninterrupted green padding around its outer edges.
    for seed in [(0, 0), (img.width - 1, 0), (0, img.height - 1),
                 (img.width - 1, img.height - 1)]:
        if mask.getpixel(seed) == 255:
            ImageDraw.floodfill(mask, seed, 128)
    img.putdata([(0, 0, 0, 0) if background == 128 or
                 (g > 220 and r < 30 and b < 30) else (r, g, b, a)
                 for (r, g, b, a), background in zip(pixels, mask.getdata())])
    return img


def fit_canvas(img: Image.Image, size: tuple[int, int]) -> Image.Image:
    cw, ch = size
    img.thumbnail((cw, ch), Image.LANCZOS)
    canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    canvas.alpha_composite(img, ((cw - img.width) // 2, (ch - img.height) // 2))
    return canvas


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("sheet")
    ap.add_argument("rows", type=int)
    ap.add_argument("cols", type=int)
    ap.add_argument("out_dir")
    ap.add_argument("prefix")
    ap.add_argument("--key-green", action="store_true")
    ap.add_argument("--no-trim", action="store_true")
    ap.add_argument("--start", type=int, default=1, help="number of the first slice (default 1)")
    ap.add_argument("--size", default=None, help="WxH canvas, e.g. 512x256")
    a = ap.parse_args()

    sheet = Image.open(a.sheet).convert("RGBA")
    if a.key_green:
        sheet = key_green(sheet)
    os.makedirs(a.out_dir, exist_ok=True)
    size = tuple(int(v) for v in a.size.lower().split("x")) if a.size else None

    n = a.start - 1
    for r in range(a.rows):
        for c in range(a.cols):
            n += 1
            # Proportional boundaries retain remainder pixels on non-divisible sheets.
            cell = sheet.crop((round(c * sheet.width / a.cols), round(r * sheet.height / a.rows),
                               round((c + 1) * sheet.width / a.cols), round((r + 1) * sheet.height / a.rows)))
            if not a.no_trim:
                bbox = cell.getbbox()
                if bbox:
                    cell = cell.crop(bbox)
            if size:
                # Full-bleed backgrounds must fill the target, without transparent gutters.
                cell = ImageOps.fit(cell, size, method=Image.Resampling.LANCZOS) if a.no_trim else fit_canvas(cell, size)
            path = os.path.join(a.out_dir, f"{a.prefix}{n:02d}.png")
            cell.save(path)
            print("saved", path, cell.size)


if __name__ == "__main__":
    main()
