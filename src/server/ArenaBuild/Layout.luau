--!nocheck
-- The arena layout: island shape, level of every ground cell, stairs, ramps, fight floor and paths.
-- Everything else reads from here, so the pieces always line up.

local Lib = require(script.Parent.Lib)
local CELL, HALF, Y = Lib.CELL, Lib.HALF, Lib.Y
local hash = Lib.hash

local Layout = {}

-- fight floor (concrete octagon with the spawn emblem) in the middle of the Meadow
-- Placed so its two north pillars flank the foot of the Grand Stairs (in place of the stairs' own pedestals) and the
-- side stairs climb straight off its west and east faces, between the side pillars (owner request 2026-12-12).
Layout.Plaza = { x = 0, n = -27, r = 32 } -- r = distance from centre to each flat side

-- stairs: dir = the way you walk going up; a0 = where the bottom step starts on that axis; w0..w1 = width
local TREAD = 2
Layout.TREAD = TREAD
Layout.Stairs = {
	{
		name = "GrandStairs",
		low = Y.Meadow,
		rise = Y.L2 - Y.Meadow,
		dir = "N",
		a0 = 54 - (Y.L2 - Y.Meadow) * TREAD,
		w0 = -12,
		w1 = 12,
	},
	{
		name = "WestStairs",
		low = Y.Meadow,
		rise = Y.L1 - Y.Meadow,
		dir = "W",
		a0 = -54 + (Y.L1 - Y.Meadow) * TREAD,
		w0 = -34,
		w1 = -20,
	},
	{
		name = "EastStairs",
		low = Y.Meadow,
		rise = Y.L1 - Y.Meadow,
		dir = "E",
		a0 = 54 - (Y.L1 - Y.Meadow) * TREAD,
		w0 = -34,
		w1 = -20,
	},
	{
		name = "GardenTempleStairs",
		low = Y.L1,
		rise = Y.L2 - Y.L1,
		dir = "N",
		a0 = 54 - (Y.L2 - Y.L1) * TREAD,
		w0 = -84,
		w1 = -70,
	},
	{
		name = "BambooTempleStairs",
		low = Y.L1,
		rise = Y.L2 - Y.L1,
		dir = "N",
		a0 = 54 - (Y.L2 - Y.L1) * TREAD,
		w0 = 70,
		w1 = 84,
	},
	-- the two former grass ramps, now stone stairs (owner 2026-12-12)
	{
		name = "WestSouthStairs",
		low = Y.Meadow,
		rise = Y.L1 - Y.Meadow,
		dir = "N",
		a0 = -48 - (Y.L1 - Y.Meadow) * TREAD,
		w0 = -104,
		w1 = -82,
	},
	{
		name = "EastSouthStairs",
		low = Y.Meadow,
		rise = Y.L1 - Y.Meadow,
		dir = "N",
		a0 = -54 - (Y.L1 - Y.Meadow) * TREAD,
		w0 = 82,
		w1 = 104,
	},
}
-- ramps: earth slopes, low end south
Layout.Ramps = {} -- none: both ramps became stairs

-- rectangle (local x0, x1, n0, n1) that a stair covers, side walls included
function Layout.stairRect(s, pad)
	pad = pad or 0
	local run = s.rise * TREAD
	if s.dir == "N" then
		return s.w0 - 2 - pad, s.w1 + 2 + pad, s.a0 - pad, s.a0 + run + pad
	elseif s.dir == "W" then
		return s.a0 - run - pad, s.a0 + pad, s.w0 - 2 - pad, s.w1 + 2 + pad
	else
		return s.a0 - pad, s.a0 + run + pad, s.w0 - 2 - pad, s.w1 + 2 + pad
	end
end

-- walking routes (local x, n). Nothing is drawn on them any more (owner removed the paths 2026-12-12); they only
-- keep trees, bushes and rocks off the main routes so every stair, ramp and the bridge stays reachable.
Layout.Paths = {
	{ { 0, -103 }, { 0, -60 } }, -- arrival -> fight floor
	{ { 0, 4 }, { 0, 10 } }, -- fight floor -> Grand Stairs
	{ { -30, -27 }, { -36, -27 } }, -- fight floor -> West Stairs
	{ { 30, -27 }, { 36, -27 } }, -- fight floor -> East Stairs
	{ { -26, -52 }, { -60, -66 }, { -84, -77 }, { -93, -75 }, { -93, -71 } },
	{ { 26, -52 }, { 62, -70 }, { 84, -83 }, { 93, -81 }, { 93, -77 } },
	{ { -56, -27 }, { -63, -10 }, { -67, 0 }, { -73, 6 } },
	{ { -120, 6 }, { -122, -8 }, { -112, -19 } },
	{ { -74, 9 }, { -77, 19 }, { -77, 29 } },
	{ { -93, -47 }, { -96, -38 } },
	{ { 56, -27 }, { 63, -10 }, { 74, 17 }, { 77, 29 } },
	{ { 93, -53 }, { 80, -34 }, { 62, -27 }, { 56, -27 } },
	{ { 0, 56 }, { 0, 86 } },
	{ { -77, 56 }, { -70, 62 }, { -16, 62 }, { -12, 57 }, { -3, 56.5 } },
	{ { 77, 56 }, { 70, 62 }, { 16, 62 }, { 12, 57 }, { 3, 56.5 } },
}

-- island shape
local P = 2.6
function Layout.edgeInfo(x, n)
	local ang = math.atan2(n, x)
	local R = 136 + math.noise(math.cos(ang) * 1.4 + Lib.SEED, math.sin(ang) * 1.4, 1.7) * 18
	local r = (math.abs(x) ^ P + math.abs(n) ^ P) ^ (1 / P)
	return r, R
end

local function inRange(v, a, b)
	return v >= a and v <= b
end
local function nearL2Stairs(x)
	return math.abs(x) < 20 or math.abs(x + 77) < 13 or math.abs(x - 77) < 13
end

local function levelAt(x, n, i, j)
	local jag = hash(i * 3.1, j * 1.7) > 0.62
	local l2Front = 54 - ((jag and not nearL2Stairs(x)) and CELL or 0)
	if n > l2Front then
		return Y.L2, "Temple"
	end
	local wEdge = -54 + ((jag and not inRange(n, -42, -12)) and CELL or 0)
	local wSouth = -48 - ((jag and not inRange(x, -108, -78)) and CELL or 0)
	if x < wEdge and n >= wSouth then
		if (x + 96) ^ 2 + (n - 6) ^ 2 < 18 ^ 2 then
			return Y.Pond, "Pond"
		end
		return Y.L1, "Garden"
	end
	local eEdge = 54 - ((jag and not inRange(n, -42, -12)) and CELL or 0)
	local eSouth = -54 - ((jag and not inRange(x, 78, 108)) and CELL or 0)
	if x > eEdge and n >= eSouth then
		return Y.L1, "Bamboo"
	end
	return Y.Meadow, "Meadow"
end

-- cells[j][i] = { top, bottom, region, x, n, i, j } or nil (no ground)
Layout.N = math.floor(2 * HALF / CELL)
local N = Layout.N
local cells = {}
for j = 0, N - 1 do
	cells[j] = {}
	for i = 0, N - 1 do
		local x = -HALF + (i + 0.5) * CELL
		local n = -HALF + (j + 0.5) * CELL
		local r, R = Layout.edgeInfo(x, n)
		if r < R + (hash(i, j) - 0.5) * 10 then
			local top, region = levelAt(x, n, i, j)
			local inner = math.clamp(R - r, 0, 70)
			local depth = 10 + inner * 0.7 + hash(i * 2.3, j * 0.9) * 10
			depth = math.ceil(depth / 8) * 8
			cells[j][i] =
				{ top = top, bottom = Y.Meadow - depth, region = region, x = x, n = n, i = i, j = j, edgeDist = R - r }
		end
	end
end
Layout.cells = cells

function Layout.cell(i, j)
	local row = cells[j]
	return row and row[i]
end

function Layout.cellAtPos(x, n)
	local i = math.floor((x + HALF) / CELL)
	local j = math.floor((n + HALF) / CELL)
	return Layout.cell(i, j)
end

function Layout.inPlaza(x, n, pad)
	local p = Layout.Plaza
	local r = p.r + (pad or 0)
	local dx, dn = math.abs(x - p.x), math.abs(n - p.n)
	return dx <= r and dn <= r and dx + dn <= r * 1.4142
end

local function distToSeg(px, pn, ax, an, bx, bn)
	local vx, vn = bx - ax, bn - an
	local t = math.clamp(((px - ax) * vx + (pn - an) * vn) / (vx * vx + vn * vn), 0, 1)
	local cx, cn = ax + vx * t, an + vn * t
	return math.sqrt((px - cx) ^ 2 + (pn - cn) ^ 2)
end

function Layout.onPath(x, n, width)
	for _, path in Layout.Paths do
		for k = 1, #path - 1 do
			local a, b = path[k], path[k + 1]
			if distToSeg(x, n, a[1], a[2], b[1], b[2]) < (width or 3) then
				return true
			end
		end
	end
	return false
end

function Layout.inStairsOrRamp(x, n, pad)
	for _, s in Layout.Stairs do
		local x0, x1, n0, n1 = Layout.stairRect(s, pad)
		if x >= x0 and x <= x1 and n >= n0 and n <= n1 then
			return true
		end
	end
	for _, rp in Layout.Ramps do
		local p = pad or 0
		if x >= rp.x0 - 3 - p and x <= rp.x1 + 3 + p and n >= rp.nLow - p and n <= rp.nHigh + p then
			return true
		end
	end
	return false
end

-- true if a prop or decoration must not go here (walk space)
function Layout.blocked(x, n, pad)
	pad = pad or 0
	return Layout.inPlaza(x, n, 3 + pad) or Layout.inStairsOrRamp(x, n, 2 + pad) or Layout.onPath(x, n, 2.5 + pad)
end

-- floor height (local y) of the ground grid at (x, n), or nil
function Layout.top(x, n)
	local c = Layout.cellAtPos(x, n)
	return c and c.top or nil
end

return Layout
