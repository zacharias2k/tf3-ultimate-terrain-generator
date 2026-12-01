--[[
runnels.lua - runnels and ribs down steep rock walls (pure Lua 5.2)
WHY (owner 2026-12-01)
  Alpine limestone walls are fluted: runnels 10 - 30 m apart run straight down the fall line with sharp ribs between
  them. Rock erosion works on an 8 m grid and its rockfall rule caps hard rock at 61 degrees, so this scale is smoothed
  away; the terrain texture cannot carry it either (the game projects it from above, so on a wall it only stretches).
HOW
  Late, on the final 4 m heights (after rock erosion, before the talus): on steep rock only (the landform's rock mask,
  times a slope ramp from the 4 m heights themselves), a random lattice (SPACING metres, a PERIOD x PERIOD tile) is
  averaged along the local fall line over +-REACH metres (line integral convolution): streaks that follow the slope.
  A second, coarser set of streaks (the same lattice read COARSE times larger) adds a few wide couloirs, and broad
  patches (PATCH_WL) flute some walls deeply and others hardly, so the runnels are not evenly spaced. Each wall gets
  its own character from how it faces the rock beds (geology phi): falling with the beds it is a smooth slab, across
  them it shows steps and deeper runnels.
  The streaks are shaped into straight-sided V runnels with broad flat-topped ribs, roughened by an unaveraged finer lattice, and cut DEPTH metres (times the slider, harder rock deeper)
  into the wall. The mean is about zero, so the wall keeps its height; nothing runs after it that smooths.
  In the runnel floors, small steps (STEP_H) break the fall: chockstones and drops.
USE (pipeline, after rockerosion.run, before detail.talus)
  runnels.run(H, Wf, Hf, mask, Kc, g, strength, seed, ctx, win, phi)   -- strength 0: returns at once, heights untouched
]]
local grid = require "ultimate_terrain_generator::/scripts/ultimate_terrain_generator/core/grid.lua"
local noise = require "ultimate_terrain_generator::/scripts/ultimate_terrain_generator/core/noise.lua"

local M = {}
local floor, sqrt, max, min, abs = math.floor, math.sqrt, math.max, math.min, math.abs
local smoothstep = grid.smoothstep

M.SPACING = 10      -- metres: lattice spacing (runnels come out 10 - 30 m apart; 12 until the "extreme" test 2026-12-01)
M.PERIOD = 512      -- lattice nodes per side (6 km tile; the fall line turns, so the repeat does not show)
M.REACH = 4         -- steps of 4 m either way along the fall line (+-16 m; 6 gave smooth, even streaks)
M.DEPTH = 8         -- metres at 100 % (4 until 2026-12-01: too gentle in the game, 200 % looked right)
M.SLOPE0 = 0.7      -- m/m: walls start here (35 degrees) ...
M.SLOPE1 = 1.2      -- ... and are fully fluted from here (50 degrees)
M.GAIN = 2.2        -- scales the averaged noise back to about -1 .. 1
M.COARSE = 3        -- a second, coarser set of streaks (SPACING x this) for a few wide couloirs ...
M.COARSE_W = 1.0    -- ... weighted this much against the fine ones (irregular spacing)
M.ROUGH = 0.35      -- share of rough breaks (lattice at SPACING x 0.6 = 7 m, not averaged)
M.STEP_H = 6        -- metres: least height of the steps in the runnel floors ...
M.STEP_RUN = 14     -- ... otherwise the slope x this many metres (a tread 7 - 21 m long), +-50 % ...
M.STEP_MAX = 16     -- ... but at most this high (steeper walls get shorter treads)
M.STEP_K = 0.85     -- ... lowered by this share of a step (treads keep 15 % of the slope)
M.STEP_W = 0.9      -- the runnel floor, its sides and most of the ribs: |streak value| below this
M.DIP0 = 0.02       -- beds' gradient (m/m) from which the walls' facing counts ...
M.DIP1 = 0.12       -- ... fully (flat-lying beds in the foreland: only the noise)
M.PATCH_WL = 450    -- metres: wavelength of the broad patches (about one wall) where the walls are fluted strongly or hardly


function M.run(H, Wf, Hf, mask, Kc, g, strength, seed, ctx, win, phi)
	if not strength or strength <= 0 or not mask then return end
	local wc, hc, cellC = g.w, g.h, g.cell
	local function coarse(arr, x, y)
		local fx, fy = x / cellC, y / cellC
		local ic, jc = min(floor(fx), wc - 2), min(floor(fy), hc - 2)
		local tx, ty = min(1, fx - ic), min(1, fy - jc)
		local k = jc * wc + ic + 1
		return (arr[k] * (1 - tx) + arr[k + 1] * tx) * (1 - ty) + (arr[k + wc] * (1 - tx) + arr[k + wc + 1] * tx) * ty
	end
	-- the lattice: one random value per node, -1 .. 1
	local P, SP = M.PERIOD, M.SPACING
	local L = {}
	local rng = noise.rng(noise.derive(seed, "runnels"))
	for k = 1, P * P do L[k] = rng:next() * 2 - 1 end
	local function lat(x, y) -- bilinear, periodic
		local fx, fy = x / SP, y / SP
		local ix, iy = floor(fx), floor(fy)
		local tx, ty = fx - ix, fy - iy
		ix, iy = ix % P, iy % P
		local ix1, row0, row1 = (ix + 1) % P + 1, iy * P + 1, ((iy + 1) % P) * P + 1
		ix = ix + 1
		local a = L[row0 + ix - 1] + (L[row0 + ix1 - 1] - L[row0 + ix - 1]) * tx
		local b = L[row1 + ix - 1] + (L[row1 + ix1 - 1] - L[row1 + ix - 1]) * tx
		return a + (b - a) * ty
	end
	-- triangle weights along the fall line
	local R = M.REACH
	local WT, wsum = {}, 0
	for t = -R, R do WT[t] = R + 1 - abs(t); wsum = wsum + WT[t] end
	for t = -R, R do WT[t] = WT[t] / wsum end
	local i0, i1, j0, j1 = 2, Wf - 3, 2, Hf - 3
	if win then i0, i1, j0, j1 = max(2, win[1]), min(Wf - 3, win[2]), max(2, win[3]), min(Hf - 3, win[4]) end
	local D = M.DEPTH * strength
	local CS, CW = M.COARSE, M.COARSE_W
	local patch = noise.perlin(noise.derive(seed, "runnels patches"))
	local patch2 = noise.perlin(noise.derive(seed, "runnels steps"))
	local s0, s1, gain = M.SLOPE0, M.SLOPE1, M.GAIN
	-- the changes go to a separate table first: every node reads the unchanged heights
	local dH = {}
	local rows = j1 - j0 + 1
	for j = j0, j1 do
		local y = j * 4
		local row = j * Wf + 1
		-- coarse rock mask along this row, sampled per coarse cell (skips the row's flat stretches quickly)
		for i = i0, i1 do
			local x = i * 4
			local m = coarse(mask, x, y)
			if m > 0.3 then
				local k = row + i
				-- fall line from the 4 m heights (two nodes either way: steadier than the next neighbours)
				local gx = (H[k + 2] - H[k - 2]) * 0.0625
				local gy = (H[k + 2 * Wf] - H[k - 2 * Wf]) * 0.0625
				local s = sqrt(gx * gx + gy * gy)
				if s > s0 then
					local w = smoothstep(0.3, 0.8, m) * smoothstep(s0, s1, s)
					if w > 0 then
						local dx, dy = gx / s * 4, gy / s * 4
						local v, c = 0, 0
						for t = -R, R do
							local px, py = x + t * dx, y + t * dy
							v = v + WT[t] * lat(px, py)
							-- (the coarse streaks average over a CS times longer reach: with the same reach they came out
							-- as round wiggles, not streaks)
							c = c + WT[t] * lat((x + t * dx * CS) / CS + 977, (y + t * dy * CS) / CS + 311)
						end
						v = max(-1, min(1, (v + CW * c) * gain / (1 + CW) * 2.2))
						-- each wall its own character (owner 2026-12-01: "everywhere too even"): how the wall faces the rock
						-- beds (geology phi: the beds rise along its gradient) - a wall falling with the beds is a smooth
						-- slab (shallow runnels, few steps), one cutting across them shows the bed edges as steps and
						-- deeper runnels - times a broad noise per wall for runnels and for steps separately
						local across = 0
						if phi then
							local px1, px0 = coarse(phi, x + cellC, y), coarse(phi, max(0, x - cellC), y)
							local py1, py0 = coarse(phi, x, y + cellC), coarse(phi, x, max(0, y - cellC))
							local qx, qy = (px1 - px0) / (2 * cellC), (py1 - py0) / (2 * cellC)
							local q = sqrt(qx * qx + qy * qy)
							if q > 1e-6 then
								-- +1: the wall rises with the beds (slab), -1: against them (steps)
								across = (gx * qx + gy * qy) / (s * q) * smoothstep(M.DIP0, M.DIP1, q)
							end
						end
						local n1 = max(-1, min(1, patch(x / M.PATCH_WL, y / M.PATCH_WL) * 2))
						local n2 = max(-1, min(1, patch2(x / M.PATCH_WL, y / M.PATCH_WL) * 2))
						local pa = max(0.15, (0.95 + 0.45 * n1) * (1 - 0.45 * across))  -- runnels: about 0.15 .. 2
						local ps = max(0, min(1.6, (0.8 + 0.6 * n2) * (1 - 0.8 * across)))   -- steps: 0 .. 1.6
						-- straight-sided V runnels where the streaks cross zero, broad flat-topped ribs between (no narrow
						-- crest anywhere: sharp ribs looked like veins, a rounded profile like a cartoon; owner 2026-12-01)
						local shape = min(1, 2.5 * abs(v)) * 1.6 - 1.35
						-- rough breaks along the runnels: a fine lattice read straight (no fall-line average)
						shape = 1.05 * (shape + M.ROUGH * lat(x / 0.6 + 4111, y / 0.6 + 2237))
						local kh = Kc and coarse(Kc, x, y) or 1
						local amp = w * pa * (0.6 + 0.4 * kh) * strength
						local d = D / strength * amp * shape
						-- steps in the runnel floor: a sawtooth on the height (STEP_H metres, varying), shifted by a
						-- broad noise so neighbouring runnels step at different heights. Lowering by STEP_K x the
						-- sawtooth leaves treads at (1 - STEP_K) of the slope and a drop at each tooth: never flat,
						-- never a hollow.
						local gm = max(0, 1 - abs(v) / M.STEP_W)
						if gm > 0 and ps > 0 then
							-- step height follows the slope, so a tread is always about STEP_RUN metres long: fixed heights
							-- fell within a single 4 m node on steep walls and did not show (owner 2026-12-01)
							local sh = min(M.STEP_MAX, max(M.STEP_H, s * M.STEP_RUN)) * (1 + 0.5 * lat(x / 3 + 1709, y / 3 + 2903))
							local z = H[k] + sh * lat(x / 8 + 5303, y / 8 + 6151) -- (shift changes slowly: a fast one made hollows)
							local saw = z / sh - floor(z / sh)
							d = d - M.STEP_K * sh * saw * gm * min(1, 2 * amp * ps) -- (capped: deeper would leave a hollow)
						end
						dH[k] = d
					end
				end
			end
		end
		if ctx and ctx.progress and (j - j0) % 256 == 0 then ctx.progress((j - j0) / rows) end
	end
	for k, d in pairs(dH) do H[k] = H[k] + d end
end

return M
