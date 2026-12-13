-- Solar Flare Bolt look (Epic wave 2, Bolt + Fire + Light: "fast, dodgeable projectile, made of Solar Flare"; Burn,
-- Blind). Server: Forms/Bolt.luau with option Splatter (Forms/Splatter.luau: when it strikes a body, a flare bursts
-- off them and scorches and blinds the others right next to them). Brief: Docs/VfxReference/EPIC_WAVES_BRIEF.md.
-- Solar Flare's palette and pieces (Fx/SolarKit.luau), its own shape: not the Rare's burst round the chest but a
-- thrown sun-dart: a small white-gold sun with a long comet tail of gold fire.
--
-- In plain words, phase by phase:
--   charge   (pose "SolarFlareBolt": the right palm drawn back by the ear, the left hand forward) a small sun is born
--            in the right palm, a corona spinning round it, prominence loops circling, streaks of light drawn in,
--            embers rising; a warm floor light grows.
--   release  (the arm whips forward) a short gold star, a thin gold ring punched forward, sparks and a fire puff.
--   flight   a white-gold sun (heart, see-through corona, two prominence loops) trailing a long comet tail: a
--            white-to-orange streak, gold fire tongues and embers falling behind it.
--   impact   on a body: a flare bursts round them (the new behaviour, Splatter): a capped star, sun rays snapping
--            out, a ring of fire racing out to Splatter.Radius, prominence loops arching up, sparks, embers, a sun
--            scorch at their feet. On the ground or a wall: a small flare and a scorch.
--   hit      a struck body: gold fire licks up it for a moment; it flashes sun orange (once a second).
--
-- Interface (Fx/Bolt.luau Own + Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late, hit.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local SK = require(script.Parent.SolarKit)

local SolarFlareBolt = {}

local R = 0.55 -- the flying sun's radius

-- ===== charge =====

function SolarFlareBolt.charge(data, windUp: number)
	return SK.charge(data, windUp, { r1 = 0.45 })
end

-- ===== release =====

function SolarFlareBolt.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.5)
	SK.flash(origin, el, 3, 2)
	Mesh.play("RingThin", {
		cf = Mesh.up(origin + dir * 0.8, dir),
		scale = Vector3.new(0.5, 3, 0.5),
		grow = Vector3.new(2.2, 0.2, 2.2),
		time = 0.14,
		hold = 0,
		color = el.Secondary,
		alpha = { 0, 1 },
	})
	Kit.sparks(att, 14, { el = el, dir = dir, spread = 25, speed = { 35, 65 }, life = { 0.08, 0.18 }, lod = lod })
	Common.burst(
		att,
		Kit.budget.count(3, lod),
		FR.burst({
			Color = ColorSequence.new(SK.HOT, el.Primary),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(15, 15),
			Speed = NumberRange.new(12, 20),
			Drag = 8,
			Size = Common.nseq({ { 0, 0.9 }, { 1, 1.8 } }),
			Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.16, 0.24),
			LightEmission = 0.5,
		})
	)
	Common.sound("BoltCast", origin)
	Common.sound("FlameCast", origin)
end

-- ===== flight =====

local suns: { [BasePart]: any } = setmetatable({}, { __mode = "k" }) :: any

function SolarFlareBolt.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local s = SK.sun(origin, R, el, { loops = 2, flame = 50 })
	local heart = s.heart
	-- the comet tail: a white-to-orange streak, gold fire tongues, embers falling off
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, R * 0.7, 0)
	a0.Parent = heart
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -R * 0.7, 0)
	a1.Parent = heart
	local tail = Instance.new("Trail")
	tail.Attachment0 = a0
	tail.Attachment1 = a1
	tail.Lifetime = 0.16
	tail.FaceCamera = true
	tail.LightEmission = 1
	tail.LightInfluence = 0
	tail.Color = Common.seq(el.Core, el.Secondary, el.Primary)
	tail.Transparency = Common.nseq({ { 0, 0.15 }, { 1, 1 } })
	tail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.15 } })
	tail.Parent = heart
	local back = Instance.new("Attachment")
	back.Parent = heart
	Common.emitter(
		back,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 60 * math.max(lod, 0.5),
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 180),
			Size = Common.nseq({ { 0, R * 2.2 }, { 0.5, R * 1.6 }, { 1, 0.2 } }),
			Transparency = Common.nseq({ { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.22, 0.32),
			LightEmission = 0.45,
		})
	)
	Common.emitter(
		back,
		FR.embers(el, {
			Rate = 25 * lod,
			Speed = NumberRange.new(1, 4),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -6, 0),
			Lifetime = NumberRange.new(0.3, 0.6),
		})
	)
	local light = if lod > 0.3 then Common.light(heart, el.Light, 10, 1.3) else nil
	suns[heart] = { s = s, tail = tail, light = light }
	heart.CFrame = CFrame.lookAt(origin, origin + dir)
	return heart
end

function SolarFlareBolt.step(entry, pos: Vector3, _dir: Vector3, _dt: number)
	local st = suns[entry.core]
	if not st then
		return
	end
	st.s:place(pos, R)
	if st.light then
		st.light.Brightness = 1.1 + math.random() * 0.4
	end
end

function SolarFlareBolt.stop(entry, _data)
	local st = suns[entry.core]
	suns[entry.core] = nil
	if st then
		st.tail.Enabled = false
		st.s:off()
	else
		entry.core.Transparency = 1
		Common.cleanup(entry.core, 1)
	end
end

-- ===== impact =====

function SolarFlareBolt.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		FR.overlay(data.victim, Common.element(data.spell).Primary)
	end
end

function SolarFlareBolt.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local mine = Kit.isMine(data.caster, data.victim)
	if data.fizzle then
		SK.flash(point, el, 2, 2, { pop = false })
		Kit.sparks(point, 10, { el = el, speed = { 10, 22 }, gravity = 30, mine = mine })
		return
	end
	if data.victim then
		-- the new behaviour (Splatter): a flare bursts off the struck body, out to the splatter's reach
		local _, spell = Common.element(data.spell)
		local radius = (spell and spell.Splatter and spell.Splatter.Radius) or 7
		SK.flare(point, normal, el, { radius = radius, size = 1.05, mine = mine, shake = 0.3 })
		SK.body(data.victim, point, el)
		SolarFlareBolt.late(entry or {}, data)
	else
		SK.flare(point, normal, el, { radius = 3, size = 0.7, mine = mine, shake = 0.15, loops = 2 })
	end
	Common.sound("BoltImpact", point)
end

-- ===== a struck body (the bolt's own, and those the flare reaches) =====

function SolarFlareBolt.hit(point: Vector3, el, data)
	SK.body(data and data.victim, point, el)
end

return SolarFlareBolt
