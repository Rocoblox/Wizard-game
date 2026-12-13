-- Giant Fireball look (Epic batch 2, Fire + Giant Drop = Fire + Orb + Rain; Source "BothHands", pose "GiantDrop").
-- "Call a huge fireball down from the sky. It explodes where it lands and leaves the ground burning." Server:
-- Forms/GiantDrop with the option Crater. Effect: Burn. Shape word: SUN.
-- Charge: the Fire Mortar charge (molten rock gathering between the palms).
-- Warn (SpellStep "warn"): high over the spot a huge molten fireball (the Fire Mortar shell, giant) swells, flames
--   roaring off it, a smoke plume rising; on the ground a heat circle glows, a thin ring closes in and the fire-light
--   grows (it can be dodged). Then it drops, streaking flame and black smoke.
-- Impact (SpellStep "impact"): the Fire Mortar blast at the drop's size and the burning crater (Crater option).

local Common = require(script.Parent.Common)
local FR = require(script.Parent.FireReactions)
local FireMortar = require(script.Parent.FireMortar)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Arcane = require(script.Parent.Arcane)

local FireGiantDrop = {}
FireGiantDrop.OwnSteps = true

local SOOT = Color3.fromRGB(30, 24, 22)
local HIGH = 55 -- studs over the spot where it gathers
local R = 4 -- studs: the fireball's radius

local drops: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

FireGiantDrop.charge = FireMortar.charge

function FireGiantDrop.warn(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local warning: number = data.warning or 1
	local fall: number = data.fall or 0.5
	local r: number = data.radius or 13
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local lod = budget.lod
	local total = warning + fall
	local sky = point + Vector3.new(0, HIGH, 0)

	-- the heat circle, the ring closing in, the fire-light growing
	Kit.groundMark(
		"rune",
		point,
		normal,
		r * 1.9,
		{ el = el, color = el.Primary, core = el.Secondary, life = total + 0.2 }
	)
	Arcane.ring(Mesh.up(point + normal * 0.1, normal), r * 1.2, r * 0.2, total, el.Secondary, { thick = 1.5 })
	local light =
		Kit.floorLight(point, el.Light, r * 1.6, 2.5, total + 0.2, { budget = budget, grow = total, growTo = 0.9 })
	Common.sound("RainWarn", point)

	-- the giant fireball gathering in the sky
	local shell = FireMortar.makeShell(sky, el, 0.5)
	local holder = Common.anchor(CFrame.new(sky), total + 2)
	holder.Size = Vector3.one * R * 1.6
	local flames = Common.emitter(
		holder,
		FR.flame({
			Color = Common.seq(el.Core, el.Secondary, el.Primary),
			Shape = Enum.ParticleEmitterShape.Sphere,
			Rate = 40 * lod + 10,
			Speed = NumberRange.new(2, 5),
			Size = Common.nseq({ { 0, R * 1.2 }, { 0.6, R * 0.8 }, { 1, 0.5 } }),
			Lifetime = NumberRange.new(0.3, 0.5),
			LightEmission = 0.6,
		})
	)
	local smoke = Common.emitter(
		holder,
		FR.smoke(SOOT, {
			Rate = 12 * lod + 2,
			Speed = NumberRange.new(2, 5),
			Acceleration = Vector3.new(0, 6, 0),
			Size = Common.nseq({ { 0, R * 1.2 }, { 1, R * 3 } }),
			Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(1, 1.6),
		})
	)
	local glow = Common.light(holder, el.Light, 40, 3)
	Common.sound("FlameCast", sky)
	local done = false
	local function stop()
		if done then
			return
		end
		done = true
		shell.heart:Destroy()
		flames.Enabled = false
		smoke.Enabled = false
		Common.cleanup(holder, 1.6)
		Kit.popLight(light, true)
		local _ = glow
	end
	drops[key(data)] = stop
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		if t > total + 1 then
			stop()
			return false
		end
		local pos, rad
		if t < warning then
			local k = t / warning
			rad = R * (0.3 + 0.7 * (1 - (1 - k) ^ 2))
			pos = sky + Vector3.new(0, 0.6 * math.sin(t * 4), 0)
		else
			local k = math.clamp((t - warning) / fall, 0, 1)
			rad = R
			pos = sky:Lerp(point + normal * R, k * k)
			flames.Acceleration = Vector3.new(0, 60, 0)
		end
		shell.place(CFrame.new(pos) * CFrame.Angles(t * 0.7, t * 1.1, 0), rad)
		holder.CFrame = CFrame.new(pos)
		return true
	end)
end

function FireGiantDrop.impact(data)
	local stop = drops[key(data)]
	drops[key(data)] = nil
	if stop then
		stop()
	end
	FireMortar.land({
		caster = data.caster,
		spell = data.spell,
		seq = data.seq,
		point = data.point,
		normal = data.normal,
		radius = data.radius,
	})
	Common.shake(0.7, 0.4, data.point, 60)
end

function FireGiantDrop.hit(point: Vector3, el, data)
	FR.overlay(data and data.victim, el.Primary:Lerp(el.Secondary, 0.25))
	Kit.starFlash(point, el.Secondary, 4, 2, { pop = false })
end

return FireGiantDrop
