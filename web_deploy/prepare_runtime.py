"""Package the locally tested Linux Godot engine and its shared libraries."""

import re
import shutil
import subprocess
from pathlib import Path

root = Path(__file__).resolve().parent
binary = Path(shutil.which("godot"))
version = subprocess.check_output([str(binary), "--version"], text=True).strip()
if not version.startswith("4.8.stable"):
    raise SystemExit(f"Expected the tested Godot 4.8.stable engine, found {version}")
runtime = root / "runtime"
(runtime / "lib").mkdir(parents=True, exist_ok=True)
shutil.copy2(binary, runtime / "godot")
libraries = subprocess.check_output(["ldd", str(binary)], text=True)
for path in re.findall(r"(?:=>\s+|^\s*)(/\S+)", libraries, re.MULTILINE):
    library = Path(path)
    shutil.copy2(library, runtime / "lib" / library.name)
templates = root / "templates"
templates.mkdir(exist_ok=True)
source = Path.home() / ".local/share/godot/export_templates/4.8.stable"
for name in ["web_nothreads_release.zip", "web_nothreads_debug.zip"]:
    shutil.copy2(source / name, templates / name)
print(f"Packaged {version}, its libraries, and Web templates.")
