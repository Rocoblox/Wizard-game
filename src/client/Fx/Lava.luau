-- Lava look (Rare, Fire + Earth: "a lava pool that burns anyone standing in it", Wizard Combo Spells §4; Strong
-- Burn). Server: Forms/Pool.luau (SpellFx "SpellStep" fx "Lava", step "cast"). Phase C/E look rules.
--
-- In plain words, phase by phase:
--   charge   both hands low and cupped: a glob of molten rock wells up between the palms, a white-hot core in a
--            red-orange skin with a black crust forming on it, molten drops dripping off and hissing, heat smoke
--            curling up, a red light growing on the floor; a rune circle marks where it will land.
--   release  a star between the hands; the glob is heaved on a high arc, dripping and smoking.
--   splash   it lands with a hard star and a crown of molten lava thrown up (Blender splash crown, Neon), molten
--            chunks flying and cooling, fire and sparks, a thin ring, the screen dims a moment (staged).
--   pool     for the pool's Duration: a round pool of black crust plates (Blender mesh) over glowing molten lava
--            that shows through the seams and pulses, bubbles swelling and popping with little splashes, heat
--            smoke and embers rising, a red light on everything near it. Then it cools: the glow fades through
--            dim red to near-black and the crust sinks away.
--   status   Strong Burn on a body: molten patches stuck to the legs and lower body that cool from yellow-orange
--            to dark red to black crust, fire licking off the body, heat shimmer, embers and dark smoke, molten drops
--            falling and hissing on the floor (Fx/ElementFx calls Lava.status; refreshed, never stacked).
--   hit      a splash of lava on the body; it flashes molten red-orange (once a second at most).
--
-- Interface: Lava.charge(data, windUp) (Fx/Charge.luau OWN), Lava.cast(data) (SpellStep), Lava.hit(point, el, data)
-- (BodyHit), Lava.status(victim, time) (Fx/ElementFx.luau, effect "StrongBurn").

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)

local Lava = {}

local function randomUnit(): Vector3
	local v = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	return if v.Magnitude > 1e-3 then v.Unit else Vector3.yAxis
end

local function dripProps(el, props)
	local base = {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Secondary, el.Primary),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.22 }, { 1, 0.12 } }),
		Speed = NumberRange.new(0, 1),
		Acceleration = Vector3.new(0, -45, 0),
		Lifetime = NumberRange.new(0.35, 0.5),
	}
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	return base
end

-- a glob of lava: white-hot core, red-orange skin and dark crust patches (or just the two balls)
local function glob(pos: Vector3, r: number, el)
	local core = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * r * 1.4,
		CFrame = CFrame.new(pos),
		Color = el.Secondary,
	})
	Common.part({
		Name = "Skin",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * r * 2,
		CFrame = CFrame.new(pos),
		Color = el.Primary,
		Transparency = 0.25,
		Parent = core,
	})
	local crust = Mesh.clone("MagmaShell", {
		Name = "Crust",
		Size = Vector3.one * r * 2.15,
		CFrame = CFrame.new(pos),
		Material = Enum.Material.Basalt,
		Color = el.Dark,
		Parent = core,
	})
	return core, crust
end

local function placeGlob(core: BasePart, pos: Vector3, r: number, spin: number)
	local cf = CFrame.new(pos) * CFrame.Angles(spin * 0.7, spin, 0)
	core.CFrame = cf
	core.Size = Vector3.one * r * 1.4
	local skin = core:FindFirstChild("Skin") :: BasePart?
	if skin then
		skin.CFrame = cf
		skin.Size = Vector3.one * r * 2
	end
	local crust = core:FindFirstChild("Crust") :: BasePart?
	if crust then
		crust.CFrame = cf
		crust.Size = Vector3.one * r * 2.15
	end
end

-- ===== charge: molten rock wells up between the palms =====

function Lava.charge(data, windUp: number)
	local char: Model = data.caster
	local el, spell = Common.element(data.spell)
	local p0 = Common.castPoint(char, data.spell)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local t0 = os.clock()
	local done = false
	local core = glob(p0, 0.12, el)
	local att = Instance.new("Attachment")
	att.Parent = core
	local up = Instance.new("Attachment")
	up.Parent = core

	local lick = Common.emitter(
		up,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 18,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(25, 25),
			Speed = NumberRange.new(1.5, 3),
			Acceleration = Vector3.new(0, 5, 0),
			Size = Common.nseq({ { 0, 0.6 }, { 1, 0.15 } }),
			Lifetime = NumberRange.new(0.2, 0.3),
			LightEmission = 0.4,
		})
	)
	local drips = Common.emitter(att, dripProps(el, { Rate = 10 * lod }))
	local smoke = Common.emitter(
		up,
		FR.smoke(el.Dark, {
			Rate = if lod > 0.3 then 12 else 0,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(20, 20),
			Speed = NumberRange.new(2, 3),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 0.5 }, { 1, 1.8 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.8),
		})
	)
	-- where it will land: a rune circle on the aimed spot (the server's spot: aim, no further than Range)
	local rune = nil
	if data.aim and char.PrimaryPart then
		local rootPos = char.PrimaryPart.Position
		local off = Vector3.new(data.aim.X - rootPos.X, 0, data.aim.Z - rootPos.Z)
		if off.Magnitude > (spell.Range or 50) then
			off = off.Unit * (spell.Range or 50)
		end
		local spot = FR.ground(Vector3.new(rootPos.X + off.X, math.max(data.aim.Y, rootPos.Y), rootPos.Z + off.Z), 30)
		rune = Kit.groundMark("rune", spot, Vector3.yAxis, (spell.Radius or 8) * 2, {
			el = el,
			life = windUp + (spell.Travel or 0.55) + 0.3,
		})
	end
	Kit.starFlash(p0, el.Secondary, 1.6, 2, { pop = false, streak = false })
	local light = Kit.floorLight(p0, el.Light, 10, 1.8, 0.35, { grow = windUp })
	Common.sound("FlameCast", core)

	Kit.every(function()
		if done or not char.Parent then
			return false
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local r = 0.12 + 0.5 * e
		local p = Common.castPoint(char, data.spell)
		if p then
			placeGlob(core, p, r, os.clock() * 2)
			up.WorldPosition = p + Vector3.new(0, r, 0)
		end
		lick.Size = Common.nseq({ { 0, r * 1.6 }, { 1, r * 0.4 } })
		drips.Rate = (6 + 20 * e) * lod
		return true
	end)

	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		local p = core.Position
		lick.Enabled = false
		drips.Enabled = false
		smoke.Enabled = false
		for _, d in ipairs(core:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Transparency = 1
			end
		end
		core.Transparency = 1
		Common.cleanup(core, 1)
		if cancelled then
			if rune then
				rune:stop()
			end
			Kit.popLight(light, true)
			Common.burst(att, 10, dripProps(el, { Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(180, 180) }))
			Kit.flipBurst(
				p,
				"SmokeRoll",
				3,
				FR.smoke(el.Dark, {
					Speed = NumberRange.new(1, 3),
					Acceleration = Vector3.new(0, 4, 0),
					Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
					Lifetime = NumberRange.new(0.5, 0.8),
				})
			)
			Common.sound("CastFizzle", p)
		end
	end
	return handle
end

-- ===== release, flight, splash and pool =====

function Lava.cast(data)
	local el, spell = Common.element(data.spell)
	local caster: Model = data.caster
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local from: Vector3 = Common.castPoint(caster, data.spell) or data.origin or (point + Vector3.new(0, 5, 0))
	local travel: number = spell.Travel or 0.55
	local budget = Kit.budget.new(point, Kit.isMine(caster, nil))

	-- release: a star between the hands, and the glob heaved on a high arc
	Kit.starFlash(from, el.Secondary, 4, 2)
	Kit.sparks(
		from,
		12,
		{ el = el, dir = Vector3.yAxis, spread = 40, speed = { 20, 40 }, gravity = 60, budget = budget }
	)
	Common.sound("OrbCast", from)
	local core = glob(from, 0.75, el)
	local att = Instance.new("Attachment")
	att.Parent = core
	Common.emitter(att, dripProps(el, { Rate = 40 * budget.lod, Lifetime = NumberRange.new(0.4, 0.6) }))
	Common.emitter(
		att,
		FR.smoke(el.Dark, {
			Rate = 30,
			Speed = NumberRange.new(0.5, 1.5),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.8),
		})
	)
	Common.emitter(
		att,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 30,
			Size = Common.nseq({ { 0, 1.4 }, { 1, 0.4 } }),
			Speed = NumberRange.new(0.5, 1.5),
			Lifetime = NumberRange.new(0.15, 0.25),
			LightEmission = 0.4,
		})
	)
	local peak = math.max(6, (point - from).Magnitude * 0.35)
	local t0 = os.clock()
	Kit.every(function()
		local k = math.clamp((os.clock() - t0) / math.max(travel, 0.05), 0, 1)
		local pos = from:Lerp(point + normal * 0.6, k) + Vector3.new(0, math.sin(k * math.pi) * peak, 0)
		if core.Parent then
			placeGlob(core, pos, 0.75, os.clock() * 4)
		end
		if k >= 1 then
			for _, d in ipairs(core:GetDescendants()) do
				if d:IsA("ParticleEmitter") then
					d.Enabled = false
				elseif d:IsA("BasePart") then
					d.Transparency = 1
				end
			end
			core.Transparency = 1
			Common.cleanup(core, 1)
			return false
		end
		return true
	end)

	task.delay(travel, function()
		Lava.splash(data, el, spell, point, normal, budget)
	end)
end

function Lava.splash(_data, el, spell, point: Vector3, normal: Vector3, budget)
	local radius: number = spell.Radius or 8
	local duration: number = spell.Duration or 4
	local center = point + normal * 0.8
	local _, att = Common.anchor(CFrame.lookAt(center, center + normal), 3)

	-- frame 1: a hard star, a crown of molten lava thrown up, fire
	Kit.starFlash(center, el.Secondary, 11, 3)
	Mesh.energy("SplashCrown", {
		cf = Mesh.up(point, normal, math.random() * 6),
		scale = Vector3.new(radius * 0.35, radius * 0.3, radius * 0.35),
		grow = Vector3.new(1.5, 1.2, 1.5),
		time = 0.4,
		hold = 0.25,
		alpha = { 0, 1 },
		dark = el.Dark,
	}, el)
	Kit.flipBurst(att, "FireBurstHD", 8, {
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 170, 120)),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(70, 70),
		Speed = NumberRange.new(6, 14),
		Drag = 5,
		Acceleration = Vector3.new(0, 5, 0),
		Size = Common.nseq({ { 0, 4 }, { 0.4, 7 }, { 1, 9 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.5, 0.7),
		LightEmission = 0.5,
	}, { budget = budget })
	Kit.stage({ from = point, hold = 0.12, worldOnly = true, tint = el.Light, world = 0.3 })
	Common.sound("OrbImpact", point)
	Common.sound("SplashCast", point)
	Common.shake(0.3, 0.22, point, 35)

	-- +35 ms: molten chunks and lava drops thrown out; +60 ms: a thin ring over the ground
	task.delay(0.035, function()
		Kit.sparks(center, 30, {
			el = el,
			dir = normal,
			spread = 70,
			speed = { 30, 60 },
			life = { 0.25, 0.5 },
			gravity = 80,
			size = 0.26,
			budget = budget,
		})
		if Mesh.has("EmberChunk") then
			for _ = 1, (if budget.lod >= 1 then 8 elseif budget.lod >= 0.5 then 5 else 2) do
				local out = (normal * 1.4 + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 1.6).Unit
				Mesh.play("EmberChunk", {
					cf = CFrame.new(center) * Mesh.randomTurn(),
					scale = 0.4 + math.random() * 0.5,
					vel = out * (20 + math.random() * 18),
					gravity = 90,
					drag = 0.5,
					spin = randomUnit() * 14,
					time = 0.9 + math.random() * 0.4,
					hold = 0.75,
					color = el.Secondary,
					colorTo = el.Primary:Lerp(el.Dark, 0.7),
					alpha = { 0, 1 },
				})
			end
		end
	end)
	task.delay(0.06, function()
		Mesh.play("RingThin", {
			cf = Mesh.up(point + normal * 0.15, normal),
			scale = Vector3.new(1.5, 4, 1.5),
			grow = Vector3.new(radius * 0.9, 0.15, radius * 0.9),
			time = 0.3,
			hold = 0.1,
			color = el.Secondary,
			alpha = { 0, 1 },
		})
	end)

	-- the pool: glowing molten lava under a crust of black plates
	local cf = Mesh.up(point + normal * 0.05, normal, math.random() * 6)
	local pool = Common.part({ -- the molten lava (Neon disc), showing through the seams
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.12, radius * 1.9, radius * 1.9),
		CFrame = cf * CFrame.new(0, 0.12, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color = el.Primary,
	})
	Common.cleanup(pool, duration + 2.5)
	local crust = Mesh.clone("LavaPool", {
		Size = Vector3.new(radius * 2, 0.7, radius * 2),
		CFrame = cf * CFrame.new(0, 0.3, 0),
		Material = Enum.Material.Basalt,
		Color = el.Dark,
	})
	if crust then
		Common.cleanup(crust, duration + 2.5)
	end
	-- the pool glows white-hot for a moment, then settles to a pulsing molten red-orange
	local glow = Kit.crystalGlow(pool, { el = el, hot = 5, flash = 0.06, toColor = 0.3 })
	local light = Kit.floorLight(point, el.Light, math.min(radius * 1.8, 18), 2, duration + 0.8, { budget = budget })

	-- the pool's own particles: heat smoke and embers rising off its whole area, plus bubbles popping
	local pad = Common.part({
		Size = Vector3.new(radius * 1.6, 0.2, radius * 1.6),
		CFrame = CFrame.new(point + normal * 0.5),
		Transparency = 1,
	})
	Common.cleanup(pad, duration + 3)
	local rise = Common.emitter(
		pad,
		FR.smoke(el.Dark, {
			Rate = 6 * math.max(budget.lod, 0.5),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(10, 10),
			Speed = NumberRange.new(2, 4),
			Acceleration = Vector3.new(0, 2, 0),
			Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.55 }, { 1, 1 } }),
			Lifetime = NumberRange.new(1.4, 2),
		})
	)
	local embers = Common.emitter(
		pad,
		FR.embers(el, {
			Rate = 16 * budget.lod,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(25, 25),
			Speed = NumberRange.new(2, 6),
			Acceleration = Vector3.new(0, 2, 0),
			Lifetime = NumberRange.new(0.8, 1.5),
		})
	)
	local licks = Common.emitter(
		pad,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 8 * math.max(budget.lod, 0.5),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(5, 5),
			Speed = NumberRange.new(1, 2),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 0.8 }, { 0.5, 1.4 }, { 1, 0.2 } }),
			Lifetime = NumberRange.new(0.5, 0.8),
			LightEmission = 0.4,
		})
	)

	local tEnd = os.clock() + duration
	-- the molten glow pulses slowly (colour between Primary and Secondary)
	local t0 = os.clock()
	task.delay(0.4, function()
		glow:stop()
		Kit.every(function()
			if os.clock() > tEnd or not pool.Parent then
				return false
			end
			local s = 0.5 + 0.5 * math.sin((os.clock() - t0) * 3)
			pool.Color = el.Primary:Lerp(el.Secondary, s * 0.6)
			return true
		end)
	end)
	-- bubbles swell and pop with a little splash
	task.spawn(function()
		while os.clock() < tEnd - 0.4 do
			local a = math.random() * math.pi * 2
			local d = math.sqrt(math.random()) * radius * 0.8
			local p = point + Vector3.new(math.cos(a) * d, 0.35, math.sin(a) * d)
			local s = 0.5 + math.random() * 0.6
			Mesh.play("Blob", {
				cf = CFrame.new(p),
				scale = s * 0.3,
				grow = 1 / 0.3,
				growEase = "in",
				time = 0.3,
				hold = 0.9,
				color = el.Secondary,
				colorTo = el.Primary,
				alpha = { 0, 0.2 },
				cut = true,
			})
			task.delay(0.3, function()
				Kit.starFlash(p, el.Secondary, 1.4 * s, 2, { pop = false, streak = false })
				Kit.sparks(p, 6, {
					el = el,
					dir = Vector3.yAxis,
					spread = 50,
					speed = { 8, 16 },
					gravity = 60,
					life = { 0.2, 0.4 },
					lod = budget.lod,
				})
			end)
			task.wait(0.25 + math.random() * 0.25)
		end
	end)

	-- the end: the lava cools through dim red to near-black, the crust sinks away
	task.delay(duration, function()
		rise.Enabled = false
		embers.Enabled = false
		licks.Enabled = false
		local g2 = Kit.crystalGlow(pool, { el = el, hot = 1, flash = 0, toColor = 0.01, hold = 0, coolTime = 1.2 })
		task.delay(1.3, function()
			g2:stop()
			Kit.fade(pool, 0.6, { thin = "X" })
			if crust then
				Common.tween(crust, 0.8, { CFrame = crust.CFrame * CFrame.new(0, -0.6, 0), Transparency = 1 })
			end
		end)
		if light then
			Kit.fade(light, 1)
		end
	end)
end

-- ===== Strong Burn on a body (Fx/ElementFx "StrongBurn") =====
-- Owner 2026-12-10: "the effects you put on the characters need to look more realistic". Someone burning in lava:
--   molten patches stuck to the legs and lower body (Blender CrustPlate: a glowing Neon skin under a Basalt crust).
--     Each lands white-hot yellow, then cools: orange, dark red, and a black crust closes over it with red seams
--     glowing at its edge. New splashes keep landing while the burn lasts (an old patch re-heats, so the count stays
--     bounded);
--   real fire licking up off the patches (FireLoop tongues on the torso and each leg), a faint warm heat shimmer
--     rising over the body, embers and dark sooty smoke;
--   molten drops falling off the legs: each falls with gravity to the floor and lands as a small glowing splat that
--     hisses (a spit of sparks and a white steam wisp), cools to black and fades;
--   a flickering orange light on the body.
-- Refreshed, never stacked (FireReactions.lasting): the pool re-lights the burn every half second.
local CRUST_COOL = Color3.fromRGB(120, 22, 8) -- dark red, before the crust goes black
local LIMBS_R15 =
	{ "LowerTorso", "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot" }
local LIMBS_R6 = { "Torso", "Left Leg", "Right Leg" }
local WEIGHT = { LowerTorso = 2, LeftUpperLeg = 3, RightUpperLeg = 3, LeftLowerLeg = 3, RightLowerLeg = 3 }

-- molten colour by age (s): white-hot yellow -> bright orange -> red-orange -> dark red -> almost black
local function moltenColor(el, age: number): Color3
	if age < 0.25 then
		return el.Core:Lerp(el.Secondary, age / 0.25)
	elseif age < 0.8 then
		return el.Secondary:Lerp(el.Primary, (age - 0.25) / 0.55)
	elseif age < 1.8 then
		return el.Primary:Lerp(CRUST_COOL, (age - 0.8) / 1.0)
	end
	return CRUST_COOL:Lerp(Color3.fromRGB(45, 8, 4), math.min((age - 1.8) / 1.5, 1))
end

type Patch = {
	limb: BasePart,
	off: CFrame,
	size: number,
	glow: BasePart,
	crust: BasePart?,
	born: number,
}

local function limbsOf(victim: Model): { BasePart }
	local out = {}
	for _, list in ipairs({ LIMBS_R15, LIMBS_R6 }) do
		for _, n in ipairs(list) do
			local p = victim:FindFirstChild(n)
			if p and p:IsA("BasePart") then
				for _ = 1, WEIGHT[n] or 1 do -- (the legs get most of the splashes)
					table.insert(out, p)
				end
			end
		end
		if #out > 0 then
			return out
		end
	end
	return out
end

-- a spot on the limb's surface, the plate's +Y pointing out of the skin; lower on the leg is likelier
local function surfaceSpot(limb: BasePart): CFrame
	local sz = limb.Size
	local a = math.random() * math.pi * 2
	local y = (math.random() ^ 0.7 - 0.5) * -sz.Y * 0.8 -- (biased toward the bottom of the limb)
	local r = (math.abs(math.cos(a)) * sz.X + math.abs(math.sin(a)) * sz.Z) * 0.5 * 0.82
	return CFrame.new(math.cos(a) * r, y, math.sin(a) * r)
		* CFrame.Angles(0, -a, 0)
		* CFrame.Angles(0, 0, -math.pi / 2) -- +Y now points along the outward direction
		* CFrame.Angles(0, math.random() * math.pi * 2, 0)
end

local function newPatch(el, limb: BasePart): Patch?
	local size = 0.35 + math.random() * 0.3
	local glow = Mesh.clone("CrustPlate", { Material = Enum.Material.Neon, Color = el.Core })
		or Common.part({ Material = Enum.Material.Neon, Color = el.Core, Size = Vector3.one })
	local crust = Mesh.clone("CrustPlate", {
		Material = Enum.Material.Basalt,
		Color = el.Dark,
		Transparency = 1,
	})
	local p: Patch =
		{ limb = limb, off = surfaceSpot(limb), size = size, glow = glow, crust = crust, born = os.clock() }
	return p
end

-- draw a patch at its age: the molten skin cools, the crust closes over it from the middle out
local function drawPatch(el, p: Patch, now: number)
	local age = now - p.born
	local cf = p.limb.CFrame * p.off
	local s = p.size
	p.glow.CFrame = cf
	p.glow.Color = moltenColor(el, age)
	-- the splash spreads in the first 0.12 s, then sits as a flat lump on the skin
	local spread = math.min(age / 0.12, 1)
	p.glow.Size = Vector3.new(1.43 * s, 0.32 * s, 1.27 * s) * (0.5 + 0.5 * spread)
	p.glow.Transparency = math.clamp((age - 2.5) / 3, 0, 0.35)
	if p.crust then
		local c = math.clamp((age - 0.5) / 1.6, 0, 1) -- crust forming 0.5 .. 2.1 s
		local cover = 0.25 + 0.65 * (1 - (1 - c) ^ 2) -- (never quite all: red seams stay at the edge)
		p.crust.CFrame = cf * CFrame.new(0, 0.03 * s, 0)
		p.crust.Size = Vector3.new(1.43 * s * cover, 0.42 * s, 1.27 * s * cover)
		p.crust.Transparency = if c <= 0 then 1 else 0
		p.crust.Color = Color3.fromRGB(78, 30, 18):Lerp(el.Dark, c)
	end
end

-- a molten drop falling off a leg to the floor, landing as a small splat that hisses, cools and fades
local function drip(el, from: Vector3, victim: Model, lod: number)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { Common.Folder, victim }
	local hit = workspace:Raycast(from, Vector3.new(0, -14, 0), params)
	if not hit then
		return
	end
	local drop = Mesh.clone("Droplet", { Material = Enum.Material.Neon, Color = el.Secondary })
		or Common.part({ Shape = Enum.PartType.Ball, Color = el.Secondary })
	drop.Size = if drop:IsA("MeshPart") then Vector3.new(0.13, 0.3, 0.13) else Vector3.one * 0.16
	local fall = from.Y - hit.Position.Y
	local tFall = math.sqrt(2 * math.max(fall, 0.1) / 70)
	Kit.every(function(_dt, t)
		if t < tFall and drop.Parent then
			local y = from.Y - 35 * t * t
			drop.CFrame = CFrame.new(from.X, y, from.Z)
			drop.Color = el.Secondary:Lerp(el.Primary, t / tFall)
			return true
		end
		drop:Destroy()
		-- the splat on the floor: glowing, cooling to a black blot, then gone
		local n = hit.Normal
		local splat = Mesh.clone("Puddle", { Material = Enum.Material.Neon, Color = el.Secondary })
		local sizeK = 0.22 + math.random() * 0.18
		if splat then
			splat.Size = Vector3.new(1.94 * sizeK, 0.05, 2.38 * sizeK)
			splat.CFrame = Mesh.up(hit.Position + n * 0.03, n, math.random() * math.pi * 2)
			Kit.every(function(_d, tt)
				if not splat.Parent then
					return false
				end
				splat.Color = moltenColor(el, 0.25 + tt * 1.3)
				if tt > 1.1 then
					splat.Material = Enum.Material.Basalt
					splat.Color = el.Dark
					Kit.fade(splat, 0.8, { thin = "XZ" })
					return false
				end
				return true
			end)
		end
		local _, att = Common.anchor(CFrame.new(hit.Position + n * 0.1), 1.6)
		if lod >= 0.5 then -- the hiss: a spit of hot sparks and a little white steam
			Common.burst(
				att,
				3,
				dripProps(el, {
					Size = Common.nseq({ { 0, 0.08 }, { 1, 0 } }),
					Speed = NumberRange.new(4, 8),
					SpreadAngle = Vector2.new(50, 50),
					EmissionDirection = Enum.NormalId.Top,
					Acceleration = Vector3.new(0, -60, 0),
					Lifetime = NumberRange.new(0.15, 0.3),
				})
			)
			local steam = Common.emitter(
				att,
				FR.smoke(Color3.fromRGB(225, 222, 218), {
					Size = Common.nseq({ { 0, 0.3 }, { 1, 1.1 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.55 }, { 1, 1 } }),
					Speed = NumberRange.new(1.5, 3),
					EmissionDirection = Enum.NormalId.Top,
					Lifetime = NumberRange.new(0.5, 0.8),
					LightInfluence = 0.8,
				})
			)
			steam:Emit(2)
		end
		return false
	end)
end

function Lava.status(victim: Model, time: number)
	local el = Common.Config.Spells.Elements.Lava
	FR.lasting("StrongBurn", victim, time, function(torso: BasePart)
		local Players = game:GetService("Players")
		local mine = Players.LocalPlayer ~= nil and victim == Players.LocalPlayer.Character
		local lod = Kit.budget.lod(torso.Position, mine)
		local lower = (victim:FindFirstChild("LowerTorso") or torso) :: BasePart
		local list: { Instance } = {}
		-- fire licking up off the body: tongues on the torso (the first one is the handle FR.lasting checks)
		local flameProps = {
			Color = Common.seq(el.Core, el.Secondary, el.Primary, CRUST_COOL),
			Size = Common.nseq({ { 0, 0.7 }, { 0.4, 1.5 }, { 1, 0.6 } }),
			Transparency = Common.nseq({ { 0, 0.35 }, { 0.15, 0.05 }, { 0.75, 0.35 }, { 1, 1 } }),
			Speed = NumberRange.new(1.5, 3.5),
			Acceleration = Vector3.new(0, 9, 0),
			Lifetime = NumberRange.new(0.35, 0.55),
			Rate = 12,
			SpreadAngle = Vector2.new(25, 25),
			EmissionDirection = Enum.NormalId.Top,
			LightEmission = 0.75,
			Rotation = NumberRange.new(-15, 15),
		}
		table.insert(list, Common.emitter(lower, FR.flame(flameProps)))
		local legs: { BasePart } = {}
		for _, n in ipairs({ "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "Left Leg", "Right Leg" }) do
			local l = victim:FindFirstChild(n)
			if l and l:IsA("BasePart") then
				table.insert(legs, l)
			end
		end
		-- smaller tongues up each leg
		local legFlame = table.clone(flameProps)
		legFlame.Size = Common.nseq({ { 0, 0.45 }, { 0.4, 1.0 }, { 1, 0.4 } })
		legFlame.Rate = 6 * lod
		legFlame.Lifetime = NumberRange.new(0.3, 0.45)
		for _, l in ipairs(legs) do
			table.insert(list, Common.emitter(l, FR.flame(legFlame)))
		end
		-- a faint heat shimmer rising over the body (warm, almost clear wisps)
		table.insert(
			list,
			Common.emitter(
				torso,
				FR.smoke(Color3.fromRGB(255, 190, 140), {
					Rate = 7 * lod,
					LightEmission = 0.3,
					LightInfluence = 0,
					Size = Common.nseq({ { 0, 1.6 }, { 1, 3.2 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.9 }, { 1, 1 } }),
					Speed = NumberRange.new(5, 8),
					EmissionDirection = Enum.NormalId.Top,
					Lifetime = NumberRange.new(0.4, 0.6),
					ZOffset = 1,
				})
			)
		)
		-- embers rising off the burning body
		table.insert(
			list,
			Common.emitter(
				lower,
				FR.embers(el, {
					Rate = 9 * lod,
					Speed = NumberRange.new(3, 7),
					SpreadAngle = Vector2.new(35, 35),
					EmissionDirection = Enum.NormalId.Top,
					Acceleration = Vector3.new(0, 4, 0),
					Drag = 1.5,
					Lifetime = NumberRange.new(0.7, 1.2),
				})
			)
		)
		-- dark sooty smoke curling up
		table.insert(
			list,
			Common.emitter(
				torso,
				FR.smoke(Color3.fromRGB(30, 24, 22), {
					Color = Common.seq(Color3.fromRGB(28, 22, 20), Color3.fromRGB(70, 64, 62)),
					Rate = 5 * lod,
					EmissionDirection = Enum.NormalId.Top,
					Speed = NumberRange.new(2.5, 4),
					Size = Common.nseq({ { 0, 1.1 }, { 1, 3.4 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.45 }, { 1, 1 } }),
					Acceleration = Vector3.new(0, 2, 0),
					Lifetime = NumberRange.new(1.0, 1.4),
					ZOffset = -1,
				})
			)
		)
		local light = Common.light(lower, el.Light, 10, 1.6, nil)
		table.insert(list, light)
		local handle = list[1] :: ParticleEmitter

		-- molten patches on the legs and lower body
		local spots = limbsOf(victim)
		local patches: { Patch } = {}
		local maxPatches = math.max(4, math.floor(14 * lod))
		local function splash()
			if #spots == 0 then
				return
			end
			local limb = spots[math.random(#spots)]
			if #patches < maxPatches then
				local p = newPatch(el, limb)
				if p then
					table.insert(patches, p)
				end
			else -- re-heat the oldest patch somewhere new
				local oldest = patches[1]
				for _, q in ipairs(patches) do
					if q.born < oldest.born then
						oldest = q
					end
				end
				oldest.limb, oldest.off, oldest.born = limb, surfaceSpot(limb), os.clock()
			end
		end
		for _ = 1, math.min(5, maxPatches) do
			splash()
		end
		local nextSplash, nextDrip = 0.35, 0.15
		local ending = false
		local endT = 0
		Kit.every(function(dt)
			local now = os.clock()
			if not ending and (not handle.Parent or not handle.Enabled or not victim.Parent) then
				-- FR.lasting ended the burn (it fades the emitters and the light): the patches cool off and go
				ending = true
				endT = now
				local parts = {}
				for _, p in ipairs(patches) do
					table.insert(parts, p.glow)
					if p.crust then
						table.insert(parts, p.crust)
					end
				end
				Kit.fade(parts, 0.6, { thin = "Y" })
			end
			if ending then
				-- (the fade thins them; keep them stuck to the body meanwhile)
				for _, p in ipairs(patches) do
					if p.limb.Parent and p.glow.Parent then
						local cf = p.limb.CFrame * p.off
						p.glow.CFrame = cf
						if p.crust and p.crust.Parent then
							p.crust.CFrame = cf * CFrame.new(0, 0.03 * p.size, 0)
						end
					end
				end
				return now - endT < 0.7
			end
			for _, p in ipairs(patches) do
				if p.limb.Parent then
					drawPatch(el, p, now)
				end
			end
			light.Brightness = 1.3 + math.random() * 0.8
			nextSplash -= dt
			if nextSplash <= 0 then
				nextSplash = 0.35 + math.random() * 0.35
				splash()
			end
			nextDrip -= dt
			if nextDrip <= 0 then
				nextDrip = (0.18 + math.random() * 0.25) / math.max(lod, 0.35)
				-- from a hot patch low on the body
				local hot = {}
				for _, p in ipairs(patches) do
					if now - p.born < 1.6 then
						table.insert(hot, p)
					end
				end
				local p = hot[math.random(math.max(#hot, 1))]
				if p and p.limb.Parent then
					drip(el, (p.limb.CFrame * p.off).Position, victim, lod)
				end
			end
			return true
		end)
		return list
	end)
end

-- ===== a struck body (the splash) =====

function Lava.hit(point: Vector3, el, data)
	local budget = Kit.budget.new(point, false)
	Kit.starFlash(point, el.Secondary, 2.4, 2, { pop = false })
	local _, att = Common.anchor(CFrame.new(point), 1.5)
	Common.burst(
		att,
		Kit.budget.count(10, budget.lod),
		dripProps(el, {
			Speed = NumberRange.new(6, 14),
			SpreadAngle = Vector2.new(180, 180),
		})
	)
	Kit.flipBurst(point, "FireBurstHD", 3, {
		Color = Common.seq(el.Secondary, el.Primary),
		Size = Common.nseq({ { 0, 1.2 }, { 1, 2.8 } }),
		Speed = NumberRange.new(1, 3),
		Acceleration = Vector3.new(0, 6, 0),
		Lifetime = NumberRange.new(0.4, 0.55),
	}, { budget = budget })
	FR.overlay(data and data.victim, el.Primary)
end

return Lava
