# Rock walls where hard rock lies above softer rock

**Branch:** `submit/rock-walls` &nbsp; **Base:** `submit/geology` &nbsp; **Depends on:** #13

## Why
Steep faces in the Alps stand where hard rock lies above soft rock.

## What changes
- landform: on steep ground where the hardness rises uphill, a wall strength per node (faded along its run, kept off pass floors).
- detail: along the hardness boundary the hard side is raised into a wall of up to 90 m facing downhill, fading out uphill; a slow noise wobbles it and varies the height. Applied before the surface detail, so texture and gullies cut the walls.

## Slider
**Rock walls** (Rock and erosion; needs Rock layers)

## Compatibility
Rock walls 0 %: bit-identical.

## Cost
+13.8 s (about 3 s less with #18) (24.6 km map, game runtime Lua 5.2; base ~28 s)

## Before / after
![rock-walls](https://raw.githubusercontent.com/zacharias2k/tf3-ultimate-terrain-generator/pr-docs/pr/media/rock-walls.png)

## Tested
Offline with the repository's terrain core under LuaJIT (heightmaps compared bit for bit) and timed under Lua 5.2, the game's runtime; Mountain Range with Passes, Alpine and Great River Valley; reference map 24.6 km (`passes_default`, verified identical to the game). Checked in game as part of the combined build (all effects together).

## Suggested CHANGELOG line
- Rock walls along hard rock layers (Rock walls).
