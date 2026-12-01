--[[
cirques.lua - cirques (Kare) carved into high hollows (pure Lua 5.2): landform.lua step 3d, after the glacier troughs.

WHY (owner 2026-12-01)
  The glacier troughs need 0.6 km^2 of net accumulation area; on maps up to about 10 km no valley reaches it, so
  there were no cirques at all. A cirque does not need a valley glacier: ice sits in a hollow under a ridge and grinds
  it out into an armchair - a flat, deepened floor, a steep back wall, a lip at the outlet - rounded, not round.
HOW (iterative, coarse grid)
  ITER times: find hollows above the ice-age snow line (concavity: the land around, averaged over a radius, minus the
  node; three radii, the hollow's size is the radius where it is deepest for its size). Each hollow gets a brush as
  large as the hollow (a bigger hollow, a bigger brush: cirques grow and merge over the passes), irregular at the edge
  (noise), falling off from the centre. The brush carves most at the bottom and less and less upwards (the back wall
  steepens), and little below the centre (the lip stays). Only lowers; rivers and lakes are built after this.
USE
  cirques.carve(H, g, sea, water, strength, seed, ctx)   -- strength 0: returns at once
]]

local grid = require "ultimate_terrain_generator::/scripts/ultimate_terrain_generator/core/grid.lua"
local noise = require "ultimate_terrain_generator::/scripts/ultimate_terrain_generator/core/noise.lua"

local M = {}
local floor, sqrt, max, min, abs, exp = math.floor, math.sqrt, math.max, math.min, math.abs, math.exp
local smoothstep = grid.smoothstep

M.ELA = 0.85        -- ice-age snow line: height percentile of the land (as glacier.lua)
M.BELOW = 0.3       -- cirque floors reach this share of (top - snow line) below the snow line
M.RADII = { 200, 400, 700 } -- metres: hollow sizes looked for
M.MIN_DEPTH = 0.04  -- a hollow counts from this depth per metre of its radius
M.BRUSH = 0.9       -- brush radius: this x the hollow's radius
M.WOBBLE = 0.3      -- the brush's edge wanders by this share (rounded, not round)
M.STEP = 14         -- metres carved per pass at the bottom (x strength) ...
M.OVERDEEP = 4      -- ... but never below the hollow's bottom minus this (x strength): the floor widens instead of
                    -- sinking (carving the bottom itself dug 300 m wells, prototype 2026-12-01)
M.UP = 0.35         -- the carving fades out this many brush radii of height above the bottom (back wall)
M.LIP = 0.12        -- ... and below the bottom within this (the lip at the outlet stays)
M.ITER = 6
M.RIDGE = 0.01      -- nodes more convex than this per metre of brush radius are left alone (ridges)
M.SPACE = 0.8       -- centres at least this x (sum of the two brush radii) apart

function M.carve(H, g, sea, water, strength, seed, ctx)
	if not strength or strength <= 0 then return end
	local w, h, cell = g.w, g.h, g.cell
	local n = w * h
	local land = function(k) return not sea[k] and not (water and water[k]) end
	local ela = grid.percentile(H, w, h, M.ELA, land)
	local hmax = -math.huge
	for k = 1, n do if land(k) then hmax = max(hmax, H[k]) end end
	local low = ela - M.BELOW * max(1, hmax - ela)
	local wob = noise.perlin(noise.derive(seed, "cirques"))
	for _ = 1, M.ITER do
		-- concavity per radius
		local C = {}
		for s, rm in ipairs(M.RADII) do
			local rc = max(1, floor(rm / cell / 2 + 0.5))
			local B = {}
			for k = 1, n do B[k] = H[k] end
			grid.blur(B, w, h, rc, nil, ctx)
			grid.blur(B, w, h, rc, nil, ctx)
			local c = {}
			for k = 1, n do c[k] = B[k] - H[k] end
			C[s] = c
		end
		-- candidates: high, a hollow, scored by depth per size
		local cand = {}
		for k = 1, n do
			if land(k) and H[k] > low then
				local best, bs = 0, 0
				for s, rm in ipairs(M.RADII) do
					local q = C[s][k] / rm
					if q > best then best, bs = q, s end
				end
				if bs > 0 and best > M.MIN_DEPTH then
					cand[#cand + 1] = { k = k, q = best * smoothstep(low, ela, H[k]), r = M.RADII[bs] * M.BRUSH, s = bs }
				end
			end
		end
		table.sort(cand, function(a, b) return a.q > b.q end)
		local centres = {}
		for _, c in ipairs(cand) do
			if c.q > 0 then
				local ci, cj = (c.k - 1) % w, floor((c.k - 1) / w)
				local ok = true
				for _, o in ipairs(centres) do
					local dx, dy = (ci - o.i) * cell, (cj - o.j) * cell
					if dx * dx + dy * dy < (M.SPACE * (c.r + o.r)) ^ 2 then ok = false; break end
				end
				if ok then centres[#centres + 1] = { i = ci, j = cj, r = c.r, z = H[c.k], s = c.s } end
			end
		end
		-- carve: deepest at the bottom, less upwards, little below (the lip)
		local dH = {}
		for _, c in ipairs(centres) do
			local R = c.r * (1 + M.WOBBLE)
			local i0, i1 = max(0, floor(c.i - R / cell)), min(w - 1, floor(c.i + R / cell) + 1)
			local j0, j1 = max(0, floor(c.j - R / cell)), min(h - 1, floor(c.j + R / cell) + 1)
			for j = j0, j1 do
				for i = i0, i1 do
					local k = j * w + i + 1
					-- ridges and spurs inside the brush stay (convex at the hollow's scale): a cirque lies under a ridge
					if land(k) and C[c.s][k] > -M.RIDGE * c.r then
						local x, y = i * cell, j * cell
						local dx, dy = (i - c.i) * cell, (j - c.j) * cell
						local d = sqrt(dx * dx + dy * dy) / c.r * (1 + M.WOBBLE * wob(x / 150, y / 150))
						if d < 1 then
							local f = (1 - d) * (1 - d)
							local hr = (H[k] - c.z) / c.r
							local gup = hr >= 0 and max(0, 1 - hr / M.UP) or exp(-(hr / M.LIP) ^ 2)
							local dz = min(M.STEP * strength * f * gup, max(0, H[k] - (c.z - M.OVERDEEP * strength)))
							if dz > (dH[k] or 0) then dH[k] = dz end
						end
					end
				end
			end
		end
		for k, d in pairs(dH) do H[k] = H[k] - d end
		if ctx and ctx.tick then ctx.tick() end
	end
end

return M
