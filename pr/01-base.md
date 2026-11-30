# Studio: progress text per step, slider groups; grid.smoothstep

**Branch:** `submit/base` &nbsp; **Base:** `main`

## Why
Generating a 24 km map takes about a minute and the status line said only "after landform" for most of it. With more sliders (the PRs after this one) the Terrain parameters page also needs structure.

## What changes
- `pipeline` hooks `note(text)` and `progress(share)` (`ctx.note`, `ctx.progress`); the Studio shows what runs now, e.g. *Shaping hills and valleys*, *Adding surface detail and gullies 45 %*.
- `pipeline.TUNE` entries get `group` (a heading in the Studio) and optional `needs` (a preset key; the slider is hidden on map types without it and listed in the existing *No effect on this map type* note).
- `grid.smoothstep` replaces the identical local copies in `landform.lua` and `shapes.lua`.

## Slider
none (existing sliders get the headings Landscape, Rock and erosion, Water and coast)

## Compatibility
Maps unchanged: heightmaps bit-identical to r4 (Mountain Range with Passes, Alpine, Great River Valley; defaults and all sliders at 200 %).

## Cost
none

## Tested
Offline with the repository's terrain core under LuaJIT (heightmaps compared bit for bit) and timed under Lua 5.2, the game's runtime; Mountain Range with Passes, Alpine and Great River Valley; reference map 24.6 km (`passes_default`, verified identical to the game). Checked in game as part of the combined build (all effects together).

## Suggested CHANGELOG line
- **Studio:** the status line says what is being computed and how far; Terrain parameters under headings; sliders without effect on the chosen map type are hidden.
