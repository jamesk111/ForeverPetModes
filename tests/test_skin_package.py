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
                 "Bears": (128, 256), "Gear": (32, 32), "Switch": (64, 64), "Face": (128, 32), "Symbols": (256, 128)}
        with tempfile.TemporaryDirectory() as folder, ZipFile(package(version, Path(folder))) as archive:
            for name, expected in sizes.items():
                with self.subTest(name=name):
                    data = archive.read(f"ForeverPetModes/Media/{name}.tga")
                    self.assertEqual(struct.unpack_from("<HH", data, 12), expected)
                    self.assertEqual(data[2], 2)  # Uncompressed true-color image
                    self.assertEqual(data[16], 32)
                    self.assertEqual(data[17] & 15, 8)
