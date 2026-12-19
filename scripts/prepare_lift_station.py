"""Separate the lift-station wall details from the supplied flattened artwork."""

from pathlib import Path
from PIL import Image


ROOT = Path(__file__).resolve().parents[1] / "source/levels"
source = Image.open(ROOT / "LiftStation_DoorOpen.png").convert("RGBA")
base = source.copy()
# Wall lettering on both decks, plus the oval return portal.
letters = [
    (50, 302, 76, 336), (101, 300, 137, 333),
    (846, 303, 870, 336), (894, 299, 930, 333), (958, 302, 985, 336),
    (1250, 300, 1285, 335), (1360, 302, 1388, 337),
    (36, 755, 62, 790), (100, 751, 137, 787), (181, 755, 208, 790),
    (246, 751, 282, 787), (338, 755, 365, 790), (424, 752, 451, 789),
    (497, 750, 534, 787), (574, 755, 601, 790),
    (844, 755, 872, 790), (900, 750, 937, 787), (1352, 755, 1379, 790),
]
portal = (1015, 155, 1218, 431)
wall_button = (1210, 205, 1250, 245)


def erase_wall_detail(box, wall):
    left, top, right, bottom = box
    for y in range(top, bottom):
        # Sample undisturbed wall (or the floor trim beside the portal) per row.
        a = wall.getpixel((left - 8, y))
        b = wall.getpixel((1250 if box == portal else right + 8, y))
        for x in range(left, right):
            if box == portal and x >= 1210 and 205 <= y < 245:
                continue
            t = (x - left) / (right - left)
            base.putpixel((x, y), tuple(round(a[c] * (1 - t) + b[c] * t) for c in range(4)))


for box in [*letters, portal]:
    erase_wall_detail(box, source)
revealed = base.copy()
for box in letters:
    revealed.paste(source.crop(box), box[:2])
# Raise the portal by 16 source pixels (about three logical game pixels).
left, top, right, bottom = portal
for y in range(top, bottom):
    for x in range(left, right):
        color = source.getpixel((x, y))
        if x >= 1210 and 205 <= y < 245:
            continue
        # The original floor trim begins here; it must stay on the floor,
        # rather than moving upward with the oval frame.
        if color[0] < 195 and y < 419:
            revealed.putpixel((x, y - 16), color)
# The revealed artwork keeps the button in place. Sample the wall with the portal removed.
erase_wall_detail(wall_button, base)
base.save(ROOT / "lift_station_unrevealed.png", optimize=True)
revealed.save(ROOT / "lift_station_revealed.png", optimize=True)
