-- Geyser Bolt look (Epic wave 2, Fire + Water + Bolt: "fast, dodgeable projectile, made of Geyser"; Launch, Burn).
-- Server: Forms/Bolt.luau (BoltFire / BoltEnd) + Forms/AfterBurst.luau (SpellStep "dark" = the ground boils, "burst"
-- = the geyser erupts). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Geyser's palette and recipe
-- (Fx/GeyserKit.luau, from the Rare Geyser), its own shape: not a column out of nowhere (the Rare), a ball of boiling
-- water thrown from the palm that splashes where it hits and wakes a geyser there.
--
-- In plain words, phase by phase:
--   charge   (pose "GeyserBolt": the right palm low and cupped, the left hand over it) a ball of water drawn up off
--            the floor into the palm, boiling: bubbles, thin steam curling off, orange heat glowing inside it.
--   release  (the right palm thrust forward) a 2-frame star, a cone of spray and droplets, a thin water ring.
--   flight   a churning knot of boiling water: a white foam heart in a skin of spray, orange heat glowing in it, a
--            bright white-blue streak behind (readable on the dark floor), droplets and thin steam shed in its wake.
--   impact   a splash of boiling water: a star, a splash crown, droplets, a puff of thin steam; a struck body flashes.
--   boil     (AfterBurst "dark") where it struck, the ground boils for AfterBurst.Delay s: wet patch, a foam ring
--            marking the reach, orange cracks, bubbles, water spitting up higher and faster (the warning).
--   erupt    (AfterBurst "burst") a geyser bursts up there: a star, a column of real water particles flying up and
--            raining back down, a crown and foam ring at its foot, thin steam off its top; bodies on it are launched.
--   hit      scalding water and steam off the body; it flashes hot-water blue (once a second).
--
-- Interface: charge (Fx/Charge.luau OWN), muzzle / make / step / stop / late / impact (Fx/Bolt.luau Own), dark /
-- burst (SpellStep), hit (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Water = require(script.Parent.Water)
local FR = require(script.Parent.FireReactions)
local GK = require(script.Parent.GeyserKit)

local GeyserBolt = {}

local KNOT = 1.1 -- studs across, the white foam heart

-- ===== charge =====

function GeyserBolt.charge(data, windUp: number)
	return GK.palmCharge(data, windUp, { r1 = 1, wet = 3 })
end

-- ===== release =====

function GeyserBolt.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.4)
	Kit.starFlash(origin, el.Core, 3, 2)
	Water.drops(att, Kit.budget.count(14, lod), el, {
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(18, 18),
		Speed = NumberRange.new(18, 32),
		Acceleration = Vector3.new(0, -GK.G, 0),
	})
	Water.mist(att, Kit.budget.count(3, lod), el, {
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(15, 15),
		Speed = NumberRange.new(14, 22),
		Drag = 6,
		Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
		Lifetime = NumberRange.new(0.3, 0.45),
	})
	Mesh.play("RingThin", {
		cf = Mesh.up(origin + dir * 0.6, dir),
		scale = Vector3.new(0.5, 3, 0.5),
		grow = Vector3.new(2.4, 0.2, 2.4),
		time = 0.16,
		hold = 0,
		color = el.Secondary,
		alpha = { 0.1, 1 },
	})
	Common.sound("BoltCast", origin)
	Common.sound("SplashCast", origin)
end

-- ===== flight =====

function GeyserBolt.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local core = Common.part({ -- the white foam heart (small Neon: the spray carries the body)
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * KNOT * 0.55,
		CFrame = CFrame.lookAt(origin, origin + dir),
		Color = el.Core,
		Transparency = 0.1,
	})
	local att = Instance.new("Attachment")
	att.Parent = core
	-- 1. the skin of churning spray round it (water splash flipbooks locked to it)
	Common.emitter(
		att,
		Kit.flip("WaterSplash", {
			LockedToPart = true,
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 0.3,
			LightInfluence = 0.4,
			Rate = 28,
			Speed = NumberRange.new(0.2, 0.8),
			Size = Common.nseq({ { 0, 1.6 }, { 1, 2.4 } }),
			Transparency = Common.nseq({ { 0, 0.25 }, { 0.7, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.16, 0.24),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-200, 200),
		})
	)
	-- 2. a soft water-blue glow and the orange heat inside it
	Common.emitter(att, {
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 20,
		Color = Common.seq(el.Light, el.Primary),
		LightEmission = 0.8,
		Size = NumberSequence.new(3.2),
		Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.15),
		ZOffset = -0.5,
	})
	Common.emitter(att, {
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 14,
		Color = Common.seq(GK.HEAT.Core, GK.HEAT.Primary),
		LightEmission = 1,
		Size = NumberSequence.new(1.6),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
	})
	-- 3. the bright streak behind it (a Trail: readable from the showcase camera)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.4, 0)
	a0.Parent = core
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.4, 0)
	a1.Parent = core
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.FaceCamera = true
	trail.LightEmission = 0.6
	trail.LightInfluence = 0
	trail.Lifetime = 0.2
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.2 } })
	trail.Color = Common.seq(el.Core, el.Light, el.Primary)
	trail.Transparency = Common.nseq({ { 0, 0.1 }, { 1, 1 } })
	trail.Parent = core
	-- 4. the wake: droplets falling out of it and a thin breath of steam
	Common.emitter(att, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.5,
		LightInfluence = 0.4,
		Rate = 40 * lod,
		Speed = NumberRange.new(1, 4),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -GK.G, 0),
		Size = Common.nseq({ { 0, 0.2 }, { 1, 0.12 } }),
		Lifetime = NumberRange.new(0.4, 0.6),
	})
	if lod > 0.3 then
		Common.emitter(
			att,
			GK.steam(el, {
				Rate = 18,
				Speed = NumberRange.new(0.5, 1.5),
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, 2, 0),
				Size = Common.nseq({ { 0, 0.8 }, { 1, 2.6 } }),
				Lifetime = NumberRange.new(0.4, 0.6),
			})
		)
		Common.light(core, el.Light, 9, 1)
	end
	core:SetAttribute("Lod", lod)
	return core
end

function GeyserBolt.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	local core = entry.core
	local t = os.clock()
	core.CFrame = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, t * 12)
	core.Size = Vector3.one * KNOT * 0.55 * (1 + math.sin(t * 38) * 0.12)
end

function GeyserBolt.stop(entry, _data)
	local core = entry.core
	core.Transparency = 1
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("PointLight") or c:IsA("Trail") then
			c.Enabled = false
		elseif c:IsA("ParticleEmitter") then
			c.Enabled = false
			if c.LockedToPart then
				c:Clear()
			end
		end
	end
	Common.cleanup(core, 1)
end

-- ===== impact =====

function GeyserBolt.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		FR.overlay(data.victim, Common.element(data.spell).Primary)
	end
end

function GeyserBolt.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then -- out of range: it just bursts into spray
		Water.drops(point, Kit.budget.count(14, budget.lod), el, { SpreadAngle = Vector2.new(180, 180) }, budget)
		Water.mist(point, 2, el, nil, budget)
		return
	end
	GK.splash(point + normal * 0.4, normal, el, 1, budget)
	GeyserBolt.late(entry or {}, data)
	local ground = FR.ground(point, 8)
	Water.wetGround(ground, Vector3.yAxis, 5, 3, el)
	Common.sound("BoltImpact", point)
	Common.sound("SplashCast", point)
	Common.shake(0.15, 0.15, point, 30)
end

-- ===== the ground boils, then the geyser (Forms/AfterBurst.luau, SpellStep) =====

local pending: { [string]: any } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. math.floor(data.point.X) .. ":" .. math.floor(data.point.Z)
end

-- where the geyser stands: the ground under the point (a bolt that struck a body or a wall still erupts below it)
local function floorOf(point: Vector3): (Vector3, Vector3)
	local look = Ground.find(point + Vector3.yAxis, Vector3.yAxis, 8)
	if look then
		return look.position, look.normal
	end
	return FR.ground(point, 8)
end

function GeyserBolt.dark(data)
	local el = Common.element(data.spell)
	local floor, up = floorOf(data.point)
	local budget = Kit.budget.new(floor, Kit.isMine(data.caster))
	local delay: number = data.delay or 0.5
	local boil = GK.boil(floor, up, el, data.radius or 6, delay, budget)
	local light = Kit.floorLight(floor, el.Light, (data.radius or 6) * 1.6, 2, 0.6, { grow = delay, budget = budget })
	pending[key(data)] = { boil = boil, light = light }
	task.delay(delay + 1, function() -- safety: the burst never came
		local p = pending[key(data)]
		if p then
			pending[key(data)] = nil
			p.boil.stop()
			Kit.popLight(p.light, true)
		end
	end)
end

function GeyserBolt.burst(data)
	local el = Common.element(data.spell)
	local floor, up = floorOf(data.point)
	local r: number = data.radius or 6
	local mine = Kit.isMine(data.caster)
	for _, h in ipairs(data.hits or {}) do
		mine = mine or Kit.isMine(nil, h.victim)
	end
	local budget = Kit.budget.new(floor, mine)
	local p = pending[key(data)]
	pending[key(data)] = nil
	if p then
		p.boil.stop()
		Kit.popLight(p.light)
	end
	GK.column(floor, up, el, { height = 15, width = 2.6, time = 0.9, budget = budget, light = p == nil })
	-- a foam ring to the burst's reach, the ground soaked
	Water.foamRing(floor, up, 1, r, 0.5, el, 0.15)
	Water.puddle(floor, up, r * 0.8, el, 3)
	Kit.groundMark("magma", floor, up, r * 0.7, {
		color = GK.HEAT.Primary,
		core = GK.HEAT.Core,
		dark = GK.WET,
		budget = budget,
		coolTime = 1.6,
	})
	Common.shake(if mine then 0.35 else 0.15, 0.25, floor, 40)
end

-- ===== a struck body =====

function GeyserBolt.hit(point: Vector3, el, data)
	GK.hit(point, el, data)
end

return GeyserBolt
