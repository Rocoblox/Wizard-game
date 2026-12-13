-- Healing Spring look (Rare Reaction Water + Light, Form Pillar with Spring, Source Ground, Phase E wave 2; look
-- rules in Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1). "A glowing spring; you heal a little while standing in
-- it" (Heal). Colours: Config Elements.HealingSpring (clear bright spring water lit warm gold from inside).
-- Real water does not glow: the water is clear glass in the spring blue; the light is a warm gold glow UNDER it
-- and motes rising out of it (Light's look), never a neon-blue pool. Small heals (W-034): the pool is calm and soft.
-- Called through Fx/Earth.luau (PillarOwn: PillarCast -> warn, PillarRise -> rise) and Fx/Charge.luau (OWN).
-- The caster's heal glow each tick is Light's Heal look (server Status "Heal" -> Fx/Heal.luau).
--
-- In plain words, phase by phase:
--   charge   (pose "HealingSpring": kneeling low, both palms held flat over the ground) the ground at the caster's
--            feet goes dark and wet, drops leap up off it into the palms, gold motes rise, a thin water ring
--            tightens on the floor and a soft warm light grows under the hands.
--   warning  (0.4 s) at the aimed spot the ground darkens and wets, a warm gold glow pools under it, bubbles and
--            drops hop, a thin gold ring marks the pool.
--   rise     frame one: a white-gold sun-flare and the spring bursts up: a tall crown of clear water (WaterCrown /
--            SplashCrown) with spray falling back, glints of gold in the spray, a spoked gold halo racing out, a
--            short warm floor light; struck bodies flash spring blue.
--   pool     (Spring.Time, 5 s) a round pool of clear water lies at the spot: a glassy water skin over a warm gold
--            glow, a thin gold halo turning on its rim, ripples running out from the middle every ~0.6 s, gold
--            motes and a few bubbles rising out of it. Then it drains: thins and fades with a last glint.
-- Visual only: the server hits and heals (Forms/Pillar.luau Spring, StatusService.heal).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Radiance = require(script.Parent.Radiance)
local Water = require(script.Parent.Water)

local HealingSpring = {}

local warnings: { [string]: { emitters: { ParticleEmitter } } } = {}

local function key(data): string
	return tostring(data.caster) .. ":" .. math.floor(data.point.X) .. ":" .. math.floor(data.point.Z)
end

-- the gold half of the look (Light's Radiance helpers want Primary gold / Secondary pale gold / Core white)
local function gold(el)
	local L = Common.Config.Spells.Elements.Light
	return { Primary = L.Primary, Secondary = L.Secondary, Core = el.Core, Light = el.Light, Dark = L.Dark }
end

local function disc(at: Vector3, up: Vector3, d: number, props): BasePart
	local p = Common.part(props)
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(0.05, d, d)
	p.CFrame = CFrame.lookAt(at, at + up) * CFrame.Angles(0, math.rad(90), 0)
	return p
end

-- ===== charge =====

function HealingSpring.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el = Common.element(data.spell)
	local g = Ground.find(root.Position, Vector3.yAxis, 8)
	if not g then
		return nil
	end
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local budget = Kit.budget.new(root.Position, Kit.isMine(char))
	local feet = g.position + root.CFrame.LookVector * 1.2
	Water.wetGround(feet, g.normal, 4, windUp + 1.5, el)
	local light = Kit.floorLight(feet, el.Light, 9, 1.3, 0.35, { budget = budget, grow = windUp })
	local _, att = Common.anchor(CFrame.lookAt(feet + g.normal * 0.2, feet + g.normal * 3), windUp + 1.5)
	local leap = Common.emitter(att, { -- drops leaping up off the wet floor toward the palms
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.4,
		LightInfluence = 0.4,
		Size = Common.nseq({ { 0, 0.2 }, { 1, 0.12 } }),
		Speed = NumberRange.new(6, 10),
		SpreadAngle = Vector2.new(25, 25),
		EmissionDirection = Enum.NormalId.Front,
		Acceleration = Vector3.new(0, -20, 0),
		Lifetime = NumberRange.new(0.3, 0.45),
		Rate = 26 * lod,
	})
	local motes = Radiance.motes(att, 12, gold(el), { budget = budget })
	-- a thin water ring tightening on the floor
	local ring = Mesh.play("RingThin", {
		cf = Mesh.up(feet + g.normal * 0.06, g.normal),
		scale = Vector3.new(2.6, 3, 2.6),
		grow = Vector3.new(0.3, 1, 0.3),
		time = windUp + 0.05,
		hold = 0.9,
		color = el.Secondary,
		alpha = { 0.2, 1 },
	})
	Kit.starFlash(feet + g.normal * 0.4, el.Secondary, 2, 2, { pop = false, streak = false })
	Common.sound("SplashCast", feet)
	return {
		stop = function(cancelled: boolean)
			leap.Enabled = false
			if motes then
				motes.Enabled = false
			end
			if ring then
				ring:Destroy()
			end
			if cancelled then
				Kit.popLight(light, true)
			else
				Kit.popLight(light)
				Water.glint(feet + g.normal * 0.5, el, 3, 2)
			end
		end,
	}
end

-- ===== warning =====

function HealingSpring.warn(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local warning: number = data.warning or 0.4
	local r: number = spell.Radius
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local L = gold(el)

	Water.wetGround(point, normal, r * 2, warning + 1, el)
	Mesh.play("RingThin", {
		cf = Mesh.up(point + normal * 0.08, normal),
		scale = Vector3.new(r * 1.05, 3, r * 1.05),
		grow = Vector3.new(0.95, 1, 0.95),
		time = warning + 0.1,
		hold = 0.85,
		color = L.Primary,
		alpha = { 0.15, 1 },
		spin = Vector3.new(0, 0.6, 0),
	})
	local emitters: { ParticleEmitter } = {}
	local holder, att = Common.anchor(CFrame.lookAt(point + normal * 0.15, point + normal * 2), warning + 2)
	holder.Size = Vector3.new(r * 1.4, 0.2, r * 1.4)
	if budget:take("emitters", 2) >= 2 then
		table.insert(
			emitters,
			Common.emitter(att, { -- the warm glow pooling under the wet ground
				Texture = Common.Tex.Glow,
				Color = Common.seq(L.Primary),
				Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
				EmissionDirection = Enum.NormalId.Front,
				Speed = NumberRange.new(0.01),
				Size = Common.nseq({ { 0, r * 0.8 }, { 1, r * 1.4 } }),
				Transparency = Common.nseq({ { 0, 0.72 }, { 1, 0.9 } }),
				Lifetime = NumberRange.new(0.12, 0.16),
				Rate = 30,
				LockedToPart = true,
			})
		)
		table.insert(
			emitters,
			Common.emitter(holder, { -- drops and bubbles hopping
				Texture = Common.Tex.Specs,
				Color = Common.seq(el.Core, el.Secondary),
				LightEmission = 0.4,
				LightInfluence = 0.4,
				Size = Common.nseq({ { 0, 0.22 }, { 1, 0.12 } }),
				Speed = NumberRange.new(4, 8),
				SpreadAngle = Vector2.new(20, 20),
				EmissionDirection = Enum.NormalId.Top,
				Acceleration = Vector3.new(0, -40, 0),
				Lifetime = NumberRange.new(0.3, 0.45),
				Rate = 40 * budget.lod,
			})
		)
	end
	local k = key(data)
	warnings[k] = { emitters = emitters }
	task.delay(warning + 0.3, function()
		local w = warnings[k]
		if w then
			warnings[k] = nil
			for _, e in ipairs(w.emitters) do
				e.Enabled = false
			end
		end
	end)
	Common.sound("PillarWarn", point)
	Common.shake(0.12, warning, point, 25)
end

-- ===== rise: the spring bursts up, then the pool stays =====

local function pool(point: Vector3, n: Vector3, radius: number, life: number, el, budget)
	local L = gold(el)
	local d = radius * 2
	local glow = disc(point + n * 0.05, n, d * 0.92, { -- the warm light under the water
		Color = L.Primary,
		Material = Enum.Material.Neon,
		Transparency = 0.72,
	})
	local water = disc(point + n * 0.14, n, d, { -- the clear water skin
		Color = el.Primary:Lerp(el.Secondary, 0.3),
		Material = Enum.Material.Glass,
		Transparency = 0.4,
		Reflectance = 0.35,
	})
	local rimName = if Mesh.has("HaloRing") then "HaloRing" else "RingThin"
	local rim = Mesh.clone(rimName, { Material = Enum.Material.Neon, Color = L.Secondary, Transparency = 0.35 })
	local rimSize = rim and rim.Size
	-- motes and bubbles rising out of the whole pool (emitters on a flat part the pool's size: the shape fills it)
	local holder = Common.anchor(CFrame.lookAt(point + n * 0.3, point + n * 3), life + 3)
	holder.Size = Vector3.new(d * 0.8, d * 0.8, 0.2)
	local motes = Radiance.motes(holder, 12, L, { budget = budget, dir = Enum.NormalId.Front, spread = 25 })
	if motes then
		motes.Rate = 8 * budget.lod
	end
	local bubbles
	if budget:take("emitters", 1) > 0 then
		bubbles = Common.emitter(holder, {
			Texture = Common.Tex.Specs,
			Color = Common.seq(el.Core),
			LightEmission = 0.5,
			LightInfluence = 0.3,
			Size = Common.nseq({ { 0, 0.16 }, { 1, 0.22 } }),
			Speed = NumberRange.new(1, 2.5),
			SpreadAngle = Vector2.new(15, 15),
			EmissionDirection = Enum.NormalId.Front,
			Lifetime = NumberRange.new(0.4, 0.7),
			Rate = 10 * budget.lod,
		})
	end
	local nextRipple = 0.2
	Kit.every(function(dt, t)
		if not water.Parent then
			return false
		end
		local out = math.clamp((t - life) / 0.6, 0, 1)
		if out >= 1 then
			water:Destroy()
			glow:Destroy()
			if rim then
				rim:Destroy()
			end
			return false
		end
		-- the halo turning on its rim; everything thins and fades as it drains
		if rim and rimSize then
			local half = if rimName == "HaloRing" then rimSize.X / 2.44 else rimSize.X / 2
			local s = radius / half * (1 - out * 0.15)
			rim.Size = Vector3.new(rimSize.X * s, rimSize.Y * (1 - out), rimSize.Z * s)
			rim.CFrame = Mesh.up(point + n * 0.18, n, t * 0.35)
			rim.Transparency = 0.35 + 0.65 * out
		end
		water.Transparency = 0.4 + 0.6 * out
		glow.Transparency = 0.72 + 0.06 * math.sin(t * 3) + 0.28 * out
		water.Size = Vector3.new(0.05, d * (1 - out * 0.3), d * (1 - out * 0.3))
		glow.Size = Vector3.new(0.05, d * 0.92 * (1 - out * 0.3), d * 0.92 * (1 - out * 0.3))
		-- ripples running out from the middle
		if out == 0 then
			nextRipple -= dt
			if nextRipple <= 0 then
				nextRipple = 0.6
				Mesh.play("RingThin", {
					cf = Mesh.up(point + n * 0.17, n),
					scale = Vector3.new(radius * 0.15, 2, radius * 0.15),
					grow = Vector3.new(6, 0.3, 6),
					time = 1,
					hold = 0.2,
					color = el.Core:Lerp(el.Secondary, 0.4),
					alpha = { 0.35, 1 },
				})
			end
		end
		return true
	end)
	task.delay(life, function()
		if motes then
			motes.Enabled = false
		end
		if bubbles then
			bubbles.Enabled = false
		end
		Water.glint(point + n * 0.8, el, 3, 2)
	end)
end

function HealingSpring.rise(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = spell.Radius
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local look = Ground.find(point, normal, 4)
	local n: Vector3 = if look then look.normal else normal
	local L = gold(el)
	local spring = spell.Spring or { Time = 5, Radius = r }

	local w = warnings[key(data)]
	if w then
		warnings[key(data)] = nil
		for _, e in ipairs(w.emitters) do
			e.Enabled = false
		end
	end

	-- 1. frame one: a white-gold sun-flare, the crown of clear water bursting up
	Radiance.flare(point + n * 2.5, L, 11, { budget = budget })
	Kit.floorLight(point, L.Light, 13, 1.6, 0.6, { budget = budget })
	Water.crown(point, n, r * 1.3, el, { time = 0.7, tall = 2.2 })
	Water.splash(point + n * 2, 3, el, {
		Size = Common.nseq({ { 0, r * 0.9 }, { 1, r * 1.2 } }),
		SpreadAngle = Vector2.new(10, 10),
		Lifetime = NumberRange.new(0.6, 0.8),
	}, budget)
	-- 2. +35 ms: the halo racing out, gold glints in the spray; +80 ms the spray falls back
	task.delay(0.035, function()
		Radiance.halo(Mesh.up(point + n * 0.2, n), r * 0.3, r * 1.8, 0.4, L)
		Radiance.glints(point + n * 3, 8, L, { budget = budget })
	end)
	task.delay(0.08, function()
		Water.drops(point + n * 5, 36, el, {
			SpreadAngle = Vector2.new(50, 50),
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(8, 18),
		}, budget)
		Water.mist(point + n * 1.5, 4, el, { Size = Common.nseq({ { 0, 3 }, { 1, 7 } }) }, budget)
	end)
	-- 3. struck bodies flash spring blue (saturated, not the pale foam)
	Water.overlayNear(point, r + 1.5, { Secondary = el.Primary }, data.caster)
	-- 4. the pool stays while it heals
	pool(point, n, spring.Radius or r, spring.Time or 5, el, budget)

	Common.sound("SplashCast", point)
	Common.sound("PillarRise", point)
	Common.shake(0.35, 0.2, point, 35)
end

function HealingSpring.hit(point: Vector3, el, data)
	Water.glint(point, el, 2.5, 2)
	if data and data.victim then
		Kit.hitOverlay(data.victim, el.Primary, 0.45)
	end
end

return HealingSpring
