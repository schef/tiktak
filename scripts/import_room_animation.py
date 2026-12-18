"""Convert the supplied room GIF to a native-resolution sprite sheet.

Requires Pillow. Run from the repository root after changing the source GIF.
The printed timings are used by room_first_door.tscn.
"""

from pathlib import Path

from PIL import Image, ImageChops, ImageDraw


SOURCE = Path("resources/art/room_first/room_first_remaster-Recovered.gif")
OUTPUT = Path("source/levels/room_first_opening.png")
FRAME_SIZE = (320, 200)
COLUMNS = 8


def main():
    with Image.open(SOURCE) as animation:
        if animation.size != (3200, 2000) or animation.n_frames != 56:
            raise ValueError("Update the scene's frame grid and timings for this new GIF")
        sheet = Image.new("RGB", (COLUMNS * 320, 7 * 200))
        elapsed_ms = 0
        times = []
        for index in range(animation.n_frames):
            animation.seek(index)
            original = animation.convert("RGB")
            frame = original.resize(FRAME_SIZE, Image.Resampling.NEAREST)
            enlarged = frame.resize(original.size, Image.Resampling.NEAREST)
            if ImageChops.difference(original, enlarged).getbbox() is not None:
                raise ValueError(f"Frame {index} is not losslessly reducible to 320x200")

            if index == 0:
                # The left control is an interactive sprite revealed by the glasses.
                button = frame.crop((44, 95, 52, 101)).convert("RGBA")
                wall = frame.getpixel((43, 97))
                for y in range(button.height):
                    for x in range(button.width):
                        if button.getpixel((x, y))[:3] == wall:
                            button.putpixel((x, y), (0, 0, 0, 0))
                button.save("source/levels/room_left_button.png")

            # The left button occupies x=44..51, y=95..100, on a flat wall.
            # Sample that frame's adjacent wall so the patch follows its palette.
            wall_color = frame.getpixel((43, 97))
            ImageDraw.Draw(frame).rectangle((43, 94, 52, 101), fill=wall_color)
            if index == 0:
                unrevealed = frame.copy()
                right_button = frame.crop((267, 94, 277, 102))
                wall = frame.getpixel((100, 80))
                painter = ImageDraw.Draw(unrevealed)
                painter.rectangle((0, 90, 319, 105), fill=wall)
                painter.rectangle((131, 57, 189, 129), fill=wall)
                unrevealed.paste(right_button, (267, 94))
                unrevealed.save("source/levels/room_first_unrevealed.png")
            sheet.paste(frame, (index % COLUMNS * 320, index // COLUMNS * 200))
            times.append(elapsed_ms / 1000)
            elapsed_ms += animation.info["duration"]

        sheet.save(OUTPUT, optimize=True)
        print("Frame times:", ", ".join(str(time) for time in times))
        print("Total duration:", elapsed_ms / 1000)
        print("Wrote", OUTPUT)


if __name__ == "__main__":
    main()
