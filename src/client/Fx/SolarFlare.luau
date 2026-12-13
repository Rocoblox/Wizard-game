-- Solar Flare look (Rare, Fire + Light: "a huge bright fire burst around you", Wizard Combo Spells §4; Burn +
-- Blind). Server: Forms/Flash.luau (no heal: Solar Flare has none). The biggest of the Fire reactions, so it is
-- staged (Kit.stage: the world dims while it charges, kicks on the release). Phase C/E look rules.
--
-- In plain words, phase by phase:
--   charge   the wizard curls in, arms crossed over the chest: a small sun is born in front of the chest, a
--            white-gold heart under a spinning gold corona (Blender mesh), arcs of fire (solar prominences,
--            Blender mesh) looping off it, streaks of light sucked in from all round, the world dims around it and
--            a gold light grows on the floor.
--   release  the arms fling open: a blinding star for 3 frames, gold sun rays (Blender mesh) and a spike crown
--            snapping out, the camera kicks.
--   burst    a ring of fire races out over the ground to the full radius (flames rolling along a thin gold ring),
--            loops of fire arching up out of the ground along it, a sea of streak sparks, a sun-shaped scorch
--            (Blender mesh) with cracks cooling gold to dark, a short strong floor light.
--   tail     embers drifting up out of the whole circle, a thin ring of dark smoke rising at the edge.
--   hit      the struck body is engulfed in gold fire for a moment and flashes sun orange (once a second at most).
--
-- Interface: SolarFlare.charge(data, windUp) (Fx/Charge.luau OWN), SolarFlare.burst(data) (Fx/init.luau
-- FlashBurst), SolarFlare.hit(point, el, data) (BodyHit).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)

local SolarFlare = {}

local stages: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

local function chest(char: Model, spellId: string): Vector3?
	return Common.castPoint(char, spellId)
end

-- ===== charge: a small sun forms at the chest =====

function SolarFlare.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = chest(char, data.spell)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local t0 = os.clock()
	local done = false
	local sun = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.15,
		CFrame = CFrame.new(p0),
		Color = el.Core,
	})
	local corona = Mesh.clone("StarCorona", {
		Size = Vector3.one * 0.4,
		CFrame = CFrame.new(p0),
		Material = Enum.Material.Neon,
		Color = el.Secondary,
		Transparency = 0.2,
		Parent = sun,
	})
	local loops: { BasePart } = {}
	for i = 1, 3 do
		local m = Mesh.clone("SolarLoop", {
			Material = Enum.Material.Neon,
			Color = if i == 2 then el.Secondary else el.Primary,
			Transparency = 0.1,
			Size = Vector3.new(0.6, 0.4, 0.1),
			Parent = sun,
		})
		if m then
			table.insert(loops, m)
		end
	end
	local att = Instance.new("Attachment")
	att.Parent = sun
	local skin = Common.emitter(
		att,
		FR.flame({
			LockedToPart = true,
			Rate = 50,
			Color = Common.seq(el.Core, el.Secondary, el.Primary),
			Size = NumberSequence.new(0.6),
			Transparency = Common.nseq({ { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.16, 0.22),
			Speed = NumberRange.new(0.3, 0.8),
			RotSpeed = NumberRange.new(-260, 260),
			LightEmission = 0.5,
		})
	)
	local glow = Common.emitter(att, {
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 20,
		Color = Common.seq(el.Secondary, el.Primary),
		Size = NumberSequence.new(2),
		Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.12, 0.16),
	})
	local pull = Common.emitter(att, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 2 } }),
		Rate = 50 * lod,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.14 }, { 1, 0.04 } }),
		Speed = NumberRange.new(-22, -16),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.2),
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	Kit.starFlash(p0, el.Secondary, 1.8, 2, { pop = false, streak = false })
	local light = Kit.floorLight(p0, el.Light, 14, 2.6, 0.5, { grow = windUp })
	-- staged: the world dims while the sun gathers (released by the burst, or by a cancel)
	local stage = Kit.stage({ manual = true, from = p0, worldOnly = true, tint = el.Light, desaturate = 0.15 })
	stages[char] = stage
	Common.sound("CastCharge", sun)

	Kit.every(function()
		if done or not char.Parent then
			return false
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local r = 0.15 + 0.55 * e
		local p = chest(char, data.spell)
		if not p then
			return true
		end
		local t = os.clock()
		local flick = 1 + (math.random() - 0.5) * 0.1
		sun.CFrame = CFrame.new(p)
		sun.Size = Vector3.one * r * 1.2 * flick
		if corona then
			corona.Size = Vector3.one * r * 3.2
			corona.CFrame = CFrame.new(p) * CFrame.Angles(t * 2, t * 3, 0)
		end
		for i, m in ipairs(loops) do
			local a = t * (1.5 + i * 0.4) + i * 2.1
			local s = r * (1.4 + i * 0.25)
			m.Size = Vector3.new(2.36 * s * 0.6, 1.53 * s * 0.6, 0.3 * s * 0.6)
			m.CFrame = CFrame.new(p) * CFrame.Angles(a, a * 0.7, i) * CFrame.new(0, r * 0.9, 0)
		end
		skin.Size = Common.nseq({ { 0, r * 2.2 }, { 1, r * 2.8 } })
		glow.Size = NumberSequence.new(r * 6)
		pull.Rate = (30 + 90 * k) * lod
		return true
	end)

	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		local p = sun.Position
		for _, d in ipairs(sun:GetDescendants()) do
			if d:IsA("ParticleEmitter") then
				d.Enabled = false
				d:Clear()
			elseif d:IsA("BasePart") then
				d.Transparency = 1
			end
		end
		sun.Transparency = 1
		Common.cleanup(sun, 1)
		if cancelled then
			if stages[char] == stage then
				stages[char] = nil
			end
			stage:release()
			Kit.popLight(light, true)
			Kit.sparks(p, 16, { el = el, speed = { 8, 18 }, gravity = 40, life = { 0.2, 0.4 }, lod = lod })
			Common.sound("CastFizzle", p)
		else
			-- the burst releases the stage; if its message never comes, let go anyway
			task.delay(0.6, function()
				if stages[char] == stage then
					stages[char] = nil
					stage:release()
				end
			end)
		end
	end
	return handle
end

-- ===== the burst =====

function SolarFlare.burst(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local center: Vector3 = chest(char, data.spell) or data.point
	local radius: number = spell.Radius or 22
	local budget = Kit.budget.new(center, Kit.isMine(char, nil))
	local feet, up = FR.ground(data.point or center, 8)

	local stage = stages[char]
	if stage then
		stages[char] = nil
		stage:pulse()
		task.delay(0.2, function()
			stage:release()
		end)
	else
		Kit.stage({ from = center, hold = 0.2, worldOnly = true, tint = el.Light })
	end

	-- frame 1: a blinding star, a spike crown, sun rays snapping out
	Kit.starFlash(center, el.Secondary, 16, 3)
	Kit.starFlash(center, el.Core, 9, 2, { streak = false })
	Mesh.energy("SpikeBurst", { cf = CFrame.new(center), scale = 4.2, time = 0.05, cut = true, dark = false }, el)
	Mesh.play("LightRays", {
		cf = CFrame.new(center) * CFrame.Angles(0, math.random() * 6, 0),
		scale = 4,
		grow = 2.2,
		time = 0.22,
		hold = 0,
		color = el.Secondary,
		spin = Vector3.new(0, 3, 0),
		alpha = { 0, 1 },
	})
	Mesh.energy("StarCorona", {
		cf = CFrame.new(center),
		scale = 2.5,
		grow = 3,
		time = 0.18,
		hold = 0,
		alpha = { 0.1, 1 },
		dark = false,
	}, el)
	Common.sound("FlashBurst", center)
	Common.sound("OrbImpact", center)
	Common.shake(0.45, 0.3, center, 50)

	-- the ring of fire racing out over the ground (~0.3 s to the edge)
	local roll = 0.3
	Mesh.play("RingThin", {
		cf = Mesh.up(feet + up * 0.2, up),
		scale = Vector3.new(1.5, 5, 1.5),
		grow = Vector3.new(radius, 0.2, radius),
		time = roll * 1.3,
		hold = 0.5,
		color = el.Secondary,
		alpha = { 0, 1 },
	})
	local lanes = {}
	local nLanes = if budget:take("emitters", 3) >= 3 then 3 else 1
	for i = 1, nLanes do
		local _, a = Common.anchor(CFrame.new(feet), roll + 2)
		lanes[i] = Common.emitter(
			a,
			FR.burst({
				Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 205, 150)),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(25, 25),
				Speed = NumberRange.new(5, 10),
				Acceleration = Vector3.new(0, 6, 0),
				Size = Common.nseq({ { 0, 3 }, { 1, 6 } }),
				Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.25 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.35, 0.5),
				LightEmission = 0.5,
			})
		)
	end
	local t0 = os.clock()
	local lane = 1
	Kit.every(function()
		local k = math.clamp((os.clock() - t0) / roll, 0, 1)
		local r = 2 + (radius - 2) * (1 - (1 - k) ^ 2)
		for _ = 1, (if budget.lod >= 0.5 then 3 else 1) do
			local a = math.random() * math.pi * 2
			local em = lanes[lane]
			if em and em.Parent then
				(em.Parent :: Attachment).WorldPosition = feet + Vector3.new(math.cos(a) * r, 0.8, math.sin(a) * r)
				em:Emit(1)
			end
			lane = lane % #lanes + 1
		end
		return k < 1
	end)

	-- +35 ms: a sea of streak sparks; +80 ms: loops of fire arching up along the ring
	task.delay(0.035, function()
		Kit.sparks(center, 60, {
			el = el,
			spread = 180,
			speed = { 60, 110 },
			life = { 0.2, 0.45 },
			gravity = 25,
			size = 0.26,
			budget = budget,
		})
	end)
	local loopN = if budget.lod >= 1 then 8 elseif budget.lod >= 0.5 then 5 else 3
	for i = 1, loopN do
		task.delay(0.06 + i * 0.03, function()
			local a = (i / loopN) * math.pi * 2 + math.random() * 0.4
			local r = radius * (0.45 + math.random() * 0.4)
			local pos = feet + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
			local s = 1.6 + math.random() * 1.2
			Mesh.energy("SolarLoop", {
				cf = CFrame.fromMatrix(pos + up * (1.53 * s * 0.5), tangent, up),
				scale = s,
				grow = Vector3.new(1.15, 1.3, 1.15),
				time = 0.45,
				hold = 0.35,
				alpha = { 0, 1 },
				dark = el.Dark,
			}, el)
		end)
	end

	-- the ground: a sun-shaped scorch and cracks cooling gold -> dark
	Mesh.play("ScorchStar", {
		cf = Mesh.up(feet + up * 0.06, up, math.random() * 6),
		scale = Vector3.new(radius * 0.35, 0.3, radius * 0.35),
		time = 3.2,
		hold = 0.6,
		color = el.Dark,
		material = Enum.Material.SmoothPlastic,
		alpha = { 0.15, 1 },
	})
	Kit.groundMark("magma", feet, up, 9, { el = el, budget = budget, coolTime = 2.4 })
	Kit.floorLight(feet, el.Light, 20, 2.6, 0.6, { budget = budget })

	-- the tail: embers drifting up out of the circle, dark smoke rising at the edge
	task.delay(0.2, function()
		local pad = Common.part({
			Size = Vector3.new(radius * 1.4, 0.2, radius * 1.4),
			CFrame = CFrame.new(feet + up * 0.4),
			Transparency = 1,
		})
		Common.cleanup(pad, 3)
		local n = budget:take("particles", 40)
		if n > 0 and budget:take("emitters", 1) > 0 then
			Common.burst(
				pad,
				n,
				FR.embers(el, {
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(30, 30),
					Speed = NumberRange.new(3, 9),
					Acceleration = Vector3.new(0, 2, 0),
					Lifetime = NumberRange.new(1, 2),
				})
			)
		end
		local jobs = {}
		for i = 1, 10 do
			local a = (i / 10) * math.pi * 2
			jobs[i] = { at = feet + Vector3.new(math.cos(a) * radius * 0.95, 2, math.sin(a) * radius * 0.95), n = 1 }
		end
		Kit.emitMany(
			FR.smoke(el.Dark, {
				EmissionDirection = Enum.NormalId.Top,
				Speed = NumberRange.new(2, 4),
				Acceleration = Vector3.new(0, 3, 0),
				Size = Common.nseq({ { 0, 3 }, { 1, 8 } }),
				Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
				Lifetime = NumberRange.new(1.2, 1.8),
			}),
			jobs,
			{ lanes = 1, budget = budget }
		)
	end)
end

-- ===== a struck body =====

function SolarFlare.hit(point: Vector3, el, data)
	local budget = Kit.budget.new(point, false)
	Kit.starFlash(point, el.Secondary, 3, 2, { pop = false })
	Kit.flipBurst(point, "FireBurstHD", 4, {
		Color = Common.seq(el.Core, el.Secondary, el.Primary),
		Size = Common.nseq({ { 0, 1.8 }, { 1, 3.6 } }),
		Speed = NumberRange.new(2, 5),
		Acceleration = Vector3.new(0, 6, 0),
		Lifetime = NumberRange.new(0.4, 0.55),
	}, { budget = budget })
	Kit.sparks(point, 12, { el = el, speed = { 20, 40 }, gravity = 30, life = { 0.15, 0.35 }, budget = budget })
	FR.overlay(data and data.victim, el.Primary)
end

return SolarFlare
