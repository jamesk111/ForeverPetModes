import struct
import tempfile
import unittest
from pathlib import Path
from zipfile import ZipFile

from tools.package import SOURCE, package


class SkinPackageTests(unittest.TestCase):
    def test_archive_preserves_wow_texture_paths_and_rgba_format(self):
        toc = (SOURCE / "ForeverPetModes.toc").read_text()
        version = next(line.split()[-1] for line in toc.splitlines() if line.startswith("## Version:"))
        sizes = {"Panel": (256, 128), "Crest": (256, 64), "Edge": (128, 32),
                 "Bears": (128, 256), "Mantle": (512, 512), "Medallion": (128, 128), "Laurel": (256, 32),
                 "Readiness": (256, 128), "Gear": (32, 32), "Switch": (64, 64), "Face": (128, 32), "Symbols": (256, 128)}
        with tempfile.TemporaryDirectory() as folder, ZipFile(package(version, Path(folder))) as archive:
            for name, expected in sizes.items():
                with self.subTest(name=name):
                    data = archive.read(f"ForeverPetModes/Media/{name}.tga")
                    self.assertEqual(struct.unpack_from("<HH", data, 12), expected)
                    self.assertEqual(data[2], 2)  # Uncompressed true-color image
                    self.assertEqual(data[16], 32)
                    self.assertEqual(data[17] & 15, 8)

    def test_readiness_sprite_has_an_amber_rim_clear_paw_and_distinct_mark(self):
        raw = (SOURCE / "Media" / "Readiness.tga").read_bytes()

        def rgba(x, y):
            row = y if raw[17] & 32 else 127 - y
            b, g, r, a = struct.unpack_from("4B", raw, 18 + (row * 256 + x) * 4)
            return r, g, b, a

        for dx, dy in ((1, 0), (0, 1), (-1, 0), (0, -1)):
            def sample(radius):
                return rgba(64 + dx * radius, 64 + dy * radius)

            self.assertEqual(sample(24)[3], 0)
            red, green, blue, alpha = sample(40)
            self.assertGreater(min(red, green, alpha), 220)
            self.assertLess(blue, 150)
            red, green, blue, alpha = sample(46)
            self.assertGreater(red, 240)
            self.assertTrue(75 < green < 150 and blue < 10 and alpha > 140)
            self.assertTrue(alpha > sample(51)[3] > sample(57)[3] > sample(63)[3] == 0)

        # Dark stem and dot with a bright amber gap, independent of the UI font.
        self.assertLess(rgba(192, 52)[0], 50)
        self.assertGreater(rgba(192, 76)[0], 230)
        self.assertLess(rgba(192, 90)[0], 50)
        self.assertEqual(rgba(128, 64)[3], 0)

    def test_mantle_isolates_the_seal_banner_and_bear_at_small_scales(self):
        raw = (SOURCE / "Media" / "Mantle.tga").read_bytes()
        width, height = struct.unpack_from("<HH", raw, 12)
        self.assertEqual((width, height), (512, 512))
        alpha = raw[21:18 + width * height * 4:4]
        self.assertEqual(len(alpha), width * height)
        rows = [alpha[i:i + width] for i in range(0, len(alpha), width)]
        if not raw[17] & 32:
            rows.reverse()
        for row in rows:
            self.assertFalse(any(row[:4] + row[252:260] + row[-4:]))
        for left, top, bottom in ((4, 0, 200), (4, 200, 512), (260, 0, 512)):
            with self.subTest(left=left, top=top):
                pixels = b"".join(row[left:left + 248] for row in rows[top:bottom])
                # Check coverage across each piece even for softly shaded artwork.
                self.assertGreater(sum(value >= 240 for value in pixels), len(pixels) // 10)
                self.assertGreater(pixels.count(0), len(pixels) // 10)
