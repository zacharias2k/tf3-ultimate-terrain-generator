# Rock beds: hard beds stand as walls, soft beds weather back

**Branch:** `submit/strata` &nbsp; **Base:** `submit/talus` &nbsp; **Depends on:** #15

## Why
Sedimentary mountains show bands: hard beds as low walls and ledges, soft beds weathered back between them.

## What changes
- On steep ground with geology the rock is a pile of beds (soft 15-70 m, hard 25-140 m), tilted (steep near the crest, flat in the foreland) and slowly folded. detail reshapes the base surface bed by bed: a hard bed stands at ~68 degrees, the soft bed above weathers back, the average slope stays. A hard bed is hard only along part of its run (facies), so walls end along their run.

## Slider
**Rock beds** (Rock and erosion; needs Rock walls)

## Compatibility
Rock beds 0 %: bit-identical. `detail.upsample` gets an optional window (tools only).

## Cost
+15.9 s (less with #18) (24.6 km map, game runtime Lua 5.2; base ~28 s)

## Before / after
![strata](https://raw.githubusercontent.com/zacharias2k/tf3-ultimate-terrain-generator/pr-docs/pr/media/strata.png)

## Tested
Offline with the repository's terrain core under LuaJIT (heightmaps compared bit for bit) and timed under Lua 5.2, the game's runtime; Mountain Range with Passes, Alpine and Great River Valley; reference map 24.6 km (`passes_default`, verified identical to the game). Checked in game as part of the combined build (all effects together).

## Suggested CHANGELOG line
- Layered rock on steep slopes (Rock beds).
