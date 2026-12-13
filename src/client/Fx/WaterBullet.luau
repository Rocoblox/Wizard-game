-- Water Bullet look (Water + Bolt, Source "RightHand"; Phase C reel bar). Fast (160 studs/s), Soaked.
--
-- In plain words, phase by phase:
--   charge   (0.3 s, pose: the arm held level, aiming, left hand steadying it) a ball of water forms in the open
--            palm: a glass skin over a white churning heart, a deep-blue rim, a thin foam ring spinning round it,
--            spray streaks sucked in, drips falling off it.
--   release  frame one: a white glint and a thin foam ring snapping out round the hand, a fan of water jets and a
--            splash burst forward, streak drops spraying after it, a wet puff of mist left at the hand.
--   flight   a solid glossy slug of water (Droplet mesh: round nose, tail streaming back) with a white foam core
--            and deep-blue edges, a thin white-to-blue streak behind it, spray mist peeling off, drops shaken off
--            and falling with gravity.
--   impact   a 2-frame glint, a glossy fan of water bursting off the surface (WaterFan), the splash flipbook, a
--            crown of water if it hit the floor, streak drops and a few real drops flying, mist, a short cool
--            floor light, the struck body flashing water blue, then a glassy puddle and a dark wet patch soaking
--            away over ~3 s.
-- Interface: charge (Fx/Charge.luau OWN) and muzzle / make / step / stop / impact / late (Fx/Bolt.luau Own).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Water = require(script.Parent.Water)

local WaterBullet = {}

-- ===== charge =====

function WaterBullet.charge(data, windUp: number)
	return Water.orb(data, windUp, {
		point = function(char: Model): Vector3?
			return Water.palm(char, 0.3) or Common.castPoint(char, data.spell)
		end,
		r0 = 0.15,
		r1 = 0.65,
		leap = false,
		wet = 0,
	})
end

-- ===== release =====

function WaterBullet.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local c = Water.colors(el)
	Water.glint(origin, el, 3, 2)
	Mesh.play("RingThin", { -- a thin foam ring snapping out round the hand (fades by thinning)
		cf = Mesh.up(origin, dir),
		scale = Vector3.new(0.5, 3, 0.5),
		grow = Vector3.new(2.6, 0.2, 2.6),
		time = 0.16,
		hold = 0,
		color = c.foam,
		material = Enum.Material.SmoothPlastic,
		alpha = { 0.1, 1 },
	})
	Water.body(if Mesh.has("WaterFan") then "WaterFan" else "SplashCrown", {
		cf = Mesh.along(origin + dir * 0.4, dir, math.random() * 6),
		scale = Vector3.new(0.7, 0.9, 0.7),
		grow = Vector3.new(1.5, 1.8, 1.5),
		vel = dir * 10,
		drag = 5,
		time = 0.2,
		hold = 0.2,
		alpha = { 0, 1 },
	}, el)
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.5)
	Water.drops(att, Kit.budget.count(16, lod), el, {
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(22, 22),
		Speed = NumberRange.new(30, 55),
		Drag = 3,
		Acceleration = Vector3.new(0, -40, 0),
		Lifetime = NumberRange.new(0.25, 0.45),
	})
	Water.mist(att, Kit.budget.count(2, lod), el, {
		Speed = NumberRange.new(1, 3),
		Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
		Lifetime = NumberRange.new(0.6, 0.8),
	})
	Common.sound("SplashCast", origin)
end

-- ===== flight =====

function WaterBullet.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local c = Water.colors(el)
	local core =
		Common.part({ Size = Vector3.one * 0.3, CFrame = CFrame.lookAt(origin, origin + dir), Transparency = 1 })
	local function follow(): CFrame?
		if not core.Parent or core:GetAttribute("Gone") then
			return nil
		end
		-- the Droplet mesh: round nose at -Y, tail at +Y: point the tail backwards
		return Mesh.along(core.Position, -core.CFrame.LookVector, os.clock() * 14)
	end
	Water.body(if Mesh.has("Droplet") then "Droplet" else "Blob", {
		follow = follow,
		scale = Vector3.new(0.75, 1.2, 0.75),
		time = 8,
		hold = 1,
		alpha = { 0, 0 },
		foamAlpha = 0.35,
	}, el)
	local att = Instance.new("Attachment")
	att.Parent = core
	local back = Instance.new("Attachment")
	back.Position = Vector3.new(0, 0, 0.9)
	back.Parent = core
	-- a thin white-to-blue streak behind it
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.22, 0)
	a0.Parent = core
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.22, 0)
	a1.Parent = core
	local tr = Instance.new("Trail")
	tr.Attachment0 = a0
	tr.Attachment1 = a1
	tr.Lifetime = 0.12
	tr.FaceCamera = true
	tr.LightEmission = 0.6
	tr.LightInfluence = 0.3
	tr.Color = Common.seq(c.foam, el.Secondary, el.Primary)
	tr.Transparency = Common.nseq({ { 0, 0.1 }, { 1, 1 } })
	tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
	tr.Parent = core
	-- spray mist peeling off
	if lod > 0.3 then
		Common.emitter(
			back,
			Kit.flip("FrostMist", {
				Color = ColorSequence.new(c.mist),
				LightEmission = 0.1,
				LightInfluence = 0.7,
				Rate = 22,
				Size = Common.nseq({ { 0, 0.6 }, { 1, 2 } }),
				Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
				Speed = NumberRange.new(0.5, 1.5),
				Lifetime = NumberRange.new(0.4, 0.6),
			})
		)
	end
	-- drops shaken off, falling with gravity (streaks and round drops)
	Common.emitter(back, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.4 }, { 1, 1.6 } }),
		Rate = 50 * lod,
		Color = Common.seq(c.foam, el.Secondary),
		LightEmission = 0.35,
		LightInfluence = 0.5,
		Size = Common.nseq({ { 0, 0.09 }, { 1, 0.04 } }),
		Speed = NumberRange.new(3, 8),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -60, 0),
		Lifetime = NumberRange.new(0.3, 0.5),
	})
	Common.emitter(back, {
		Texture = Common.Tex.Specs,
		Rate = 22 * lod,
		Color = Common.seq(c.foam, el.Secondary),
		LightEmission = 0.2,
		LightInfluence = 0.6,
		Size = Common.nseq({ { 0, 0.16 }, { 1, 0.1 } }),
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -60, 0),
		Lifetime = NumberRange.new(0.35, 0.6),
	})
	return core
end

function WaterBullet.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	entry.core.CFrame = CFrame.lookAt(pos, pos + dir)
end

function WaterBullet.stop(entry, _data)
	entry.core:SetAttribute("Gone", true)
	for _, d in ipairs(entry.core:GetDescendants()) do
		if d:IsA("ParticleEmitter") then
			d.Enabled = false
		end
	end
	Common.cleanup(entry.core, 0.8)
end

-- ===== impact =====

local function overlay(entry, data, el)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		Water.overlay(data.victim, el)
	end
end

function WaterBullet.late(entry, data)
	overlay(entry, data, Common.element(data.spell))
end

function WaterBullet.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	local _, att = Common.anchor(CFrame.lookAt(point, point + normal), 2)

	if data.fizzle then -- spent: the slug breaks up into a shower of drops
		Water.drops(att, 24, el, { SpreadAngle = Vector2.new(180, 180), Speed = NumberRange.new(2, 6) }, budget)
		Water.mist(point, 2, el, nil, budget)
		return
	end

	-- frame one: glint, a glossy fan of water bursting off the surface, the splash
	Water.glint(point + normal * 0.5, el, 4.5, 2)
	Water.body(if Mesh.has("WaterFan") then "WaterFan" else "SplashCrown", {
		cf = Mesh.along(point + normal * 0.3, normal, math.random() * 6),
		scale = Vector3.new(1.1, 1.1, 1.1),
		grow = Vector3.new(1.9, 1.9, 1.9),
		time = 0.32,
		hold = 0.25,
		alpha = { 0, 1 },
	}, el)
	Water.splash(att, 2, el, {
		EmissionDirection = Enum.NormalId.Front,
		Size = Common.nseq({ { 0, 4 }, { 1, 5 } }),
		Speed = NumberRange.new(1, 3),
	}, budget)
	Kit.floorLight(point, el.Light, 9, 1.1, 0.3, { budget = budget })
	overlay(entry, data, el)
	Common.sound("SplashCast", point)

	-- +35 ms: streak drops spraying back off the surface, a few real drops
	task.delay(0.035, function()
		Water.drops(att, 34, el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(70, 70),
			Speed = NumberRange.new(14, 28),
		}, budget)
		Water.dropMeshes(point + normal * 0.4, if budget.lod >= 1 then 4 else 1, el, normal, 20)
	end)
	-- +80 ms: mist, and a crown if it struck the floor
	local g = Ground.find(point + Vector3.yAxis, Vector3.yAxis, 5)
	task.delay(0.08, function()
		Water.mist(att, 3, el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(60, 60),
			Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
		}, budget)
		if g and normal.Y > 0.6 then
			Water.crown(g.position, g.normal, 3.2, el, { time = 0.45 })
		end
	end)
	-- the tail: a puddle where it splashed down (under the body or the wall it hit)
	if g then
		task.delay(0.15, function()
			Water.puddle(g.position, g.normal, 3.2, el, 3)
		end)
	end
end

return WaterBullet
