"""Extract the suspended pose directly from the intro animation."""

from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
with Image.open(ROOT / "resources/art/intro/Jekic_Abduction_Nightmare.gif") as intro:
    intro.seek(96)
    pose = intro.convert("RGBA")
outline = [
    (143, 222), (153, 218), (165, 214), (170, 205), (183, 204),
    (193, 209), (200, 201), (212, 197), (220, 185), (242, 187),
    (262, 195), (283, 200), (296, 200), (322, 209), (348, 217),
    (364, 234), (381, 257), (398, 260), (414, 263), (416, 270),
    (405, 276), (398, 282), (408, 287), (407, 297), (397, 302),
    (379, 298), (363, 287), (350, 276), (337, 258), (308, 253),
    (290, 250), (275, 242), (253, 231), (242, 228), (239, 238),
    (249, 252), (258, 266), (267, 280), (263, 286), (264, 296),
    (256, 303), (248, 291), (238, 281), (229, 269), (223, 260),
    (223, 271), (233, 292), (241, 303), (240, 313), (231, 319),
    (223, 310), (222, 298), (213, 283), (207, 268), (202, 256),
    (199, 246), (193, 246), (184, 253), (178, 259), (163, 258),
    (153, 250), (145, 237),
]
mask = Image.new("L", pose.size)
ImageDraw.Draw(mask).polygon(outline, fill=255)
pose.putalpha(mask)
pose.crop((140, 180, 420, 322)).save(ROOT / "source/player/jekic_arrival.png", optimize=True)
