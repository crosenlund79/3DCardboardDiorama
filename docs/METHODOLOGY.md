# Methodology — how the diorama was made

Everything in this prototype was made from scratch for it: there are no
downloaded or generated bitmaps, no store assets and no imported 3D models.
The only third-party files are four OFL-licensed fonts (licences in
`art/fonts/`). The rest is code: Python scripts that paint the illustrations
and textures, and GDScript/GLSL that builds and shades the scene at runtime.

The guiding idea came from the reference image. A tabletop miniature looks
"crafted" because you can see **how it was made**: printed card with a
die-cut border, card thickness, a plastic base, stone blocks with chipped
bevels. So every system below exists to reveal a material or a
manufacturing step, not to imitate photo-realism.

---

## 1. Character illustrations (`tools/art/`)

No image-generation model was available, so the six characters are
**procedurally painted vector illustrations**. A small painting toolkit was
built on top of Skia (`skia-python`):

| Module | Role |
|---|---|
| `paintkit.py` | Catmull-Rom "blob" shapes, tapered limbs (`taper`, `stroke_path`), boolean shape ops, and a `Painter` that renders each shape as **base colour → form shadow → core shadow → rim highlight → volume gradient → ink outline**. The form shadow is the shape minus an offset copy of itself, so every shape is lit consistently from the upper left. |
| `figure.py` | Reusable anatomy: feet and soles, fists, a ¾ face, cloth folds, hatching. |
| `char_*.py` | One file per character. Each file composes the figure from shapes and returns a front painting and a back painting. |
| `standee_print.py` | Turns a painting into a **printed standee**. |
| `build_characters.py` | Builds all six characters and writes front, back and portrait PNGs and `characters.json`. `--preview` writes a contact sheet. |

After the vector pass, `grade_art` gives the painting a gouache finish:
low-frequency colour noise, a slight desaturation, darker feet (as if the
light falls off toward the table), an S-curve, and dry-brush streaks.

**From painting to printed card** (`standee_print.py`):

1. *Die-cut mask.* Threshold the art alpha, dilate it by the border width,
   close it morphologically so that thin gaps (between legs, around weapons)
   become solid card as on a real die-cut, fill holes, then smooth.
2. *Front print.* Cream card stock, then the art, then a printed edge
   darkening and a little colour bleed outside the art, as on real print
   registration.
3. *Back print.* The mirrored cut holds a "reverse" painting (the
   character from behind) on the same stock, so turning a figure shows its
   back rather than a mirrored front.
4. Monsters are flipped so that they face left, toward the heroes.

## 2. Standees (`diorama/standee/`)

`Standee.gd` builds the physical miniature at runtime:

* **Card body.** `BitMap.create_from_image_alpha` → `opaque_to_polygons` →
  `Geometry2D.triangulate_polygon` produce the silhouette of the cut. From it
  the script extrudes a mesh with three surfaces: front (art UVs), back
  (mirrored UVs) and edge, which uses a card-fibre texture. Thickness is
  0.016 m against a figure about 0.9 m tall, the proportion of real 1–1.5 mm
  board. Meshes are cached per texture.
* **Base.** A lathed plastic base in the team colour (teal for heroes,
  red for monsters), an inlaid ring, and a clip that grips the card.
* **Contact shadow.** A `Decal` blob shadow under the base adds to the real
  shadow maps and SSAO, so the figure stays grounded when shadows are off.
* **Selection.** A shader ring at the base pulses softly.

**Animation without skeletons.** All motion is physical, the way a person
moves a cardboard figure by hand:

| Action | How it is done |
|---|---|
| Idle | Slow breathing sway and an occasional nudge to the tilt spring. |
| Tile move | BFS path over the grid. Each step is a small hop on a sine arc, with the figure leaning into the step; the landing kicks a **damped tilt spring**. The figure pivots about the **rim of its base**, not its centre, so it rocks like a real disc on a table. |
| Turning | `spin_to` turns the figure on the spot. Halfway through, the card is edge-on and you can see its thickness. |
| Melee | Lean back, lunge toward the target, then return with overshoot. The hit lands at full extension. |
| Ranged | Lean back, a small recoil, then an arrow or a magic bolt (`FxKit.projectile`). |
| Hit reaction | A white flash in the card shader, a tilt impulse away from the attacker, a damage number and sparks. |
| Defeat | `tip_over` rotates the figure about the base rim to the exact angle where the card top touches the floor (`PI − atan2(base_top + card_height, base_radius)`), then adds a small bounce and dust. `stand_up` reverses it. |

The tilt spring is integrated in fixed sub-steps, so it stays stable at any
frame rate, including the roughly 0.5 fps of the software renderer used for
captures.

## 3. Environment (`diorama/env/`)

* **`DungeonBuilder`** reads a small hand-made layout (stairs → corridor →
  prison → storage → ritual chamber) and builds:
  * a plinth of rough stones under the floor, so the set reads as a model
    floating in darkness;
  * individual **flagstones** in four cut patterns (whole, halves, half + quarters, quarters), and plank floors in
    the storage room;
  * **walls of single bricks** in running bond, with random length, inset,
    rotation and occasional odd stones. A dark core sits behind the bricks
    so the mortar gaps never show the void;
  * corner and junction **pillars** whose bitmask records which wall
    directions meet there;
  * an iron-bar prison front with an open gate, a wooden door, a timber
    lintel archway, and a staircase down from a landing.
* **`PropKit`** dresses the rooms: wall torches, candle clusters, barrels,
  crates, sacks, pots, shelves of books, rubble, bones and skulls, cobwebs,
  chains, banners, an altar, braziers, round drum pillars, a lantern, straw,
  a cot and a bucket.
* **`MeshKit`** is a set of mesh generators (`bevel_box`, `lathe`, `rock`,
  `plank`, `cylinder`, `torus`). Every mesh stores an **edge factor in
  vertex-colour alpha**, which the shader uses for a dry-brush highlight on
  edges. That highlight is the strongest single cue for a "painted
  miniature".
* **Textures** (`tools/art/build_textures.py`) are synthesised with numpy:
  stone and wood albedo and normal maps, card edge fibres, the ritual
  circle, banners, cobwebs, straw, book spines and particle sprites.

### The miniature shader (`miniature.gdshader`)

* Triplanar albedo and normal mapping, so the procedural boxes need no UVs.
* Per-instance tint through the MultiMesh colour.
* Edge dry-brush highlight and a dark wash toward the bottom of each piece.
* **Dynamic cutaway.** Two global shader uniforms (`cut_camera_pos`,
  `cut_focus`) let any wall or pillar find out whether it stands between the
  camera and the point of interest. Bricks above a jagged per-brick height
  collapse to nothing, and the wall core squashes to the same height. The
  result looks like the "cut-away" walls of a tabletop board game rather
  than a fade. Toggle it with **U**.

## 4. Lighting and post (`diorama/fx/`, `diorama/post/`)

* **Fire.** Two crossed billboard flame quads with a procedural shader, GPU
  ember particles, and a `FlickerLight` (layered noise on energy and
  position). The flicker is shared globally, so one setting drives every
  flame.
* **Light rig.** A warm torch per wall bracket and brazier, a dim cool key
  light (moonlight through a grate) for readable silhouettes, cool ambient
  for the shadows, and a teal glow for the ritual circle.
* **`PostStack`** owns every effect as a named setting `{on, value}` and
  exposes `set_on`, `set_value`, `snapshot`, `restore` and
  `all_post_off`. Effects: SSAO, SSIL, shadows, bloom, exponential haze,
  volumetric fog, depth of field (focused on the orbit target), colour
  grade and split-tone, vignette, film grain, lens aberration, exposure,
  torch intensity and flicker, and ambient level.
* `film_post.gdshader` is a single full-screen canvas pass for grade,
  vignette, grain and aberration.

## 5. Camera (`diorama/camera/tabletop_camera.gd`)

An orbit rig around a target point, with exponential smoothing on every
parameter. Keyboard and mouse both work, and the mouse is never captured.
Presets are plain data: Tactical, Cinematic, Close-up. Orthographic mode
derives its size from the orbit distance, so zoom behaves the same in both
modes. Depth of field always focuses on the orbit distance.

## 6. UI (`demo/demo_ui.gd`)

A dark card-style interface in the spirit of the reference: a title card
with live FPS, frame time, draw calls and triangles; a collapsible control
panel with camera, animation and lighting/post sections; and a bottom
character card bar with painted portraits. Fonts are IM Fell English SC for
titles, Barlow Condensed for UI text and Cormorant Garamond for flavour
text.

## 7. Iteration loop

`demo/capture_runner.gd` renders named shots headless
(`xvfb-run … -- --capture=dir --only=… --quick`). That allowed a
render → inspect → adjust loop for lighting, framing, brick variety, cutaway
thresholds and figure spacing, without a GPU.
