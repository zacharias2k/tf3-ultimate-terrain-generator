# Rock detail: faster rock beds, rock erosion, scree and walls

**Branch:** `submit/perf` &nbsp; **Base:** `submit/rock-erosion` &nbsp; **Depends on:** #17

## Why
The rock chain (#13-#17) costs about 50 s in game.

## What changes
- Rock beds: smooth inputs every 16 m, read linearly between; bed boundaries stay per node.
- Rock erosion: 6 passes instead of 10 (same total wear).
- Scree: the 16 m ground read once (bit-identical). Walls: noise per column on first use, nodes below a wall's edge skipped (bit-identical).

## Slider
none

## Compatibility
Heights change by less than 1 m on 99.9 % of the nodes (mean 0.008 m).

## Cost
87.3 -> ~79 s (24.6 km, Lua 5.2, whole rock chain)

## Tested
Offline with the repository's terrain core under LuaJIT (heightmaps compared bit for bit) and timed under Lua 5.2, the game's runtime; Mountain Range with Passes, Alpine and Great River Valley; reference map 24.6 km (`passes_default`, verified identical to the game). Checked in game as part of the combined build (all effects together).

## Suggested CHANGELOG line
- Faster rock detail.
