"""Pack the cabin pixel animations without altering source pixels or alpha."""

from pathlib import Path
from PIL import Image, ImageSequence

ROOT = Path(__file__).resolve().parents[1]


def pack_animation(source, destination):
    # Fifteen columns keep both dimensions below an 8192-pixel texture limit.
    sheet = Image.new("RGBA", (448 * 15, 832 * 8))
    with Image.open(source) as animation:
        if animation.size != (448, 832) or animation.n_frames != 120:
            raise SystemExit(f"Expected 120 frames at 448x832 in {source}")
        for index, frame in enumerate(ImageSequence.Iterator(animation)):
            if frame.info.get("duration") != 50:
                raise SystemExit("Expected a 50 ms duration for every frame")
            sheet.paste(frame.convert("RGBA"), (index % 15 * 448, index // 15 * 832))
    sheet.save(destination, optimize=True)
    print(f"Packed 120 frames at 20 FPS: {destination.name}")


if __name__ == "__main__":
    pack_animation(ROOT / "resources/art/jekic/Jekic.gif", ROOT / "source/player/jekic_cabin_rear.png")
    pack_animation(ROOT / "resources/art/keith/Keith.gif", ROOT / "source/thing/keith/keith_repair.png")
