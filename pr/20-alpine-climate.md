# Alpine climate: "Temperate (Alpine rock)" with CC0 rock, scree and snow

**Branch:** `submit/alpine-climate` &nbsp; **Base:** `main` &nbsp; **Depends on:** nothing

## Why
Temperate's rock and snow textures are made for small outcrops; on large alpine walls they repeat visibly and look smooth. This adds a separate climate with large, detailed rock and snow, so the base game climates stay untouched.

## What changes
- New climate `climates/utg_alpine` ("Temperate (Alpine rock)"): Temperate's generator profile, so the terrain is identical; only the ground materials differ.
- **Rock:** four ambientCG CC0 rocks at 4096 px with their own normal maps, 128 m tiles: Rock031 as the base, Rock037 in broad zones (about half), Rock030 as small accent patches, Rock027 (limestone) only low down. A shared overlay of uneven rock plates against the tile repeat.
- **Scree** in the rock's colour, not on steep walls and not on flat ground.
- **Snow** from ambientCG Snow008A, plus a mirrored copy at 83 m tiles in large patches against the square repeat; no snow in hollows on steep walls.
- **Ground:** alpine meadow on gentle high ground; forest floor only in dense forest and below about 260-330 m.
- **Level crossings:** copies of the game's European crossings (era A-C) listed for this climate. Without them, building a road across a railway crashed ("No viable crossing found for this era").
- `texture_metadata_cache.lua` at the mod root lists all of the mod's textures; credits in `terrain/materials/CREDITS-ambientCG.txt`.

## Size
About 210 MB (compressed) of textures, added once. **Please say whether that is acceptable for this repository and the mod download**; the colour maps could drop to 2048 px (about -25 MB) or the second snow copy could go (about -38 MB).

## Compatibility
Other climates unchanged; generator output unchanged (regression sha equal to `main`).

## Tested
In game on Mountain Range with Passes and Alpine (Mountainous, rock sliders up to 200 %), offline regression for the heights.

## Suggested CHANGELOG line
- New climate "Temperate (Alpine rock)": large CC0 rock, scree and snow textures for alpine maps.
