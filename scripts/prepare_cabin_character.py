"""Prepare Jekic's cabin animation; retain the extraction helper for source artwork."""

from pathlib import Path
import cv2
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]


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
    from prepare_pixel_animations import pack_animation
    pack_animation(ROOT / "resources/art/jekic/Jekic.gif", ROOT / "source/player/jekic_cabin_rear.png")
