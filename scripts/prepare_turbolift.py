"""Create panel masks for sliding doors, preserving the supplied room artwork."""

from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "source/levels"


def make_mask(filename, points):
    image = Image.new("L", (1448, 1086))
    ImageDraw.Draw(image).polygon(points, fill=255)
    image.save(OUTPUT / filename)


make_mask("lift_station_door_mask.png", [
    (661, 233), (671, 227), (780, 227), (792, 237), (792, 422), (661, 422),
])
make_mask("turbolift_door_mask.png", [
    (138, 333), (185, 278), (395, 230), (570, 189), (599, 201),
    (609, 222), (600, 748), (418, 813), (230, 875),
])
