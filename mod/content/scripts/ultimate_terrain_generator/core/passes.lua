--[[
passes.lua - graded profiles for the corridors a map type promises (mountain passes) (pure Lua 5.2).

WHY
  A map type that promises passes must deliver crossings a railway can climb (playability target: at Gentle
  relief usually under about 2.5 %; steeper on hard maps, which are allowed). A lower notch in the uplift
  alone is not enough: stream-power valleys are steep near their heads, so the crest stays a wall.

HOW
  The map type draws each pass as a winding valley axis from the foot of the range on one side to the foot on the
  other (shapes.lua; its drainage notch follows the same axis). M.profile samples the terrain along the axis (the
  lowest ground across the floor's width) and limits it to grade G in both directions: the lower envelope
  z(s) = min over s' of h(s') + G * |s - s'|. That
  only lowers, so the axis becomes a valley floor rising gently from both feet to a col. landform.lua then lets
  the hillsides rise from this floor exactly as from any valley (no cut, no walls), so the pass reads as two
  valleys meeting at a broad saddle.
  TARGET[relief]: gentle maps get railway grades, mountainous maps steeper ones (difficult maps are allowed).
]]

local grid = require "ultimate_terrain_generator::/scripts/ultimate_terrain_generator/core/grid.lua"
local noise = require "ultimate_terrain_generator::/scripts/ultimate_terrain_generator/core/noise.lua"

local M = {}

local sqrt, max, min, floor = math.sqrt, math.max, math.min, math.floor

M.TARGET = { 0.025, 0.0325, 0.04, 0.05, 0.06 } -- target grade per Relief (Gentle .. Mountainous), checked by report.lua
-- The floor is graded with a margin: on the final 4 m map the floor has about +-0.5 m of roughness
-- (interpolation, streams crossing it), which measured 15-20 % steeper over 100 m (seeds 1-4, every Relief).
M.MARGIN = 0.85
M.MAX_GRADE = 0.20 -- Pass height at 100 %: steepest grade the floor is allowed (natural passes)
M.VARY = 0.9 -- Pass height: grade along the pass from 0.3 x the target up to (0.3 + VARY) x, capped at STEEP_MAX
M.STEEP_MAX = 0.20 -- steepest grade of a pass road (owner 2026-11-30: natural passes, up to 20 %)
M.VARY_WL = 700 -- metres
M.HOLD = 5 -- metres above the water: the raised floor (Pass height) comes down to ground this low

-- Axis (x, y in local metres) resampled every `step` metres, with terrain heights h and the graded floor z <= h.
-- Water on the axis (a lake, a river) counts as bridged at `low` metres, so the floor does not dive into it.
-- window (metres, the floor's half-width; landform passes PASS_FLOOR / 2): h is the lowest ground across the axis within
-- +-window, not the ground on the axis. A side valley running beside the axis inside the floor's width otherwise stayed
-- below a floor graded on the axis, and the floor ran on its rim (steepest 100 m up to 4.5 % on the final map; Alpine
-- and Mountain Range, 16 km, 2026-10-11). Every pass since 2026-10-13 (owner, run 9, REVIEW B9: Mountain Range at Gentle
-- and Mountainous too; before, an opt-in per map type, Alpine, and the curved middle steps).
function M.profile(H, g, axis, G, step, low, window, raise, seedV)
	local x, y = grid.resample(axis.x, axis.y, step)
	local n = #x
	local hs, z, ds, hsHigh = {}, {}, { 0 }, {}
	for q = 1, n do
		local v = grid.sample(H, g.w, g.h, g.cell, x[q], y[q])
		local vh = v
		local a, b = max(1, q - 1), min(n, q + 1)
		local dx, dy = x[b] - x[a], y[b] - y[a]
		local len = sqrt(dx * dx + dy * dy)
		if len > 0 then
			local nx, ny = -dy / len, dx / len
			for _, f in ipairs({ -1, -0.5, 0.5, 1 }) do
				v = min(v, grid.sample(H, g.w, g.h, g.cell, x[q] + nx * f * window, y[q] + ny * f * window))
			end
			for _, f in ipairs({ -6, -4, 4, 6 }) do
				vh = max(vh, grid.sample(H, g.w, g.h, g.cell, x[q] + nx * f * window, y[q] + ny * f * window))
			end
		end
		hs[q] = max(low, v)
		hsHigh[q] = vh
		z[q] = hs[q]
		if q > 1 then
			local dx, dy = x[q] - x[q - 1], y[q] - y[q - 1]
			ds[q] = sqrt(dx * dx + dy * dy)
		end
	end
	for q = 2, n do z[q] = min(z[q], z[q - 1] + G * ds[q]) end
	for q = n - 1, 1, -1 do z[q] = min(z[q], z[q + 1] + G * ds[q + 1]) end
	-- Pass height (raise > 0): the floor is lifted towards the highest col the grade allows from both feet (the
	-- ramp min(z1 + G s, zn + G (L - s))), capped at the range's height beside the axis: the cols lie higher and the
	-- climb is longer, at the same grade. landform.lua fills the floor up where it lies above the ground.
	if raise and raise > 0 then
		-- a real pass road is not one even ramp: flat stretches, steeper steps, and a steep last climb to the col.
		-- The raised floor's grade varies along the axis over ~VARY_WL.
		local Gv, sAcc = {}, 0
		local vn = noise.perlin(noise.derive(seedV or 1, "passgrade" .. floor(x[1])))
		for q = 1, n do
			sAcc = sAcc + ds[q]
			-- (from a third of the target up to STEEP_MAX: long gentle stretches and short steep steps; squared noise so
			-- steep steps are rarer than gentle stretches)
			local v = 0.5 + 0.5 * vn(sAcc / M.VARY_WL, 0.37)
			v = max(0, min(1, v))
			Gv[q] = min(M.STEEP_MAX, G * (0.3 + M.VARY * v * v))
		end
		-- held points: both feet and every point where the axis meets water (a river or lake it crosses: the floor
		-- must come down to it at the grade, or the river carved later cuts a trench through the raised floor)
		local up = {}
		for q = 1, n do
			local held = q == 1 or q == n or hs[q] <= low + M.HOLD -- (water and its floodplain: meanders cross there)
			up[q] = held and z[q] or math.huge
		end
		for q = 2, n do up[q] = min(up[q], up[q - 1] + Gv[q] * ds[q]) end
		for q = n - 1, 1, -1 do up[q] = min(up[q], up[q + 1] + Gv[q + 1] * ds[q + 1]) end
		for q = 1, n do
			local cap = max(z[q], hsHigh[q] - 15)
			z[q] = z[q] + raise * max(0, min(up[q], cap) - z[q])
		end
		-- graded again: the blend steps where the cap or the held points change
		for q = 2, n do z[q] = min(z[q], z[q - 1] + Gv[q] * ds[q]) end
		for q = n - 1, 1, -1 do z[q] = min(z[q], z[q + 1] + Gv[q + 1] * ds[q + 1]) end
	end
	local length = 0
	for q = 2, n do length = length + ds[q] end
	return { x = x, y = y, h = hs, z = z, grade = G, length = length }
end

-- Profiles of all corridors of a shape (window: the floor's half-width, see M.profile).
function M.build(H, g, corridors, relief, low, window, raise, seedV)
	local out = {}
	for _, axis in ipairs(corridors or {}) do
		if #axis.x > 1 then
			-- Pass height (raise > 0): a natural pass, not an engineered ramp: the floor follows the ground (the saddle
			-- between two valleys, rough and uneven) and is only kept below MAX_GRADE (20 % at 100 %), instead of being
			-- graded to the railway target. The cols lie where the (narrower, shallower) notch leaves them.
			local G = M.TARGET[relief]
			if raise and raise > 0 then G = G + (M.MAX_GRADE - G) * min(1, raise) end
			local p = M.profile(H, g, axis, G * M.MARGIN, max(8, g.cell * 0.5), low, window, nil, seedV)
			p.target = G
			out[#out + 1] = p
		end
	end
	return out
end

return M
