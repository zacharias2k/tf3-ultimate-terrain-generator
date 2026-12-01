# Pull requests for Ultimate Terrain Generator

Prepared by zacharias (fork zacharias2k/tf3-ultimate-terrain-generator). Each PR is one commit on a `submit/*` branch; 
every effect has its own slider and **0 % gives the map as before, bit for bit**. Media: before/after hillshades of the 24.6 km reference map 
(Mountain Range with Passes, seed 11zc9z0a0z), each at the spot where the effect changes most.

| # | PR | branch | based on | lines |
|---|---|---|---|---|
| 1 | [Studio: progress text per step, slider groups; grid.smoothstep](01-base.md) | `submit/base` | main | +65 / -29 |
| 2 | [Studio: build the debug row only when it is shown](02-fix-debug-row-warnings.md) | `submit/fix-debug-row-warnings` | main | +25 / -20 |
| 3 | [Surface detail: no 1 km tile repeat, no 16 m grid lines](03-detail-tiling.md) | `submit/detail-tiling` | main | +66 / -6 |
| 4 | [Studio: 100 ms of terrain work per frame instead of 25 ms](04-frame-budget.md) | `submit/frame-budget` | main | +4 / -1 |
| 5 | [tools: offline runner and inspection tools for the terrain core](05-tools.md) | `submit/tools` | main | +791 / -0 |
| 6 | [Erosion texture: less regular gullies](06-gullies.md) | `submit/gullies` | #1 | +78 / -9 |
| 7 | [Mountain Range with Passes: foreland rises towards the range](07-foreland.md) | `submit/foreland` | #1 | +51 / -1 |
| 8 | ~~[Sharper peaks](08-peaks.md)~~ withdrawn 2026-12-01 (looks unnatural; strong erosion gives better summits): do not submit | `submit/peaks` | #1 | +25 / -0 |
| 9 | [Ice-age glaciers: U-shaped troughs, cirques and sharp ridges](09-glacier.md) | `submit/glacier` | #1 | +144 / -2 |
| 10 | [Passes: Pass height - higher, narrower, steeper passes](10-pass-height.md) | `submit/pass-height` | #1 | +42 / -15 |
| 11 | [Passes: Pass valleys - a col with a natural valley up each side](11-pass-valleys.md) | `submit/pass-valleys` | #10 | +137 / -9 |
| 12 | [Passes: Number of passes (1 to 5)](12-pass-count.md) | `submit/pass-count` | #1 | +39 / -9 |
| 13 | [Geology: rock hardness bands, core and inclusions](13-geology.md) | `submit/geology` | #1 | +282 / -7 |
| 14 | [Rock walls where hard rock lies above softer rock](14-rock-walls.md) | `submit/rock-walls` | #13 | +115 / -3 |
| 15 | [Scree cones below the rock walls](15-talus.md) | `submit/talus` | #14 | +164 / -3 |
| 16 | [Rock beds: hard beds stand as walls, soft beds weather back](16-strata.md) | `submit/strata` | #15 | +136 / -6 |
| 17 | [Rock erosion: water and rockfall on steep rock](17-rock-erosion.md) | `submit/rock-erosion` | #16 | +303 / -0 |
| 18 | [Rock detail: faster rock beds, rock erosion, scree and walls](18-perf.md) | `submit/perf` | #17 | +47 / -25 |
| 19 | [Wall runnels: runnels and ribs down steep rock walls](19-wall-runnels.md) | `submit/wall-runnels` | #18 | +147 / -0 |
| 20 | [Alpine climate: "Temperate (Alpine rock)" with CC0 rock, scree and snow](20-alpine-climate.md) | `submit/alpine-climate` | main | +14661 / -0 (and about 210 MB of textures) |

## Order and dependencies
- #1 first: the effect PRs use its `group` / `needs` fields and `ctx.note`.
- #2-#5 are independent of everything.
- #6-#10, #12, #13 each depend only on #1; #11 on #10; #14-#17 stack on #13; #18 on #17; #19 on #18.
- #20 (alpine climate) is independent of everything; it adds about 210 MB of textures, so ask the author before opening it.
- Where two independent PRs meet, the second one merged needs a one-line touch: rock walls and rock beds are half as strong on glacier trough floors (`if ice then ... end` in landform's roughness loop, see `pr/all`). The slider lists (`TUNE`, `TUNE_LABELS`, `TUNE_TIPS`) conflict trivially: keep both lines.

## Questions for the author
- **Licence:** the repository has no licence file. May we use and publish derived work, and under which licence?
- **Defaults:** new sliders default to 100 %. Pass height and Pass valleys move away from railway-grade passes (DESIGN 3); they can default to 0 % (opt-in) if you prefer.
- **Workflow:** the README says this repository holds released versions. Would you like PRs here, or patches another way?
