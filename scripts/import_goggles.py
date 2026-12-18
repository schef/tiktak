"""Convert the table and glasses GIFs to native pixel-art sprite sheets (Pillow)."""

from pathlib import Path

from PIL import Image, ImageChops


SOURCE = Path("resources/art/goggles")
OUTPUT = Path("source/thing/sphere_table")


def native_frames(filename):
    frames = []
    durations = []
    with Image.open(SOURCE / filename) as animation:
        for index in range(animation.n_frames):
            animation.seek(index)
            original = animation.convert("RGBA")
            frame = original.resize(
                (original.width // 10, original.height // 10), Image.Resampling.NEAREST
            )
            enlarged = frame.resize(original.size, Image.Resampling.NEAREST)
            if ImageChops.difference(original, enlarged).getbbox(alpha_only=False) is not None:
                raise ValueError(f"{filename} frame {index} is not a lossless 10x enlargement")
            frames.append(frame)
            durations.append(animation.info["duration"])
    return frames, durations


def save_sheet(frames, filename):
    width, height = frames[0].size
    sheet = Image.new("RGBA", (width * len(frames), height))
    for index, frame in enumerate(frames):
        sheet.paste(frame, (index * width, 0))
    sheet.save(OUTPUT / filename, optimize=True)


def empty_table(frame, glasses):
    # Locate the exact glasses pixels in each floating-table frame.
    mask = [(x, y) for y in range(glasses.height) for x in range(glasses.width)
            if glasses.getpixel((x, y))[3]]
    positions = [
        (x, y) for y in range(7, 13) for x in range(4, 12)
        if all(frame.getpixel((x + dx, y + dy)) == glasses.getpixel((dx, dy))
               for dx, dy in mask)
    ]
    if len(positions) != 1:
        raise ValueError("Could not uniquely locate the glasses on the table")
    offset_x, offset_y = positions[0]
    covered = {(offset_x + x, offset_y + y) for x, y in mask}
    empty = frame.copy()
    # Recover the few covered table pixels from the nearest uncovered pixel
    # on the same row. The row above the tabletop becomes transparent.
    for x, y in covered:
        candidates = [column for column in range(frame.width)
                      if (column, y) not in covered and frame.getpixel((column, y))[3]]
        color = (0, 0, 0, 0)
        if candidates:
            nearest = min(candidates, key=lambda column: abs(column - x))
            color = frame.getpixel((nearest, y))
        empty.putpixel((x, y), color)
    return empty


def main():
    tables, table_durations = native_frames("Stol_googles.gif")
    glasses, glasses_durations = native_frames("googles_materijalizacija_v4.gif")
    if len(tables) != 7 or len(glasses) != 7:
        raise ValueError("Update the scene's animation tracks for the new frame counts")
    save_sheet(tables, "table_glasses.png")
    save_sheet(glasses, "glasses_materializing.png")
    save_sheet([empty_table(frame, glasses[-1]) for frame in tables], "table_empty.png")
    print("Table frame durations (ms):", table_durations)
    print("Glasses frame durations (ms):", glasses_durations)


if __name__ == "__main__":
    main()
