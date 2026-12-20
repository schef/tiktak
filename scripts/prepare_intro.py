"""Convert the supplied intro GIF to Godot's streaming video format."""

from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
subprocess.run([
    "ffmpeg", "-y", "-v", "error", "-ignore_loop", "1",
    "-i", str(ROOT / "resources/art/intro/Jekic_Abduction_Nightmare.gif"),
    "-an", "-vf", "fps=24", "-c:v", "libtheora", "-q:v", "10",
    "-pix_fmt", "yuv420p", str(ROOT / "source/levels/intro.ogv"),
], check=True)
