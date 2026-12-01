# Wall runnels: runnels and ribs down steep rock walls

**Branch:** `submit/wall-runnels` &nbsp; **Base:** `submit/perf` &nbsp; **Depends on:** #17 (runs right after rock erosion; based on #18 to avoid conflicts)

## Why
Real rock walls are fluted by water and rockfall: V-shaped runnels between broad ribs, with small steps in the runnel floors. Without them steep rock reads as smooth slabs.

## What changes
- New module `runnels.lua`, called after rock erosion where the rock beds are strong: a line integral convolution along the fall line cuts V runnels between broad, flat-topped ribs (spacing about 12 m), with a coarse set averaged over three times the reach and some roughness.
- Small steps in the runnel floors (a sawtooth on the height; the treads keep part of the slope, so never flat or hollow).

## Slider
**Wall runnels** (Rock and erosion, needs geology)

## Compatibility
Wall runnels 0 %: bit-identical. 100 %: no puddles on the reference map; 200 %: 1-2 small puddles.

## Cost
About +26 s on the 24.6 km map (88 s -> 114 s in the offline harness under Lua 5.2; this machine is slower than the one the other timings came from).

## Tested
Offline with the repository's terrain core under LuaJIT (0 % compared bit for bit against `submit/perf`), timed under Lua 5.2; checked in game as part of the combined build.

## Suggested CHANGELOG line
- Runnels and ribs down steep rock walls (Wall runnels).
