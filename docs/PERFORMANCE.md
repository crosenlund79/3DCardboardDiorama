# Performance and scalability

## How it was measured

The build machine has **no GPU**. Every screenshot and every number below
comes from Mesa's software Vulkan rasteriser (lavapipe/llvmpipe) running on
the CPU under Xvfb. As a result:

* **Frame times are not representative.** A frame that takes seconds on
  the CPU takes milliseconds on any discrete GPU. They are listed only to
  compare views with each other.
* **Draw calls, object counts, primitives, lights and memory are
  representative.** They come straight from `RenderingServer` and do not
  depend on the device.

`perf.json` is written by `demo/capture_runner.gd`, which averages 10 frames per
view (`--perf`) or 20 in a full capture. Run it yourself on real hardware with:

```bash
godot --path . -- --capture=out --perf --only=tactical,cinematic,closeup,overview
```

The in-app overlay (top left) shows the same counters live: FPS, frame
time, draw calls and triangles.

## Results (Forward+, 1280×720, all effects on; counts are resolution-independent)

| View | Draw calls total | …main pass | …shadow passes | Primitives total | …main pass | Software frame (ms) |
|---|---|---|---|---|---|---|
| Tactical | 3 073 | 306 | 2 766 | 4.98 M | 173 k | 2 080 |
| Cinematic | 2 620 | 244 | 2 375 | 4.31 M | 138 k | 1 885 |
| Close-up | 1 970 | 136 | 1 833 | 4.12 M | 115 k | 1 701 |
| Overview (whole set) | 3 226 | 377 | 2 848 | 5.01 M | 190 k | 1 847 |

Raw data: [`docs/perf.json`](perf.json). The run at 2560×1440 that produced
the screenshots is in `screenshots/perf.json` (same counts, about 5.1–5.5 s
per frame on the CPU).

**The key observation: the visible scene is cheap; the shadow maps are
not.** The camera pass costs only 136–377 draw calls and 115–190 k
triangles. About 90 % of draw calls and about 96 % of primitives come from
the omni-light shadow cubemaps. Each shadowed torch renders up to six faces,
and every MultiMesh batch that touches a face is drawn whole, because Godot
culls a MultiMesh by its combined AABB, not per instance. Since the
batches span the entire set, nearly every batch lands in every cube face.

Scene totals: 2 318 batched pieces in 85 MultiMesh nodes, 17 lights (8 shadowed omni lights plus the directional key light), about 323 MB of VRAM at 720p.

### What the optimisation pass changed

The first full build spent its budget on draw calls. A second pass
batched everything that repeats:

| | First build | After optimisation |
|---|---|---|
| Draw calls, total (Cinematic) | ~3 500–4 700 | 2 620 (244 in the main pass) |
| Primitives, total (Tactical) | ~6.4 M | 4.98 M (173 k in the main pass) |
| Shadow-casting lights | 11 | 9 (8 omni + key) |
| MultiMesh nodes | 175 | 85 |

Changes:

* **MultiMesh batching (`InstanceBatcher`).** Bricks, flagstones,
  pillars, plinth rocks, barrels, crates, bones, candles, chain links and
  pillar drums are collected by mesh and material and emitted as one
  `MultiMeshInstance3D` per pair. Per-instance colour supplies tint
  variation, and `INSTANCE_CUSTOM` carries the cutaway data, so batched
  pieces keep their individuality.
* **Mesh pools.** Rocks, drums, bricks and tiles come from a small pool of
  pre-generated variants (8 rocks, 4 drums, 6 bricks and so on), so the
  batches stay large. Before, each rock or drum was a unique mesh.
* **Merged books.** Each shelf's books are merged into one `SurfaceTool`
  mesh, with UVs into a spine atlas. Before, every book had its own
  duplicated material.
* **Shadow budget.** Only the wall torches and one brazier cast shadows.
  The lantern, the second brazier, the candles and the ritual glow light
  the scene without shadow maps.
* **Shared materials.** `MaterialLib` caches every material by key, so the
  whole set uses a few dozen materials.

## Where the frame time goes on a GPU (estimate)

Ranked by expected cost at 1440p on a mid-range GPU (GTX 1660 / RX 6600
class):

1. **Omni-light shadow maps.** As measured above, these are about 90 % of
   the draw calls and almost all of the triangles. Godot only re-renders a
   shadow cubemap when the light or the geometry in it changes, but the
   flicker jitters each torch's *position* by about 1 cm, so all eight
   re-render every frame. *Levers, in order of payoff:*
   * chunk the MultiMesh batches per room, so a torch's cube faces only
     draw nearby pieces (estimated 4–6× fewer shadow triangles);
   * drop the positional jitter (energy flicker alone still reads well),
     so shadow maps can be cached;
   * use `omni_shadow_mode = DUAL_PARABOLOID` (two passes instead of six);
   * use the *Shadows* toggle in the UI.
2. **SSAO, SSIL and volumetric fog.** These are fixed per-pixel costs,
   each about 0.5–1.5 ms at 1440p. *Lever:* toggles in the UI, or half
   resolution (`rendering/environment/ssao/half_size`, which is the
   default).
3. **Depth of field and glow.** Both are cheap at their current quality.
4. **Geometry in the main pass.** 115–190 k triangles in 136–377 draw
   calls is trivial for any Vulkan-class GPU.

The expected result is a comfortable **60 fps at 1080p–1440p on
mid-range hardware** with everything on, and a large margin with
SSIL and volumetric fog off. This could not be verified on the build
machine; see `LIMITATIONS.md`.

## Scalability assessment

**Content scale: bigger dungeons.** The cost is dominated by *lights*, not
geometry. Bricks and tiles batch per material, so a dungeon ten times
larger adds instances to existing MultiMeshes rather than draw calls. The
main things to add:

* **Spatial chunking (the first thing to do).** Today each
  `(mesh, material)` pair is one MultiMesh across the whole set. That gives
  the fewest draw calls for one diorama, but it defeats frustum and shadow
  culling, as the shadow-pass numbers above show. Batching per room or per
  8×8-tile chunk keeps the batches and lets culling work.
  `InstanceBatcher.build()` is the only place that needs to change (key the
  dictionary by chunk as well).
* **Light management.** Godot's clustered Forward+ handles hundreds of
  unshadowed lights. Keep only the eight or so closest torches as shadow
  casters by toggling `shadow_enabled` on camera distance, or use
  `distance_fade`.
* **Cutaway.** It is already scale-independent: a vertex-shader test per
  piece driven by two global uniforms, with no CPU work per frame.

**Character scale: more figures.** Each standee costs about 6–8 draw calls
(card front, back and edge, base, inlay, clip, decal shadow and ring). That
is negligible for a tabletop encounter of 10–30 figures. Card meshes are
cached per texture, so identical figures (a squad of six rats, say) share
geometry. For crowds above 100, the bases could go into a MultiMesh too.

**Art scale: more characters.** Adding a character means:

* painting it (or dropping in a PNG front and back);
* running `build_characters.py`.

The die-cut, the card mesh, the back print and the portrait all follow
automatically. No per-character code exists in the engine side.

**Platform scale.**

* *Desktop:* Forward+ as shipped.
* *Integrated GPUs and Steam Deck:* turn off SSIL and volumetric fog,
  halve the shadow atlas, and keep SSAO. The look survives, because most of
  its character comes from the painted art, the edge dry-brush and the
  warm/cool lighting, not the expensive passes. *"All post off"* in the UI
  shows that baseline (see the `*_raw.png` screenshots).
* *Mobile:* use the Mobile renderer with baked lightmaps for the static
  set, keep a few dynamic torches, and use the film overlay for grade,
  vignette and grain (it is a single cheap canvas pass).

**Reuse in a game.** The `diorama/` components are self-contained and have
no dependency on the demo:

* `Standee` exposes animation as awaitable methods;
* `PostStack` is driven by name and value;
* `TabletopCamera` presets are plain data.

A game would replace only `demo/`.
