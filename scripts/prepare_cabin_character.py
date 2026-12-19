"""Extract the supplied rear-view pose without baking the cabin into the sprite."""

from pathlib import Path
import cv2
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
JEKIC_OUTLINE = [
    (465, 275), (470, 293), (488, 301), (493, 294), (490, 283),
    (504, 283), (518, 290), (526, 300), (539, 306), (548, 323),
    (546, 339), (550, 347), (541, 371), (532, 379), (530, 393),
    (548, 392), (546, 413), (576, 425), (585, 445), (598, 500),
    (596, 541), (590, 557), (577, 580), (557, 603), (544, 627),
    (543, 665), (551, 697), (555, 744), (569, 782), (581, 823),
    (582, 873), (586, 919), (587, 945), (594, 953), (593, 966),
    (586, 975), (572, 977), (548, 970), (531, 958), (523, 947),
    (526, 934), (545, 929), (543, 902), (530, 869), (515, 834),
    (509, 803), (503, 779), (491, 754), (482, 720), (480, 683),
    (475, 699), (477, 743), (476, 788), (476, 830), (473, 875),
    (476, 924), (478, 953), (490, 965), (498, 973), (497, 987),
    (486, 997), (470, 1000), (442, 995), (417, 986), (406, 976),
    (404, 963), (412, 956), (428, 958), (446, 950), (449, 933),
    (447, 909), (444, 885), (449, 856), (445, 828), (439, 784),
    (435, 743), (432, 707), (430, 672), (425, 652), (427, 622),
    (424, 599), (426, 574), (430, 550), (417, 540), (418, 519),
    (422, 495), (424, 465), (431, 445), (447, 431), (467, 423),
    (460, 406), (481, 400), (480, 388), (466, 374), (460, 356),
    (452, 361), (446, 350), (446, 340), (454, 336), (444, 330),
    (438, 334), (441, 322), (449, 307), (449, 294), (457, 302), (462, 294),
]


def extract_pose(source_path, output_path, outline, crop, holes=(), opaque_regions=()):
    source = Image.open(source_path).convert("RGBA")
    mask = Image.new("L", source.size)
    draw = ImageDraw.Draw(mask)
    draw.polygon(outline, fill=255)
    for hole in holes:
        draw.polygon(hole, fill=0)
    pose = source.crop(crop)
    pixels = np.array(pose.convert("RGB"))
    outline_mask = np.array(mask.crop(crop))
    # Refine the traced outline against the blue wall while preserving source RGB.
    selection = np.full(outline_mask.shape, cv2.GC_BGD, dtype=np.uint8)
    expanded = cv2.dilate(outline_mask, np.ones((31, 31), np.uint8))
    selection[expanded > 0] = cv2.GC_PR_BGD
    selection[outline_mask > 0] = cv2.GC_PR_FGD
    red, green, blue = pixels.astype(float).transpose(2, 0, 1)
    clothing = ((red < 65) & (green < 65) & (blue < 75)) | ((red > green * 1.35) & (red > blue * 1.1))
    interior = cv2.erode(outline_mask, np.ones((5, 5), np.uint8)) > 0
    selection[interior & clothing] = cv2.GC_FGD
    cv2.setRNGSeed(0)
    cv2.grabCut(pixels, selection, None, np.zeros((1, 65)), np.zeros((1, 65)), 5, cv2.GC_INIT_WITH_MASK)
    alpha = np.where((selection == cv2.GC_FGD) | (selection == cv2.GC_PR_FGD), 255, 0).astype(np.uint8)
    alpha_image = Image.fromarray(alpha)
    alpha_draw = ImageDraw.Draw(alpha_image)
    for region in opaque_regions:
        alpha_draw.polygon([(x - crop[0], y - crop[1]) for x, y in region], fill=255)
    pose.putalpha(alpha_image)
    pose.save(output_path, optimize=True)


if __name__ == "__main__":
    extract_pose(ROOT / "resources/art/jekic/rear_cabin_reference.jpeg",
                 ROOT / "source/player/jekic_cabin_rear.png", JEKIC_OUTLINE,
                 (400, 270, 605, 1002), [[(558, 541), (563, 553), (547, 580), (550, 559)]])
