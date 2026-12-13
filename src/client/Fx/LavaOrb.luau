-- Lava Orb look (Epic wave 1, Earth + Fire + Orb: "slow big ball, explodes on impact, made of Lava"; Strong Burn).
-- Server: Forms/Bolt.luau (Look Orb, Explode Radius 11, option Linger: where it bursts a lava pool stays that burns
-- whoever stands in it, Forms/Linger.luau). Lava's palette and pieces (Fx/Lava.luau, Fx/LavaWall.luau, shared
-- Fx/MoltenKit.luau), its own shape: Lava Bolt is a fast slug; Lava Orb is a slow molten boulder whose crust keeps
-- splitting open as it rolls through the air, until it bursts.
--
-- In plain words, phase by phase:
--   charge   (pose "LavaOrb": both hands low and wide, palms up, the body sinking as if lifting something heavy)
--            the ground glows under the hands; magma gathers between the palms into a boulder with a red-hot crust
--            cooling black, seams glowing, bubbles popping on it, drops falling and hissing; heat smoke; a red
--            floor light grows.
--   release  (both arms heave it forward) a hard star, a rolling burst of fire forward, sparks and drops.
--   flight   (slow, big) a boulder of black crust with glowing seams, turning slowly; every ~0.3 s a seam splits open
--            with a white-hot spurt of fire and a plate of crust breaks off and falls; fire and dark smoke trail it,
--            molten drops rain off it.
--   impact   it bursts: a hard star, a short world dim (0.12 s, world only), a great crown of lava, a dome of fire
--            to the blast's radius, molten chunks and black crust plates flung out, streak sparks, a ring racing over
--            the ground, dust; everyone in the blast flashes molten orange.
--   pool     (the server's Linger) a wide lava pool wells up where it burst for Linger.Duration seconds: crust plates
--            drifting on glowing lava, bubbles, smoke and embers; then it cools to black and sinks.
--
-- Interface: charge (Fx/Charge.luau OWN), muzzle / make / step / stop / late / impact (Fx/Bolt.luau Own), hit (BodyHit).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local MK = require(script.Parent.MoltenKit)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local LavaOrb = {}

local R = 1.7 -- the boulder's radius in flight
local WHITE_FIRE = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 160, 100))

-- a white-hot spurt of fire out of a split seam
local function spurt(at: Vector3, out: Vector3, el, size: number, lod: number)
	local _, att = Common.anchor(CFrame.lookAt(at, at + out), 1)
	Kit.flipBurst(att, "FireBurstHD", 2, {
		Color = WHITE_FIRE,
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(12, 12),
		Speed = NumberRange.new(8 * size, 14 * size),
		Drag = 6,
		Size = Common.nseq({ { 0, 0.6 * size }, { 1, 1.8 * size } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.2, 0.3),
		LightEmission = 0.5,
	}, { lod = lod })
	Common.burst(
		att,
		Kit.budget.count(6, lod),
		MK.drops(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(25, 25),
			Speed = NumberRange.new(8, 16),
		})
	)
end

-- ===== charge: a molten boulder gathers between the palms =====

function LavaOrb.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = Common.castPoint(char, data.spell)
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not p0 or not root then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local t0 = os.clock()
	local done = false
	local core = MK.glob(p0, 0.15, el, MK.RED_HOT)
	local crust = core:FindFirstChild("Crust") :: BasePart?
	if crust then
		Common.tween(crust, windUp, { Color = el.Dark })
	end
	local att = Instance.new("Attachment")
	att.Parent = core
	local drips = Common.emitter(att, MK.drops(el, { Rate = 10 * lod }))
	local smoke = Common.emitter(
		att,
		FR.smoke(el.Dark, {
			Rate = if lod > 0.3 then 12 else 0,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(25, 25),
			Speed = NumberRange.new(2, 3),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.8),
		})
	)
	-- the floor under the hands answers: magma cracks creep out from under the caster
	local g, gn = FR.ground(root.Position, 8)
	Kit.groundMark("magma", g + gn, gn, 5, { el = el, coolTime = windUp + 1.2 })
	local light = Kit.floorLight(p0, el.Light, 11, 1.8, 0.4, { grow = windUp })
	Kit.starFlash(p0, el.Secondary, 1.8, 2, { pop = false, streak = false })
	Common.sound("FlameCast", core)
	Common.sound("PillarWarn", g)

	local nextBubble = 0.1
	Kit.every(function(_dt, t)
		if done or not char.Parent then
			return false
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local r = 0.15 + 0.85 * e
		local p = Common.castPoint(char, data.spell)
		if p then
			local at = p + Vector3.new(0, r * 0.6, 0)
			MK.placeGlob(core, CFrame.new(at) * CFrame.Angles(t * 0.8, t * 1.4, 0), r * (1 + math.sin(t * 18) * 0.04))
			if t >= nextBubble then
				nextBubble = t + 0.1 + math.random() * 0.08
				MK.bubble(at + MK.randomUnit() * r, 0.35 + e * 0.4, el, lod)
			end
		end
		drips.Rate = (8 + 28 * e) * lod
		return true
	end)

	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		local p = core.Position
		smoke.Enabled = false
		MK.dropGlob(core)
		if cancelled then -- it crusts over and slumps to the floor
			Kit.popLight(light, true)
			Common.burst(att, 12, MK.drops(el, { Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(180, 180) }))
			MK.chunks(p, Vector3.yAxis, 3, 6, el, Kit.budget.new(p, true))
			Common.sound("CastFizzle", p)
		end
	end
	return handle
end

-- ===== release =====

function LavaOrb.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.8)
	Kit.starFlash(origin, el.Secondary, 5, 2)
	Kit.flipBurst(att, "FireBurstHD", 6, {
		Color = WHITE_FIRE,
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(35, 35),
		Speed = NumberRange.new(10, 18),
		Drag = 5,
		Size = Common.nseq({ { 0, 2 }, { 0.4, 3.6 }, { 1, 4.5 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.3, 0.45),
		LightEmission = 0.5,
	}, { budget = budget })
	Kit.sparks(
		att,
		16,
		{ el = el, dir = dir, spread = 35, speed = { 25, 45 }, life = { 0.15, 0.3 }, gravity = 50, budget = budget }
	)
	Common.burst(
		att,
		Kit.budget.count(12, budget.lod),
		MK.drops(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(40, 40),
			Speed = NumberRange.new(8, 16),
		})
	)
	Common.sound("OrbCast", origin)
	Common.sound("FlameCast", origin)
	Common.shake(0.12, 0.15, origin, 25)
end

-- ===== flight: the molten boulder =====

function LavaOrb.make(origin: Vector3, _dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local core = MK.glob(origin, R, el)
	local att = Instance.new("Attachment")
	att.Parent = core
	Common.emitter(
		att,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 40,
			Size = Common.nseq({ { 0, R * 1.6 }, { 0.5, R * 1.2 }, { 1, 0.4 } }),
			Speed = NumberRange.new(0.5, 1.5),
			Acceleration = Vector3.new(0, 4, 0),
			Lifetime = NumberRange.new(0.25, 0.4),
			LightEmission = 0.4,
		})
	)
	if lod > 0.3 then
		Common.emitter(
			att,
			FR.smoke(el.Dark, {
				Rate = 18,
				Speed = NumberRange.new(0.3, 1),
				Acceleration = Vector3.new(0, 3, 0),
				Size = Common.nseq({ { 0, R * 1.4 }, { 1, R * 2.8 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.5 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.8, 1.2),
				ZOffset = -1,
			})
		)
	end
	Common.emitter(
		att,
		MK.drops(el, {
			Rate = 45 * lod,
			Speed = NumberRange.new(1, 4),
			SpreadAngle = Vector2.new(180, 180),
			Shape = Enum.ParticleEmitterShape.Sphere,
		})
	)
	Common.emitter(
		att,
		FR.embers(el, { Rate = 20 * lod, Speed = NumberRange.new(1, 3), Lifetime = NumberRange.new(0.6, 1) })
	)
	if lod > 0.3 then
		Common.light(core, el.Light, 14, 1.4)
	end
	core:SetAttribute("Lod", lod)
	return core
end

function LavaOrb.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	local core = entry.core
	local t = os.clock()
	MK.placeGlob(
		core,
		CFrame.lookAt(pos, pos + dir) * CFrame.Angles(-t * 2.5, t * 0.7, 0),
		R * (1 + math.sin(t * 7) * 0.03)
	)
	if t >= (entry.nextSplit or 0) then
		local first = entry.nextSplit == nil
		entry.nextSplit = t + 0.26 + math.random() * 0.1
		if not first then -- a seam splits open: a white-hot spurt, and a plate of crust breaks off and falls
			local lod = core:GetAttribute("Lod") or 1
			local out = (MK.randomUnit() + Vector3.new(0, 0.4, 0)).Unit
			Kit.starFlash(pos + out * R, entry.el.Core, 1.6, 2, { pop = false, streak = false })
			spurt(pos + out * R * 0.9, out, entry.el, 1, lod)
			if lod >= 0.5 then
				Mesh.play("CrustPlate", {
					cf = CFrame.new(pos + out * R) * Mesh.randomTurn(),
					scale = 0.6 + math.random() * 0.4,
					vel = dir * 10 + out * 8,
					gravity = 80,
					spin = MK.randomUnit() * 10,
					time = 0.9,
					hold = 0.7,
					color = entry.el.Dark,
					material = Enum.Material.Basalt,
					alpha = { 0, 1 },
				})
			end
		end
	end
end

function LavaOrb.stop(entry, _data)
	MK.dropGlob(entry.core, 1.5)
end

-- ===== impact: it bursts, then the pool wells up =====

function LavaOrb.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		FR.overlay(data.victim, Common.element(data.spell).Primary, 0.45)
	end
end

function LavaOrb.impact(data, el, _entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	local spell = Common.Config.Spells.List[data.spell]
	local radius = (spell and spell.Explode and spell.Explode.Radius) or 11
	local center = point + normal * 1.4
	local _, att = Common.anchor(CFrame.lookAt(center, center + normal), 3)
	local g, gn = FR.ground(point, 10)

	-- frame 1: a hard star, a short world-only dim, a great crown of lava, a dome of fire
	Kit.starFlash(center, el.Secondary, 13, 3)
	Kit.starFlash(center, el.Core, 6, 2, { streak = false })
	Kit.stage({ from = point, hold = 0.12, worldOnly = true, tint = el.Light, world = 0.25 })
	Mesh.energy("SplashCrown", {
		cf = Mesh.up(g, gn, math.random() * 6),
		scale = Vector3.new(radius * 0.32, radius * 0.3, radius * 0.32),
		grow = Vector3.new(1.5, 1.25, 1.5),
		time = 0.45,
		hold = 0.25,
		alpha = { 0, 1 },
		dark = el.Dark,
	}, el)
	Kit.flipBurst(att, "FireBurstHD", 12, {
		Color = WHITE_FIRE,
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(95, 95),
		Speed = NumberRange.new(radius * 0.9, radius * 1.5),
		Drag = 5,
		Acceleration = Vector3.new(0, 5, 0),
		Size = Common.nseq({ { 0, 3 }, { 0.4, 6 }, { 1, 8 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.25 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.5, 0.7),
		LightEmission = 0.5,
	}, { budget = budget })
	-- everyone in the blast flashes molten orange (the server hit them)
	for _, body in ipairs(Targets.all()) do
		local r = body ~= data.caster and Targets.root(body)
		if r and (r.Position - center).Magnitude <= radius + 1.5 then
			FR.overlay(body, el.Primary, 0.45)
		end
	end
	Common.sound("OrbImpact", point)
	Common.sound("WallBreak", point)
	Common.sound("SplashCast", point)
	Common.shake(0.45, 0.3, point, 45)

	-- +35 ms: chunks, crust plates and streak sparks; +60 ms: a ring over the ground and dust rolling out
	task.delay(0.035, function()
		Kit.sparks(center, 40, {
			el = el,
			dir = normal,
			spread = 80,
			speed = { 35, 70 },
			life = { 0.25, 0.5 },
			gravity = 80,
			size = 0.26,
			budget = budget,
		})
		MK.chunks(center, normal, 10, 30, el, budget)
		if att.Parent then
			Common.burst(
				att,
				Kit.budget.count(20, budget.lod),
				MK.drops(el, { SpreadAngle = Vector2.new(90, 90), Speed = NumberRange.new(16, 30) })
			)
		end
	end)
	task.delay(0.06, function()
		Mesh.play("RingThin", {
			cf = Mesh.up(g + gn * 0.2, gn),
			scale = Vector3.new(radius * 0.2, 4, radius * 0.2),
			grow = Vector3.new(5, 0.15, 5),
			time = 0.35,
			hold = 0.1,
			color = el.Secondary,
			alpha = { 0, 1 },
		})
		Earth.dustRoll(g, gn, radius * 0.8, { budget = budget, jets = 8 })
	end)
	-- the pool wells up (the server's Linger)
	local l = spell and spell.Linger
	if l then
		task.delay(0.12, function()
			MK.pool(g, gn, l.Radius, l.Duration, el, budget, { grow = 0.35 })
		end)
	end
end

-- ===== a struck body =====

function LavaOrb.hit(point: Vector3, el, data)
	MK.hit(point, el, data, 1.3)
end

return LavaOrb
