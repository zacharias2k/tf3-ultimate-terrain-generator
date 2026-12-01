--[[
sediment.lua - small hollows filled with sediment (pure Lua 5.2): pipeline, last step before the report.

WHY
  The rock and ice steps leave small closed hollows: puddles on low ground, holes high up. In nature scree and gravel
  come to rest in them, so they fill up to their spill point.
HOW
  The 4 m map in TILE x TILE metre tiles with a MARGIN all round. Per tile, a priority flood from the tile's border and
  from the big water (sea, lakes, rivers: below-0 regions larger than BIG nodes, found over the whole map first) raises
  every closed hollow to its spill height (plus a slight fall, so it drains); a hollow deeper than FILL_MAX keeps its
  bottom and is filled only FILL_MAX up (a lake basin, not sediment). Against the walls the fill rises as scree ramps
  at the angle of repose; flat only in the middle. Only the tile's interior is written. Only raises.
USE
  sediment.run(H, Wf, Hf, strength, ctx, scree)   -- strength 0: returns at once; scree: the Scree slider
]]

local grid = require "ultimate_terrain_generator::/scripts/ultimate_terrain_generator/core/grid.lua"

local M = {}
local floor, max, min = math.floor, math.max, math.min
local push, pop = grid.heapPush, grid.heapPop

M.TILE = 512        -- metres
M.MARGIN = 128      -- metres
M.FILL_MAX = 30     -- metres: deeper hollows are filled only this far (x strength)
M.BIG = 2000        -- nodes (4 m): below-0 regions this large are water, not hollows (a puddle is up to 50 x 64 m^2)
M.SCREE_SLOPE = 0.62 -- m/m: scree ramps against the walls (angle of repose)
M.LOW = 25          -- metres: hollows with their spill point below this are always filled to the brim (puddles)
M.FILL_SHARE = 0.6  -- share of a hollow's depth filled where no scree ramp reaches (x Scree, at most all)
M.FALL = 0.06       -- metres per node (1.5 %): the fill falls towards its spill point like a scree fan

function M.run(H, Wf, Hf, strength, ctx, scree)
	if not strength or strength <= 0 then return end
	local n = Wf * Hf
	-- 1. the big water: below-0 regions over BIG nodes (4-neighbour flood)
	local water, seen = {}, {}
	for k0 = 1, n do
		if H[k0] < 0 and not seen[k0] then
			local stack, comp = { k0 }, {}
			seen[k0] = true
			while #stack > 0 do
				local c = stack[#stack]
				stack[#stack] = nil
				comp[#comp + 1] = c
				local i, j = (c - 1) % Wf, floor((c - 1) / Wf)
				if i > 0 and not seen[c - 1] and H[c - 1] < 0 then seen[c - 1] = true; stack[#stack + 1] = c - 1 end
				if i < Wf - 1 and not seen[c + 1] and H[c + 1] < 0 then seen[c + 1] = true; stack[#stack + 1] = c + 1 end
				if j > 0 and not seen[c - Wf] and H[c - Wf] < 0 then seen[c - Wf] = true; stack[#stack + 1] = c - Wf end
				if j < Hf - 1 and not seen[c + Wf] and H[c + Wf] < 0 then seen[c + Wf] = true; stack[#stack + 1] = c + Wf end
			end
			if #comp >= M.BIG then for _, c in ipairs(comp) do water[c] = true end end
			if ctx and ctx.tick and #comp > 65536 then ctx.tick() end
		end
	end
	seen = nil
	-- 2. per tile: priority flood
	local T, MG = floor(M.TILE / 4), floor(M.MARGIN / 4)
	local fillMax = M.FILL_MAX * strength
	local DI, DJ = { -1, 0, 1, -1, 1, -1, 0, 1 }, { -1, -1, -1, 0, 0, 1, 1, 1 }
	for tj = 0, Hf - 1, T do
		for ti = 0, Wf - 1, T do
			local i0, i1 = max(0, ti - MG), min(Wf - 1, ti + T - 1 + MG)
			local j0, j1 = max(0, tj - MG), min(Hf - 1, tj + T - 1 + MG)
			-- quick skip: no node lower than all its 8 neighbours in the interior
			local anyPit = false
			for j = max(1, tj), min(Hf - 2, tj + T - 1) do
				local row = j * Wf + 1
				for i = max(1, ti), min(Wf - 2, ti + T - 1) do
					local k = row + i
					local z = H[k]
					if not water[k] and z < H[k - 1] and z < H[k + 1] and z < H[k - Wf] and z < H[k + Wf]
						and z < H[k - Wf - 1] and z < H[k - Wf + 1] and z < H[k + Wf - 1] and z < H[k + Wf + 1] then
						anyPit = true; break
					end
				end
				if anyPit then break end
			end
			if anyPit then
				local F, done = {}, {}
				local hk, hv = {}, {}
				for j = j0, j1 do
					for i = i0, i1 do
						local k = j * Wf + i + 1
						if i == i0 or i == i1 or j == j0 or j == j1 or water[k] then
							F[k] = H[k]; done[k] = true; push(hk, hv, H[k], k)
						end
					end
				end
				while #hk > 0 do
					local z, c = pop(hk, hv)
					local ci, cj = (c - 1) % Wf, floor((c - 1) / Wf)
					for d = 1, 8 do
						local ni, nj = ci + DI[d], cj + DJ[d]
						if ni >= i0 and ni <= i1 and nj >= j0 and nj <= j1 then
							local nk = nj * Wf + ni + 1
							if not done[nk] then
								done[nk] = true
								local f = max(H[nk], z + M.FALL)
								F[nk] = f
								push(hk, hv, f, nk)
							end
						end
					end
				end
				-- the fill's level (deeper hollows only FILL_MAX up from their own height)
				for k, f in pairs(F) do
					if f > H[k] + 0.01 then F[k] = min(f, H[k] + fillMax) else F[k] = nil end
				end
				-- C: the scree surface falling at SCREE_SLOPE from every unfilled node into the filled ones (two chamfer
				-- sweeps each way): the fill rises against the walls as scree ramps, flat only in the middle
				local C = {}
				local d1, d2 = M.SCREE_SLOPE * 4, M.SCREE_SLOPE * 4 * 1.41421356
				for j = j0, j1 do
					for i = i0, i1 do
						local k = j * Wf + i + 1
						C[k] = F[k] and -math.huge or H[k]
					end
				end
				for _ = 1, 2 do
					for j = j0, j1 do
						for i = i0, i1 do
							local k = j * Wf + i + 1
							if F[k] then
								local v = C[k]
								if i > i0 and C[k - 1] - d1 > v then v = C[k - 1] - d1 end
								if j > j0 then
									if C[k - Wf] - d1 > v then v = C[k - Wf] - d1 end
									if i > i0 and C[k - Wf - 1] - d2 > v then v = C[k - Wf - 1] - d2 end
									if i < i1 and C[k - Wf + 1] - d2 > v then v = C[k - Wf + 1] - d2 end
								end
								C[k] = v
							end
						end
					end
					for j = j1, j0, -1 do
						for i = i1, i0, -1 do
							local k = j * Wf + i + 1
							if F[k] then
								local v = C[k]
								if i < i1 and C[k + 1] - d1 > v then v = C[k + 1] - d1 end
								if j < j1 then
									if C[k + Wf] - d1 > v then v = C[k + Wf] - d1 end
									if i < i1 and C[k + Wf + 1] - d2 > v then v = C[k + Wf + 1] - d2 end
									if i > i0 and C[k + Wf - 1] - d2 > v then v = C[k + Wf - 1] - d2 end
								end
								C[k] = v
							end
						end
					end
				end
				for j = tj, min(Hf - 1, tj + T - 1) do
					local row = j * Wf + 1
					for i = ti, min(Wf - 1, ti + T - 1) do
						local k = row + i
						local f = F[k]
						-- the scree surface up to the fill's level at most (fills, never raises); where it does not reach,
						-- FILL_SHARE of the way (more with more scree; low hollows to the brim: no puddles)
						if f then
							local share = f < M.LOW and 1 or min(1, M.FILL_SHARE * max(1, scree or 1))
							local fl = H[k] + (f - H[k]) * share
							H[k] = max(H[k], min(f, max(C[k], fl)))
						end
					end
				end
			end
			if ctx and ctx.tick then ctx.tick() end
		end
	end
end

return M
