--[[
cirques.lua - cirques (Kare) carved into high hollows (pure Lua 5.2): landform.lua step 3d, after the glacier troughs.

WHY (owner 2026-12-01)
  The glacier troughs need 0.6 km^2 of net accumulation area; on maps up to about 10 km no valley reaches it, so
  there were no cirques at all. A cirque does not need a valley glacier: ice sits in a hollow under a ridge and grinds
  it out into an armchair - a flat, deepened floor, a steep back wall, a lip at the outlet - rounded, not round.
HOW (iterative, coarse grid; v2: open horseshoes that grow, not stamped rings)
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
M.MIN_DEPTH = 0.04  -- a hollow counts from this depth per metre of its radius ...
M.MIN_SLOPE = 0.25  -- ... on a slope at least this steep over its radius (a valley head, not a flat basin)
M.PER_KM2 = 0.6     -- at most this many cirques per km^2 of land above the floor line
M.START = 0.7       -- first brush: this x the hollow's radius ...
M.GROW = 1.2        -- ... growing by this each pass, the centre moving up the slope by ...
M.RETREAT = 0.25    -- ... this x the brush radius (the back wall eats back)
M.ITER = 5
M.WOBBLE = 0.3      -- the brush's edge wanders by this share (rounded, not round)
M.STEP = 18         -- metres carved per pass (x strength), less and less up the back wall
M.UP = 0.45         -- the carving fades out this many brush radii of height above the floor (back wall)
M.FLOOR = 0.12      -- the floor falls towards the opening at this slope and joins the valley below: open
                    -- downhill like a horseshoe, no wall on the valley side (a ring of walls made holes, owner 2026-12-01)
M.DISH = 0.1        -- the floor rises by this x the brush radius towards the edge (a dish, not a plate)
M.SPACE = 1.1       -- centres at least this x (sum of the two first brush radii) apart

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
	local area = 0
	for k = 1, n do if land(k) and H[k] > low then area = area + cell * cell end end
	-- 1. the hollows: concavity per radius (the land around, averaged, minus the node) and the way down (smoothed)
	local C, Bs = {}, {}
	for s, rm in ipairs(M.RADII) do
		local rc = max(1, floor(rm / cell / 2 + 0.5))
		local B = {}
		for k = 1, n do B[k] = H[k] end
		grid.blur(B, w, h, rc, nil, ctx)
		grid.blur(B, w, h, rc, nil, ctx)
		local c = {}
		for k = 1, n do c[k] = B[k] - H[k] end
		C[s], Bs[s] = c, B
	end
	local cand = {}
	for j = 1, h - 2 do
		for i = 1, w - 2 do
			local k = j * w + i + 1
			if land(k) and H[k] > low then
				local best, bs = 0, 0
				for s, rm in ipairs(M.RADII) do
					local q = C[s][k] / rm
					if q > best then best, bs = q, s end
				end
				if bs > 0 and best > M.MIN_DEPTH then
					local B = Bs[bs]
					local gx, gy = (B[k + 1] - B[k - 1]) / (2 * cell), (B[k + w] - B[k - w]) / (2 * cell)
					local sl = sqrt(gx * gx + gy * gy)
					if sl > M.MIN_SLOPE then
						cand[#cand + 1] = { k = k, i = i, j = j, q = best * smoothstep(low, ela, H[k]), r = M.RADII[bs] * M.START,
							dx = -gx / sl, dy = -gy / sl } -- the way down: the cirque opens this way
					end
				end
			end
		end
	end
	table.sort(cand, function(a, b) return a.q > b.q end)
	local maxN = max(1, floor(area / 1e6 * M.PER_KM2 + 0.5))
	local centres = {}
	for _, c in ipairs(cand) do
		if #centres >= maxN then break end
		local ok = c.q > 0
		for _, o in ipairs(centres) do
			local dx, dy = (c.i - o.i) * cell, (c.j - o.j) * cell
			if dx * dx + dy * dy < (M.SPACE * (c.r + o.r)) ^ 2 then ok = false; break end
		end
		if ok then centres[#centres + 1] = { i = c.i, j = c.j, x = c.i * cell, y = c.j * cell, r = c.r, z = H[c.k], dx = c.dx, dy = c.dy } end
	end
	-- 2. grind: each pass a larger brush, the centre moving up the slope; deepest at the floor, less up the back wall,
	--    the floor falling gently to the opening and open downhill
	for _ = 1, M.ITER do
		local dH = {}
		for _, c in ipairs(centres) do
			local R = c.r * (1 + M.WOBBLE) * 1.6
			local i0, i1 = max(0, floor((c.x - R) / cell)), min(w - 1, floor((c.x + R) / cell) + 1)
			local j0, j1 = max(0, floor((c.y - R) / cell)), min(h - 1, floor((c.y + R) / cell) + 1)
			for j = j0, j1 do
				for i = i0, i1 do
					local k = j * w + i + 1
					if land(k) then
						local x, y = i * cell, j * cell
						local px, py = x - c.x, y - c.y
						local along = (px * c.dx + py * c.dy) / c.r      -- > 0 towards the opening
						local side = (-px * c.dy + py * c.dx) / c.r
						-- horseshoe: round behind the centre, stretched and narrowing towards the opening
						local a2 = along > 0 and along / 1.5 or along
						local sw = along > 0 and side * (1 + 0.5 * along) or side
						local d = sqrt(a2 * a2 + sw * sw) * (1 + M.WOBBLE * wob(x / 150, y / 150))
						if d < 1 then
							local f = 1 - d * d * d                                -- full over most of the floor, rounded edge
							-- the floor falls to the opening and is dished: it rises towards the walls (no flat plate, no hard foot)
							local floorZ = c.z - M.FLOOR * max(0, along) * c.r + M.DISH * c.r * d * d
							local hr = (H[k] - floorZ) / c.r
							local gup = hr <= 0 and 0 or max(0, 1 - hr / M.UP)       -- less and less up the back wall
							local dz = min(M.STEP * strength * f * (0.3 + 0.7 * gup), max(0, H[k] - floorZ))
							if dz > (dH[k] or 0) then dH[k] = dz end
						end
					end
				end
			end
		end
		for k, d in pairs(dH) do H[k] = H[k] - d end
		for _, c in ipairs(centres) do -- the back wall eats back: the centre moves up the slope, the brush grows
			c.x, c.y = c.x - c.dx * M.RETREAT * c.r, c.y - c.dy * M.RETREAT * c.r
			local ci, cj = max(0, min(w - 1, floor(c.x / cell + 0.5))), max(0, min(h - 1, floor(c.y / cell + 0.5)))
			c.z = min(c.z, H[cj * w + ci + 1]) -- the floor stays at its height (never climbs)
			c.r = c.r * M.GROW
		end
		if ctx and ctx.tick then ctx.tick() end
	end
end

return M
