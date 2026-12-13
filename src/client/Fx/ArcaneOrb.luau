-- Arcane Orb look (Arcane + Orb, Source "RightHand", pose "Orb": both hands cupped; Phase C 2026-12-10).
-- Fighter reel section 6 (the finisher orb and its ring cage): a slow sun of arcane energy inside a gyroscope of
-- crossed thin rings, that detonates into a dome of light.
--
-- Charge: a white-hot heart forms between the cupped hands, a cyan skin round it, three thin rings (white, cyan,
--   gold) closing in on it like a cage, streak sparks pulled in, arcs snapping off, a navy wisp, a star glint.
-- Release: a star flash, a thin ring snapping out along the throw, a navy puff.
-- Flight (slow, easy to see coming): a white-hot heart in a pulsing cyan shell and a turning lattice (OrbShell),
--   wrapped in a cage of three thin crossed rings spinning on their own axes, a glow round it, short jagged arcs
--   crawling over it, navy smoke and sparks trailing behind, its own small light.
-- Impact (Explode.Radius): a hard 3-frame star and spike crown, the ring cage flung outward and thinning to
--   nothing, a blast sphere, an electric splash, thin shock rings on the ground (white, cyan with a dark twin, a
--   gold force rim), streak sparks, crescents rising, every body in the blast flashing cyan, a world-dim kick on
--   nearby screens, broken ground with a gouge / crater and dark rocks, navy smoke, then 1.5 s of embers.
-- Interface (Fx/Bolt.luau Own, Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local ArcaneOrb = {}

-- each flying orb's ring cage, by its core part
local cages: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

local WHITE = Arcane.WHITE
local GOLD = Arcane.GOLD

-- ===== charge =====

function ArcaneOrb.charge(data, windUp: number)
	return Arcane.palmCharge(data, windUp, {
		size = 0.75,
		rings = 3,
		cage = 2.4,
		-- between the cupped hands (the pose holds them at the chest); the Source point as a fallback
		point = function(char: Model, _r: number)
			local rh = char:FindFirstChild("RightHand") :: BasePart?
			local lh = char:FindFirstChild("LeftHand") :: BasePart?
			if rh and lh and rh:IsA("BasePart") and lh:IsA("BasePart") then
				return (rh.Position + lh.Position) / 2 + Vector3.new(0, 0.25, 0)
			end
			return Common.castPoint(char, data.spell)
		end,
	})
end

-- ===== release =====

function ArcaneOrb.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.5)
	Kit.starFlash(origin, el.Secondary, 6, 2)
	Arcane.ring(Mesh.up(origin, dir), 0.8, 3.5, 0.2, WHITE, { thick = 2 })
	Kit.sparks(
		att,
		12,
		{ el = el, color = el.Secondary, dir = dir, spread = 30, speed = { 30, 55 }, life = { 0.1, 0.22 }, lod = lod }
	)
	Common.burst(
		att,
		Kit.budget.count(4, lod),
		Arcane.smoke(el.Dark, {
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 1.2 }, { 1, 3.5 } }),
			Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 0.8),
		})
	)
	Common.sound("OrbCast", origin)
end

-- ===== flight =====

function ArcaneOrb.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local cf = CFrame.lookAt(origin, origin + dir)
	local core = Common.part({ -- the white-hot heart
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 1.5,
		CFrame = cf,
		Color = el.Core,
	})
	local shell = Common.part({ -- a pulsing cyan shell
		Name = "Shell",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 2.5,
		CFrame = cf,
		Color = el.Secondary,
		Transparency = 0.6,
		Parent = core,
	})
	local _ = shell
	local function alive(): CFrame?
		return if core.Parent and not core:GetAttribute("Gone") then core.CFrame else nil
	end
	-- a turning lattice just outside the shell
	Mesh.play("OrbShell", {
		follow = alive,
		scale = 1.6,
		spin = Vector3.new(2.5, 4, 0),
		time = 10,
		hold = 1,
		color = el.Primary,
		alpha = { 0.35, 0.35 },
	})
	-- the ring cage: three thin crossed rings spinning on their own axes
	local cage = Arcane.gyro({
		count = if lod >= 0.5 then 3 else 2,
		colors = { WHITE, el.Secondary, GOLD },
		radius = 2.4,
		alpha = 0.1,
		spin = 4,
		centre = function()
			return if core.Parent and core.Transparency < 1 then core.Position else nil
		end,
	})
	local center = Instance.new("Attachment")
	center.Parent = core
	Common.emitter(center, { -- glow round it
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		LockedToPart = true,
		Rate = 24,
		Color = Common.seq(el.Secondary, el.Primary),
		Size = NumberSequence.new(7),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.12, 0.16),
	})
	if lod > 0.3 then
		Common.emitter( -- the dark neighbour: navy smoke rolling off behind it
			center,
			Arcane.smoke(el.Dark, {
				Rate = 26,
				Speed = NumberRange.new(0.5, 1.5),
				SpreadAngle = Vector2.new(180, 180),
				Size = Common.nseq({ { 0, 1.8 }, { 1, 4.2 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.45 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 0.8),
			})
		)
	end
	Common.emitter(center, { -- sparks spun off it
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.6 }, { 1, 1.6 } }),
		Rate = 40 * lod,
		Color = Common.seq(el.Core, el.Secondary, el.Primary),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.14 }, { 1, 0 } }),
		Speed = NumberRange.new(5, 11),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 3,
		Lifetime = NumberRange.new(0.25, 0.45),
	})
	if lod > 0.3 then
		Common.light(core, el.Light, 12, 1.4)
	end
	-- keep the cage handle with the core (Bolt keeps the core only)
	cages[core] = cage
	return core
end

function ArcaneOrb.step(entry, pos: Vector3, dir: Vector3, dt: number)
	entry.t = (entry.t or 0) + dt
	local t = entry.t
	local cf = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, t * 3)
	local core = entry.core
	core.CFrame = cf
	local shell = core:FindFirstChild("Shell") :: BasePart?
	if shell then
		shell.CFrame = cf
		shell.Size = Vector3.one * (2.5 + math.sin(t * 12) * 0.2)
	end
	entry.nextArc = (entry.nextArc or 0) - dt
	if entry.nextArc <= 0 then -- short jagged arcs crawling over it
		entry.nextArc = 0.07
		local a = Arcane.randomUnit()
		local b = (a + Arcane.randomUnit() * 0.8).Unit
		Common.arc(pos + a * 1.3, pos + b * 2.2 - dir * 0.8, entry.el.Core, 0.06, 0.07, 0.4, 3)
	end
end

function ArcaneOrb.stop(entry, data)
	local core = entry.core
	core:SetAttribute("Gone", true)
	local cage = cages[core]
	if cage and cage.alive then
		cage.burst(Common.Config.Spells.List[data.spell].Explode.Radius, 0.3) -- flung outward by the blast
	end
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("PointLight") then
			c.Enabled = false
		elseif c:IsA("BasePart") then
			c.Transparency = 1
		elseif c:IsA("ParticleEmitter") and c.LockedToPart then
			c:Clear()
		end
	end
	core.CFrame = CFrame.new(data.point)
	-- the cage keeps a centre while it bursts: the core stays (invisible) at the hit point for 0.3 s
	core.Transparency = 0.999
	task.delay(0.32, function()
		core.Transparency = 1
	end)
	Common.cleanup(core, 1)
end

-- ===== impact =====

local function overlayVictim(entry, data, el)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		Kit.hitOverlay(data.victim, el.Secondary)
	end
end

function ArcaneOrb.late(entry, data)
	overlayVictim(entry, data, Common.element(data.spell))
end

function ArcaneOrb.impact(data, el, entry)
	local spell = Common.Config.Spells.List[data.spell]
	local r: number = spell.Explode.Radius
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	local center = point + normal * 1
	local _, att = Common.anchor(CFrame.lookAt(center, center + normal), 3)

	if data.fizzle then -- spent at the end of its range: it collapses in on itself
		Kit.starFlash(point, el.Secondary, 4, 2, { pop = false })
		Mesh.energy("Blob", {
			cf = CFrame.new(point),
			scale = 1.2,
			grow = 0.1,
			growEase = "in",
			time = 0.14,
			hold = 0.3,
			alpha = { 0.2, 1 },
			dark = false,
		}, el)
		Kit.sparks(
			point,
			14,
			{ el = el, color = el.Secondary, speed = { 10, 25 }, life = { 0.2, 0.4 }, budget = budget }
		)
		Kit.flipBurst(
			point,
			"SmokeRoll",
			3,
			Arcane.smoke(el.Dark, {
				Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
				Speed = NumberRange.new(1, 3),
				Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.7, 1),
			}),
			{ budget = budget }
		)
		return
	end

	-- frame 1: the peak: star, spike crown, a blast sphere, a short world-dim kick on nearby screens
	Kit.stage({ from = point, hold = 0.12, dim = 0.06 })
	Kit.starFlash(center, el.Secondary, 15, 3)
	Mesh.energy(
		"SpikeBurst",
		{ cf = Mesh.up(center, normal), scale = r * 0.28, time = 0.05, cut = true, dark = false },
		el
	)
	Mesh.energy("Blob", {
		cf = CFrame.new(center),
		scale = r * 0.12,
		grow = 4.5,
		time = 0.26,
		hold = 0,
		alpha = { 0.15, 1 },
		dark = false,
	}, el)
	Mesh.play("OrbShell", { -- the lattice bursting outward
		cf = CFrame.new(center),
		scale = 1.5,
		grow = r * 0.55,
		spin = Vector3.new(3, 5, 0),
		time = 0.3,
		hold = 0,
		color = el.Secondary,
		alpha = { 0.1, 1 },
	})
	Kit.floorLight(point, el.Light, 16, 2.6, 0.6, { budget = budget })
	overlayVictim(entry, data, el)
	Arcane.overlayNear(point, r, data.caster, el.Secondary, 0.15)
	Common.sound("OrbImpact", center)
	Common.shake(0.6, 0.3, center, 50)

	-- +35 ms: electric splash; +60 ms: streak sparks and the shock rings on the ground
	task.delay(0.035, function()
		Kit.flipBurst(att, "ElectricSplash", 3, {
			Color = Common.seq(WHITE, el.Secondary),
			Size = Common.nseq({ { 0, 7 }, { 1, 11 } }),
			Lifetime = NumberRange.new(0.1, 0.14),
			Speed = NumberRange.new(0),
			Brightness = 3,
			ZOffset = 1,
		}, { budget = budget })
	end)
	local ground = Ground.find(point, Vector3.yAxis, 6)
	task.delay(0.06, function()
		Kit.sparks(center, 45, {
			el = el,
			color = el.Secondary,
			speed = { 45, 90 },
			life = { 0.2, 0.45 },
			gravity = 50,
			size = 0.26,
			budget = budget,
		})
		Kit.sparks(
			center,
			14,
			{ color = GOLD, speed = { 30, 60 }, life = { 0.15, 0.3 }, gravity = 40, budget = budget }
		)
		if ground then
			Arcane.shockRings(ground.position, ground.normal, r * 1.1, el, 0.34)
			Arcane.ring(
				Mesh.up(ground.position + ground.normal * 0.12, ground.normal),
				1,
				r * 0.75,
				0.4,
				GOLD,
				{ thick = 2, alpha = 0.15 }
			)
		else
			Arcane.ring(Mesh.up(center, normal), 1, r, 0.32, el.Secondary, { thick = 2 })
		end
	end)
	Arcane.risingSlashes(
		if ground then ground.position else point,
		el,
		if budget.lod >= 1 then 4 else 2,
		{ el.Secondary, WHITE, GOLD }
	)

	-- the dark neighbour: navy smoke rolling up out of the blast, drawn behind it
	task.delay(0.15, function()
		Kit.flipBurst(
			center,
			"SmokeRoll",
			7,
			Arcane.smoke(el.Dark, {
				SpreadAngle = Vector2.new(180, 180),
				Speed = NumberRange.new(4, 9),
				Drag = 1.5,
				Acceleration = Vector3.new(0, 3, 0),
				Size = Common.nseq({ { 0, 3 }, { 1, 7.5 } }),
				Transparency = Common.nseq({ { 0, 0.55 }, { 0.3, 0.35 }, { 1, 1 } }),
				Lifetime = NumberRange.new(1, 1.5),
				ZOffset = -1.5,
			}),
			{ budget = budget }
		)
	end)

	-- the ground breaks if the blast was close to it
	if ground and (point - ground.position).Magnitude < r * 0.6 then
		local look = Ground.impact(ground.position, ground.normal, r * 0.7, {
			glow = el.Primary,
			glowCore = WHITE,
			glowTime = 1.1,
			crackScale = 1.8,
			slabs = if budget.lod >= 1 then 10 else 5,
			pebbleCount = if budget.lod >= 1 then 8 else 3,
		})
		Mesh.rock("Crater", {
			cf = Mesh.up(ground.position + ground.normal * 0.05, ground.normal),
			scale = Vector3.new(r * 0.3, 1.2, r * 0.3),
			time = 3,
			hold = 0.85,
		}, look)
		if look then
			local darkLook = table.clone(look)
			darkLook.color = look.color:Lerp(Arcane.ROCK, 0.7)
			Mesh.throwRocks(
				ground.position,
				ground.normal,
				r * 0.5,
				darkLook,
				math.max(3, math.floor(8 * budget.lod)),
				1
			)
		end
	end

	-- the tail: embers drifting up
	task.delay(0.3, function()
		Kit.flipBurst(
			center,
			"EmberSpecks",
			18,
			Arcane.embers(el, {
				SpreadAngle = Vector2.new(180, 180),
				Speed = NumberRange.new(4, 10),
				Drag = 1.2,
				Acceleration = Vector3.new(0, 3, 0),
				Lifetime = NumberRange.new(0.9, 1.6),
			}),
			{ budget = budget }
		)
	end)
end

return ArcaneOrb
