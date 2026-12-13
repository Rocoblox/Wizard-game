-- Freeze Bolt look (Epic wave 3, Frost + Water + Bolt: "fast, dodgeable projectile, made of Freeze"; Freeze).
-- Server: Forms/Bolt.luau (BoltFire / BoltEnd) + Forms/AfterBurst.luau with Follow (SpellStep "dark" = the ice
-- creaks under strain, "burst" = it shatters as the freeze ends, hitting those next to it). Epic waves brief
-- (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Freeze's palette and recipe (Fx/FreezeKit.luau, from the Rare Freeze), its
-- own shape: not a lash (the Rare), a dart of freezing water that hardens into an ice spear head as it flies.
--
-- In plain words, phase by phase:
--   charge   (pose "FreezeBolt") a ball of water gathers in the right palm; frost needles crystallise round it.
--   release  (the palm thrust forward) a 2-frame star, a cone of freezing spray, a thin frost ring.
--   flight   an ice spear head (IceLance, clear ice with a white edge) inside a knot of churning water, a bright
--            white-blue streak behind it (readable on the dark floor), frost glitter and drops shed in its wake.
--   impact   the water splashes and flash-freezes: a crown, frost marks, a cluster of shards; a struck body flashes
--            ice blue and is overgrown with the Freeze crystals (Fx/Freeze.luau, W-041) for the freeze.
--   strain   (AfterBurst "dark") white cracks spread through the ice, frost glints race over it, a creak.
--   shatter  (AfterBurst "burst", as the freeze ends) the crystals burst off the body (Freeze.shatter): shards of ice blasted outward at the bodies
--            next to it (who flash and freeze), a ring of frost over the floor, a puff of mist.
--   hit      freezing spray off the body; it flashes ice blue (once a second) and gets the Freeze crystals if it froze.
--
-- Interface: charge (Fx/Charge.luau OWN), muzzle / make / step / stop / late / impact (Fx/Bolt.luau Own), dark /
-- burst (SpellStep), hit (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Water = require(script.Parent.Water)
local FR = require(script.Parent.FireReactions)
local FK = require(script.Parent.FreezeKit)
local FreezeStatus = require(script.Parent.Freeze) -- the Freeze body look (crystals), not this spell

local FreezeBolt = {}

local HEAD = 2.2 -- studs long, the ice spear head

-- ===== charge =====

function FreezeBolt.charge(data, windUp: number)
	return FK.palmCharge(data, windUp, {
		point = function(ch: Model): Vector3?
			return FR.palm(ch, data.spell, 0.5)
		end,
		r1 = 1,
	})
end

-- ===== release =====

function FreezeBolt.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.4)
	Kit.starFlash(origin, el.Core, 3, 2)
	Common.burst(
		att,
		Kit.budget.count(12, lod),
		FK.iceStreak(el, { EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(16, 16) })
	)
	Water.drops(att, Kit.budget.count(10, lod), el, {
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(18, 18),
		Speed = NumberRange.new(16, 28),
	})
	Mesh.play("RingThin", {
		cf = Mesh.up(origin + dir * 0.6, dir),
		scale = Vector3.new(0.5, 3, 0.5),
		grow = Vector3.new(2.2, 0.2, 2.2),
		time = 0.16,
		hold = 0,
		color = el.Secondary,
		alpha = { 0.15, 1 },
	})
	Common.sound("BoltCast", origin)
	Common.sound("ShardCast", origin)
end

-- ===== flight =====

function FreezeBolt.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	-- the carrier: an invisible point the look rides on
	local core =
		Common.part({ Size = Vector3.one * 0.3, Transparency = 1, CFrame = CFrame.lookAt(origin, origin + dir) })
	-- 1. the ice spear head (clear ice, a thin white glow along it)
	local spear = Mesh.clone("IceLance", { Material = Enum.Material.Ice, Color = FK.ICE, Transparency = 0.15 })
	if spear then
		local s = spear.Size
		spear.Size = s * (HEAD / s.Y)
		spear.Reflectance = 0.2
		spear.Parent = core
	end
	local glow = Frost.sheath(core, HEAD * 1.1, 0.22, el, 0.2)
	local att = Instance.new("Attachment")
	att.Parent = core
	-- 2. the knot of churning freezing water round its back
	Common.emitter(
		att,
		Kit.flip("WaterSplash", {
			LockedToPart = true,
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 0.3,
			LightInfluence = 0.4,
			Rate = 22,
			Speed = NumberRange.new(0.2, 0.8),
			Size = Common.nseq({ { 0, 1.2 }, { 1, 1.9 } }),
			Transparency = Common.nseq({ { 0, 0.35 }, { 0.7, 0.55 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.14, 0.2),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-200, 200),
		})
	)
	Common.emitter(att, { -- the cold blue glow carrying its size on the dark floor
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 20,
		Color = Common.seq(el.Light, el.Primary),
		LightEmission = 0.8,
		Size = NumberSequence.new(3),
		Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.15),
		ZOffset = -0.5,
	})
	-- 3. the bright streak behind it
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.35, 0)
	a0.Parent = core
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.35, 0)
	a1.Parent = core
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.FaceCamera = true
	trail.LightEmission = 0.7
	trail.LightInfluence = 0
	trail.Lifetime = 0.2
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.15 } })
	trail.Color = Common.seq(FK.WHITE, el.Secondary, el.Primary)
	trail.Transparency = Common.nseq({ { 0, 0.1 }, { 1, 1 } })
	trail.Parent = core
	-- 4. the wake: frost glitter hanging in the air and drops falling out of it
	Common.emitter(
		att,
		Frost.glitterProps({
			Rate = 30 * lod,
			Speed = NumberRange.new(0.5, 2),
			Lifetime = NumberRange.new(0.3, 0.6),
		})
	)
	Common.emitter(att, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.5,
		LightInfluence = 0.4,
		Rate = 24 * lod,
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -FK.G, 0),
		Size = Common.nseq({ { 0, 0.18 }, { 1, 0.1 } }),
		Lifetime = NumberRange.new(0.35, 0.5),
	})
	if lod > 0.3 then
		Common.light(core, el.Light, 9, 1)
	end
	core:SetAttribute("Lod", lod)
	core:SetAttribute("HasGlow", #glow > 0)
	return core
end

function FreezeBolt.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	local core = entry.core
	local t = os.clock()
	core.CFrame = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, t * 9)
	local spear = core:FindFirstChildOfClass("MeshPart")
	if spear then
		-- the IceLance mesh points down its -Y: its Y axis against the flight puts the tip forward
		spear.CFrame = Mesh.along(pos, -dir, t * 9)
	end
end

function FreezeBolt.stop(entry, _data)
	local core = entry.core
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("PointLight") or c:IsA("Trail") or c:IsA("Beam") then
			c.Enabled = false
		elseif c:IsA("ParticleEmitter") then
			c.Enabled = false
			if c.LockedToPart then
				c:Clear()
			end
		elseif c:IsA("BasePart") then
			c.Transparency = 1
		end
	end
	Common.cleanup(core, 1)
end

-- ===== impact =====

function FreezeBolt.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		FR.overlay(data.victim, FK.OVERLAY)
	end
end

function FreezeBolt.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then -- out of range: it breaks up into spray and frost
		Water.drops(point, Kit.budget.count(12, budget.lod), el, { SpreadAngle = Vector2.new(180, 180) }, budget)
		Frost.puff(point, 2, 1.5, budget)
		return
	end
	FreezeBolt.late(entry or {}, data)
	Common.sound("BoltImpact", point)
	if data.victim then
		Kit.starFlash(point, el.Core, 4, 2)
		Water.splash(point, 2, el, { Size = Common.nseq({ { 0, 2 }, { 1, 3.4 } }) }, budget)
		local ground, up = FR.ground(point, 8)
		Kit.groundMark("frost", ground, up, 6, { el = el, life = 3.5, budget = budget })
	else
		FK.freezeSplash(point, normal, el, 1, budget)
	end
	Common.shake(0.15, 0.15, point, 30)
end

-- ===== the shatter (Forms/AfterBurst.luau with Follow, SpellStep) =====

-- the ice creaks under strain: white cracks spreading through it, glints racing over it
function FreezeBolt.dark(data)
	local delay: number = data.delay or 1.5
	local victim: Model? = data.victim
	local mine = Kit.isMine(data.caster, victim)
	-- the strain starts in the last half second before the freeze ends
	task.delay(math.max(delay - 0.5, 0), function()
		local root = victim and victim:FindFirstChild("HumanoidRootPart") :: BasePart?
		local at = if root then root.Position else data.point
		local budget = Kit.budget.new(at, mine)
		for i = 1, 3 do
			task.delay((i - 1) * 0.12, function()
				local r = victim and victim:FindFirstChild("HumanoidRootPart") :: BasePart?
				local p = (if r then r.Position else at)
					+ Vector3.new((math.random() - 0.5) * 2.4, (math.random() - 0.5) * 3, (math.random() - 0.5) * 2.4)
				Kit.starFlash(p, FK.WHITE, 1.4, 2, { pop = false, streak = false })
				Frost.streaks(p, 4, { spread = 180, budget = budget, size = 0.12 })
			end)
		end
		Common.sound("ShardCast", at)
	end)
end

function FreezeBolt.burst(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local r: number = data.radius or 7
	local mine = Kit.isMine(data.caster)
	for _, h in ipairs(data.hits or {}) do
		mine = mine or Kit.isMine(nil, h.victim)
	end
	local budget = Kit.budget.new(point, mine)
	local ground, up = FR.ground(point, 8)
	-- the Freeze crystals (Fx/Freeze.luau, W-041) burst off the frozen body with the blast
	FreezeStatus.shatter(data.victim)
	-- shards of ice blasted outward at the bodies next to it (each struck one gets a bright streak to it)
	for _, h in ipairs(data.hits or {}) do
		local vr = h.victim and h.victim:FindFirstChild("HumanoidRootPart") :: BasePart?
		if vr then
			local d = vr.Position - point
			local dir = if d.Magnitude > 0.1 then d.Unit else Vector3.xAxis
			for i = 1, 3 do
				Mesh.play(if Mesh.has("IceChunk") then "IceChunk" else "CrystalShardC", {
					cf = CFrame.new(point + dir * 1.5) * Mesh.randomTurn(),
					scale = 0.7 + math.random() * 0.4,
					vel = (dir + Vector3.new(0, 0.15 * i, 0)).Unit * (d.Magnitude / 0.18),
					gravity = 10,
					spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 18,
					time = 0.22,
					hold = 0,
					material = Enum.Material.Ice,
					color = FK.FROST,
					colorTo = FK.ICE,
					alpha = { 0.1, 1 },
				})
			end
		end
	end
	-- a ring of frost racing over the floor to the reach, a puff of mist, a shower of chips
	Mesh.play("RingThin", {
		cf = Mesh.up(ground + up * 0.15, up),
		scale = Vector3.new(1, 0.6, 1),
		grow = Vector3.new(r * 0.95, 0.3, r * 0.95),
		time = 0.3,
		hold = 0,
		color = FK.FROST,
		alpha = { 0.2, 1 },
	})
	Kit.groundMark("frost", ground, up, r * 1.6, { el = el, life = 2.5, budget = budget })
	Frost.shatter(point, Vector3.yAxis, Kit.budget.count(8, budget.lod), 1.1, 24)
	Frost.puff(point, 4, 2.4, budget, { Transparency = Common.nseq({ { 0, 0.5 }, { 0.6, 0.7 }, { 1, 1 } }) })
	Kit.floorLight(ground, el.Light, r * 2, 1.6, 0.4, { budget = budget })
	Common.sound("WallBreak", point)
	Common.shake(if mine then 0.3 else 0.12, 0.2, point, 35)
end

-- ===== a struck body =====

function FreezeBolt.hit(point: Vector3, el, data)
	FK.hit(point, el, data)
end

return FreezeBolt
