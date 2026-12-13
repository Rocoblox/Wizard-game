-- Blaze Dash look (Fire + Dash, Source "Feet"; VFX overhaul Phase C, look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1). No wand: the caster's feet catch fire and they blast off
-- like a comet, leaving a line of fire (the Combo Spells twist; the server burns anyone standing in it).
--
-- In plain words, phase by phase:
--   charge   the ground under the feet cracks and glows white-hot to orange, flames lick up round both feet,
--            streak sparks spit sideways, heat haze and soot seep, a small low light (BlazeDash.charge, called by
--            Fx/Charge.luau).
--   kick-off a hard star at the feet, a crown of flame blades bursting up behind (Blender "FlameCrown"), a fan of
--            thin flame blades and real flames blasted backward, streak sparks, a thin ring racing over the ground,
--            a gouge torn into the ground with glowing cracks cooling to dark, dark soot thrown back.
--   streak   wreathed in fire: a white-hot to orange trail, real flames clinging to the body, thin flame blades
--            streaming off behind and thinning away, streak sparks and embers, dark smoke, burning footprints;
--            anyone the body passes flashes fire orange.
--   stop     a star, flames and sparks thrown forward, a thin ring, a scorch.
--   trail    the line of fire left behind: a scorched strip with glowing ember fissures (Blender "EmberCrack"),
--            real flames and taller tongues along it, embers and dark smoke, one flickering light, dying down to
--            smouldering embers.

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Flame = require(script.Parent.Flame)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local BlazeDash = {}

local function feetOf(root: BasePart)
	local look = Ground.find(root.Position, Vector3.yAxis, 6)
	if look then
		return look.position, look.normal, look
	end
	return root.Position - Vector3.new(0, 3, 0), Vector3.yAxis, nil
end

-- ===== charge: the feet catch fire =====

function BlazeDash.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el = Common.element(data.spell)
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local feet, normal = feetOf(root)
	local done = false
	Ground.crack(feet, normal, 4.5, { glow = el.Primary, glowCore = el.Core, glowTime = windUp + 0.5, life = 2.5 })
	Ground.scorch(feet, normal, 4.5, 2.5, 0.2)
	local emitters = {}
	local atts = {}
	for _, side in ipairs({ "RightFoot", "LeftFoot" }) do
		local foot = char:FindFirstChild(side) :: BasePart?
		local a = Instance.new("Attachment")
		if foot and foot:IsA("BasePart") then
			a.Parent = foot
		else
			a.Position = Vector3.new(if side == "RightFoot" then 0.5 else -0.5, -2.6, 0)
			a.Parent = root
		end
		table.insert(atts, a)
		table.insert(
			emitters,
			Common.emitter(
				a,
				Flame.fire({
					Size = Common.nseq({ { 0, 0.8 }, { 0.5, 1.4 }, { 1, 0.4 } }),
					Transparency = Common.nseq({ { 0, 0.1 }, { 0.7, 0.35 }, { 1, 1 } }),
					Speed = NumberRange.new(1, 3),
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(25, 25),
					Acceleration = Vector3.new(0, 6, 0),
					Lifetime = NumberRange.new(0.3, 0.4),
					Rate = 22 * math.max(lod, 0.5),
				})
			)
		)
		table.insert(
			emitters,
			Common.emitter(
				a,
				Flame.streaks(el, {
					Rate = 18 * lod,
					SpreadAngle = Vector2.new(80, 80),
					EmissionDirection = Enum.NormalId.Top,
					Speed = NumberRange.new(6, 12),
					Acceleration = Vector3.new(0, -25, 0),
					Lifetime = NumberRange.new(0.15, 0.3),
				})
			)
		)
	end
	local _, gAtt = Common.anchor(CFrame.lookAt(feet + normal * 0.2, feet + normal * 2), windUp + 1.2)
	local haze = Common.emitter(
		gAtt,
		Flame.smoke(el.Dark, {
			Rate = if lod > 0.3 then 8 else 0,
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(40, 40),
			Speed = NumberRange.new(1.5, 3),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.6 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.8),
			ZOffset = -1,
		})
	)
	table.insert(emitters, haze)
	local light = if lod > 0.3 then Common.light(gAtt.Parent :: Instance, el.Light, 7, 0.4) else nil
	if light then
		Common.tween(light, windUp, { Brightness = 1.2, Range = 10 })
	end
	Kit.starFlash(feet + normal * 0.5, el.Secondary, 1.6, 2, { pop = false, streak = false })
	Common.sound("FlameCast", root)

	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		for _, e in ipairs(emitters) do
			e.Enabled = false
		end
		for _, a in ipairs(atts) do
			Common.cleanup(a, 0.6)
		end
		if light then
			Common.tween(light, 0.12, { Brightness = 0 })
		end
		if cancelled then
			Kit.sparks(feet + normal * 0.5, 10, { el = el, speed = { 6, 14 }, gravity = 50, life = { 0.25, 0.45 } })
			Common.burst(
				gAtt,
				4,
				Flame.smoke(el.Dark, {
					Speed = NumberRange.new(1, 3),
					Acceleration = Vector3.new(0, 4, 0),
					Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
					Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.6, 0.8),
				})
			)
			Common.sound("CastFizzle", feet)
		end
	end
	return handle
end

-- ===== the dash =====

-- A small burning footprint: a scorch mark with a short-lived flame.
local function footprint(pos: Vector3, normal: Vector3, life: number)
	Ground.scorch(pos, normal, 2.4, life, 0.25)
	local _, att = Common.anchor(CFrame.lookAt(pos + normal * 0.15, pos + normal * 2), life + 1)
	local flames = Common.emitter(
		att,
		Flame.fire({
			Size = Common.nseq({ { 0, 0.9 }, { 0.5, 1.5 }, { 1, 0.4 } }),
			Transparency = Common.nseq({ { 0, 0.2 }, { 0.6, 0.45 }, { 1, 1 } }),
			Rate = 8,
			Speed = NumberRange.new(1.5, 3),
			Acceleration = Vector3.new(0, 5, 0),
			SpreadAngle = Vector2.new(15, 15),
			EmissionDirection = Enum.NormalId.Front,
			Lifetime = NumberRange.new(0.45, 0.65),
		})
	)
	task.delay(life, function()
		flames.Enabled = false
	end)
end

function BlazeDash.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir: Vector3 = data.dir
	local dashTime = spell.DashTime
	local mine = Kit.isMine(char, nil)
	local budget = Kit.budget.new(root.Position, mine)
	local lod = budget.lod

	-- 1. kick-off: a star at the feet, a crown of flame blades bursting up, fire and blades blasted backward,
	--    sparks, a thin ring racing over the ground, a gouge torn into the ground
	local feet, normal = feetOf(root)
	Kit.starFlash(feet + normal * 1, el.Primary, 7, 2)
	if Mesh.has("FlameCrown") then
		Mesh.play("FlameCrown", {
			cf = Mesh.up(feet + normal * 0.9, normal),
			scale = Vector3.new(0.8, 1.6, 0.8),
			grow = Vector3.new(2.4, 0.3, 2.4),
			time = 0.26,
			hold = 0.1,
			color = el.Secondary,
			colorTo = el.Primary,
			alpha = { 0.1, 1 },
		})
	end
	local back = (-dir + normal * 0.25).Unit
	for i = 1, 4 do
		local d = (CFrame.lookAt(feet, feet + back) * CFrame.Angles(0, (i - 2.5) * 0.3, 0)).LookVector
		Flame.blade(feet + normal * 0.3, (d + normal * 0.4).Unit, el, {
			len = 3 + math.random() * 1.5,
			width = 1.3,
			vel = d * 30,
			drag = 4,
			time = 0.24,
			alpha = 0.2,
		})
	end
	local _, backAtt = Common.anchor(CFrame.lookAt(feet + normal * 0.8, feet + normal * 0.8 + back), 3)
	Common.burst(
		backAtt,
		Kit.budget.count(10, lod),
		Flame.fire({
			Color = Flame.OWN,
			Size = Common.nseq({ { 0, 1.6 }, { 1, 3.8 } }),
			Transparency = Common.nseq({ { 0, 0.05 }, { 0.7, 0.4 }, { 1, 1 } }),
			Speed = NumberRange.new(10, 22),
			Drag = 4,
			SpreadAngle = Vector2.new(40, 25),
			EmissionDirection = Enum.NormalId.Front,
			Acceleration = Vector3.new(0, 5, 0),
			Lifetime = NumberRange.new(0.4, 0.6),
		})
	)
	task.delay(0.035, function()
		Kit.sparks(feet + normal * 0.6, 22, {
			el = el,
			dir = back,
			spread = 45,
			speed = { 35, 70 },
			life = { 0.15, 0.35 },
			gravity = 40,
			budget = budget,
		})
	end)
	Mesh.play("RingThin", {
		cf = Mesh.up(feet + normal * 0.1, normal),
		scale = Vector3.new(0.8, 3, 0.8),
		grow = Vector3.new(5, 0.2, 5),
		time = 0.3,
		hold = 0.05,
		color = el.Secondary,
		alpha = { 0, 1 },
	})
	Kit.groundMark("gouge", feet, normal, 5, { el = el, dir = dir, budget = budget, coolTime = 1.6 })
	task.delay(0.12, function()
		Common.burst(
			backAtt,
			Kit.budget.count(5, lod),
			Flame.smoke(el.Dark, {
				Size = Common.nseq({ { 0, 2 }, { 1, 6 } }),
				Speed = NumberRange.new(6, 12),
				SpreadAngle = Vector2.new(40, 20),
				EmissionDirection = Enum.NormalId.Front,
				Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
				Acceleration = Vector3.new(0, 4, 0),
				Lifetime = NumberRange.new(0.9, 1.2),
				ZOffset = -1,
			})
		)
	end)
	Common.sound("FlameCast", root)
	Common.sound("DashCast", root)

	-- 2. the streak: wreathed in fire, a comet tail of flame blades, embers and smoke
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 1.3, 0)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -2.2, 0)
	a1.Parent = root
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.28
	trail.LightEmission = 0.9
	trail.Color = Common.seq(el.Core, el.Secondary, el.Primary, el.Dark)
	trail.Transparency = Common.nseq({ { 0, 0.3 }, { 0.5, 0.6 }, { 1, 1 } })
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.15 } }) -- thins out behind
	trail.Parent = root
	local center = Instance.new("Attachment")
	center.Parent = root
	local wreath = Common.emitter(
		center,
		Flame.fire({ -- flames clinging to the body
			Color = Flame.HOT,
			Size = Common.nseq({ { 0, 1.6 }, { 1, 0.8 } }),
			Transparency = Common.nseq({ { 0, 0.2 }, { 0.6, 0.45 }, { 1, 1 } }),
			Rate = 50 * math.max(lod, 0.5),
			Speed = NumberRange.new(0.5, 2),
			Acceleration = Vector3.new(0, 8, 0),
			SpreadAngle = Vector2.new(180, 180),
			Shape = Enum.ParticleEmitterShape.Box,
			Lifetime = NumberRange.new(0.22, 0.32),
			LightEmission = 0.5,
		})
	)
	local tail = Common.emitter(
		center,
		Flame.fire({ -- the comet tail: flames left hanging in the air behind
			Size = Common.nseq({ { 0, 2.2 }, { 1, 3.4 } }),
			Transparency = Common.nseq({ { 0, 0.15 }, { 0.5, 0.45 }, { 1, 1 } }),
			Rate = 60 * math.max(lod, 0.5),
			Speed = NumberRange.new(2, 5),
			EmissionDirection = Enum.NormalId.Back,
			SpreadAngle = Vector2.new(20, 20),
			Acceleration = Vector3.new(0, 5, 0),
			Lifetime = NumberRange.new(0.4, 0.55),
		})
	)
	local sparks = Common.emitter(
		center,
		Flame.streaks(el, {
			Rate = 70 * lod,
			Speed = NumberRange.new(4, 12),
			Acceleration = Vector3.new(0, 6, 0),
			Lifetime = NumberRange.new(0.3, 0.6),
			SpreadAngle = Vector2.new(60, 60),
			EmissionDirection = Enum.NormalId.Back,
		})
	)
	local smoke = Common.emitter(
		center,
		Flame.smoke(el.Dark, {
			Color = Common.seq(Flame.SMOKE_GREY, el.Dark),
			Size = Common.nseq({ { 0, 1.5 }, { 1, 5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.55 }, { 1, 1 } }),
			Rate = if lod > 0.3 then 20 else 0,
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 4, 0),
			EmissionDirection = Enum.NormalId.Back,
			Lifetime = NumberRange.new(0.8, 1.2),
			ZOffset = -1,
		})
	)
	-- one light for the whole dash: a bright pop on the kick-off, then a flickering firelight on the body
	local light = if budget:take("lights", 1) > 0 then Common.light(root, el.Light, 14, 2.4) else nil

	local t0 = os.clock()
	local nextStep, nextBlade = 0, 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - t0
		if light then
			light.Brightness = (1.3 + math.random() * 0.6) * (1 + math.max(0, 0.15 - t) * 5)
		end
		nextStep -= dt
		if nextStep <= 0 and t < dashTime and root.Parent then
			nextStep = 0.07 -- burning footprints along the way
			local p, n = feetOf(root)
			footprint(p, n, 0.9 + math.random() * 0.4)
		end
		nextBlade -= dt
		if nextBlade <= 0 and t < dashTime and root.Parent and lod > 0.3 then
			nextBlade = 0.04 -- thin flame blades streaming off behind and thinning away
			local off = Vector3.new((math.random() - 0.5) * 1.6, (math.random() - 0.3) * 3, 0)
			local p = (root.CFrame * CFrame.new(off)).Position
			Flame.blade(p, (-dir + Vector3.yAxis * 0.25).Unit, el, {
				len = 2.5 + math.random() * 2,
				width = 1,
				vel = -dir * 8 + Vector3.new(0, 3, 0),
				drag = 2,
				time = 0.22,
				alpha = 0.3,
			})
		end
		if t < dashTime and root.Parent then
			Flame.overlayAround(root.Position, spell.HitRadius + 1, char, el, 0.5)
		end
		if t >= dashTime then
			conn:Disconnect()
			wreath.Enabled = false
			tail.Enabled = false
			sparks.Enabled = false
			smoke.Enabled = false
			trail.Enabled = false
			if light then
				Common.tween(light, 0.4, { Brightness = 0 })
			end
			task.delay(1.4, function()
				for _, o in ipairs({ a0, a1, trail, center, light }) do
					if o then
						o:Destroy()
					end
				end
			end)
			-- 3. the stop: a star, flames and sparks thrown forward, a thin ring, a scorch
			if root.Parent then
				local p, n = feetOf(root)
				Kit.starFlash(p + n * 1.2, el.Secondary, 5, 2, { pop = false })
				local _, att = Common.anchor(CFrame.lookAt(p + n * 1, p + n * 1 + dir + n * 0.4), 3)
				Common.burst(
					att,
					Kit.budget.count(8, lod),
					Flame.fire({
						Size = Common.nseq({ { 0, 1.8 }, { 1, 3.6 } }),
						Transparency = Common.nseq({ { 0, 0.1 }, { 0.6, 0.45 }, { 1, 1 } }),
						Speed = NumberRange.new(8, 16),
						Drag = 4,
						SpreadAngle = Vector2.new(70, 30),
						EmissionDirection = Enum.NormalId.Front,
						Lifetime = NumberRange.new(0.35, 0.55),
					})
				)
				Kit.sparks(p + n, 16, { el = el, dir = dir, spread = 50, speed = { 25, 55 }, gravity = 40, lod = lod })
				Common.burst(
					att,
					Kit.budget.count(4, lod),
					Flame.smoke(el.Dark, {
						Size = Common.nseq({ { 0, 1.5 }, { 1, 5 } }),
						Speed = NumberRange.new(4, 9),
						Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
						Acceleration = Vector3.new(0, 4, 0),
						Lifetime = NumberRange.new(0.8, 1.1),
						ZOffset = -1,
					})
				)
				Mesh.play("RingThin", {
					cf = Mesh.up(p + n * 0.1, n),
					scale = Vector3.new(0.6, 3, 0.6),
					grow = Vector3.new(4, 0.2, 4),
					time = 0.3,
					hold = 0.05,
					color = el.Secondary,
					alpha = { 0, 1 },
				})
				Ground.scorch(p, n, 5, 2.5, 0.1)
			end
		end
	end)
end

-- ===== the line of fire: data = {caster, spell, seq, from, to, time, width} =====

function BlazeDash.trail(data)
	local el = Common.element(data.spell)
	local from: Vector3, to: Vector3 = data.from, data.to
	local life: number = data.time or 3
	local width: number = data.width or 4
	local flat = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local len = flat.Magnitude
	if len < 1 then
		return
	end
	local dir = flat.Unit
	local side = dir:Cross(Vector3.yAxis)
	local total = life + 3
	local lod = Kit.budget.lod((from + to) / 2, Kit.isMine(data.caster))

	-- the scorched strip under it, sampled on the ground every couple of studs, with glowing ember fissures
	local points = {}
	local n = math.max(2, math.ceil(len / 2.2))
	for i = 0, n do
		local p = from:Lerp(to, i / n)
		local g = Ground.find(p, Vector3.yAxis, 6)
		table.insert(points, { pos = if g then g.position else p, normal = if g then g.normal else Vector3.yAxis })
	end
	for i, pt in ipairs(points) do
		Ground.scorch(pt.pos + side * (math.random() - 0.5) * width * 0.3, pt.normal, width * 1.35, life + 1, 0.05)
		if i % 2 == 1 then
			Ground.crack(pt.pos, pt.normal, width * 0.8, { glow = el.Primary, glowCore = el.Core, glowTime = life })
		end
	end
	local cracks = {}
	local segLen = 6
	local segs = math.max(1, math.ceil(len / segLen))
	for i = 1, segs do
		local at = from:Lerp(to, (i - 0.5) / segs)
		local g = Ground.find(at, Vector3.yAxis, 6)
		local pos = if g then g.position else at
		local up = if g then g.normal else Vector3.yAxis
		local fwd = (dir - up * dir:Dot(up)).Unit
		local cf = CFrame.fromMatrix(pos + up * 0.05, fwd:Cross(up), up)
			* CFrame.Angles(0, if i % 2 == 0 then math.pi else 0, 0)
		local crack = Mesh.clone("EmberCrack", {
			Material = Enum.Material.Neon,
			Color = el.Core, -- white-hot on frame one, cooling to orange
			Transparency = 0.1,
		})
		if crack then
			local s = crack.Size
			crack.Size = Vector3.new(width * 0.9, s.Y, len / segs + 0.6)
			crack.CFrame = cf
			Common.tween(crack, 0.4, { Color = el.Secondary })
			table.insert(cracks, crack)
		end
	end

	-- the flames: one long burning strip (a box emitter along the whole line) plus taller tongues here and there
	local mid = (points[1].pos + points[#points].pos) / 2
	local bed = Common.part({
		Size = Vector3.new(width * 0.85, 0.4, len),
		CFrame = CFrame.lookAt(mid + Vector3.new(0, 0.3, 0), mid + Vector3.new(0, 0.3, 0) + dir),
		Transparency = 1,
	})
	Common.cleanup(bed, total)
	local rate = math.max(lod, 0.5)
	local flames = Common.emitter(
		bed,
		Flame.fire({
			Shape = Enum.ParticleEmitterShape.Box,
			Size = Common.nseq({ { 0, 1.3 }, { 0.5, 2.4 }, { 1, 0.8 } }),
			Transparency = Common.nseq({ { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } }),
			Rate = len * 2.4 * rate,
			Speed = NumberRange.new(1.5, 3.5),
			Acceleration = Vector3.new(0, 7, 0),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(15, 15),
			Lifetime = NumberRange.new(0.55, 0.85),
		})
	)
	local tongues = Common.emitter(
		bed,
		Flame.fire({
			Shape = Enum.ParticleEmitterShape.Box,
			Color = Flame.OWN,
			Size = Common.nseq({ { 0, 2 }, { 0.5, 3.6 }, { 1, 1.4 } }),
			Transparency = Common.nseq({ { 0, 0.15 }, { 0.6, 0.45 }, { 1, 1 } }),
			Rate = len * 0.7 * rate,
			Speed = NumberRange.new(3, 6),
			Acceleration = Vector3.new(0, 9, 0),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(12, 12),
			Lifetime = NumberRange.new(0.7, 1),
		})
	)
	local embers = Common.emitter(
		bed,
		Flame.embers(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = len * 1.5 * lod,
			Speed = NumberRange.new(3, 8),
			Acceleration = Vector3.new(0, 5, 0),
			Drag = 1,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(35, 35),
			Lifetime = NumberRange.new(0.8, 1.6),
		})
	)
	local smoke = Common.emitter(
		bed,
		Flame.smoke(el.Dark, {
			Shape = Enum.ParticleEmitterShape.Box,
			Color = Common.seq(Flame.SMOKE_GREY, el.Dark),
			Size = Common.nseq({ { 0, 2 }, { 1, 6 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.6 }, { 1, 1 } }),
			Rate = if lod > 0.3 then len * 0.35 else 0,
			Speed = NumberRange.new(2, 4),
			Acceleration = Vector3.new(0, 4, 0),
			EmissionDirection = Enum.NormalId.Top,
			Lifetime = NumberRange.new(1.4, 2),
			ZOffset = -1.5,
		})
	)

	-- one flickering firelight over the middle of the line (shadowless, modest)
	local lightHolder = Common.anchor(CFrame.new(mid + Vector3.new(0, 2.2, 0)), total)
	local light = if lod > 0.3 then Common.light(lightHolder, el.Light, math.min(len * 0.6, 20), 1.4) else nil
	Common.sound("FlameCast", (from + to) / 2)

	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - t0
		local k = 1 - math.clamp((t - life * 0.7) / (life * 0.3), 0, 1) -- dies down over the last 30%
		if light then
			light.Brightness = (1.2 + math.noise(t * 6, 3.1) * 0.8) * k
		end
		if t > 0.45 then
			for _, c in ipairs(cracks) do
				if c.Parent then
					c.Color = el.Primary:Lerp(el.Secondary, 0.5 + math.noise(t * 3, c.Size.Z) * 0.5)
				end
			end
		end
		flames.Rate = len * 2.4 * rate * k
		tongues.Rate = len * 0.7 * rate * k * k
		if t >= life then
			conn:Disconnect()
			flames.Enabled = false
			tongues.Enabled = false
			-- smouldering: embers and thin smoke for a little while, the fissures cool to dark
			embers.Rate = len * 0.6 * lod
			smoke.Rate = if lod > 0.3 then len * 0.25 else 0
			for _, c in ipairs(cracks) do
				Common.tween(c, 2.2, { Color = el.Dark, Transparency = 1 }, Enum.EasingStyle.Sine)
				Common.cleanup(c, 2.4)
			end
			if light then
				Common.tween(light, 0.8, { Brightness = 0 })
			end
			task.delay(1.8, function()
				embers.Enabled = false
				smoke.Enabled = false
			end)
		end
	end)
end

return BlazeDash
