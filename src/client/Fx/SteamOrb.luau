-- Steam Orb look (Epic, Fire + Frost + Orb: "slow big ball, explodes on impact, made of Steam"; Blind, Burn).
-- Server: Forms/Bolt.luau (Look Orb, Explode Radius 11, option Linger: a scalding steam cloud stays where it bursts,
-- Forms/Linger.luau). Epic pilot brief (Docs/VfxReference/EPIC_PILOT_BRIEF.md). Steam's palette and pieces (white
-- vapour with an orange heat glow, hissing jets, condensation, wet ground; Fx/Steam.luau), but its own shapes:
-- Steam throws a knot that bursts into a cloud; Steam Orb is a heavy pressure vessel of steam that shudders as it
-- flies and blows apart.
--
-- In plain words, phase by phase:
--   charge   (pose "SteamOrb": the right palm turned up at shoulder height, the left hand sweeping in from the side
--            under it) fire catches in the right palm; frost mist streams off the left fingers INTO it; above the
--            palm a ball of churning white vapour swells with an orange heat core glowing through it, hissing jets
--            spitting sideways, condensation drawn in; a warm floor light grows.
--   release  a 2-frame star, a cone of white vapour shoved forward, a thin steam ring, a hiss.
--   flight   (slow, big) a dense rolling ball of white vapour with the heat core pulsing orange inside it; every
--            ~0.3 s it shudders (a thin white pressure ring snaps round it) and a jet of steam hisses out of its side;
--            scalding droplets drip off it and a long white wake hangs behind it with a grey vapour shadow.
--   impact   the pressure lets go: a white-hot star and an orange heat flash, a dome of vapour billowing out to the
--            blast's full radius on frame one, a ring of steam racing over the ground, scalding droplets sprayed, three
--            columns of steam venting straight up; the ground goes dark and wet.
--   linger   (the server's Linger) a low bank of steam churns over the wet ground for Linger.Duration seconds with
--            heat glowing deep inside and vents hissing; whoever stands in it sees a white fog on their own screen
--            (Steam.fogZone); then it thins and lifts away.
--   hit      steam bursts off the struck body, which flashes the heat orange (at most once a second).
--
-- Interface: SteamOrb.charge (Fx/Charge.luau OWN), muzzle / make / step / stop / impact / late (Fx/Bolt.luau Own),
-- SteamOrb.hit(point, el, data) (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local Steam = require(script.Parent.Steam)

local SteamOrb = {}

local ELEMENTS = Common.Config.Spells.Elements
local FIRE = ELEMENTS.Fire
local FROST = ELEMENTS.Frost
local WET = Color3.fromRGB(22, 26, 30)

local function randomUnit(): Vector3
	local v = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	return if v.Magnitude > 1e-3 then v.Unit else Vector3.yAxis
end

-- white vapour, lit a little by the world and glowing a little by itself (Steam's recipe)
local function vapour(el, props)
	local p = FR.smoke(el.Secondary, {
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.12,
		LightInfluence = 0.35,
		Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.35 }, { 0.7, 0.5 }, { 1, 1 } }),
	})
	for k, v in pairs(props) do
		p[k] = v
	end
	return p
end

-- a jet of steam hissing out sideways (a stretched vapour streak burst)
local function jet(at: Vector3, dir: Vector3, el, size: number, lod: number)
	local _, att = Common.anchor(CFrame.lookAt(at, at + dir), 1.2)
	Common.burst(att, Kit.budget.count(4, lod), {
		Texture = Common.Tex.SmokeSim or Common.Tex.Smoke,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.2 }, { 1, 1.3 } }),
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.2,
		LightInfluence = 0.3,
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(8, 8),
		Speed = NumberRange.new(14 * size, 22 * size),
		Drag = 6,
		Size = Common.nseq({ { 0, 0.3 * size }, { 1, 1.4 * size } }),
		Transparency = Common.nseq({ { 0, 0.25 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.25, 0.35),
	})
end

-- ===== charge: fire in the palm, frost fed in from the other hand, a ball of steam swelling =====

function SteamOrb.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = FR.palm(char, data.spell, 0.4)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local t0 = os.clock()
	local done = false
	local heart = Common.part({ -- the heat core (Neon, small: the vapour carries the body)
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.15,
		CFrame = CFrame.new(p0),
		Color = el.Primary,
		Transparency = 0.25,
	})
	local att = Instance.new("Attachment")
	att.Parent = heart
	local fireAtt = Instance.new("Attachment")
	fireAtt.Parent = heart
	local frostAtt = Instance.new("Attachment")
	frostAtt.Parent = heart
	local ball = Common.emitter(
		att,
		vapour(el, {
			LockedToPart = true,
			Rate = 40,
			Size = Common.nseq({ { 0, 0.6 }, { 1, 1.2 } }),
			Speed = NumberRange.new(0.3, 1),
			RotSpeed = NumberRange.new(-140, 140),
			Lifetime = NumberRange.new(0.35, 0.5),
		})
	)
	local glow = Common.emitter(att, {
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 14,
		Color = Common.seq(el.Light, el.Primary),
		Size = NumberSequence.new(1),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.12, 0.16),
		ZOffset = -0.3,
	})
	Common.emitter( -- fire in the right palm, under the ball
		fireAtt,
		FR.flame({
			Color = Common.seq(FIRE.Secondary, FIRE.Primary),
			Rate = 22,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(20, 20),
			Speed = NumberRange.new(1.5, 3),
			Acceleration = Vector3.new(0, 4, 0),
			Size = Common.nseq({ { 0, 0.5 }, { 1, 0.1 } }),
			Lifetime = NumberRange.new(0.2, 0.3),
			LightEmission = 0.4,
		})
	)
	local frost = Common.emitter( -- frost mist streaming off the left fingers toward the ball
		frostAtt,
		Kit.flip("FrostMist", {
			Color = Common.seq(FROST.Secondary, FROST.Primary),
			Rate = 22,
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(10, 10),
			Speed = NumberRange.new(4, 6),
			Drag = 2,
			Size = Common.nseq({ { 0, 0.3 }, { 1, 0.9 } }),
			Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.3, 0.45),
		})
	)
	local specks = Common.emitter(att, { -- condensation drawn in
		Texture = Common.Tex.Specs,
		Color = Common.seq(FROST.Core, el.Secondary),
		LightEmission = 1,
		Rate = 24 * lod,
		Size = Common.nseq({ { 0, 0.12 }, { 1, 0.02 } }),
		Speed = NumberRange.new(-6, -4),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.2),
		LockedToPart = true,
	})
	specks.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	Kit.starFlash(p0, el.Light, 1.4, 2, { pop = false, streak = false })
	local light = Kit.floorLight(p0, el.Light, 10, 1.6, 0.4, { grow = windUp })
	Common.sound("CloudCast", heart)

	local nextJet = 0.15
	Kit.every(function(_dt, t)
		if done or not char.Parent then
			return false
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local palm = FR.palm(char, data.spell, 0.3)
		if not palm then
			return true
		end
		local r = 0.25 + 0.75 * e
		local center = palm + Vector3.new(0, 0.25 + r, 0)
		heart.CFrame = CFrame.new(center)
		heart.Size = Vector3.one * (0.15 + 0.45 * e) * (1 + math.sin(t * 30) * 0.08)
		ball.Size = Common.nseq({ { 0, r * 1.6 }, { 1, r * 2.4 } })
		ball.Rate = 40 + 40 * e
		glow.Size = NumberSequence.new(1 + 2.4 * e)
		fireAtt.WorldPosition = palm
		local lp = FR.leftPalm(char, 0.25)
		if lp then
			frostAtt.WorldCFrame = CFrame.lookAt(lp, center)
		else
			frost.Enabled = false
		end
		if t >= nextJet then -- a hiss of steam spat sideways out of the swelling ball
			nextJet = t + 0.12 + math.random() * 0.1
			local out = randomUnit()
			jet(center + out * r, out, el, 0.4 + 0.4 * e, lod)
		end
		return true
	end)

	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		local p = heart.Position
		for _, d in ipairs(heart:GetDescendants()) do
			if d:IsA("ParticleEmitter") then
				d.Enabled = false
				if d == ball or d == glow or d == specks then
					d:Clear()
				end
			end
		end
		heart.Transparency = 1
		Common.cleanup(heart, 1)
		if cancelled then
			Kit.popLight(light, true)
			Kit.flipBurst(
				p,
				"SmokeRoll",
				4,
				vapour(el, {
					Speed = NumberRange.new(1, 3),
					Acceleration = Vector3.new(0, 4, 0),
					Size = Common.nseq({ { 0, 0.8 }, { 1, 2.6 } }),
					Lifetime = NumberRange.new(0.5, 0.8),
				})
			)
			Common.sound("CastFizzle", p)
		end
	end
	return handle
end

-- ===== release =====

function SteamOrb.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.6)
	Kit.starFlash(origin, el.Light, 4, 2)
	Common.burst(
		att,
		Kit.budget.count(6, lod),
		vapour(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(25, 25),
			Speed = NumberRange.new(12, 20),
			Drag = 5,
			Size = Common.nseq({ { 0, 1.4 }, { 1, 3.6 } }),
			Lifetime = NumberRange.new(0.4, 0.6),
		})
	)
	Mesh.play("RingThin", {
		cf = Mesh.up(origin + dir * 0.8, dir),
		scale = Vector3.new(0.7, 3, 0.7),
		grow = Vector3.new(2.6, 0.2, 2.6),
		time = 0.2,
		hold = 0,
		color = el.Secondary,
		alpha = { 0.1, 1 },
	})
	Kit.sparks(att, 12, { el = el, dir = dir, spread = 30, speed = { 25, 45 }, life = { 0.1, 0.2 }, lod = lod })
	Common.sound("OrbCast", origin)
	Common.sound("CloudCast", origin)
end

-- ===== flight =====

local SIZE = 2.6 -- vapour ball radius-ish

function SteamOrb.make(origin: Vector3, _dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local core = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 1.3,
		CFrame = CFrame.new(origin),
		Color = el.Primary,
		Transparency = 0.3,
	})
	local att = Instance.new("Attachment")
	att.Parent = core
	-- 1. the rolling vapour body (particles carry it; the core only glows through)
	Common.emitter(
		att,
		vapour(el, {
			LockedToPart = true,
			Rate = 55,
			Size = Common.nseq({ { 0, SIZE * 1.3 }, { 0.5, SIZE * 1.7 }, { 1, SIZE * 1.9 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.3 }, { 0.7, 0.45 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 1),
			RotSpeed = NumberRange.new(-90, 90),
			Lifetime = NumberRange.new(0.35, 0.5),
		})
	)
	-- 2. the heat glowing through it
	Common.emitter(att, {
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 22,
		Color = Common.seq(el.Light, el.Primary),
		Size = Common.nseq({ { 0, 3.6 }, { 1, 3 } }),
		Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
		ZOffset = -0.5,
	})
	-- 3. the wake: white vapour left hanging in the air, with a grey shadow under it
	Common.emitter(
		att,
		vapour(el, {
			Rate = 22 * math.max(lod, 0.5),
			Speed = NumberRange.new(0.2, 0.8),
			Acceleration = Vector3.new(0, 1.5, 0),
			Size = Common.nseq({ { 0, SIZE * 1.1 }, { 1, SIZE * 2 } }),
			Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.8, 1.2),
			RotSpeed = NumberRange.new(-30, 30),
		})
	)
	if lod > 0.3 then
		Common.emitter(
			att,
			FR.smoke(el.Dark, {
				Rate = 10,
				Speed = NumberRange.new(0.2, 0.6),
				Size = Common.nseq({ { 0, SIZE * 1.2 }, { 1, SIZE * 1.8 } }),
				Transparency = Common.nseq({ { 0, 0.8 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 0.9),
				ZOffset = -1,
			})
		)
	end
	-- 4. scalding droplets dripping off it
	Common.emitter(att, {
		Texture = Common.Tex.Specs,
		Rate = 30 * lod,
		Color = Common.seq(el.Core, FROST.Secondary),
		LightEmission = 0.8,
		Size = Common.nseq({ { 0, 0.16 }, { 1, 0.06 } }),
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -35, 0),
		Lifetime = NumberRange.new(0.4, 0.7),
	})
	if lod > 0.3 then
		Common.light(core, el.Light, 10, 1)
	end
	core:SetAttribute("Lod", lod)
	return core
end

function SteamOrb.step(entry, pos: Vector3, _dir: Vector3, _dt: number)
	local core = entry.core
	local t = os.clock()
	core.CFrame = CFrame.new(pos)
	core.Size = Vector3.one * 1.3 * (1 + math.sin(t * 9) * 0.12) -- the heat pulsing inside
	if t >= (entry.nextShudder or t + 0.15) then
		entry.nextShudder = t + 0.26 + math.random() * 0.1
		-- it shudders: a thin pressure ring snaps round it, and a jet hisses out of its side
		Mesh.play("RingThin", {
			cf = Mesh.up(pos, randomUnit()),
			scale = Vector3.new(SIZE * 0.5, 3, SIZE * 0.5),
			grow = Vector3.new(1.6, 0.2, 1.6),
			time = 0.14,
			hold = 0,
			color = entry.el.Secondary,
			alpha = { 0.3, 1 },
		})
		local out = randomUnit()
		jet(pos + out * SIZE * 0.6, out, entry.el, 1, core:GetAttribute("Lod") or 1)
	elseif not entry.nextShudder then
		entry.nextShudder = t + 0.15
	end
end

function SteamOrb.stop(entry, _data)
	local core = entry.core
	core.Transparency = 1
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("PointLight") then
			c.Enabled = false
		elseif c:IsA("ParticleEmitter") and c.LockedToPart then
			c:Clear()
		end
	end
	Common.cleanup(core, 1.5)
end

-- ===== impact: the pressure lets go, then the steam bank stays =====

function SteamOrb.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		FR.overlay(data.victim, Common.element(data.spell).Primary)
	end
end

local function linger(el, ground: Vector3, l, budget)
	local radius, height, duration = l.Radius, l.Height, l.Duration
	Mesh.play("Puddle", {
		cf = Mesh.up(ground + Vector3.yAxis * 0.06, Vector3.yAxis, math.random() * 6),
		scale = Vector3.new(radius * 0.8, 0.4, radius * 0.8),
		time = duration + 1.5,
		hold = 0.8,
		color = WET,
		material = Enum.Material.SmoothPlastic,
		reflect = 0.25,
		alpha = { 0.25, 1 },
	})
	local box = Common.part({
		Size = Vector3.new(radius * 1.2, height * 0.35, radius * 1.2),
		CFrame = CFrame.new(ground + Vector3.new(0, height * 0.25, 0)),
		Transparency = 1,
	})
	Common.cleanup(box, duration + 4)
	local churn = Common.emitter(
		box,
		vapour(el, {
			Rate = 7 * math.max(budget.lod, 0.5),
			Size = Common.nseq({ { 0, 4 }, { 0.5, 6 }, { 1, 7.5 } }),
			-- owner review: the cloud hid the caster: thinner, see-through steam
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.5 }, { 0.75, 0.6 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 1.5),
			Acceleration = Vector3.new(0, 0.8, 0),
			RotSpeed = NumberRange.new(-25, 25),
			Lifetime = NumberRange.new(2, 2.6),
		})
	)
	local heat = Common.emitter(box, {
		Texture = Common.Tex.Glow,
		Rate = 4,
		Color = Common.seq(el.Light, el.Primary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 4 }, { 1, 6 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.75 }, { 1, 1 } }),
		Lifetime = NumberRange.new(1, 1.4),
		ZOffset = -2,
	})
	local tEnd = os.clock() + duration
	task.spawn(function()
		while os.clock() < tEnd - 0.3 do
			local a = math.random() * math.pi * 2
			local d = math.sqrt(math.random()) * radius * 0.85
			local p = ground + Vector3.new(math.cos(a) * d, 0.3, math.sin(a) * d)
			Kit.flipBurst(
				p,
				"SmokeRoll",
				3,
				vapour(el, {
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(8, 8),
					Speed = NumberRange.new(9, 14),
					Drag = 2,
					Size = Common.nseq({ { 0, 0.6 }, { 1, 3 } }),
					Lifetime = NumberRange.new(0.6, 0.9),
				}),
				{ lod = budget.lod }
			)
			task.wait(0.35 + math.random() * 0.15)
		end
	end)
	Steam.fogZone(ground, radius, height, duration)
	task.delay(duration, function()
		churn.Enabled = false
		heat.Enabled = false
		Kit.flipBurst(
			ground + Vector3.new(0, height * 0.35, 0),
			"SmokeRoll",
			5,
			vapour(el, {
				Speed = NumberRange.new(2, 4),
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, 4, 0),
				Size = Common.nseq({ { 0, 7 }, { 1, 12 } }),
				Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
				Lifetime = NumberRange.new(1.4, 2),
			}),
			{ lod = budget.lod }
		)
	end)
end

function SteamOrb.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(point, mine)
	local spell = Common.Config.Spells.List[data.spell]
	local radius = (spell and spell.Explode and spell.Explode.Radius) or 11
	local center = point + normal * 1.5
	local _, att = Common.anchor(CFrame.lookAt(center, center + normal), 3)
	local ground = FR.ground(point, 8)

	-- frame 1: the pressure lets go
	Kit.starFlash(center, el.Light, 11, 3)
	Kit.starFlash(center, el.Core, 6, 2, { streak = false })
	Kit.flipBurst(
		att,
		"SmokeRoll",
		14,
		vapour(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(100, 100),
			Speed = NumberRange.new(radius * 1.3, radius * 1.9),
			Drag = 3.5,
			Size = Common.nseq({ { 0, 6 }, { 0.5, 10 }, { 1, 12 } }),
			Transparency = Common.nseq({ { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.8, 1.1),
			RotSpeed = NumberRange.new(-40, 40),
		}),
		{ budget = budget }
	)
	if budget:take("emitters", 1) > 0 then -- the orange heat flash at its heart
		Common.burst(att, 2, {
			Texture = Common.Tex.Glow,
			Color = Common.seq(el.Core, el.Primary),
			Brightness = 1.4,
			Size = Common.nseq({ { 0, 7 }, { 1, 10 } }),
			Transparency = Common.nseq({ { 0, 0.25 }, { 0.5, 0.6 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.2),
			ZOffset = 0.5,
		})
	end
	Kit.floorLight(ground, el.Light, 18, 1.8, 0.8, { budget = budget })
	SteamOrb.late(entry or {}, data)
	Common.sound("OrbImpact", point)
	Common.sound("FlashBurst", point)
	Common.shake(0.3, 0.25, point, 40)

	-- +35 ms: scalding droplets; +60 ms: a ring of steam racing over the ground
	task.delay(0.035, function()
		Kit.sparks(center, 30, {
			el = el,
			dir = normal,
			spread = 85,
			speed = { 30, 60 },
			life = { 0.2, 0.45 },
			gravity = 60,
			size = 0.18,
			budget = budget,
		})
	end)
	task.delay(0.06, function()
		Mesh.play("RingThin", {
			cf = Mesh.up(ground + Vector3.yAxis * 0.2, Vector3.yAxis),
			scale = Vector3.new(radius * 0.25, 4, radius * 0.25),
			grow = Vector3.new(4.5, 0.15, 4.5),
			time = 0.35,
			hold = 0.1,
			color = el.Secondary,
			alpha = { 0.1, 1 },
		})
		Mesh.play("FoamRing", {
			cf = Mesh.up(ground + Vector3.yAxis * 0.15, Vector3.yAxis, math.random() * 6),
			scale = Vector3.new(radius * 0.3, 1, radius * 0.3),
			grow = Vector3.new(3, 0.5, 3),
			time = 0.6,
			hold = 0.2,
			color = el.Secondary,
			material = Enum.Material.SmoothPlastic,
			alpha = { 0.35, 1 },
		})
	end)
	-- +120 ms: three columns of steam vent straight up round the blast
	task.delay(0.12, function()
		for i = 1, (if budget.lod >= 0.5 then 3 else 1) do
			local a = i / 3 * math.pi * 2 + math.random() * 0.8
			local p = ground + Vector3.new(math.cos(a), 0, math.sin(a)) * radius * 0.45 + Vector3.yAxis * 0.3
			Kit.flipBurst(
				p,
				"SmokeRoll",
				4,
				vapour(el, {
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(6, 6),
					Speed = NumberRange.new(18, 26),
					Drag = 2.5,
					Size = Common.nseq({ { 0, 1 }, { 1, 4.5 } }),
					Lifetime = NumberRange.new(0.7, 1),
				}),
				{ budget = budget }
			)
		end
	end)
	-- the steam bank that stays (the server's Linger)
	if spell and spell.Linger then
		linger(el, ground, spell.Linger, budget)
	end
end

-- ===== a struck body =====

function SteamOrb.hit(point: Vector3, el, data)
	local budget = Kit.budget.new(point, false)
	Kit.flipBurst(
		point,
		"SmokeRoll",
		3,
		vapour(el, {
			Speed = NumberRange.new(3, 6),
			Acceleration = Vector3.new(0, 6, 0),
			Size = Common.nseq({ { 0, 1.2 }, { 1, 3.4 } }),
			Lifetime = NumberRange.new(0.5, 0.8),
		}),
		{ budget = budget }
	)
	Kit.sparks(point, 8, { el = el, speed = { 14, 28 }, gravity = 40, life = { 0.15, 0.3 }, budget = budget })
	FR.overlay(data and data.victim, el.Primary)
end

return SteamOrb
