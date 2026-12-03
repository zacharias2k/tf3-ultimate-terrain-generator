--[[
scree.lua - scree from rockfall (pure Lua 5.2): pipeline, after the rock steps and the ice age, before the rivers.

WHY
  Scree is rock that falls off steep ground, rolls down and comes to rest where the slope is gentler than its angle of
  repose - at the foot of the walls, in hollows and on trough floors. It fills; it never stands higher than its wall.
  (Replaces detail.talus, cones from the rock-step walls only, which piled up to hills where they met.)
HOW (CELL metre grid, the mean of the 4 m nodes)
  Rockfall: where a cell stands above its lowest neighbour by more than the rock's critical slope (hard rock 61 degrees,
  soft 39, from the coarse hardness Kc), RETREAT of the excess breaks off: the wall retreats. Of that rock, strength
  (the Scree slider: the share that stays as scree) becomes a packet. Highest first,
  each packet rolls down the steepest way while the ground is steeper than REPOSE; where it is gentler, it is laid down:
  the cell is raised until it stands REPOSE above its lowest neighbour (in a pit: up to that neighbour), the rest rolls
  on. So scree builds aprons at the angle of repose from the wall's foot outwards and fills hollows, and a packet
  never rises above where it came from. Onto the 4 m heights (bilinear): the walls lowered by the retreat, and where
  scree lies the ground filled up to the scree's surface (notches under it vanish).
USE
  scree.run(H, Wf, Hf, strength, ctx, Kc, g, rockfall, mask, debris)   -- debris: metres eroded per 4 m node
  (rock erosion, joints, runnels): it rolls off as scree too
]]

local grid = require "ultimate_terrain_generator::/scripts/ultimate_terrain_generator/core/grid.lua"

local M = {}
local floor, sqrt, max, min = math.floor, math.sqrt, math.max, math.min

M.CELL = 16         -- metres
M.CRIT_HARD = 1.8   -- m/m: critical slope of hard rock (61 degrees): steeper walls shed rock
M.CRIT_SOFT = 0.8   -- m/m: ... of soft rock (39 degrees)
M.RETREAT = 0.15    -- share of the excess over the critical slope that breaks off (on rock only: mask)
M.REPOSE = 0.65     -- m/m: angle of repose (33 degrees)
M.GATHER = 1.0      -- a source gives (its catchment on the runnel heights)^GATHER: the couloirs, where the rock of the
                    -- walls above gathers, give far more, the ridges less (the total stays the same)
M.MAX_STEPS = 400   -- cells a packet may roll
M.CONVERGE = 1      -- the packets find their way on the cell's mean lowered by this share towards its lowest 4 m node:
                    -- runnels and couloirs stay on the coarse grid and gather the scree (cones below them, not one apron)

function M.run(H, Wf, Hf, strength, ctx, Kc, g, rockfall, mask, debris)
	strength = strength or 0
	if not rockfall and strength <= 0 and not debris then return end
	local f = floor(M.CELL / 4)
	local w, h = floor((Wf - 1) / f) + 1, floor((Hf - 1) / f) + 1
	local n = w * h
	local C = M.CELL
	local Z, O = {}, {}
	for j = 0, h - 1 do
		for i = 0, w - 1 do
			local s, c, lo = 0, 0, math.huge
			for jj = j * f, min(Hf - 1, j * f + f - 1) do
				local row = jj * Wf + 1
				for ii = i * f, min(Wf - 1, i * f + f - 1) do
					local z = H[row + ii]
					s = s + z; c = c + 1
					if z < lo then lo = z end
				end
			end
			Z[j * w + i + 1] = s / c
			O[j * w + i + 1] = M.CONVERGE * (s / c - lo)
		end
	end
	local Z0 = {}
	for k = 1, n do Z0[k] = Z[k] end
	local DI, DJ = { -1, 0, 1, -1, 1, -1, 0, 1 }, { -1, -1, -1, 0, 0, 1, 1, 1 }
	local DD = {}
	for d = 1, 8 do DD[d] = (DI[d] ~= 0 and DJ[d] ~= 0) and C * 1.41421356 or C end
	-- rockfall: cells steeper than their rock holds to the lowest neighbour lose RETREAT of the excess; the scree
	-- sources, highest first
	local src = {}
	if rockfall then
		for j = 1, h - 2 do
			for i = 1, w - 2 do
				local k = j * w + i + 1
				local z = Z[k]
				if z > 2 then
					local lo, ld = math.huge, 1
					for d = 1, 8 do
						local zn = Z[k + DJ[d] * w + DI[d]]
						if zn < lo then lo, ld = zn, d end
					end
					local x, y = (i + 0.5) * C, (j + 0.5) * C
					local m = mask and grid.smoothstep(0.3, 0.8, grid.sample(mask, g.w, g.h, g.cell, x, y)) or 1
					local kh = Kc and grid.sample(Kc, g.w, g.h, g.cell, x, y) or 0.5
					local crit = M.CRIT_HARD + (M.CRIT_SOFT - M.CRIT_HARD) * (1 - min(1, max(0, kh)))
					local ex = (z - lo) - crit * DD[ld]
					if ex > 0 and m > 0 then src[#src + 1] = { k = k, z = z, e = M.RETREAT * ex * m } end
				end
			end
		end
		for _, s in ipairs(src) do Z[s.k] = Z[s.k] - s.e; s.v = s.e * strength end
	end
	-- the rock that erosion, joints and runnels took (debris, metres per 4 m node): per cell, a packet from there
	if debris and strength > 0 then
		local V = {}
		for k, v in pairs(debris) do
			local i, j = (k - 1) % Wf, floor((k - 1) / Wf)
			local kc = min(h - 1, floor(j / f)) * w + min(w - 1, floor(i / f)) + 1
			V[kc] = (V[kc] or 0) + v
		end
		for kc, v in pairs(V) do
			local e = v / (f * f)
			if e > 0.01 then src[#src + 1] = { k = kc, z = Z[kc], v = e * strength } end
		end
	end
	-- the catchments on the runnel heights (each cell passes its own and what it got to its steepest lower neighbour)
	if M.GATHER > 0 and #src > 0 then
		local ord, A = {}, {}
		for k = 1, n do ord[k] = k; A[k] = 1 end
		table.sort(ord, function(a, b) return Z[a] - O[a] > Z[b] - O[b] or (Z[a] - O[a] == Z[b] - O[b] and a < b) end)
		for _, k in ipairs(ord) do
			local ci, cj = (k - 1) % w, floor((k - 1) / w)
			if ci > 0 and cj > 0 and ci < w - 1 and cj < h - 1 then
				local zr, bs, bn = Z[k] - O[k], 0, nil
				for d = 1, 8 do
					local cn = k + DJ[d] * w + DI[d]
					local sl = (zr - Z[cn] + O[cn]) / DD[d]
					if sl > bs then bs, bn = sl, cn end
				end
				if bn then A[bn] = A[bn] + A[k] end
			end
		end
		local sv, sw = 0, 0
		for _, q in ipairs(src) do q.wg = A[q.k] ^ M.GATHER; sv = sv + q.v; sw = sw + q.v * q.wg end
		if sw > 0 then for _, q in ipairs(src) do q.v = q.v * q.wg * sv / sw end end
	end
	table.sort(src, function(a, b) return a.z > b.z or (a.z == b.z and a.k < b.k) end)
	local repose = M.REPOSE
	for q, s in ipairs(src) do
		-- a packet rolls down the steepest way; where it is laid down and some is left over, the rest fans out to the
		-- lower neighbours (by their drop), so scree builds cones, not columns. MAX_STEPS for each part
		local top = s.z
		local stack = { s.k, s.v }
		while #stack > 0 do
			local vol = stack[#stack]
			local c = stack[#stack - 1]
			stack[#stack], stack[#stack - 1] = nil, nil
			local steps = 0
			while vol >= 0.01 do
				steps = steps + 1
				local ci, cj = (c - 1) % w, floor((c - 1) / w)
				if ci == 0 or cj == 0 or ci == w - 1 or cj == h - 1 or Z[c] < 0.5 then vol = 0; break end -- (gone)
				if steps > M.MAX_STEPS then Z[c] = Z[c] + vol; vol = 0; break end -- (stays where it is)
				-- steepest way down and the lowest neighbour
				local bd, bs, ld, lz = 0, -math.huge, 0, math.huge
				for d = 1, 8 do
					local cn = c + DJ[d] * w + DI[d]
					local zn = Z[cn]
					local sl = (Z[c] - O[c] - zn + O[cn]) / DD[d] -- (the way: in the runnels)
					if sl > bs and zn < Z[c] then bs, bd = sl, d end -- (and downhill)
					if zn < lz then lz, ld = zn, d end
				end
				if bs > repose then
					c = c + DJ[bd] * w + DI[bd] -- rolls on
				else
					-- laid down: up to REPOSE above the lowest neighbour (in a pit: up to it), never above where it fell
					-- from
					local cap = (lz >= Z[c]) and (lz + 0.05) or (lz + repose * DD[ld]) -- (a pit: up to just above its rim)
					cap = min(cap, top - 1)
					local room = cap - Z[c]
					if room > 0 then
						local dz = min(vol, room)
						Z[c] = Z[c] + dz
						vol = vol - dz
					end
					if vol < 0.01 then break end
					-- the rest fans out to the lower neighbours (filled up to where it fell from: only those below that)
					local wsum, wt = 0, {}
					for d = 1, 8 do
						local zn = Z[c + DJ[d] * w + DI[d]]
						local dr = (Z[c] - zn) / DD[d]
						if dr > 0 and zn < top - 1 then wt[d] = dr; wsum = wsum + dr end
					end
					if wsum == 0 and Z[c] >= top - 1 then vol = 0; break -- (nowhere lower to go: the rest is lost)
					elseif wsum == 0 then c = c + DJ[ld] * w + DI[ld] -- (a pit: on to its lowest rim)
					else
						for d, dr in pairs(wt) do
							local part = vol * dr / wsum
							if part >= 0.05 then stack[#stack + 1] = c + DJ[d] * w + DI[d]; stack[#stack + 1] = part
							else Z[c] = Z[c] + part end
						end
						vol = 0
					end
				end
			end
		end
		if ctx and ctx.tick and q % 20000 == 0 then ctx.tick() end
	end
	-- add to the 4 m heights (bilinear on the change)
	local R = {}
	local any = false
	for k = 1, n do R[k] = Z[k] - Z0[k]; if R[k] > 0.01 or R[k] < -0.01 then any = true end end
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
			local d = grid.bilerp(R, w, k, tx, ty)
			if d < -0.01 then H[row + i] = H[row + i] + d -- (the wall retreats)
			elseif d > 0.01 then
				-- scree fills up to its surface (the cell's mean height plus the scree): notches and runnels under it
				-- vanish, the scree has a smooth surface of its own
				H[row + i] = max(H[row + i], grid.bilerp(Z, w, k, tx, ty))
			end
		end
	end
end

return M
