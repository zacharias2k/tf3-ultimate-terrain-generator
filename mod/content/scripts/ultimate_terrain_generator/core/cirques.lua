--[[
cirques.lua - cirques (Kare) at the heads of the ice-age glaciers (pure Lua 5.2): landform.lua step 3d', right after
the glacier troughs (glacier.lua).

WHY (owner 2026-12-01)
  A cirque is a small glacier that stays in its hollow: snow gathers above the snow line, melts below it, and the ice
  grinds the hollow into an armchair - a flat floor falling gently to the outlet, a steep rounded back wall up to the
  ridge, open downhill, where the ice leaves and wears the valley below (the trough, glacier.lua). Where and how large
  comes from the ice's mass balance (glacier.lua: net accumulation area, melting below the snow line), not from the
  shape of the land: stamping cirques into every hollow made holes, and a free ice simulation crept down every valley
  floor. With cirques on, glacier.lua also lets smaller maps have small glaciers (MIN_SHARE).
HOW
  Each glacier head (a glacier node no glacier node drains into) gets a cirque: as large as the snow area above it
  (R_K x sqrt(area), R_MIN .. R_MAX), centred a little up the slope from the head and opening the way the ice leaves.
  The brush is a horseshoe (round behind, open and narrowing downhill), its edge rounded and wobbly; it carves the floor
  (at the head's height, falling to the opening, dished towards the walls) and less and less up the back wall. In
  GROW_PASSES passes it grows from START x its size and its centre moves up the slope (the back wall eats back), but
  never past the ridge: nodes convex at the cirque's scale (ridges, spurs) are not carved. Only lowers.
USE
  cirques.shape(H, g, sea, water, heads, strength, seed, ctx)   -- heads from glacier.carve(..., small = true)
]]

local grid = require "ultimate_terrain_generator::/scripts/ultimate_terrain_generator/core/grid.lua"
local noise = require "ultimate_terrain_generator::/scripts/ultimate_terrain_generator/core/noise.lua"

local M = {}
local floor, sqrt, max, min = math.floor, math.sqrt, math.max, math.min

M.R_K = 0.55        -- cirque radius: this x sqrt(snow area above the head) ...
M.R_MIN = 180       -- ... from (metres)
M.R_MAX = 700       -- ... to
M.UPHILL = 0.5      -- centre: this x the radius up the slope from the head
M.START = 0.6       -- first pass at this x the radius, growing to the full radius ...
M.GROW_PASSES = 4   -- ... over this many passes, the centre moving up the slope by ...
M.RETREAT = 0.15    -- ... this x the radius each pass
M.WOBBLE = 0.3      -- the edge wanders by this share (rounded, not round)
M.STEP = 18         -- metres carved per pass at the floor (x strength), less and less up the back wall
M.UP = 0.45         -- the carving fades out this many radii of height above the floor
M.FLOOR = 0.12      -- the floor falls to the opening at this slope ...
M.DISH = 0.1        -- ... and rises by this x the radius towards the walls
M.RIDGE = 0.03      -- nodes more convex than this per metre of radius are not carved (ridges, spurs)
M.SPACE = 1.0       -- cirques at least this x (sum of the radii) apart (the larger one wins)

function M.shape(H, g, sea, water, heads, strength, seed, ctx)
	if not strength or strength <= 0 or not heads or #heads == 0 then return end
	local w, h, cell = g.w, g.h, g.cell
	local n = w * h
	local function land(k) return not sea[k] and not (water and water[k]) end
	local wob = noise.perlin(noise.derive(seed, "cirques"))
	-- the cirques: largest first, spaced
	local cs = {}
	for _, hd in ipairs(heads) do
		local r = max(M.R_MIN, min(M.R_MAX, M.R_K * sqrt(hd.area)))
		local ok = true
		for _, o in ipairs(cs) do
			local dx, dy = hd.x - o.hx, hd.y - o.hy
			if dx * dx + dy * dy < (M.SPACE * (r + o.R)) ^ 2 then ok = false; break end
		end
		if ok then
			cs[#cs + 1] = { hx = hd.x, hy = hd.y, R = r, dx = hd.dx, dy = hd.dy, z = hd.z,
				x = hd.x - hd.dx * M.UPHILL * r, y = hd.y - hd.dy * M.UPHILL * r }
		end
	end
	-- convexity at the cirque scale (ridges stay)
	local B = {}
	for k = 1, n do B[k] = H[k] end
	local rc = max(1, floor(M.R_MIN / cell / 2 + 0.5))
	grid.blur(B, w, h, rc, nil, ctx)
	grid.blur(B, w, h, rc, nil, ctx)
	for pass = 1, M.GROW_PASSES do
		local dH = {}
		for _, c in ipairs(cs) do
			local r = c.R * (M.START + (1 - M.START) * (pass - 1) / max(1, M.GROW_PASSES - 1))
			local Rb = r * (1 + M.WOBBLE) * 1.6
			local i0, i1 = max(0, floor((c.x - Rb) / cell)), min(w - 1, floor((c.x + Rb) / cell) + 1)
			local j0, j1 = max(0, floor((c.y - Rb) / cell)), min(h - 1, floor((c.y + Rb) / cell) + 1)
			for j = j0, j1 do
				for i = i0, i1 do
					local k = j * w + i + 1
					if land(k) and B[k] - H[k] > -M.RIDGE * r then
						local x, y = i * cell, j * cell
						local px, py = x - c.x, y - c.y
						local along = (px * c.dx + py * c.dy) / r -- > 0 towards the opening
						local side = (-px * c.dy + py * c.dx) / r
						local a2 = along > 0 and along / 1.5 or along
						local sw = along > 0 and side * (1 + 0.5 * along) or side
						local d = sqrt(a2 * a2 + sw * sw) * (1 + M.WOBBLE * wob(x / 150, y / 150))
						if d < 1 then
							local f = 1 - d * d * d
							local floorZ = c.z - M.FLOOR * max(0, along) * r + M.DISH * r * d * d
							local hr = (H[k] - floorZ) / r
							local gup = hr <= 0 and 0 or max(0, 1 - hr / M.UP)
							local dz = min(M.STEP * strength * f * (0.3 + 0.7 * gup), max(0, H[k] - floorZ))
							if dz > (dH[k] or 0) then dH[k] = dz end
						end
					end
				end
			end
		end
		for k, d in pairs(dH) do H[k] = H[k] - d end
		for _, c in ipairs(cs) do -- the back wall eats back, but not past the ridge
			local nx, ny = c.x - c.dx * M.RETREAT * c.R, c.y - c.dy * M.RETREAT * c.R
			local ci, cj = max(1, min(w - 2, floor(nx / cell + 0.5))), max(1, min(h - 2, floor(ny / cell + 0.5)))
			local k = cj * w + ci + 1
			if B[k] - H[k] > -M.RIDGE * c.R then c.x, c.y = nx, ny end
		end
		if ctx and ctx.tick then ctx.tick() end
	end
end

return M
