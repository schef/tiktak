"""Prepare full-detail Jekic sprite sheets for high-resolution canvas rendering."""

from pathlib import Path
from shutil import copyfile
from PIL import Image


SOURCE = Path("resources/art/jekic")
OUTPUT = Path("source/player")
FRAME_SIZE = (80, 128)
IDLE_OFFSET = (24, 9)
# Keep every source pixel. Godot scales the visuals to 70 logical pixels high
# while Canvas Items mode renders them at the window's actual resolution.
OUTPUT_FRAME_SIZE = FRAME_SIZE


def soften_dark_fringe(frame):
    # Keep the complete silhouette, face, hair, black clothes, and shoe outlines.
    # Below the head, soften near-black boundary pixels beside skin or red fabric
    # into a darker shade of that neighboring color instead of deleting pixels.
    cleaned = frame.copy()
    softened = 0
    for y in range(36, frame.height - 1):
        for x in range(1, frame.width - 1):
            pixel = frame.getpixel((x, y))
            if pixel[3] < 128 or max(pixel[:3]) > 30:
                continue
            neighbors = [
                frame.getpixel((x + dx, y + dy))
                for dy in (-1, 0, 1)
                for dx in (-1, 0, 1)
                if dx or dy
            ]
            if all(neighbor[3] for neighbor in neighbors):
                continue
            colored_neighbors = [
                neighbor for neighbor in neighbors
                if neighbor[3] >= 128
                and max(neighbor[:3]) > 60
                and max(neighbor[:3]) - min(neighbor[:3]) > 35
            ]
            if colored_neighbors:
                outline_color = tuple(
                    round(sum(neighbor[channel] for neighbor in colored_neighbors)
                          / len(colored_neighbors) * 0.7)
                    for channel in range(3)
                )
                cleaned.putpixel((x, y), outline_color + (pixel[3],))
                softened += 1
    return cleaned, softened


def make_sheet(frames, columns):
    width, height = OUTPUT_FRAME_SIZE
    rows = (len(frames) + columns - 1) // columns
    sheet = Image.new("RGBA", (width * columns, height * rows))
    softened_pixels = 0
    for index, frame in enumerate(frames):
        cleaned, softened = soften_dark_fringe(frame)
        softened_pixels += softened
        sheet.paste(cleaned, (index % columns * width, index // columns * height))
    return sheet, softened_pixels


def main():
    # Both animations share their original canvas and ground line.
    idle_frames = []
    for index in range(3):
        with Image.open(SOURCE / f"jekic_{index + 1:02d}.png") as image:
            if image.size != (31, 114):
                raise ValueError("Update the idle alignment for the new sprite dimensions")
            frame = Image.new("RGBA", FRAME_SIZE)
            frame.paste(image.convert("RGBA"), IDLE_OFFSET)
            idle_frames.append(frame)

    walk_source = SOURCE / "walk-clean-sheet.png"
    with Image.open(walk_source) as image:
        if image.size != (400, 512):
            raise ValueError("Expected a 5x4 walk sheet with 80x128 cells")

    idle_sheet, idle_softened = make_sheet(idle_frames, 3)
    idle_sheet.save(OUTPUT / "jekic_idle.png", optimize=True)
    # The artist has fixed this sheet's outline; preserve that edit byte-for-byte.
    copyfile(walk_source, OUTPUT / "jekic_walk.png")
    make_glasses_sheets()
    print(f"Prepared 3 idle frames and 20 walk frames at full source detail: {OUTPUT_FRAME_SIZE}.")
    print(f"Softened {idle_softened} idle edge pixels; copied the edited walk sheet without processing.")


def make_glasses_sheets():
    # Top-left of the frame at the eyes, measured in each original 80x128 cell.
    idle_eyes = [(30, 21)] * 3
    walk_eyes = [
        (32, 21), (33, 22), (33, 23), (33, 23), (33, 22),
        (33, 21), (33, 20), (32, 19), (32, 19), (32, 20),
        (32, 21), (31, 22), (31, 23), (31, 23), (31, 22),
        (31, 21), (31, 20), (32, 19), (32, 19), (32, 20),
    ]
    colors = {"#": (46, 22, 65, 255), "p": (185, 92, 221, 255),
              "h": (241, 191, 255, 255)}
    glasses = ["#####.#####..", "#hpp###hpp###", "#ppp#.#ppp#..",
               ".###...###..."]
    for name, eyes, columns, rows in [("idle", idle_eyes, 3, 1), ("walk", walk_eyes, 5, 4)]:
        sheet = Image.new("RGBA", (80 * columns, 128 * rows))
        for index, (eye_x, eye_y) in enumerate(eyes):
            for y, row in enumerate(glasses):
                for x, color in enumerate(row):
                    if color in colors:
                        sheet.putpixel((index % columns * 80 + eye_x + x,
                                        index // columns * 128 + eye_y + y), colors[color])
        sheet.save(OUTPUT / f"jekic_glasses_{name}.png", optimize=True)


if __name__ == "__main__":
    main()
