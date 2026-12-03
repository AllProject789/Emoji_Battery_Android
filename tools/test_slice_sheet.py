"""Regression checks for sprite transparency and full-bleed background exports."""
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from PIL import Image, ImageDraw
from slice_sheet import fit_canvas, key_green


class SliceSheetTest(unittest.TestCase):
    def test_green_art_inside_outline_survives_keying(self):
        sheet = Image.new('RGBA', (20, 20), (0, 255, 0, 255))
        draw = ImageDraw.Draw(sheet)
        draw.rectangle((4, 4, 15, 15), fill=(20, 20, 20, 255))
        draw.rectangle((5, 5, 14, 14), fill=(70, 200, 30, 255))
        result = key_green(sheet)
        self.assertEqual(result.getpixel((0, 0))[3], 0)
        self.assertEqual(result.getpixel((8, 8)), (70, 200, 30, 255))

    def test_canvas_keeps_soft_edge_alpha(self):
        image = Image.new('RGBA', (2, 2), (90, 100, 120, 128))
        result = fit_canvas(image, (4, 4))
        self.assertEqual(result.getpixel((1, 1)), (90, 100, 120, 128))
        self.assertEqual(result.getpixel((0, 0))[3], 0)

    def test_background_export_has_no_transparent_gutters(self):
        with tempfile.TemporaryDirectory() as temp:
            directory = Path(temp)
            source = directory / 'sheet.png'
            Image.new('RGB', (60, 40), 'skyblue').save(source)
            subprocess.run([sys.executable, str(Path(__file__).with_name('slice_sheet.py')),
                            str(source), '1', '1', str(directory / 'out'), 'bg_',
                            '--no-trim', '--size', '108x14'], check=True, capture_output=True)
            with Image.open(directory / 'out/bg_01.png') as result:
                self.assertEqual(result.size, (108, 14))
                self.assertEqual(result.getchannel('A').getextrema(), (255, 255))


if __name__ == '__main__':
    unittest.main()
