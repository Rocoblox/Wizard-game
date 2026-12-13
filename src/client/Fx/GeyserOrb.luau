-- Geyser Orb look (Epic wave 2, Fire + Water + Orb: "slow big ball, explodes on impact, made of Geyser"; Launch,
-- Burn). Server: Forms/Bolt.luau (Look Orb, Explode, option Linger: a boiling hot spring stays where it bursts,
-- Forms/Linger.luau). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Geyser's palette and recipe
-- (Fx/GeyserKit.luau), its own shape: not a dart (Geyser Bolt) nor a column (the Rare), a heavy churning ball of
-- boiling water rolling slowly through the air, built of spray and foam (no glass shell), that crashes down into a
-- fountain and leaves a hot spring.
--
-- In plain words, phase by phase:
--   charge   (pose "GeyserOrb": both hands held apart low at the hip, heaving the ball up) a big ball of water
--            gathering between the hands, drawn up off the floor, boiling: bubbles, thin steam, orange heat inside.
--   release  (both arms heave it forward) a star, a cone of spray and droplets, a thin water ring.
--   flight   a churning ball of water: a white foam heart, spray tumbling round it, a water-blue glow and the orange
--            heat inside, a thin ring of foam spinning round it, droplets raining off it, thin steam trailing.
--   burst    it bursts into a fountain: a star, a geyser of real water particles thrown up and raining down, a
--            splash crown, a foam ring racing out to the blast's reach, droplets, a short warm light.
--   spring   (the new behaviour, the server's Linger) a hot spring stays where it burst for Linger.Duration s: a
--            glossy pool on dark wet ground, boiling (bubbles, spits), the heat glowing orange under it, thin steam.
--   hit      scalding water and steam off the body; it flashes hot-water blue.
--
-- Interface: charge (Fx/Charge.luau OWN), muzzle / make / step / stop / late / impact (Fx/Bolt.luau Own), hit
-- (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Water = require(script.Parent.Water)
local FR = require(script.Parent.FireReactions)
local GK = require(script.Parent.GeyserKit)

local GeyserOrb = {}

local SIZE = 2.4 -- studs, the ball's body

-- the point between both palms
local function between(char: Model, spellId: string): Vector3?
	local r = FR.palm(char, spellId, 0.4)
	local l = FR.leftPalm(char, 0.4)
	if r and l then
		return (r + l) * 0.5
	end
	return Common.castPoint(char, spellId)
end

-- ===== charge =====

function GeyserOrb.charge(data, windUp: number)
	return GK.palmCharge(data, windUp, {
		point = function(ch: Model): Vector3?
			return between(ch, data.spell)
		end,
		r0 = 0.4,
		r1 = 1.9,
		wet = 5,
	})
end

-- ===== release =====

function GeyserOrb.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.6)
	Kit.starFlash(origin, el.Core, 4.5, 2)
	Water.drops(att, Kit.budget.count(18, lod), el, {
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(30, 30),
		Speed = NumberRange.new(12, 24),
	})
	Water.splash(origin, 1, el, { Size = NumberSequence.new(3.4), Lifetime = NumberRange.new(0.3, 0.4) })
	Mesh.play("RingThin", {
		cf = Mesh.up(origin + dir * 0.8, dir),
		scale = Vector3.new(0.7, 3, 0.7),
		grow = Vector3.new(2.6, 0.2, 2.6),
		time = 0.2,
		hold = 0,
		color = el.Secondary,
		alpha = { 0.1, 1 },
	})
	Common.sound("OrbCast", origin)
	Common.sound("SplashCast", origin)
end

-- ===== flight =====

type Ball = { ring: MeshPart?, t0: number }
local balls: { [BasePart]: Ball } = setmetatable({}, { __mode = "k" }) :: any

function GeyserOrb.make(origin: Vector3, _dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local core = Common.part({ -- the white foam heart (small Neon: the spray carries the body)
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 1.1,
		CFrame = CFrame.new(origin),
		Color = el.Core,
		Transparency = 0.2,
	})
	local att = Instance.new("Attachment")
	att.Parent = core
	-- 1. the churning body: spray tumbling round the heart
	Common.emitter(
		att,
		Kit.flip("WaterSplash", {
			LockedToPart = true,
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 0.3,
			LightInfluence = 0.4,
			Rate = 40,
			Shape = Enum.ParticleEmitterShape.Sphere,
			Speed = NumberRange.new(0.5, 1.5),
			Size = Common.nseq({ { 0, SIZE * 1.1 }, { 1, SIZE * 1.6 } }),
			Transparency = Common.nseq({ { 0, 0.25 }, { 0.7, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.2, 0.3),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-180, 180),
		})
	)
	-- 2. the soft water-blue glow (the ball's size) and the orange heat inside
	Common.emitter(att, {
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 18,
		Color = Common.seq(el.Light, el.Primary),
		LightEmission = 0.8,
		Size = NumberSequence.new(SIZE * 2.2),
		Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.12, 0.18),
		ZOffset = -0.8,
	})
	Common.emitter(att, GK.heatGlow({ LockedToPart = true, Rate = 16, Size = NumberSequence.new(SIZE * 1.1) }))
	-- 3. droplets raining off it and thin steam trailing (see-through)
	Common.emitter(att, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.5,
		LightInfluence = 0.4,
		Rate = 45 * lod,
		Shape = Enum.ParticleEmitterShape.Sphere,
		Speed = NumberRange.new(1, 4),
		Acceleration = Vector3.new(0, -GK.G, 0),
		Size = Common.nseq({ { 0, 0.24 }, { 1, 0.14 } }),
		Lifetime = NumberRange.new(0.5, 0.8),
	})
	if lod > 0.3 then
		Common.emitter(
			att,
			GK.steam(el, {
				Rate = 14,
				Speed = NumberRange.new(0.5, 1.5),
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, 3, 0),
				Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
				Lifetime = NumberRange.new(0.6, 0.9),
			})
		)
		Common.light(core, el.Light, 12, 1.2)
	end
	-- 4. a thin ring of foam spinning round it (a soft mesh, see-through)
	local ring = Mesh.clone(if Mesh.has("FoamRing") then "FoamRing" else "RingThin", {
		Material = Enum.Material.SmoothPlastic,
		Color = el.Core,
		Transparency = 0.35,
	})
	if ring then
		local s = ring.Size
		local k = SIZE * 0.55
		ring.Size = Vector3.new(s.X * k, s.Y * 0.8, s.Z * k)
		ring.CFrame = CFrame.new(origin)
		ring.Parent = core
	end
	balls[core] = { ring = ring, t0 = os.clock() }
	return core
end

function GeyserOrb.step(entry, pos: Vector3, _dir: Vector3, _dt: number)
	local core = entry.core
	local t = os.clock()
	core.CFrame = CFrame.new(pos)
	core.Size = Vector3.one * 1.1 * (1 + math.sin(t * 22) * 0.1)
	local b = balls[core]
	if b and b.ring then
		local a = t - b.t0
		b.ring.CFrame = CFrame.new(pos) * CFrame.Angles(0.6 + math.sin(a * 3) * 0.3, a * 9, 0.4)
	end
end

function GeyserOrb.stop(entry, _data)
	local core = entry.core
	core.Transparency = 1
	local b = balls[core]
	balls[core] = nil
	if b and b.ring then
		b.ring:Destroy()
	end
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("PointLight") then
			c.Enabled = false
		elseif c:IsA("ParticleEmitter") then
			c.Enabled = false
			if c.LockedToPart then
				c:Clear()
			end
		end
	end
	Common.cleanup(core, 1.2)
end

-- ===== the burst and the hot spring =====

function GeyserOrb.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		FR.overlay(data.victim, Common.element(data.spell).Primary)
	end
end

function GeyserOrb.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(point, mine)
	local spell = Common.Config.Spells.List[data.spell]
	local radius = (spell and spell.Explode and spell.Explode.Radius) or 11
	local ground, up = FR.ground(point, 8)
	GeyserOrb.late(entry or {}, data)

	-- frame 1: the ball bursts into a fountain
	Kit.starFlash(point + normal * 1.5, el.Core, 9, 3)
	GK.column(ground, up, el, { height = 12, width = 3.4, time = 0.35, budget = budget })
	Water.foamRing(ground, up, 1.5, radius, 0.55, el, 0.12)
	Kit.groundMark("magma", ground, up, radius * 0.5, {
		color = GK.HEAT.Primary,
		core = GK.HEAT.Core,
		dark = GK.WET,
		coolTime = 2,
	})
	Common.sound("OrbImpact", point)
	Common.shake(if mine then 0.35 else 0.18, 0.25, point, 40)
	-- +40 ms: a wide splash thrown out over the blast's reach
	task.delay(0.04, function()
		local _, att = Common.anchor(GK.upFrame(ground + up * 0.6, up), 3)
		Water.drops(att, Kit.budget.count(30, budget.lod), el, {
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(75, 75),
			Speed = NumberRange.new(radius * 1.4, radius * 2.4),
			Lifetime = NumberRange.new(0.6, 0.9),
		})
		Water.splash(ground + up * 1.6, 1, el, {
			Size = NumberSequence.new(6),
			SpreadAngle = Vector2.new(30, 30),
			Lifetime = NumberRange.new(0.5, 0.6),
		})
	end)
	-- the hot spring that stays (the server's Linger)
	local l = spell and spell.Linger
	if l then
		task.delay(0.3, function()
			GK.spring(ground, el, l.Radius, l.Duration - 0.3, Kit.budget.new(ground, mine))
		end)
	end
end

-- ===== a struck body =====

function GeyserOrb.hit(point: Vector3, el, data)
	GK.hit(point, el, data)
end

return GeyserOrb
