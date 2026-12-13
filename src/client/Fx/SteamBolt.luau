-- Steam Bolt look (Epic wave 1, Fire + Frost + Bolt: "fast, dodgeable projectile, made of Steam"; Burn, Blind).
-- Server: Forms/Bolt.luau with option Linger and no Explode (a small pocket of scalding steam stays where it strikes,
-- Forms/Linger.luau). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Steam's palette and recipe
-- (Fx/SteamKit.luau, from the Rare Steam and the pilot Steam Orb), its own shape: Steam Orb is a slow, heavy vessel
-- that blows apart; Steam Bolt is a dart of superheated steam squeezed to a white-hot point and shot like a jet
-- out of a kettle.
--
-- In plain words, phase by phase:
--   charge   (pose "SteamBolt": the right palm cupped at the hip, the left hand pressed over it as a lid) fire in
--            the right palm, frost fed in from the left fingers, a knot of steam swelling and whistling with jets;
--            at the end it squeezes small and white-hot (the pressure building).
--   release  (the right palm thrust straight out) a 2-frame star, a hard cone of vapour shoved forward, a thin
--            pressure ring, a whistle-hiss.
--   flight   a white-hot point inside a dense nose of rolling vapour with the heat glowing orange through it, a
--            bright streak behind it (easy to follow on a dark floor), a widening wake of white vapour, pressure
--            rings snapping round the path, droplets shed, jets hissing off its sides.
--   impact   the pressure lets go: a small white star and orange heat flash, a puff of vapour, four jets of steam
--            venting out along the ground, droplets sprayed; then the small steam pocket (the server's Linger)
--            churns over the wet ground for Linger.Duration seconds (white fog for whoever stands in it).
--   hit      steam bursting off the body, which flashes the heat orange (at most once a second).
--
-- Interface: SteamBolt.charge (Fx/Charge.luau OWN), muzzle / make / step / stop / impact / late (Fx/Bolt.luau Own),
-- SteamBolt.hit(point, el, data) (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local SK = require(script.Parent.SteamKit)

local SteamBolt = {}

-- ===== charge =====

function SteamBolt.charge(data, windUp: number)
	return SK.palmCharge(data, windUp, { size = 0.6, squeeze = true, whistle = 11 })
end

-- ===== release =====

function SteamBolt.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.4)
	Kit.starFlash(origin, el.Light, 3, 2)
	Common.burst(
		att,
		Kit.budget.count(6, lod),
		SK.vapour(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(14, 14),
			Speed = NumberRange.new(22, 34),
			Drag = 7,
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.8 } }),
			Lifetime = NumberRange.new(0.35, 0.5),
		})
	)
	Mesh.play("RingThin", {
		cf = Mesh.up(origin + dir * 0.6, dir),
		scale = Vector3.new(0.5, 3, 0.5),
		grow = Vector3.new(2.4, 0.2, 2.4),
		time = 0.16,
		hold = 0,
		color = el.Secondary,
		alpha = { 0.1, 1 },
	})
	local side = dir:Cross(Vector3.yAxis)
	if side.Magnitude > 1e-3 then
		SK.jet(origin, (side.Unit - dir * 0.3).Unit, el, 0.6, lod)
		SK.jet(origin, (-side.Unit - dir * 0.3).Unit, el, 0.6, lod)
	end
	Common.sound("BoltCast", origin)
	Common.sound("CloudCast", origin)
end

-- ===== flight =====

function SteamBolt.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local core = Common.part({ -- the white-hot point
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.55,
		CFrame = CFrame.lookAt(origin, origin + dir),
		Color = el.Core,
		Transparency = 0.1,
	})
	local att = Instance.new("Attachment")
	att.Parent = core
	-- 1. the dense nose of rolling vapour round it
	Common.emitter(
		att,
		SK.vapour(el, {
			LockedToPart = true,
			Rate = 45,
			Size = Common.nseq({ { 0, 1.4 }, { 1, 2.2 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.3 }, { 0.7, 0.45 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 1),
			RotSpeed = NumberRange.new(-160, 160),
			Lifetime = NumberRange.new(0.2, 0.3),
		})
	)
	-- 2. the heat glowing orange through it
	SK.heatGlow(att, el, 3, 22, true)
	-- 3. the bright streak behind it (a Trail: readable on the dark floor from the showcase camera)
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
	trail.LightEmission = 0.6
	trail.LightInfluence = 0
	trail.Lifetime = 0.22
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.2 } })
	trail.Color = Common.seq(el.Core, el.Light, el.Secondary)
	trail.Transparency = Common.nseq({ { 0, 0.1 }, { 1, 1 } })
	trail.Parent = core
	-- 4. the wake: white vapour widening behind it like a jet's plume, with a faint grey shadow
	Common.emitter(
		att,
		SK.vapour(el, {
			Rate = 55 * math.max(lod, 0.4),
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(180, 180),
			Drag = 2,
			Acceleration = Vector3.new(0, 1.2, 0),
			Size = Common.nseq({ { 0, 0.9 }, { 1, 3.6 } }),
			Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.8),
			RotSpeed = NumberRange.new(-40, 40),
		})
	)
	if lod > 0.3 then
		Common.emitter(
			att,
			FR.smoke(el.Dark, {
				Rate = 10,
				Speed = NumberRange.new(0.2, 0.6),
				Size = Common.nseq({ { 0, 1.2 }, { 1, 2.8 } }),
				Transparency = Common.nseq({ { 0, 0.82 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.4, 0.6),
				ZOffset = -1,
			})
		)
		Common.light(core, el.Light, 9, 1)
	end
	-- 5. scalding droplets shed off it
	Common.emitter(att, SK.droplets(el, { Rate = 26 * lod, Speed = NumberRange.new(1, 4) }))
	core:SetAttribute("Lod", lod)
	return core
end

function SteamBolt.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	local core = entry.core
	local t = os.clock()
	core.CFrame = CFrame.lookAt(pos, pos + dir)
	core.Size = Vector3.one * 0.55 * (1 + math.sin(t * 40) * 0.1)
	if not entry.nextRing then
		entry.nextRing = t + 0.08
	elseif t >= entry.nextRing then
		entry.nextRing = t + 0.11 + math.random() * 0.04
		-- a pressure ring snapping round the path, and a hiss off one side
		Mesh.play("RingThin", {
			cf = Mesh.up(pos - dir * 1.2, dir),
			scale = Vector3.new(0.6, 3, 0.6),
			grow = Vector3.new(2.2, 0.2, 2.2),
			time = 0.14,
			hold = 0,
			color = entry.el.Secondary,
			alpha = { 0.35, 1 },
		})
		local out = (SK.randomUnit() - dir * 0.5).Unit
		SK.jet(pos, out, entry.el, 0.5, core:GetAttribute("Lod") or 1)
	end
end

function SteamBolt.stop(entry, _data)
	local core = entry.core
	core.Transparency = 1
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("PointLight") or c:IsA("Trail") then
			c.Enabled = false
		elseif c:IsA("ParticleEmitter") and c.LockedToPart then
			c:Clear()
		end
	end
	Common.cleanup(core, 1)
end

-- ===== impact =====

function SteamBolt.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		FR.overlay(data.victim, Common.element(data.spell).Primary)
	end
end

function SteamBolt.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then -- out of range: it just bursts into a harmless puff
		Kit.flipBurst(
			point,
			"SmokeRoll",
			4,
			SK.vapour(el, {
				Speed = NumberRange.new(2, 5),
				SpreadAngle = Vector2.new(180, 180),
				Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
				Lifetime = NumberRange.new(0.6, 0.9),
			}),
			{ budget = budget }
		)
		return
	end
	local center = point + normal * 0.8
	SK.pop(center, normal, el, 4.5, budget)
	SteamBolt.late(entry or {}, data)
	local ground = FR.ground(point, 8)
	Kit.floorLight(ground, el.Light, 12, 1.4, 0.5, { budget = budget })
	Common.sound("BoltImpact", point)
	Common.sound("CloudCast", point)
	Common.shake(0.15, 0.15, point, 30)
	-- +50 ms: four jets of steam venting out along the ground from where it struck
	task.delay(0.05, function()
		local a0 = math.random() * math.pi * 2
		for i = 1, (if budget.lod >= 0.5 then 4 else 2) do
			local a = a0 + i / 4 * math.pi * 2
			SK.jet(ground + Vector3.yAxis * 0.5, Vector3.new(math.cos(a), 0.25, math.sin(a)).Unit, el, 1.1, budget.lod)
		end
	end)
	-- the small steam pocket that stays (the server's Linger)
	local _, spell = Common.element(data.spell)
	local l = spell and spell.Linger
	if l then
		SK.bank(el, ground, {
			radius = l.Radius,
			height = l.Height,
			duration = l.Duration,
			budget = budget,
		})
	end
end

-- ===== a struck body =====

function SteamBolt.hit(point: Vector3, el, data)
	SK.hit(point, el, data)
end

return SteamBolt
