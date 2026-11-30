# Passes: Pass valleys - a col with a natural valley up each side

**Branch:** `submit/pass-valleys` &nbsp; **Base:** `submit/pass-height` &nbsp; **Depends on:** #10

## Why
A graded cut through the range does not look like a mountain pass. Real passes are the lowest point between two valley heads, and roads and railways need bridges, tunnels and loops to cross them.

## What changes
- shapes: the range is lowered only at the col (3 km either side of the crest, 350 m half-width); the drainage forms the valleys that climb to it, winding and forking like any valley.
- landform: the col is the lowest crossing of the crest within 1.5 km of the old axis; `passes.trace` follows the drainage down both sides. The route is measured for the Report, but nothing is built into the valley (no graded floor, no trench, no smoothed band). Between 0 and 100 % the graded floor is blended in.

## Slider
**Pass valleys** (Passes; Mountain Range with Passes)

## Compatibility
Pass valleys 0 %: the graded straight cut as before (bit-identical). **Design note:** at 100 % the Report's pass grades are the terrain's own (30-60 %); for a transport-first default, set the default to 0 %.

## Cost
none measurable

## Before / after
![pass-valleys](https://raw.githubusercontent.com/zacharias2k/tf3-ultimate-terrain-generator/pr-docs/pr/media/pass-valleys.png)

## Tested
Offline with the repository's terrain core under LuaJIT (heightmaps compared bit for bit) and timed under Lua 5.2, the game's runtime; Mountain Range with Passes, Alpine and Great River Valley; reference map 24.6 km (`passes_default`, verified identical to the game). Checked in game as part of the combined build (all effects together).

## Suggested CHANGELOG line
- Passes: natural passes, a col with a valley up each side (Pass valleys).
