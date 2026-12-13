-- Geyser look (Rare, Fire + Water: "boiling water bursts up under the target", Wizard Combo Spells §4; Launch +
-- Burn). Server: Forms/Pillar.luau (PillarCast = the warning, PillarRise = the eruption). Phase C/E look rules.
--
-- In plain words, phase by phase:
--   charge   the right palm turned down, low: the air under it shimmers, steam curls off the hand and droplets
--            are drawn up out of the ground into the palm; a warm light grows.
--   warning  (the server's Warning, dodgeable) at the aimed spot the ground goes dark and wet, a ring of foam
--            marks the blast, it hisses and bubbles: steam wisps, bubbles rising, hot orange cracks glowing in
--            the wet ground, a low rumble.
--   erupt    a hard star and a white flash, a column of boiling water bursts out of the ground at full height on
--            frame one (Blender column: clear water body with a white foam core, a crown with peeling streams),
--            a crown of water at its foot, a thick white steam cloud billowing off its top and its base,
--            water spray flipbooks, droplets thrown out and raining back down, a foam ring racing out.
--   end      the column sinks back into the ground over about a second, the steam drifts and thins, a steaming
--            wet patch with cooling orange cracks stays a moment.
--   hit      scalding water and steam burst off the struck body; it flashes hot-water blue (once a second max).
--
-- Interface: Geyser.charge(data, windUp) (Fx/Charge.luau OWN), Geyser.warn(data) / Geyser.rise(data)
-- (Fx/init.luau PillarCast / PillarRise), Geyser.hit(point, el, data) (BodyHit).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)

local Geyser = {}

local HEAT = Common.Config.Spells.Elements.Fire -- the orange heat accents (cracks, the vent's glow)
local WET = Color3.fromRGB(18, 24, 32)
local HEIGHT = 18 -- studs the column reaches (looks only; the server's hit is its Radius round the spot)

local function steam(el, props)
	local p = FR.smoke(el.Secondary, {
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.12,
		LightInfluence = 0.35,
		Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.3 }, { 0.7, 0.5 }, { 1, 1 } }),
	})
	for k, v in pairs(props) do
		p[k] = v
	end
	return p
end

local function drops(el, props)
	local p = Kit.flip("WaterDrops", {
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.3,
		Size = Common.nseq({ { 0, 0.3 }, { 1, 0.2 } }),
		Acceleration = Vector3.new(0, -60, 0),
		Lifetime = NumberRange.new(0.6, 1),
		Rotation = NumberRange.new(0),
		RotSpeed = NumberRange.new(0),
	})
	if not Kit.hasFlip("WaterDrops") then
		p.FlipbookLayout = Enum.ParticleFlipbookLayout.None
		p.FlipbookMode = nil
	end
	for k, v in pairs(props) do
		p[k] = v
	end
	return p
end

-- ===== charge: the palm draws heat and water =====

function Geyser.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = FR.palm(char, data.spell, 0.3)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local done = false
	local holder, att = Common.anchor(CFrame.new(p0), windUp + 2)
	local wisps = Common.emitter(
		att,
		steam(el, {
			Rate = 22,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(30, 30),
			Speed = NumberRange.new(1.5, 3),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 0.4 }, { 1, 1.6 } }),
			Lifetime = NumberRange.new(0.5, 0.8),
		})
	)
	local glow = Common.emitter(att, {
		Texture = Common.Tex.Glow,
		Rate = 14,
		Color = Common.seq(el.Core, HEAT.Secondary),
		Size = NumberSequence.new(1.6),
		Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.12, 0.16),
	})
	-- droplets drawn up out of the ground into the palm
	local gPad = Common.part({
		Size = Vector3.new(2.5, 0.2, 2.5),
		CFrame = CFrame.new(FR.ground(p0, 6) + Vector3.new(0, 0.2, 0)),
		Transparency = 1,
	})
	Common.cleanup(gPad, windUp + 2)
	local rising = Common.emitter(gPad, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2 }, { 1, 1.4 } }),
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.8,
		Rate = 30 * lod,
		Size = Common.nseq({ { 0, 0.1 }, { 1, 0.04 } }),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(5, 5),
		Speed = NumberRange.new(5, 8),
		Lifetime = NumberRange.new(0.35, 0.45),
	})
	local light = Kit.floorLight(p0, el.Light, 9, 1.4, 0.35, { grow = windUp })
	Kit.starFlash(p0, el.Secondary, 1.4, 2, { pop = false, streak = false })

	Kit.every(function()
		if done or not char.Parent then
			return false
		end
		local p = FR.palm(char, data.spell, 0.3)
		if p then
			holder.CFrame = CFrame.new(p)
		end
		return true
	end)

	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		wisps.Enabled = false
		glow.Enabled = false
		rising.Enabled = false
		if cancelled then
			Kit.popLight(light, true)
			Common.burst(att, 8, drops(el, { Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(180, 180) }))
			Common.sound("CastFizzle", holder.Position)
		end
	end
	return handle
end

-- ===== the warning: the ground hisses and bubbles =====

function Geyser.warn(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local warning: number = data.warning or spell.Warning or 0.55
	local radius: number = spell.Radius or 5
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, nil))

	-- the wet dark patch and the foam ring marking the blast
	Mesh.play("Puddle", {
		cf = Mesh.up(point + normal * 0.05, normal, math.random() * 6),
		scale = Vector3.new(radius * 0.45, 0.3, radius * 0.45),
		grow = Vector3.new(1.6, 1, 1.6),
		time = warning + 3,
		hold = 0.7,
		color = WET,
		material = Enum.Material.SmoothPlastic,
		reflect = 0.3,
		alpha = { 0.2, 1 },
	})
	Mesh.play("FoamRing", {
		cf = Mesh.up(point + normal * 0.12, normal, math.random() * 6),
		scale = Vector3.new(radius * 0.95, 0.6, radius * 0.95),
		time = warning + 0.15,
		hold = 0.85,
		color = el.Secondary,
		material = Enum.Material.SmoothPlastic,
		alpha = { 0.3, 1 },
	})
	-- hot cracks glowing orange in the wet ground (heat under the water)
	Ground.crack(point, normal, radius * 1.4, {
		glow = HEAT.Primary,
		glowCore = HEAT.Core,
		glowTime = warning + 0.5,
		life = warning + 2.5,
	})
	-- hissing steam and bubbles rising out of it
	local pad = Common.part({
		Size = Vector3.new(radius * 1.6, 0.2, radius * 1.6),
		CFrame = CFrame.new(point + normal * 0.3),
		Transparency = 1,
	})
	Common.cleanup(pad, warning + 2)
	local hiss = Common.emitter(
		pad,
		steam(el, {
			Rate = 18,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(10, 10),
			Speed = NumberRange.new(3, 6),
			Acceleration = Vector3.new(0, 2, 0),
			Size = Common.nseq({ { 0, 0.8 }, { 1, 3 } }),
			Lifetime = NumberRange.new(0.6, 0.9),
		})
	)
	local bubbles = Common.emitter(pad, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.6,
		Rate = 40 * budget.lod,
		EmissionDirection = Enum.NormalId.Top,
		Size = Common.nseq({ { 0, 0.15 }, { 0.8, 0.35 }, { 1, 0 } }),
		Speed = NumberRange.new(1, 3),
		Lifetime = NumberRange.new(0.3, 0.5),
	})
	Common.sound("PillarWarn", point)
	Common.shake(0.1, warning, point, 25)
	task.delay(warning + 0.05, function()
		hiss.Enabled = false
		bubbles.Enabled = false
	end)
end

-- ===== the eruption =====

function Geyser.rise(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local radius: number = spell.Radius or 5
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, nil))
	local up = normal
	local top = point + up * HEIGHT

	-- frame 1: a hard star and a white flash at the vent
	Kit.starFlash(point + up * 1.5, el.Core, 10, 3)
	Kit.starFlash(point + up * 0.5, HEAT.Secondary, 5, 2, { streak = false })
	Common.sound("PillarRise", point)
	Common.sound("SplashCast", point)
	Common.shake(0.35, 0.3, point, 40)

	-- the column: clear water body with a foam core, at full height on frame one, then a short surge
	local s = HEIGHT / 4.47
	local cf = Mesh.along(point + up * (HEIGHT * 0.5 - 0.5), up, math.random() * 6)
	local body = Mesh.clone("GeyserColumn", {
		Size = Vector3.new(2.18 * s * 0.55, HEIGHT, 2.21 * s * 0.55),
		CFrame = cf,
		Material = Enum.Material.Glass,
		Color = el.Primary:Lerp(el.Secondary, 0.35),
		Transparency = 0.35,
		Reflectance = 0.4,
	})
	local foam = Mesh.clone("GeyserColumn", {
		Size = Vector3.new(2.18 * s * 0.5, HEIGHT * 0.97, 2.21 * s * 0.5),
		CFrame = cf,
		Material = Enum.Material.Neon,
		Color = el.Secondary,
		Transparency = 0.15,
	})
	local column = { body, foam }
	if not body then
		-- without the mesh: a foam pillar of particles carries it alone (below)
		column = {}
	end
	local t0 = os.clock()
	local life = 1.1
	Kit.every(function()
		local t = os.clock() - t0
		local alive = false
		for i, m in ipairs(column) do
			if m and m.Parent then
				alive = true
				local surge = 1 + 0.06 * math.sin(t * 30 + i)
				local sink = if t > life then math.clamp((t - life) / 0.6, 0, 1) else 0
				local h = HEIGHT * (1 - sink) * (if i == 2 then 0.97 else 1)
				local w = (if i == 2 then 0.5 else 0.55) * s * surge
				m.Size = Vector3.new(2.18 * w, math.max(h, 0.1), 2.21 * w)
				m.CFrame = Mesh.along(point + up * (h * 0.5 - 0.5), up, t * 2.5)
				if sink >= 1 then
					m:Destroy()
				end
			end
		end
		return alive
	end)

	-- the crown of water at its foot, and a foam ring racing out
	Mesh.water("WaterCrown", {
		cf = Mesh.up(point, up, math.random() * 6),
		scale = Vector3.new(radius * 0.55, radius * 0.5, radius * 0.55),
		grow = Vector3.new(1.4, 1.2, 1.4),
		time = 0.7,
		hold = 0.4,
		alpha = { 0.1, 1 },
	}, el)
	task.delay(0.06, function()
		Mesh.play("FoamRing", {
			cf = Mesh.up(point + up * 0.15, up, math.random() * 6),
			scale = Vector3.new(radius * 0.4, 0.8, radius * 0.4),
			grow = Vector3.new(3.2, 0.5, 3.2),
			time = 0.6,
			hold = 0.2,
			color = el.Secondary,
			material = Enum.Material.SmoothPlastic,
			alpha = { 0.2, 1 },
		})
		Mesh.play("RingThin", {
			cf = Mesh.up(point + up * 0.2, up),
			scale = Vector3.new(1.2, 3, 1.2),
			grow = Vector3.new(radius * 1.4, 0.2, radius * 1.4),
			time = 0.3,
			hold = 0.1,
			color = el.Core,
			alpha = { 0, 1 },
		})
	end)

	-- the jet of water and spray running up the column (one emitter on a tall invisible part)
	local shaft = Common.part({
		Size = Vector3.new(2.2, HEIGHT * 0.8, 2.2),
		CFrame = CFrame.new(point + up * HEIGHT * 0.4),
		Transparency = 1,
	})
	Common.cleanup(shaft, 3.5)
	local spray = Common.emitter(
		shaft,
		Kit.flip("WaterSplash", {
			Color = Common.seq(el.Core, el.Secondary),
			Rate = 26,
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(10, 20),
			Size = Common.nseq({ { 0, 3 }, { 1, 5 } }),
			Transparency = Common.nseq({ { 0, 0.2 }, { 0.7, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.35, 0.5),
		})
	)
	-- the steam: billowing off the top and the base
	Kit.flipBurst(
		top,
		"SmokeRoll",
		9,
		steam(el, {
			Speed = NumberRange.new(4, 10),
			Drag = 2,
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 5 }, { 1, 12 } }),
			Lifetime = NumberRange.new(1.4, 2),
			RotSpeed = NumberRange.new(-30, 30),
		}),
		{ budget = budget }
	)
	local baseAtt = select(2, Common.anchor(CFrame.lookAt(point + up, point + up * 2), 4)) :: Attachment
	Kit.flipBurst(
		baseAtt,
		"SmokeRoll",
		8,
		steam(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(80, 80),
			Speed = NumberRange.new(8, 14),
			Drag = 3,
			Size = Common.nseq({ { 0, 3 }, { 1, 8 } }),
			Lifetime = NumberRange.new(1.2, 1.7),
		}),
		{ budget = budget }
	)
	-- droplets thrown out of the crown, raining back down
	task.delay(0.035, function()
		local _, tAtt = Common.anchor(CFrame.new(top), 3)
		Common.burst(
			tAtt,
			Kit.budget.count(40, budget.lod),
			drops(el, {
				Speed = NumberRange.new(10, 24),
				SpreadAngle = Vector2.new(180, 180),
				Lifetime = NumberRange.new(0.9, 1.4),
			})
		)
		Kit.sparks(point + up * 2, 24, {
			color = el.Core,
			dir = up,
			spread = 35,
			speed = { 40, 70 },
			life = { 0.2, 0.4 },
			gravity = 60,
			budget = budget,
		})
	end)
	local light = Kit.floorLight(point, el.Light, 14, 1.6, 1.2, { budget = budget })
	-- the end: the jet stops, a steaming wet patch with cooling cracks remains
	task.delay(life, function()
		spray.Enabled = false
		if light then
			Kit.fade(light, 0.5)
		end
		Kit.flipBurst(
			point + up * 0.8,
			"SmokeRoll",
			5,
			steam(el, {
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(40, 40),
				Speed = NumberRange.new(2, 4),
				Size = Common.nseq({ { 0, 2 }, { 1, 6 } }),
				Lifetime = NumberRange.new(1.4, 2),
			}),
			{ lod = budget.lod }
		)
	end)
	Kit.groundMark(
		"magma",
		point,
		up,
		radius * 1.2,
		{ color = HEAT.Primary, core = HEAT.Core, dark = WET, budget = budget, coolTime = 1.8 }
	)
end

-- ===== a struck body =====

function Geyser.hit(point: Vector3, el, data)
	local budget = Kit.budget.new(point, false)
	Kit.starFlash(point, el.Core, 2.4, 2, { pop = false })
	Kit.flipBurst(point, "WaterSplash", 2, {
		Color = Common.seq(el.Core, el.Secondary),
		Size = NumberSequence.new(4),
		Lifetime = NumberRange.new(0.3, 0.4),
	}, { budget = budget })
	Kit.flipBurst(
		point,
		"SmokeRoll",
		3,
		steam(el, {
			Speed = NumberRange.new(3, 6),
			Acceleration = Vector3.new(0, 6, 0),
			Size = Common.nseq({ { 0, 1.2 }, { 1, 3.4 } }),
			Lifetime = NumberRange.new(0.5, 0.8),
		}),
		{ budget = budget }
	)
	FR.overlay(data and data.victim, el.Primary)
end

return Geyser
