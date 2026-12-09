# Visual Pilot — The Tabletop Diorama

A standalone Godot 4.5 visual prototype. Illustrated cardboard standees on
coloured plastic bases stand in a hand-built miniature dungeon that floats
in darkness. Torches flicker, the lens finish is photographic, and the
camera lets you inspect the set from any angle.

It is an **art and technology experiment, not a game**. There is no combat
maths, AI, inventory or progression. Every action exists only to show off
the look and the animation.

![Cinematic preset](screenshots/cinematic_post.png)

| Tactical | Close-up |
|---|---|
| ![](screenshots/tactical_post.png) | ![](screenshots/closeup_post.png) |

| UI | Character prints (front / back) |
|---|---|
| ![](screenshots/frames/ui_overview.png) | ![](screenshots/character_prints.png) |

More in [`screenshots/`](screenshots/):

* the three presets with post-processing on (`*_post.png`) and off
  (`*_raw.png`), at 2560×1440;
* five alternate angles (`angle_*.png`) and whole-set overviews in
  perspective and orthographic;
* eight animation frames (`frames/anim_*.png`, also combined in
  `animation_sheet.png`).

## What is in it

* **Six characters**: Knight, Ranger, Wizard, Rogue, Ratman warrior and
  Undead. Each one is painted procedurally (front *and* back), printed on
  cream card with a die-cut border, and extruded into a real 3D card with
  visible thickness on a lathed base with a contact shadow.
* **Five spaces**: entrance staircase, corridor, prison cell, abandoned
  storage room and ritual chamber. They are built from individual
  flagstones, single bricks, pillars, bars, a door and an archway, then
  dressed with barrels, crates, books, bones, candles, chains, banners, an
  altar and braziers.
* **Lighting and post**: flickering torches with embers, cool ambient light,
  shadow maps, SSAO and SSIL, haze, volumetric light, bloom, depth of field,
  colour grade, vignette, grain and aberration. Every effect can be toggled
  and adjusted at runtime.
* **Camera**: orbit, tilt, zoom and pan, smoothed, in perspective or
  orthographic, with Tactical, Cinematic and Close-up presets. A dynamic
  wall **cutaway** keeps figures visible from any side.
* **Skeleton-free animation**: tile moves with hops and a wobbling base,
  turning (the card goes edge-on), melee lunge, ranged attack with a
  projectile, hit reaction, tip-over on defeat, stand-up, and idle sway.
* **UI**: character cards with portraits, camera presets, lighting and post
  controls, animation controls, live FPS, frame time, draw calls and
  triangles, and a hide-UI option.

## Running

* **Windows build**: unzip `builds/TabletopDiorama-windows.zip` (44 MB)
  and run `TabletopDiorama.exe`. It needs a GPU with Vulkan support.
  `TabletopDiorama.console.exe` runs the same build with a log window.
* **From source**: open `project.godot` in **Godot 4.5.x** (standard
  build) and press F5. The main scene is `demo/main.tscn`.

## Controls

The keyboard alone is enough, and the mouse is never captured.

| Camera | |
|---|---|
| `1` / `2` / `3` | Tactical / Cinematic / Close-up preset |
| `Q` / `E` | Orbit left / right |
| `R` / `F` | Tilt up / down |
| `W A S D` or arrow keys | Pan |
| `Z` / `X` (or `-` / `=`) | Zoom out / in |
| `P` | Perspective ↔ orthographic |
| `U` | Wall cutaway on/off |
| Mouse (optional) | Right-drag to orbit, middle-drag or Shift+right-drag to pan, wheel to zoom |

| Figures | |
|---|---|
| `Tab` / `Shift+Tab` | Select next / previous figure (or click a figure or its card) |
| `I J K L` | Step one tile (relative to the camera) |
| Click a floor tile | Walk there along a path |
| `V` | Melee lunge at the nearest enemy (Shift+click a figure to choose the target) |
| `B` | Ranged attack: an arrow from the Ranger, magic bolts from the Wizard |
| `N` | Hit reaction |
| `G` | Defeat (tip over) / revive |
| `T` | Turn around (shows the printed back) |
| `C` | All figures face the camera |
| `O` | Idle sway on/off |
| `Space` | Play the showcase sequence |
| `Backspace` | Reset the scene |
| `H` | Hide / show the UI |
| `Esc` | Quit |

## Repository layout

```
project.godot, export_presets.cfg
demo/            main scene, input, demo UI, screenshot/perf capture runner
diorama/
  standee/       Standee component (card mesh, base, animation) + shaders
  env/           DungeonBuilder, PropKit, MeshKit, MaterialLib, InstanceBatcher, shaders
  fx/            Fire, FlickerLight, FxKit (dust, sparks, projectiles, numbers)
  camera/        TabletopCamera (orbit rig, presets, cutaway uniforms)
  post/          PostStack (WorldEnvironment + film shader, runtime settings)
art/             generated textures, character prints, portraits, fonts (OFL)
tools/art/       Python painting toolkit that generates everything in art/
docs/            methodology, performance, scalability, limitations
screenshots/     delivery captures
builds/          zipped Windows build
```

The components in `diorama/` do not depend on `demo/`. A game could reuse
`Standee`, `TabletopCamera`, `PostStack`, `Fire` and the `MeshKit` and
`MaterialLib` kit as they are.

## Documentation

* [docs/METHODOLOGY.md](docs/METHODOLOGY.md): how the art, models, shaders
  and animation were made.
* [docs/PERFORMANCE.md](docs/PERFORMANCE.md): measurements, observations
  and the **scalability assessment**.
* [docs/LIMITATIONS.md](docs/LIMITATIONS.md): known limitations and their
  workarounds.
* [screenshots/](screenshots/): all three presets with post-processing on
  and off, extra angles, UI and animation frames.

## Regenerating the art

```bash
pip install skia-python numpy scipy pillow
python3 tools/art/build_characters.py          # art/characters/*
python3 tools/art/build_textures.py            # art/textures/*
python3 tools/art/build_characters.py --preview sheet.png   # contact sheet
```

## Regenerating screenshots and timings

```bash
godot --path . --resolution 2560x1440 -- --capture=screenshots
```

Flags (after `--`):

* `--only=cinematic,closeup` renders a subset of shots (`ui` and `anim`
  are names too);
* `--quick` skips the post-off comparisons and timing;
* `--perf` times the selected views and writes `perf.json` without saving
  images.

Add `--fixed-fps 30` (before `--`) for deterministic animation frames.

## Self-assessment against the brief

*Does this look like a beautifully crafted tabletop game brought to life?*

**What works:**

* **The physical miniature.** Cream die-cut borders, card thickness
  visible when figures turn, lathed bases with team colours, and figures
  that rock on the base rim and tip over onto the card.
* **The set reads as a hand-built model.** Individual bricks and
  flagstones with dry-brushed edges, a plinth floating in darkness, and
  cut-away walls.
* **Lighting stays readable.** Warm torchlight carries the image against
  cool shadows, and switching post-processing off (`*_raw.png`) shows the
  scene does not depend on darkness.

**Where it falls short of the reference:**

* **Character painting.** The art is code-painted, so it is cleaner and
  more graphic than a commissioned painting. The pipeline accepts real art
  as a drop-in replacement; see [docs/LIMITATIONS.md](docs/LIMITATIONS.md).
