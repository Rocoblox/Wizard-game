--!nocheck
-- Stairs: 1-stud stone steps (hollow underneath, they break in Phase 2) between stepped stone cheek walls;
-- ramps: grass slopes with stone side walls.

local Lib = require(script.Parent.Lib)
local Layout = require(script.Parent.Layout)
local C, M, Y = Lib.C, Lib.M, Lib.Y
local r, pick, shade = Lib.r, Lib.pick, Lib.shade

local Stairs = {}
local TREAD = Layout.TREAD

-- local (x, n) of a point t studs along the stair (from its foot) and w across it, plus box sizes
local function place(s, t, w)
	if s.dir == "N" then
		return w, s.a0 + t
	elseif s.dir == "W" then
		return s.a0 - t, w
	else
		return s.a0 + t, w
	end
end
local function sizes(s, along, across, h)
	if s.dir == "N" then
		return across, h, along
	else
		return along, h, across
	end
end

local BRICK = 0.45 -- breakable stone bricks on top of each step
local BASE_H = 1 -- the solid concrete step underneath
local CONCRETE = Color3.fromRGB(150, 148, 146)

local function buildStair(parent, s)
	local m = Lib.model(s.name, parent, { Breakable = true, PieceMode = "parts" }) -- only the steps break
	local width = s.w1 - s.w0
	local mid = (s.w0 + s.w1) / 2
	for k = 1, s.rise do
		local top = s.low + k
		local t = (k - 0.5) * TREAD
		-- each step is split into blocks about 4 studs wide, so a small hit knocks out one block, not the
		-- whole step (Phase 2 breaking); the darker nosing sits inside its block and breaks with it
		-- solid concrete step under the bricks (never breaks): a broken brick only leaves a shallow dip, so
		-- people can always still climb (owner 2026-12-12)
		do
			local x, n = place(s, t, mid)
			local sx, sy, sn = sizes(s, TREAD + 0.02, width, BASE_H)
			Lib.at(m, "StepBase", x, top - BRICK - BASE_H / 2, n, sx, sy, sn, shade(CONCRETE, 0.02), M.Concrete)
		end
		local segs = math.max(1, math.ceil(width / 4))
		local sw = width / segs
		local color = shade(pick(C.StoneWarm), 0.03)
		for q = 1, segs do
			local wc = s.w0 + (q - 0.5) * sw
			local x, n = place(s, t, wc)
			local sx, sy, sn = sizes(s, TREAD + 0.02, sw - 0.06, BRICK)
			local step = Lib.at(m, "Step" .. k, x, top - BRICK / 2, n, sx, sy, sn, shade(color, 0.015), M.Slate)
			step:SetAttribute("Toughness", 1)
			local fx, fn = place(s, (k - 1) * TREAD + 0.15, wc)
			local nx, ny, nn = sizes(s, 0.3, sw - 0.1, 0.14)
			Lib.at(
				step,
				"Nosing",
				fx,
				top + 0.02,
				fn,
				nx,
				ny,
				nn,
				shade(C.Stone[4], 0.03),
				M.Slate,
				0,
				0,
				0,
				{ Collide = false, Shadow = false }
			)
		end
		-- stepped cheek walls on both sides
		for _, wv in { s.w0 - 1, s.w1 + 1 } do
			local post = k % 4 == 0 or k == s.rise
			local cw = post and 2.6 or 2
			local h = top - s.low + (post and 1.8 or 1.2)
			local cx, cn = place(s, t, wv)
			local bx, by, bn = sizes(s, TREAD + 0.04, cw, h)
			Lib.at(m, "Cheek", cx, s.low + h / 2, cn, bx, by, bn, shade(pick(C.Stone), 0.035), M.Slate)
			if post then
				local px, py, pn = sizes(s, TREAD + 0.6, cw + 0.6, 0.5)
				Lib.at(m, "CheekCap", cx, s.low + h + 0.25, cn, px, py, pn, shade(C.StoneDark, 0.03), M.Slate)
			end
		end
	end
	-- pedestals at the foot (not on the Meadow stairs: the fight floor's pillars stand there instead)
	for _, wv in
		((s.name == "GrandStairs" or s.name == "WestStairs" or s.name == "EastStairs") and {} or {
			s.w0 - 1.3,
			s.w1 + 1.3,
		})
	do
		local x, n = place(s, -1, wv)
		Lib.at(m, "Pedestal", x, s.low + 1, n, 3.2, 2, 3.2, shade(C.StoneDark, 0.03), M.Slate)
		Lib.at(m, "PedestalCap", x, s.low + 2.3, n, 3.8, 0.6, 3.8, shade(pick(C.Stone), 0.03), M.Slate)
	end
	return m
end

local function buildRamp(parent, rp)
	local m = Lib.model(rp.name, parent, { Breakable = false })
	local run, h = rp.nHigh - rp.nLow, rp.high - rp.low
	local center = Lib.W((rp.x0 + rp.x1) / 2, rp.low + h / 2, (rp.nLow + rp.nHigh) / 2)
	local cf = CFrame.lookAt(center, center + Vector3.new(0, 0, 1)) -- low end faces south
	Lib.part(m, "Slope", Vector3.new(rp.x1 - rp.x0, h, run), cf, pick(C.Grass), M.Grass, { Class = "WedgePart" })
	-- stone side walls following the slope
	local segs = 6
	for k = 1, segs do
		local n0 = rp.nLow + (k - 1) / segs * run
		local n1 = rp.nLow + k / segs * run
		local top = rp.low + k / segs * h + 1
		for _, x in { rp.x0 - 1, rp.x1 + 1 } do
			Lib.box(m, "Side", x - 1, x + 1, rp.low - 1, top, n0, n1 + 0.02, shade(pick(C.Stone), 0.035), M.Slate)
		end
	end
	return m
end

function Stairs.build(arena)
	local f = Lib.folder("Stairs", arena)
	for _, s in Layout.Stairs do
		buildStair(f, s)
	end
	for _, rp in Layout.Ramps do
		buildRamp(f, rp)
	end
	return f
end

return Stairs
