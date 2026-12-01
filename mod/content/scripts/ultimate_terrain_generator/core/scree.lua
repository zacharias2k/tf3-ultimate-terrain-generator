--[[
scree.lua - scree from rockfall (pure Lua 5.2): pipeline, after the rock steps and the ice age, before the rivers.

WHY (owner 2026-12-01: "scree does not work at all")
  detail.talus drew cones from a list of rock-step walls with heights measured before the later steps: the large
  walls (rock erosion, runnels, troughs) shed nothing, and where cones of both sides met they piled up to hills. Real
  scree is rock that falls off steep ground, rolls down and comes to rest where the slope is gentler than its angle of
  repose - at the foot of the walls, in hollows and on trough floors. It fills; it never stands higher than the wall
  it came from.
HOW (CELL metre grid, the mean of the 4 m nodes)
  Every cell steeper than SRC_SLOPE sheds a packet of rock (VOL metres x strength, more the steeper). Highest first,
  each packet rolls down the steepest way while the ground is steeper than REPOSE; where it is gentler, it is laid down:
  the cell is raised until it stands REPOSE above its lowest neighbour (in a pit: up to that neighbour), the rest rolls
  on. So scree builds aprons at the angle of repose from the wall's foot outwards and fills hollows, and a packet
  never rises above where it came from. The walls keep their height (the rock fell from the 4 m detail). The change
  is added to the 4 m heights (bilinear); only raises.
USE
  scree.run(H, Wf, Hf, strength, ctx)   -- strength 0: returns at once
]]

local M = {}
local floor, sqrt, max, min = math.floor, math.sqrt, math.max, math.min

M.CELL = 8          -- metres
M.SRC_SLOPE = 1.0   -- m/m: cells steeper than this (45 degrees) shed rock ...
M.VOL = 9.0         -- ... this many metres per cell at 100 % (owner 2026-12-01: 100 % = the former 300 %) (x (slope - SRC_SLOPE + 0.5), at most 3x)
M.REPOSE = 0.65     -- m/m: angle of repose (33 degrees)
M.MAX_STEPS = 400   -- cells a packet may roll

function M.run(H, Wf, Hf, strength, ctx)
	if not strength or strength <= 0 then return end
	local f = floor(M.CELL / 4)
	local w, h = floor((Wf - 1) / f) + 1, floor((Hf - 1) / f) + 1
	local n = w * h
	local C = M.CELL
	local Z = {}
	for j = 0, h - 1 do
		for i = 0, w - 1 do
			local s, c = 0, 0
			for jj = j * f, min(Hf - 1, j * f + f - 1) do
				local row = jj * Wf + 1
				for ii = i * f, min(Wf - 1, i * f + f - 1) do s = s + H[row + ii]; c = c + 1 end
			end
			Z[j * w + i + 1] = s / c
		end
	end
	local Z0 = {}
	for k = 1, n do Z0[k] = Z[k] end
	local DI, DJ = { -1, 0, 1, -1, 1, -1, 0, 1 }, { -1, -1, -1, 0, 0, 1, 1, 1 }
	local DD = {}
	for d = 1, 8 do DD[d] = (DI[d] ~= 0 and DJ[d] ~= 0) and C * 1.41421356 or C end
	-- sources: steep cells, highest first
	local src = {}
	for j = 1, h - 2 do
		for i = 1, w - 2 do
			local k = j * w + i + 1
			local z = Z[k]
			if z > 2 then
				local gx, gy = (Z[k + 1] - Z[k - 1]) / (2 * C), (Z[k + w] - Z[k - w]) / (2 * C)
				local sl = sqrt(gx * gx + gy * gy)
				if sl > M.SRC_SLOPE then src[#src + 1] = { k = k, z = z, v = M.VOL * strength * min(3, sl - M.SRC_SLOPE + 0.5) } end
			end
		end
	end
	table.sort(src, function(a, b) return a.z > b.z end)
	local repose = M.REPOSE
	for q, s in ipairs(src) do
		local c, vol, top = s.k, s.v, s.z
		for _ = 1, M.MAX_STEPS do
			if vol < 0.01 then break end
			local ci, cj = (c - 1) % w, floor((c - 1) / w)
			if ci == 0 or cj == 0 or ci == w - 1 or cj == h - 1 or Z[c] < 0.5 then break end
			-- steepest way down and the lowest neighbour
			local bd, bs, ld, lz = 0, -math.huge, 0, math.huge
			for d = 1, 8 do
				local nk = c + DJ[d] * w + DI[d]
				local zn = Z[nk]
				local sl = (Z[c] - zn) / DD[d]
				if sl > bs then bs, bd = sl, d end
				if zn < lz then lz, ld = zn, d end
			end
			if bs > repose then
				c = c + DJ[bd] * w + DI[bd] -- rolls on
			else
				-- laid down: up to REPOSE above the lowest neighbour (in a pit: up to it), never above where it fell from
				local cap = (lz >= Z[c]) and (lz + 0.05) or (lz + repose * DD[ld]) -- (a pit: up to just above its rim)
				cap = min(cap, top - 1)
				local room = cap - Z[c]
				if room > 0 then
					local dz = min(vol, room)
					Z[c] = Z[c] + dz
					vol = vol - dz
				end
				if vol < 0.01 then break end
				if Z[c] >= top - 1 then break end -- (filled up to where it fell from: the rest stays)
				c = c + DJ[ld] * w + DI[ld]
			end
		end
		if ctx and ctx.tick and q % 20000 == 0 then ctx.tick() end
	end
	-- add to the 4 m heights (bilinear on the raise)
	local R = {}
	local any = false
	for k = 1, n do R[k] = Z[k] - Z0[k]; if R[k] > 0.01 then any = true end end
	if not any then return end
	for j = 0, Hf - 1 do
		local fy = (j - (f - 1) / 2) / f
		local jy = max(0, min(h - 2, floor(fy)))
		local ty = max(0, min(1, fy - jy))
		local row = j * Wf + 1
		for i = 0, Wf - 1 do
			local fx = (i - (f - 1) / 2) / f
			local ix = max(0, min(w - 2, floor(fx)))
			local tx = max(0, min(1, fx - ix))
			local k = jy * w + ix + 1
			local d = (R[k] * (1 - tx) + R[k + 1] * tx) * (1 - ty) + (R[k + w] * (1 - tx) + R[k + w + 1] * tx) * ty
			if d > 0.01 then H[row + i] = H[row + i] + d end
		end
	end
end

return M
