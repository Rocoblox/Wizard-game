-- Glacier Wall look (Epic wave 3, Frost + Earth + Wall: "wall that stops spells and players, made of Glacier";
-- Launch, Slow). Server: Forms/Wall.luau (WallUp with RiseHit: whoever stands where it bursts up is launched; it
-- slides forward, W-039, touching it slows; WallCrash with Crash.Burst: the instant it stops, W-046, it bursts
-- outward). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Glacier's palette and pieces
-- (Fx/GlacierKit.luau), its own shape: not a slab, a RAMPART of tall glacier spikes packed side by side bursting out
-- of the ground in one line, that scrapes forward over the floor and then bursts outward in a spray of spikes.
-- Nothing bright near the caster: the ice is blue-white and see-through with only a faint inner light.
--
-- In plain words, phase by phase:
--   charge   (pose "GlacierWall": a crouch, both palms pressed on the ground, then heaved up) frost creeps out along
--            the line where the wall will rise, the ground there trembles, stones and ice hang round the caster.
--   rise     a white flash along the base; on frame one the rampart stands: a row of tall glacier spikes (leaning a
--            little this way and that), shorter spikes jutting out of both faces at its foot, rock and dirt thrown
--            up all along the line, dust rolling out; bodies standing there are launched.
--   advance  it scrapes forward over the floor, leaving a frosted strip behind it, kicking up dust and ice chips at
--            its foot; anyone it runs into is shoved and slowed.
--   burst    (Crash.Burst) the instant it stops the ice groans and heats (Crash.Fall s), then bursts: the rampart
--            shatters and a spray of spikes thrusts out of the ground round it, leaning outward, a short world dim,
--            rock and dirt thrown up, dust rolling out to the burst's reach; bodies within it are launched. The
--            spray stands ~0.9 s, then bursts in its turn.
--   hit      ice chips and frost burst off the body; it flashes glacier blue (once a second).
--
-- Interface: GlacierWall.charge(data, windUp) (Fx/Charge.luau OWN), up(data) / crash(data, state) (Fx/Wall.luau Own),
-- GlacierWall.hit(point, el, data) (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local WallMove = require(script.Parent.WallMove)
local GK = require(script.Parent.GlacierKit)

local GlacierWall = {}

local SPRAY_HOLD = 0.9 -- seconds the burst's spray of spikes stands

-- ===== charge: frost along the wall's line =====

function GlacierWall.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local _, spell = Common.element(data.spell)
	local aim: Vector3? = data.aim
	local look = if aim then Vector3.new(aim.X - root.Position.X, 0, aim.Z - root.Position.Z) else Vector3.zero
	if look.Magnitude < 0.5 then
		look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	end
	look = look.Unit
	local center = root.Position + look * spell.Distance
	local side = look:Cross(Vector3.yAxis).Unit
	local w: number = spell.Width
	return GK.groundCharge(data, windUp, {
		radius = 3.5,
		floaters = 5,
		points = function()
			local pts = {}
			local n = 5
			for i = 1, n do
				local x = ((i - 0.5) / n - 0.5) * w
				local g = Frost.groundUnder(center + side * x, char, 8)
				table.insert(pts, g)
			end
			return pts
		end,
	})
end

-- ===== the rampart =====

function GlacierWall.up(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local w, h = size.X, size.Y
	local m = WallMove.new(data)
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new(cf.Position, mine)
	local lod = budget.lod
	local up = cf.UpVector
	local look = cf.LookVector
	local right = cf.RightVector
	local basePos = (cf * CFrame.new(0, -h / 2, 0)).Position
	local spikes: { { c: any, rel: CFrame } } = {}
	local state = {} :: any
	state.mover = m

	-- frame one: a white flash along the base, the sound of it bursting up
	Frost.groundFlash(basePos, up, w * 0.8)
	Kit.starFlash(basePos + up * 1.5, el.Core, 8, 2)
	Common.sound("WallUp", basePos)
	Common.sound("PillarRise", basePos)
	Common.shake(if mine then 0.3 else 0.15, 0.25, basePos, 35)

	-- the row of tall glacier spikes, packed side by side (relative to the upright wall frame's bottom centre)
	local bottom = CFrame.new(0, -h / 2, 0)
	local cols = math.clamp(math.floor(w / (if lod >= 0.5 then 1.7 else 2.4)), 5, 9)
	for i = 1, cols do
		local x = ((i - 0.5) / cols - 0.5) * w + (math.random() - 0.5) * 0.4
		local leanF = math.rad((math.random() - 0.5) * 18)
		local leanS = math.rad((math.random() - 0.5) * 14)
		local tall = h * (0.78 + math.random() * 0.3) * (if i == 1 or i == cols then 0.8 else 1)
		local rel = bottom
			* CFrame.new(x, -0.8, 0)
			* CFrame.Angles(leanF, 0, leanS)
			* CFrame.Angles(0, math.random() * 6.28, 0)
		local c = GK.spike(if i % 3 == 0 then "CrystalSpireB" else "GlacierSpike", cf * rel, tall, 1.15)
		if c then
			table.insert(spikes, { c = c, rel = rel })
		end
	end
	-- shorter spikes jutting out of both faces at its foot
	local feet = if lod >= 0.5 then 6 else 3
	for i = 1, feet do
		local x = ((i - 0.5) / feet - 0.5) * w * 0.9
		local face = if i % 2 == 0 then 1 else -1
		local e = math.rad(40 + math.random() * 15)
		local rel = bottom
			* CFrame.new(x, -0.4, face * 0.9)
			* CFrame.Angles(face * (math.pi / 2 - e), 0, 0)
			* CFrame.Angles(0, math.random() * 6.28, 0)
		local c = GK.spike(if i % 2 == 0 then "CrystalShardC" else "CrystalSpireB", cf * rel, h * 0.32, 1)
		if c then
			table.insert(spikes, { c = c, rel = rel })
		end
	end
	-- rock and dirt thrown up all along the line, dust rolling out
	Kit.afterFrames(1, function()
		local calls = {}
		for k = 1, 3 do
			local p = basePos + right * ((k - 2) * w * 0.33)
			calls[k] = function()
				GK.foot(p, up, 1.2, el, budget, { dir = look })
			end
		end
		Kit.spread(calls, 2)
		Earth.dustRoll(basePos, up, w * 0.6, { color = GK.DUST, budget = budget })
	end)

	-- the spikes ride the wall as it slides (it scrapes along the ground: no wave-like lean for ice)
	local following = true
	Kit.every(function()
		if not following then
			return false
		end
		local now = m.cf()
		for _, s in ipairs(spikes) do
			if s.c.part.Parent then
				s.c.setBase(now * s.rel)
			end
		end
		return true
	end)
	-- the scrape: a frosted strip left behind, dust and chips kicked up at the foot while it moves
	local nextScrape = 0
	Kit.every(function(_dt, t)
		if not following or not m.moving() then
			return following and t < 0.3
		end
		if t >= nextScrape then
			nextScrape = t + 0.15
			local base = (m.cf() * CFrame.new(0, -h / 2, 0)).Position
			Kit.groundMark("frost", base, up, w * 0.55, { el = el, life = 2.6, budget = budget })
			Kit.flipBurst(base + look * 1.2 + up * 0.4, "DustBurst", 1, {
				Color = ColorSequence.new(GK.DUST),
				Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
				Speed = NumberRange.new(2, 5),
				SpreadAngle = Vector2.new(50, 50),
				Lifetime = NumberRange.new(0.4, 0.6),
			}, { budget = budget })
		end
		return true
	end)

	function state.crash(d)
		if state.crashed then
			return
		end
		state.crashed = true
		local fall = math.max(d.fall or 0.2, 0.1)
		local burst: number = d.burst or math.max(w, h)
		local final: CFrame = d.cframe or m.cf()
		following = false
		m.stop()
		for _, s in ipairs(spikes) do -- held where it stopped
			if s.c.part.Parent then
				s.c.setBase(final * s.rel)
				Frost.heatUp(s.c, fall)
			end
		end
		Common.sound("PillarWarn", final.Position)
		Common.shake(0.12, fall, final.Position, 30)
		task.delay(fall, function()
			local gp = (final * CFrame.new(0, -h / 2, 0)).Position
			local g = Kit.findGround(gp + up * 2, up, 6)
			if g then
				gp = g.position
			end
			-- the rampart shatters
			local parts = {}
			for _, s in ipairs(spikes) do
				table.insert(parts, s.c.part)
			end
			Kit.removeInOrder(parts, 0.012, "ice", { el = el, color = Frost.ICE, core = Frost.EDGE })
			for k = 1, 3 do
				Frost.shatter(
					(final * CFrame.new((k - 2) * w * 0.3, 0, 0)).Position,
					up,
					if lod >= 0.5 then 3 else 2,
					0.8,
					22
				)
			end
			-- a spray of spikes thrusts out of the ground round it, leaning outward
			Frost.groundFlash(gp, up, burst * 1.2)
			Kit.starFlash(gp + up * 3, el.Core, 9, 2)
			Kit.stage({ from = gp, hold = 0.12, worldOnly = true, world = 0.2, tint = el.Light, desaturate = 0.1 })
			Kit.floorLight(gp, el.Light, burst * 1.6, 2, 0.8)
			local fwd = final.LookVector
			local side = final.RightVector
			local made = {}
			local n = if lod >= 1 then 10 elseif lod >= 0.5 then 7 else 5
			for i = 1, n do
				local x = ((i - 0.5) / n - 0.5) * w
				local face = if i % 2 == 0 then 1 else -1
				local out = (fwd * face + side * (x / w) * 0.8).Unit
				local spot = gp + side * x + fwd * face * (1.5 + math.random() * burst * 0.25)
				local sg, sn = Frost.groundUnder(spot + up * 4, nil, 10)
				local e = math.rad(50 + math.random() * 15)
				local c = GK.spike(
					if i % 3 == 0 then "CrystalSpireB" else "GlacierSpike",
					Mesh.along(sg - sn * 0.6, (out * math.cos(e) + sn * math.sin(e)).Unit, math.random() * 6.28),
					5 + math.random() * 2.5,
					0.95
				)
				if c then
					table.insert(made, c)
				end
			end
			local calls = {}
			for k = 1, 3 do
				local p = gp + side * ((k - 2) * w * 0.35)
				calls[k] = function()
					GK.foot(p, up, 1.3, el, Kit.budget.new(p, mine))
				end
			end
			Kit.spread(calls, 2)
			Earth.dustRoll(gp, up, burst, { color = GK.DUST })
			Frost.frostSheet(gp, up, burst * 1.8, SPRAY_HOLD + 2, el)
			Common.sound("WallBreak", gp)
			Common.sound("ShardImpact", gp)
			Common.shake(if mine then 0.5 else 0.2, 0.3, gp, 45)
			GK.release(made, SPRAY_HOLD, el, gp, mine)
		end)
		task.delay(fall + 3, function() -- safety
			for _, s in ipairs(spikes) do
				if s.c.part.Parent then
					s.c.part:Destroy()
				end
			end
		end)
	end
	return state
end

-- ===== the burst (server "WallCrash") =====

function GlacierWall.crash(data, state)
	if state and state.crash then
		state.crash(data)
		return
	end
	-- no wall drawn here (joined late): just the burst
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	task.delay(data.fall or 0.2, function()
		local p = (cf * CFrame.new(0, -size.Y / 2, 0)).Position
		local made = GK.cluster(p, Vector3.yAxis, { el = el, budget = Kit.budget.new(p), len = 5, n = 4, size = 1.3 })
		GK.release(made, SPRAY_HOLD, el, p)
	end)
end

-- ===== a struck body =====

function GlacierWall.hit(point: Vector3, el, data)
	GK.hit(point, el, data)
end

return GlacierWall
