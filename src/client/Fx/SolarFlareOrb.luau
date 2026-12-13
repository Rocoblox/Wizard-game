-- Solar Flare Orb look (Epic wave 2, Orb + Fire + Light: "slow big ball, explodes on impact, made of Solar Flare";
-- Burn, Blind). Server: Forms/Bolt.luau (Look Orb, Explode, option Zap: while it flies, a ray of sun-fire lashes from
-- it to the nearest body in reach; client "OrbZap" routed here by Fx/init.luau). Brief:
-- Docs/VfxReference/EPIC_WAVES_BRIEF.md. Solar Flare's palette and pieces (Fx/SolarKit.luau), its own shape: a slow
-- little sun heaved with both hands, prominences looping off its surface, that lashes rays at anyone it rolls past
-- and bursts as a big flare.
--
-- In plain words, phase by phase:
--   charge   (pose "SolarFlareOrb": both palms facing each other at the chest, pulled apart as it swells) a sun grows
--            between the palms, its corona spinning, three prominence loops circling, streaks of light drawn in.
--   release  (a two-handed heave) a short gold star, two thin rings punched forward, a cone of fire and sparks.
--   flight   a big slow sun: white-gold heart, a see-through spinning corona, three prominence loops circling it, a
--            gold fire skin, a soft glow, fire tongues and embers trailing; low over the ground it scorches a line.
--   zap      (the new behaviour, server Zap) a ray of sun-fire lashes from the sun to a body near it; the body
--            bursts into gold fire and flashes sun orange.
--   impact   (radius Explode.Radius) a big flare: a short world dim (0.12 s), a capped star, sun rays snapping out,
--            a ring of fire racing out to the blast's edge, soft prominences of fire arching up, sparks, embers, smoke,
--            a sun-shaped scorch with cooling cracks.
--   hit      a struck body: gold fire licks up it for a moment; it flashes sun orange (once a second).
--
-- Interface: charge (Fx/Charge.luau OWN), muzzle / make / step / stop / impact / late (Fx/Bolt.luau Own), zap
-- (OrbZap), hit (BodyHit).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local SK = require(script.Parent.SolarKit)

local SolarFlareOrb = {}

local R = 1.3 -- the flying sun's radius (studs)

local function between(char: Model, spellId: string): Vector3?
	local r = FR.palm(char, spellId, 0.1)
	local l = FR.leftPalm(char, 0.1)
	if r and l then
		return (r + l) / 2
	end
	return r
end

-- ===== charge =====

function SolarFlareOrb.charge(data, windUp: number)
	local char: Model = data.caster
	return SK.charge(data, windUp, {
		point = function()
			return between(char, data.spell)
		end,
		r0 = 0.2,
		r1 = 0.85,
		loops = 3,
	})
end

-- ===== release =====

function SolarFlareOrb.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.5)
	SK.flash(origin, el, 4, 2)
	for i = 0, 1 do
		task.delay(i * 0.04, function()
			Mesh.play("RingThin", {
				cf = Mesh.up(origin + dir * (0.8 + i * 1.8), dir),
				scale = Vector3.new(0.6 + i * 0.3, 3, 0.6 + i * 0.3),
				grow = Vector3.new(2.6, 0.2, 2.6),
				time = 0.16,
				hold = 0,
				color = if i == 0 then el.Core else el.Secondary,
				alpha = { 0, 1 },
			})
		end)
	end
	Kit.sparks(att, 18, { el = el, dir = dir, spread = 30, speed = { 35, 65 }, life = { 0.1, 0.22 }, lod = lod })
	Common.burst(
		att,
		Kit.budget.count(5, lod),
		FR.burst({
			Color = ColorSequence.new(SK.HOT, el.Primary),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(22, 22),
			Speed = NumberRange.new(12, 22),
			Drag = 7,
			Size = Common.nseq({ { 0, 1.6 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.22, 0.3),
			LightEmission = 0.5,
		})
	)
	Common.sound("OrbCast", origin)
	Common.sound("FlameCast", origin)
end

-- ===== flight =====

local suns: { [BasePart]: any } = setmetatable({}, { __mode = "k" }) :: any

function SolarFlareOrb.make(origin: Vector3, _dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local s = SK.sun(origin, R, el, { loops = 3, flame = 60, coronaAlpha = 0.55 })
	local heart = s.heart
	local back = Instance.new("Attachment")
	back.Parent = heart
	Common.emitter(
		back,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 50 * math.max(lod, 0.5),
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 180),
			Size = Common.nseq({ { 0, R * 1.5 }, { 0.5, R * 1.2 }, { 1, 0.3 } }),
			Transparency = Common.nseq({ { 0, 0.15 }, { 0.6, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.35, 0.5),
			Acceleration = Vector3.new(0, 4, 0),
			LightEmission = 0.45,
		})
	)
	Common.emitter(
		back,
		FR.embers(el, {
			Rate = 25 * lod,
			Speed = NumberRange.new(2, 5),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -5, 0),
			Lifetime = NumberRange.new(0.4, 0.8),
		})
	)
	if lod > 0.3 then
		Common.emitter(
			back,
			FR.smoke(el.Dark, {
				Rate = 10,
				Speed = NumberRange.new(0.5, 1.5),
				Acceleration = Vector3.new(0, 3, 0),
				Size = Common.nseq({ { 0, 1.2 }, { 1, 3 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.6 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.7, 1),
			})
		)
	end
	local light = if lod > 0.3 then Common.light(heart, el.Light, 14, 1.3) else nil
	suns[heart] = { s = s, light = light, lod = lod }
	return heart
end

local GROUND = RaycastParams.new()
GROUND.FilterType = Enum.RaycastFilterType.Exclude

function SolarFlareOrb.step(entry, pos: Vector3, _dir: Vector3, _dt: number)
	local st = suns[entry.core]
	if not st then
		return
	end
	local t = os.clock()
	st.s:place(pos, R * (1 + math.sin(t * 7) * 0.04))
	if st.light then
		st.light.Brightness = 1.1 + math.random() * 0.4
	end
	-- low over the ground: a scorched line under it
	if t >= (entry.nextGround or 0) then
		entry.nextGround = t + 0.14
		GROUND.FilterDescendantsInstances = { entry.caster, Common.Folder }
		local hit = workspace:Raycast(pos, Vector3.new(0, -7, 0), GROUND)
		if hit and st.lod >= 0.5 then
			Kit.groundMark("magma", hit.Position, hit.Normal, 2 + math.random(), { el = entry.el, coolTime = 1.4 })
		end
	end
end

function SolarFlareOrb.stop(entry, _data)
	local st = suns[entry.core]
	suns[entry.core] = nil
	if st then
		st.s:off()
	else
		entry.core.Transparency = 1
		Common.cleanup(entry.core, 1)
	end
end

-- ===== the new behaviour: a ray of sun-fire lashes out from the orb (server Zap, "OrbZap") =====

function SolarFlareOrb.zap(data)
	local victim: Model? = data.victim
	local from: Vector3 = data.from
	if not victim or not from then
		return
	end
	local torso = (victim:FindFirstChild("UpperTorso") or victim:FindFirstChild("HumanoidRootPart")) :: BasePart?
	if not torso then
		return
	end
	local el = Common.element(data.spell)
	local to = torso.Position
	local a = from + (to - from).Unit * R
	SK.ray(a, to, el, { width = 0.5, life = 0.24 })
	SK.flash(a, el, 2.6, 2, { pop = false, streak = false })
	SK.body(victim, to, el)
	Common.sound("FlameCast", to)
end

-- ===== impact: the big flare =====

function SolarFlareOrb.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		FR.overlay(data.victim, Common.element(data.spell).Primary)
	end
end

function SolarFlareOrb.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local _, spell = Common.element(data.spell)
	local radius = (spell and spell.Explode and spell.Explode.Radius) or 12
	local mine = Kit.isMine(data.caster, data.victim)
	if data.fizzle then -- spent at the end of its range: it still bursts (Explode), a little smaller
		SK.flare(point, normal, el, { radius = radius, size = 1.1, mine = mine, shake = 0.3 })
		return
	end
	SK.flare(point, normal, el, { radius = radius, size = 1.4, mine = mine, dim = true, shake = 0.45 })
	Common.sound("BoltImpact", point)
	SolarFlareOrb.late(entry or {}, data)
end

-- ===== a struck body =====

function SolarFlareOrb.hit(point: Vector3, el, data)
	SK.body(data and data.victim, point, el)
end

return SolarFlareOrb
