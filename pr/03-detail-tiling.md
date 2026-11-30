# Surface detail: no 1 km tile repeat, no 16 m grid lines

**Branch:** `submit/detail-tiling` &nbsp; **Base:** `main`

## Why
The surface detail repeated visibly every 1 km, and integer sample positions of the gradient noise drew zero lines every 16 m.

## What changes
- `noise.tile` samples at texel centres (spectrum peak at 16 m: ~400x its neighbours -> ~1).
- `detail.lua` builds 4 km textures from the 256-texel tiles by texture bombing (random offset per 512 m cell, blended across borders). Autocorrelation at the old 1 km period: 0.67 -> 0.01; detail RMS unchanged (1.78 -> 1.79 m).

## Slider
none (Surface detail as before)

## Compatibility
Maps change slightly everywhere the surface detail is on (same amplitude, no repeat).

## Cost
~0.9 s per map offline

## Tested
Offline with the repository's terrain core under LuaJIT (heightmaps compared bit for bit) and timed under Lua 5.2, the game's runtime; Mountain Range with Passes, Alpine and Great River Valley; reference map 24.6 km (`passes_default`, verified identical to the game). Checked in game as part of the combined build (all effects together).

## Suggested CHANGELOG line
- Surface detail no longer repeats every kilometre and has no 16 m grid lines.
