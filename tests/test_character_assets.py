import unittest

from PIL import Image, ImageDraw

from scripts.import_character import OUTPUT, OUTPUT_FRAME_SIZE, SOURCE, make_sheet, soften_dark_fringe


class CharacterAssetTests(unittest.TestCase):
    def test_preserves_dark_silhouettes(self):
        frame = Image.new("RGBA", (7, 44))
        ImageDraw.Draw(frame).rectangle((1, 37, 5, 41), fill=(2, 2, 6, 255))
        original = frame.tobytes()
        cleaned, softened = soften_dark_fringe(frame)
        self.assertEqual(softened, 0)
        self.assertEqual(cleaned.tobytes(), original)
        self.assertEqual(frame.tobytes(), original)

    def test_softens_fringe_without_deleting_pixels(self):
        frame = Image.new("RGBA", (7, 44))
        draw = ImageDraw.Draw(frame)
        draw.rectangle((1, 37, 5, 41), fill=(2, 2, 6, 255))
        draw.rectangle((2, 38, 4, 40), fill=(180, 60, 70, 255))
        original = frame.tobytes()
        cleaned, softened = soften_dark_fringe(frame)
        self.assertEqual(softened, 16)
        self.assertEqual(cleaned.getpixel((1, 39)), (126, 42, 49, 255))
        self.assertEqual(cleaned.getpixel((3, 39)), (180, 60, 70, 255))
        self.assertEqual(cleaned.getchannel("A").tobytes(), frame.getchannel("A").tobytes())
        self.assertEqual(frame.tobytes(), original)

    def test_preserves_head_detail(self):
        frame = Image.new("RGBA", (7, 44))
        draw = ImageDraw.Draw(frame)
        draw.rectangle((1, 1, 5, 5), fill=(2, 2, 6, 255))
        draw.rectangle((2, 2, 4, 4), fill=(180, 60, 70, 255))
        cleaned, softened = soften_dark_fringe(frame)
        self.assertEqual(softened, 0)
        self.assertEqual(cleaned.tobytes(), frame.tobytes())

    def test_preparation_does_not_resample_details(self):
        frame = Image.new("RGBA", (80, 128))
        frame.putpixel((25, 9), (255, 255, 255, 255))
        frame.putpixel((26, 9), (100, 150, 200, 128))
        sheet, softened = make_sheet([frame], 1)
        self.assertEqual(softened, 0)
        self.assertEqual(sheet.size, (80, 128))
        self.assertEqual(sheet.tobytes(), frame.tobytes())

    def test_runtime_sheet_dimensions(self):
        self.assertEqual(OUTPUT_FRAME_SIZE, (80, 128))
        with Image.open(OUTPUT / "jekic_idle.png") as idle:
            self.assertEqual(idle.size, (240, 128))
            for index in range(3):
                frame = idle.crop((index * 80, 0, (index + 1) * 80, 128))
                bounds = frame.getbbox()
                self.assertEqual(bounds[3] - bounds[1], 114)
                self.assertEqual(bounds[3], 123)
        with Image.open(OUTPUT / "jekic_walk.png") as walk:
            self.assertEqual(walk.size, (400, 512))
            self.assertLessEqual({value for _, value in walk.getchannel("A").getcolors()}, {0, 255})

    def test_artist_walk_edits_are_used_without_processing(self):
        self.assertEqual(
            (OUTPUT / "jekic_walk.png").read_bytes(),
            (SOURCE / "walk-clean-sheet.png").read_bytes(),
        )


if __name__ == "__main__":
    unittest.main()
