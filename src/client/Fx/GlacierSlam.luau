-- Glacier Slam look (Epic, Frost + Earth + Slam: "ground pound around you, made of Glacier"; Launch, Slow).
-- Server: Forms/Slam.luau with option RingSpeed (each body is hit when the ice reaches it). Epic pilot brief
-- (Docs/VfxReference/EPIC_PILOT_BRIEF.md). Glacier's palette and pieces (glacier spikes that pop white-hot and
-- settle to pale blue-white, see-through ice with a faint inner light, rock and dirt torn up at their feet, frost
-- and mist; since Epic wave 3 the same look as the family, Fx/GlacierKit.luau), but its own shape: Glacier drops one
-- big glacier on a spot; Glacier Slam is a ring of glacier spikes racing OUT from the caster in waves.
--
-- In plain words, phase by phase:
--   charge   (pose "GlacierSlam": a short hop, both fists raised over the head, then driven down together)
--            frost creeps out over the ground round the feet in a rune circle the size of the blast, stones and
--            ice chips tear off the floor and hang round the caster, cold mist pours off the arms, the ground
--            trembles; a cold floor light grows.
--   impact   a white flash on the ground (0.1 s), a short world dim (Kit.stage 0.2 s), a ring shockwave, then the
--            ice: four rings of glacier spikes burst out of the ground one after the other, each further out and
--            smaller, timed to the server's RingSpeed so a body is launched exactly as the ice reaches it; every
--            spike flashes white-hot, then cools to cyan; rocks and dust are thrown up along the ring, frost spreads
--            under it and streaks of ice chips fly off the tips.
--   hold     the ring of ice stands ~1.4 s with cold mist curling off it and glints on the tips.
--   end      the spikes heat up and burst into ice in the order they rose (inside out), leaving frost and a
--            cracked ground mark.
--   hit      a body the ice reaches flashes glacier blue (once a second) with ice chips bursting off it.
--
-- Interface: GlacierSlam.charge(data, windUp?) (Fx/Slam.luau Own AND Fx/Charge.luau OWN: the second call returns the
-- same charge), GlacierSlam.impact(data) (Fx/Slam.luau Own), GlacierSlam.hit(point, el, data) (BodyHit).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local GK = require(script.Parent.GlacierKit) -- (Epic wave 3) the family's glacier-ice look
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local GlacierSlam = {}

local WHITE = Color3.new(1, 1, 1)
local STONE = Color3.fromRGB(96, 102, 110)
local HOLD = 1.4 -- seconds the ring of ice stands before it bursts

local active: { [Model]: any } = {}

-- ===== charge =====

function GlacierSlam.charge(data, windUp: number?)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el, spell = Common.element(data.spell)
	local wu: number = windUp or data.windUp or spell.WindUp or 0.55
	-- Slam.charge and Charge.luau both ask for it: draw it once
	local old = active[char]
	if old and os.clock() - old.t0 < 0.25 then
		return old
	end
	if old then
		old.stop(false)
	end
	local mine = Kit.isMine(char)
	local budget = Kit.budget.new(root.Position, mine)
	local feet, normal = Frost.groundUnder(root.Position, char)
	local t0 = os.clock()
	local radius: number = spell.Radius or 18

	-- 1. the telegraph: a frost rune the size of the blast, frost creeping out under the feet
	Kit.groundMark("rune", feet, normal, radius * 2, { el = el, life = wu + 0.3 })
	Kit.groundMark("frost", feet, normal, 8, { el = el, life = wu + 1.5 })
	-- 2. stones and ice chips torn off the floor, hanging round the caster
	local floaters: { BasePart } = {}
	local n = math.max(2, math.floor(8 * budget.lod + 0.5))
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + math.random() * 0.4
		local out = Frost.outDir(normal, a)
		local from = feet + out * (2 + math.random() * 2)
		local isIce = i % 2 == 0
		local p = if isIce
			then Mesh.clone("IceShard", { Material = Enum.Material.Glass, Color = el.Secondary, Transparency = 0.2 })
			else Mesh.clone("Rock" .. math.random(1, 4), { Material = Enum.Material.Slate, Color = STONE })
		if p then
			p.Size = p.Size * (if isIce then 0.35 else 0.18 + math.random() * 0.12)
			p.CFrame = CFrame.new(from) * Mesh.randomTurn()
			p:SetAttribute("Home", from)
			p:SetAttribute("Rise", 1 + math.random() * 2.2)
			table.insert(floaters, p)
		end
	end
	-- 3. cold mist pouring off the body
	local att = Instance.new("Attachment")
	att.Parent = root
	local mist = Common.emitter(
		att,
		Frost.mist({
			Rate = 14,
			LightEmission = 0.2,
			Size = Common.nseq({ { 0, 1 }, { 1, 2.6 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.65 }, { 1, 1 } }),
			Speed = NumberRange.new(1, 2),
			Acceleration = Vector3.new(0, -3, 0),
			SpreadAngle = Vector2.new(180, 180),
			Lifetime = NumberRange.new(0.6, 0.9),
		})
	)
	local light = Kit.floorLight(feet, el.Light, 12, 1.8, 0.45, { budget = budget, grow = wu })
	Common.sound("SlamCharge", root)

	local state = { t0 = t0 }
	local done = false
	Kit.every(function(_dt, t)
		if done or Common.cancelledSince(char, t0) then
			return false
		end
		local k = math.min(t / wu, 1)
		for _, p in ipairs(floaters) do
			if p.Parent then
				local home: Vector3 = p:GetAttribute("Home")
				local rise: number = p:GetAttribute("Rise")
				local shake = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 0.14 * k
				p.CFrame = CFrame.new(home + normal * (rise * (1 - (1 - k) ^ 2)) + shake) * p.CFrame.Rotation
			end
		end
		return true
	end)
	for i = 1, 2 do -- the ground trembles
		task.delay(wu * 0.35 * i, function()
			if not done then
				Kit.flipBurst(feet + normal * 0.4, "DustBurst", 2, {
					Color = ColorSequence.new(Color3.fromRGB(150, 158, 165)),
					Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
					Speed = NumberRange.new(2, 5),
					SpreadAngle = Vector2.new(70, 70),
					Lifetime = NumberRange.new(0.5, 0.7),
				}, { budget = budget })
			end
		end)
	end

	function state.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		if active[char] == state then
			active[char] = nil
		end
		mist.Enabled = false
		Common.cleanup(att, 1)
		if cancelled then
			Kit.popLight(light, true)
			Common.sound("CastFizzle", feet)
		else
			Kit.popLight(light)
		end
		for _, p in ipairs(floaters) do -- dropped (cancel) or hurled into the ground (release)
			local from = p.Position
			local down = if cancelled then 0.45 else 0.1
			Common.tween(
				p,
				down,
				{ CFrame = CFrame.new(from - normal * 2.5) * p.CFrame.Rotation },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			Common.tween(p, down, { Transparency = 1 })
			Common.cleanup(p, down + 0.05)
		end
	end
	task.delay(wu + 1, function() -- safety: the slam's impact normally ends it
		state.stop(false)
	end)
	active[char] = state
	return state
end

-- ===== impact: rings of glacier racing outward =====

-- the rings: distance share, how many spikes, length, lean (degrees up from the ground), mesh
local RINGS = {
	{ at = 0.16, n = 6, len = { 6, 7.5 }, elev = 70, mesh = "GlacierSpike", wide = 1 },
	{ at = 0.42, n = 9, len = { 5, 6.5 }, elev = 60, mesh = "GlacierSpike", wide = 0.9 },
	{ at = 0.68, n = 12, len = { 3.6, 4.8 }, elev = 52, mesh = "CrystalSpireB", wide = 1 },
	{ at = 0.92, n = 14, len = { 2.2, 3.2 }, elev = 45, mesh = "CrystalShardC", wide = 1.2 },
}

function GlacierSlam.impact(data)
	local el, spell = Common.element(data.spell)
	local caster: Model? = data.caster
	local center: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or spell.Radius or 18
	local speed: number = spell.RingSpeed or 45
	local mine = Kit.isMine(caster)
	local budget = Kit.budget.new(center, mine)
	local lift = center + normal * 0.05
	if caster and active[caster] then
		active[caster].stop(false)
	end

	-- f0: the blow: a white flash on the ground (0.1 s), a short dim, a ring shockwave, a cold floor light
	Frost.groundFlash(center, normal, 9)
	Kit.starFlash(center + normal * 1.5, el.Primary, 9, 2)
	-- owner review: the full dim turned the whole sky black; only the world dims a little now
	Kit.stage({ from = center, hold = 0.12, worldOnly = true, world = 0.22, tint = el.Light, desaturate = 0.1 })
	Kit.floorLight(center, el.Light, r * 1.4, 2, 0.9, { budget = budget })
	Mesh.play("RingThin", {
		cf = Mesh.up(lift + normal * 0.3, normal),
		scale = Vector3.new(2, 4, 2),
		grow = Vector3.new(r * 0.95, 0.15, r * 0.95),
		time = r / speed,
		hold = 0,
		color = el.Secondary,
		alpha = { 0.1, 1 },
	})
	Kit.groundMark("gouge", center, normal, 7, { el = el, coolTime = 1.2, budget = budget })
	Common.sound("SlamImpact", center)
	Common.sound("PillarRise", center)
	Common.shake(0.55, 0.35, center, 60)

	-- bodies flash glacier blue when the ice reaches them (the same area and timing the server uses)
	for _, body in ipairs(Targets.all()) do
		local br = body ~= caster and Targets.root(body)
		if br then
			local o = br.Position - center
			local flat = Vector3.new(o.X, 0, o.Z).Magnitude
			if flat <= r + 1.5 and o.Y > -3 and o.Y < 10 then
				task.delay(flat / speed, function()
					FR.overlay(body, el.Primary)
				end)
			end
		end
	end

	-- the rings of ice, each when the ring reaches its distance
	local made = {}
	local tips: { { pos: Vector3, out: Vector3 } } = {}
	local spin = math.random() * math.pi * 2
	for w, ring in ipairs(RINGS) do
		local dist = r * ring.at
		local count =
			math.max(3, math.floor(ring.n * (if budget.lod >= 1 then 1 elseif budget.lod >= 0.5 then 0.7 else 0.4)))
		task.delay(dist / speed, function()
			for i = 1, count do
				local a = spin + (i + (w % 2) * 0.5) / count * math.pi * 2 + (math.random() - 0.5) * 0.3
				local out = Frost.outDir(normal, a)
				local spot = lift + out * (dist + (math.random() - 0.5) * 1.2)
				local g, gn = Frost.groundUnder(spot + normal * 4, caster, 10)
				local elev = math.rad(ring.elev + (math.random() - 0.5) * 14)
				local dir = (out * math.cos(elev) + gn * math.sin(elev)).Unit
				local len = ring.len[1] + math.random() * (ring.len[2] - ring.len[1])
				-- glacier ice like the rest of the family (GlacierKit): pops white, settles pale blue-white and
				-- see-through with a faint inner light; rock and dirt thrown up at every third foot
				local c = GK.spike(ring.mesh, Mesh.along(g - gn * 0.6, dir, math.random() * 6.28), len, ring.wide)
				if c then
					table.insert(made, c)
					table.insert(tips, { pos = c.tip(), out = out })
				end
				if i % 3 == 1 then
					GK.foot(g, gn, if w <= 2 then 0.9 else 0.6, el, budget, { dir = out, mark = false, rocks = 1 })
				end
			end
			-- stone and dust thrown up along the ring, frost spreading under it
			local g0 = Kit.findGround(center, normal, 6)
			local mid = lift + Frost.outDir(normal, spin + w) * dist
			Earth.debris(mid, normal, if w <= 2 then 3 else 2, {
				look = g0,
				size = { 0.4, 1 },
				speed = { 6, 16 },
				up = { 14, 26 },
				budget = budget,
			})
			Earth.dustRoll(lift, normal, dist + 2, { color = Color3.fromRGB(150, 158, 165), budget = budget })
			if w == 1 then
				Kit.starFlash(lift + normal * 5, WHITE, 6, 2, { pop = false })
				Common.sound("ShardImpact", center)
			end
		end)
	end
	task.delay(0.04, function()
		Kit.groundMark("frost", center, normal, r * 2.1, { el = el, life = (r / speed) + HOLD + 2, budget = budget })
		Frost.frostSheet(center, normal, r * 2.4, (r / speed) + HOLD + 2, el)
	end)

	-- ice chips and streaks off the tips once the ring is out
	local out = r / speed
	task.delay(out + 0.05, function()
		local calls = {}
		for i, tp in ipairs(tips) do
			if i % 2 == 0 then
				table.insert(calls, function()
					Frost.streaks(tp.pos, 3, { dir = (tp.out + normal).Unit, spread = 30, budget = budget })
				end)
			end
		end
		Kit.spread(calls, 3)
	end)

	-- the hold: cold mist curling off the ice, glints on the tips
	local mistBox = Common.part({
		Size = Vector3.new(r * 1.6, 3, r * 1.6),
		CFrame = CFrame.new(lift + normal * 1.5),
		Transparency = 1,
	})
	Common.cleanup(mistBox, out + HOLD + 2)
	local curl = Common.emitter(
		mistBox,
		Frost.mist({
			LightEmission = 0.3,
			Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.72 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 1),
			Acceleration = Vector3.new(0, -1, 0),
			Lifetime = NumberRange.new(1, 1.4),
			Rate = math.max(budget:take("particles", 24) / HOLD, 1),
		})
	)
	for i = 1, 3 do
		task.delay(out + 0.2 + i * 0.35, function()
			local tp = tips[math.random(1, math.max(#tips, 1))]
			if tp then
				Kit.starFlash(tp.pos, WHITE, 2, 2, { pop = false, streak = false })
			end
		end)
	end

	-- the end: they heat up and burst in the order they rose (inside out)
	task.delay(out + HOLD, function()
		curl.Enabled = false
		Frost.popInOrder(made, 0.015, el, Kit.budget.new(center, mine))
		Common.sound("WallBreak", center)
	end)
	task.delay(out + HOLD + 3, function() -- safety
		for _, c in ipairs(made) do
			if c.part.Parent then
				c.part:Destroy()
			end
		end
	end)
end

-- ===== a struck body =====

function GlacierSlam.hit(point: Vector3, el, data)
	local budget = Kit.budget.new(point, false)
	local _, att = Common.anchor(CFrame.new(point), 1.5)
	Frost.chips(att, budget:take("particles", 10), {
		Speed = NumberRange.new(8, 16),
		SpreadAngle = Vector2.new(180, 180),
		Size = Common.nseq({ { 0, 0.5 }, { 1, 0.1 } }),
	})
	Frost.puff(point, 2, 2, budget)
	FR.overlay(data and data.victim, el.Primary)
end

return GlacierSlam
