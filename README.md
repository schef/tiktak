# The Tic Tac Story (based on a real life event)
## About
Past, present and future.
In between a spaceship that simulates rooms from both periods to solve the puzzle.
Few years ago...in a place so close to yours.


## Running with Godot 4.8

Use the standard (non-.NET) edition of [Godot 4.8 stable](https://github.com/godotengine/godot/releases/tag/4.8-stable).

1. Import `project.godot` in Godot's project manager.
2. Open the project and wait for assets to finish importing.
3. Press **F6** to run the current scene or **F5** to launch the game from the title screen.

From the repository directory, you can also run:

```sh
godot --editor --path .
godot --path .
```

The bundled AsepriteWizard plugin supports the artwork workflow. Aseprite is only needed when importing or updating Aseprite source artwork.

The game uses a **320×200 logical layout** with Godot's **Canvas Items** scaling.
It renders at the full resolution of the fitted game area, rather than enlarging
a 320×200 framebuffer. Nearest-neighbor filtering and integer scaling keep the
background artwork pixelated, while the character can retain finer source detail.
Letterboxing preserves the complete room. The original 160×90 title artwork is
centered at 2× scale within the logical layout.

## Web version

Play at **https://pitfarcenim.scifidelityorchestra.com/tiktak/**.
Click **New Game**, then click to move and interact with objects. Browser audio
starts after the first click.
New Game first plays the nine-second bedroom/abduction intro, then fades into
level one automatically. Click, tap, or press Enter to skip. The full artwork is
shown without cropping. `python scripts/prepare_intro.py` regenerates its Godot
Theora video from the supplied GIF (requires FFmpeg); it streams instead of
loading hundreds of full-room textures at once.
On arriving in level one, Jekic briefly floats in the suspended cutscene pose,
turns upright, and settles at the usual starting position before controls unlock.
This arrival plays only after the intro, including when it is skipped; returning
from another room does not replay it. Regenerate the pose with
`python scripts/prepare_arrival_pose.py` (Pillow).

On a touchscreen, controls work like a trackpad: drag anywhere to move the
visible cursor, lift your finger to reposition it, and tap anywhere to click
at the cursor. Dragging alone does not click. This works in the title menu and
the room; a physical mouse continues to use normal pointing.
The small crosshair fades away when idle and reappears at the same position
when you touch the screen again.
The Web build filters duplicate touch-pointer mouse motion before Godot handles
it, so dragging the relative cursor across buttons produces stable hover feedback.
Room-object hover uses the same virtual-cursor hit testing as clicks, with one
active target, rather than relying on physics picking's hardware mouse position.
Small finger wobble during a tap leaves the cursor in place. A stationary
press clicks on release, and small objects have a forgiving touch hit margin.

Install Godot 4.8's matching export templates, then build from the repository:

```sh
mkdir -p export/web
godot --headless --path . --export-release Web export/web/index.html
```

The Web preset uses single-threaded WebAssembly and a web-only Compatibility
renderer override. Serve the complete `export/web/` directory over HTTPS (or
localhost for development); opening `index.html` directly does not work.

The Web preset includes a Progressive Web App manifest, app icons, and a service
worker. Once that build is published, Chrome/Chromium can install **Tiktak** from
the address-bar install icon or browser menu; Android offers **Install app** or
**Add to Home screen**. The app opens in a standalone window. The deployment
dashboard keeps its identity and launch URL at `/tiktak/`, checks online for the
current release on launch, and supports offline launch after the game is cached.
Rebuild the updater container with the current `web_deploy/` files before
publishing PWA exports through it. See `web_deploy/README.md`.

The installation regression uses Playwright and a persistent Chromium profile:

```sh
NODE_PATH=/path/to/node_modules CHROMIUM=/usr/bin/chromium \
  node tests/web_pwa.cjs https://pitfarcenim.scifidelityorchestra.com/tiktak/
```

The deployed files are on `schef@10.9.0.1` in
`~/projects/http_server_files/tiktak/`, served by the existing `http_server`
container. The `sidecar_nginx_proxy` routes `/tiktak/` to that directory through
port 8080, with `/tiktak/` mapped explicitly to `index.html`. The persistent
route configuration is `/etc/nginx/vhost.d/pitfarcenim.scifidelityorchestra.com`
inside the proxy container. Four Vocals uses its separate `/four-vocals/` route.

Run the touch-input regression checks with:

```sh
godot --headless --path . --script tests/touch_mouse.gd
godot --headless --path . --script tests/world_hover.gd
godot --headless --path . --script tests/button_click.gd
godot --headless --path . --script tests/level_progression.gd
godot --headless --path . --script tests/resolution.gd
godot --headless --path . --script tests/player_animation.gd
godot --headless --path . --script tests/room_travel.gd
godot --headless --path . --script tests/interaction_approach.gd
python -B -m unittest discover -s tests -p test_character_assets.py
```

The browser touch-hover regression requires Playwright, pngjs, and Chromium. Run it
against a served Web export (localhost or HTTPS):

```sh
NODE_PATH=/path/to/node_modules CHROMIUM=/usr/bin/chromium \
  node tests/web_touch_hover.cjs http://127.0.0.1:8789/
```

It checks stable menu hover, continuous room-one wall-button descriptions, no
activation while dragging, and exactly one activation from a subsequent tap.

## First-room artwork

`resources/art/room_first/room_first_remaster-Recovered.gif` is the supplied
56-frame room animation. `source/levels/room_first_opening.png` is its compact
320×200-per-frame sprite sheet. To regenerate it, install Pillow and run:

```sh
python scripts/import_room_animation.py
```

The conversion removes the baked-in left button from every room frame and
creates a separate button sprite, plus an initial room image with no symbols
or door outline.
`source/levels/room_first_door.tscn` preserves the GIF's 8.38-second timeline,
starts the door sound at 4.36 seconds, and holds the last frame when finished.
The puzzle proceeds in order:

1. Press the right button to raise the sphere.
2. Click the raised sphere to turn it into a floating table with materializing glasses.
3. Pick up the glasses to reveal the wall symbols, closed door, and left button.
   The glasses rise from the bottom into place over 0.9 seconds. The violet tint
   stays inside the moving lens; the uncovered scene keeps its original colors.
   The rounded purple rim and corner reflections move with the lens. Symbols,
   the door, and the left button are revealed only where the lens covers them,
   in both animation directions. Controls become usable once the glasses settle.
   The center stays undistorted.
4. Press the newly revealed left button to play the door-opening sequence once.

After collecting the glasses, a persistent glasses icon in the bottom-left inventory
corner lets you take them off and put them back on. Removing them lowers the
lens and hides the glasses-only details; putting them on raises it again.
The icon stays above the lens effect and accepts mouse clicks or trackpad-style
touch taps. Toggling glasses does not move the player or reset puzzle progress,
including a door animation already in progress.
Hovering the icon shows "Put glasses on" or "Take glasses off" in the existing
top description bar; animation status uses the same bar and pixel font. Its
dark translucent background and text render above the lens effect, leaving
room for the icon and staying untinted.

`resources/art/goggles/Stol_googles.gif` and
`resources/art/goggles/googles_materijalizacija_v4.gif` supply the table loop and
glasses effect. Regenerate their native-resolution sprite sheets with
`python scripts/import_goggles.py` (Pillow required). The converter also makes
an empty-table variant for before the glasses appear and after they are collected.

If source animations change, update the scenes' frame grids and animation keys
to match the converters' printed timings. Restarting the level resets the puzzle
and removes the lens tint.

## Room travel

After solving the first room, click the open portal to walk to its entrance and
transition to the lift station. The character arrives beside the upper-right
portal; wearing the glasses reveals it, and clicking it walks back to room one. The solved
puzzle and current glasses state are retained during the round trip. **New Game**
resets them.

The central upper-platform turbolift leads to a third room using the supplied
interior artwork. Its sliding panels open automatically when Jekic comes close
and close when he walks away. Click the lift to approach and enter; the interior
starts with open doors, then closes them after the transition. Clicking the
interior doorway walks back to it, opens it, and returns to the station. The lift
works with or without glasses and preserves inventory and puzzle progress.
Jekic uses the rear-view pixel animation inside the cabin, at the reference image's
size and floor position (about 134 logical pixels tall). The other rooms retain
their walking sheets.
Keith, the lift technician, stands beside the cabin controls as a separate
depth-sorted character layer. Hovering him shows his name. Regenerate his sprite
with `python scripts/prepare_keith.py` using the same image-processing dependencies.
Both cabin animations loop all 120 supplied frames at 20 FPS (six seconds).
Regenerate both sheets with `python scripts/prepare_pixel_animations.py` (Pillow).
The originals are `resources/art/jekic/Jekic.gif` and `resources/art/keith/Keith.gif`.
Their transparency and full-resolution frames are preserved without background
removal. The 15×8 layout keeps each texture below 8192 pixels in either dimension.
Door-panel masks can be regenerated with `python scripts/prepare_turbolift.py`.
Run `godot --headless --path . --script tests/turbolift.gd` to check the round trip
and proximity/arrival animations.

`source/levels/level_second.tscn` uses layers derived from `LiftStation_DoorOpen.png`,
framed to show both decks with navigation on the upper platform. Regenerate them
with `python scripts/prepare_lift_station.py`. The oval portal is raised by about
three logical pixels; it and both decks' wall lettering share the moving glasses mask.
The character uses a smaller base height of about 47 logical pixels in this room,
with the same −10% to +10% perspective scaling across its floor. Shared character,
HUD, glasses controls, and travel behavior live in `adventure_room.tscn` and
`adventure_room.gd`. Door travel starts only after reaching the entrance; clicking
elsewhere cancels a pending walk-to-door action.
The table and wall buttons also have explicit close standing points. Jekic walks
to the point and stops before interacting, rather than activating an object as
soon as its broad detection area is entered. The table point is directly behind
the floor opening, with his feet at (63, 147).

## Character artwork

Jekic uses `jekic_01.png` and `jekic_02.png` for idle, `jekic_03.png` for the door reaction, and the
artist-edited, 20-frame `walk-clean-sheet.png` for a 20 FPS walk cycle. Originals are kept in
`resources/art/jekic/`. Run `python scripts/import_character.py` (Pillow required)
to regenerate the runtime sheets in `source/player/`.

Idle frames are padded to the walk cycle's 80×128 canvas, and both animations
retain that full source resolution. The sprite's base height is 70 logical pixels
in the middle of the floor. Perspective scales it smoothly from 63 pixels at
the back (feet at Y=136) to 77 pixels at the front (Y=178), keeping the feet
anchored and preserving proportions. At normal desktop window sizes, Canvas Items
rendering provides enough output pixels to keep the original facial and limb
detail instead of discarding it in a reduced image. Idle-frame dark fringes beside
skin and red fabric are softened without eroding the silhouette. The edited walk
sheet is copied byte-for-byte, with no automatic outline or color processing.
Original artwork remains unchanged. The source ground line at row 123 is aligned
to the player's feet using the sprite offset.
The character faces the direction of horizontal travel, stands idle when stopped,
and walks at 55 logical pixels per second at his 70-pixel reference height.
Walking speed scales with his displayed height, including room-specific size
and perspective, so smaller characters cover less ground per walk cycle.
Navigation and depth sorting use the feet.
During the actual door movement (frame 38 at 4.36 seconds through the start of
frame 43 at 5.11 seconds), he stops and holds the wide-eyed `jekic_03.png` pose.
The pose stays for two more seconds after the door stops moving, then normal idle
and movement resume. The glasses toggle remains usable throughout.
Frame-aligned glasses overlays follow every character pose and facing direction,
appearing and disappearing as the lens passes his eyes.
