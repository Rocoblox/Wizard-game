-- Plasma look (Rare, Fire + Lightning: "a crackling ball that burns and shocks on impact", Wizard Combo Spells
-- §4). Server: Forms/Bolt.luau (Look Orb, Explode). Phase C/E look rules (Docs/VfxReference/KIT.md).
--
-- In plain words, phase by phase:
--   charge   a ball of plasma forms in the open right palm: a white-hot heart with glowing filaments (a plasma
--            globe, Blender mesh) spinning inside an amber fire skin, small arcs snapping from the ball to the
--            fingers and the wrist, sparks sucked in, a thin storm-soot wisp, a warm light growing on the floor.
--   release  a 2-frame star, a cone of amber fire and pale electric streaks thrown forward, a thin ring at the
--            hand, a dark puff.
--   flight   the white-hot ball with two sets of filaments spinning against each other, rolling amber flame,
--            arcs leaping off it every few frames, a white-to-amber streak and a storm-soot tail, sparks dropping.
--   impact   (it explodes, radius 9) a hard star, a blinding white flash shell for 3 frames, fire and electric
--            flipbooks together, lightning forks racing out over the ground, arcs snapping to points round the
--            blast, streak sparks, a thin shock ring, molten debris, a magma scorch with cooling cracks, dark
--            smoke rising and a 1-2 s tail of crackling embers.
--   hit      arcs crawl over the struck body with licks of flame; it flashes amber (once a second at most).
--
-- Interface: Plasma.charge (Fx/Charge.luau OWN), muzzle / make / step / stop / impact / late (Fx/Bolt.luau Own),
-- Plasma.hit(point, el, data) (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)

local Plasma = {}

local function randomUnit(): Vector3
	local v = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	return if v.Magnitude > 1e-3 then v.Unit else Vector3.yAxis
end

-- the white-hot heart with filaments inside it (or just the heart without the mesh)
local function globe(pos: Vector3, radius: number, el)
	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * radius * 0.8,
		CFrame = CFrame.new(pos),
		Color = el.Core,
	})
	local fil = Mesh.clone("PlasmaFilaments", {
		Size = Vector3.one * radius * 2.2,
		CFrame = CFrame.new(pos),
		Material = Enum.Material.Neon,
		Color = el.Secondary,
		Transparency = 0.05,
		Parent = heart,
	})
	local fil2 = Mesh.clone("PlasmaFilaments", {
		Size = Vector3.one * radius * 1.7,
		CFrame = CFrame.new(pos) * CFrame.Angles(1.2, 0.4, 2),
		Material = Enum.Material.Neon,
		Color = el.Core,
		Transparency = 0.15,
		Parent = heart,
	})
	return heart, fil, fil2
end

local function placeGlobe(heart: BasePart, fil: BasePart?, fil2: BasePart?, pos: Vector3, radius: number)
	local t = os.clock()
	heart.CFrame = CFrame.new(pos)
	heart.Size = Vector3.one * radius * 0.8 * (1 + (math.random() - 0.5) * 0.12)
	if fil then
		fil.CFrame = CFrame.new(pos) * CFrame.Angles(t * 5, t * 9, t * 3)
		fil.Size = Vector3.one * radius * 2.2
	end
	if fil2 then
		fil2.CFrame = CFrame.new(pos) * CFrame.Angles(-t * 7, -t * 4, t * 6)
		fil2.Size = Vector3.one * radius * 1.7
	end
end

-- ===== charge: the plasma ball forming in the palm =====

local R0, R1 = 0.15, 0.6

function Plasma.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = FR.palm(char, data.spell, R0)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local t0 = os.clock()
	local done = false
	local heart, fil, fil2 = globe(p0, R0, el)
	local att = Instance.new("Attachment")
	att.Parent = heart

	local skin = Common.emitter(
		att,
		FR.flame({
			LockedToPart = true,
			Rate = 50,
			Color = Common.seq(el.Secondary, el.Primary),
			Size = NumberSequence.new(0.5),
			Transparency = Common.nseq({ { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.14, 0.2),
			Speed = NumberRange.new(0.2, 0.6),
			RotSpeed = NumberRange.new(-300, 300),
			LightEmission = 0.3,
		})
	)
	local glow = Common.emitter(att, {
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 18,
		Color = Common.seq(el.Secondary, el.Primary),
		Size = NumberSequence.new(1.5),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
	})
	local pull = Common.emitter(att, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.6 }, { 1, 2 } }),
		Rate = 40 * lod,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.11 }, { 1, 0.03 } }),
		Speed = NumberRange.new(-12, -8),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.14),
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local wisp = Common.emitter(
		att,
		FR.smoke(el.Dark, {
			Rate = if lod > 0.3 then 10 else 0,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(15, 15),
			Speed = NumberRange.new(2, 3),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 0.3 }, { 1, 1.2 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.7),
		})
	)
	Kit.starFlash(p0, el.Secondary, 1.6, 2, { pop = false, streak = false })
	local light = Kit.floorLight(p0, el.Light, 10, 1.8, 0.35, { grow = windUp })
	Common.sound("ZapCharge", heart)

	local nextArc = 0
	Kit.every(function()
		if done or not char.Parent then
			return false
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local r = R0 + (R1 - R0) * e
		local p = FR.palm(char, data.spell, r)
		if not p then
			return true
		end
		placeGlobe(heart, fil, fil2, p, r)
		skin.Size = Common.nseq({ { 0, r * 1.8 }, { 1, r * 2.4 } })
		glow.Size = NumberSequence.new(r * 4)
		pull.Rate = (25 + 70 * k) * lod
		-- arcs snapping from the ball to the hand and the air round it
		if os.clock() >= nextArc then
			nextArc = os.clock() + 0.06 + math.random() * 0.06
			local hand = char:FindFirstChild("RightHand") :: BasePart?
			local to = if hand and math.random() < 0.6
				then hand.Position + randomUnit() * 0.4
				else p + randomUnit() * (r * 2.5 + 0.6)
			Common.arc(p, to, el.Secondary, 0.06, 0.05, nil, 4)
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
				if d ~= wisp then
					d:Clear()
				end
			elseif d:IsA("BasePart") then
				d.Transparency = 1
			end
		end
		heart.Transparency = 1
		Common.cleanup(heart, 1)
		if cancelled then
			Kit.popLight(light, true)
			Kit.sparks(p, 14, { el = el, speed = { 8, 18 }, gravity = 50, life = { 0.2, 0.4 }, lod = lod })
			for _ = 1, 3 do
				Common.arc(p, p + randomUnit() * 2, el.Secondary, 0.05, 0.06, nil, 3)
			end
			Common.sound("CastFizzle", p)
		end
	end
	return handle
end

-- ===== release =====

function Plasma.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.5)
	Kit.starFlash(origin, el.Secondary, 4.5, 2)
	Common.burst(
		att,
		Kit.budget.count(5, lod),
		FR.burst({
			Color = Common.seq(el.Secondary, el.Primary),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(22, 22),
			Speed = NumberRange.new(14, 26),
			Drag = 7,
			Size = Common.nseq({ { 0, 1.5 }, { 1, 2.6 } }),
			Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.22, 0.32),
			LightEmission = 0.45,
		})
	)
	Kit.sparks(att, 18, { el = el, dir = dir, spread = 25, speed = { 45, 80 }, life = { 0.1, 0.22 }, lod = lod })
	for _ = 1, 3 do
		Common.arc(origin, origin + (dir * 2 + randomUnit()).Unit * 3, el.Secondary, 0.07, 0.07, nil, 4)
	end
	Mesh.play("RingThin", {
		cf = Mesh.up(origin, dir),
		scale = Vector3.new(0.5, 3, 0.5),
		grow = Vector3.new(2.4, 0.2, 2.4),
		time = 0.16,
		hold = 0,
		color = el.Secondary,
		alpha = { 0, 1 },
	})
	Common.burst(
		att,
		Kit.budget.count(3, lod),
		FR.smoke(el.Dark, {
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 4, 0),
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.6 } }),
			Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 0.8),
		})
	)
	Common.sound("OrbCast", origin)
end

-- ===== flight =====

local RADIUS = 0.8

function Plasma.make(origin: Vector3, _dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local heart, fil, fil2 = globe(origin, RADIUS, el)
	if fil then
		fil.Name = "Fil"
	end
	if fil2 then
		fil2.Name = "Fil2"
	end
	local att = Instance.new("Attachment")
	att.Parent = heart
	local back = Instance.new("Attachment")
	back.Position = Vector3.new(0, 0, 0.7)
	back.Parent = heart

	-- 1. rolling amber fire skin
	Common.emitter(
		att,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			LockedToPart = true,
			Rate = 60,
			Size = Common.nseq({ { 0, 2 }, { 1, 2.7 } }),
			Transparency = Common.nseq({ { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.12, 0.17),
			Speed = NumberRange.new(0.5, 1.2),
			RotSpeed = NumberRange.new(-320, 320),
			LightEmission = 0.35,
			Brightness = 1.15,
		})
	)
	-- 2. the electric glow round it, flickering
	Common.emitter(att, {
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 30,
		Color = Common.seq(el.Core, el.Secondary),
		Size = Common.nseq({ { 0, 4.4 }, { 1, 3.6 } }),
		Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.06, 0.1),
	})
	-- 3. flame tongues streaming back
	Common.emitter(
		back,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 160 * math.max(lod, 0.5),
			EmissionDirection = Enum.NormalId.Back,
			SpreadAngle = Vector2.new(6, 6),
			Speed = NumberRange.new(5, 9),
			Drag = 2,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Squash = Common.nseq({ { 0, 0.8 }, { 1, 1.6 } }),
			Rotation = NumberRange.new(-8, 8),
			RotSpeed = NumberRange.new(0),
			Size = Common.nseq({ { 0, 1.5 }, { 0.5, 0.9 }, { 1, 0.15 } }),
			Transparency = Common.nseq({ { 0, 0.05 }, { 0.6, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.14, 0.2),
			LightEmission = 0.4,
		})
	)
	-- 4. storm-soot tail (the dark neighbour)
	if lod > 0.3 then
		Common.emitter(
			back,
			FR.smoke(el.Dark, {
				Rate = 36,
				Speed = NumberRange.new(0.5, 1.5),
				Acceleration = Vector3.new(0, 3, 0),
				Size = Common.nseq({ { 0, 1.2 }, { 1, 3.4 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.45 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 0.9),
			})
		)
	end
	-- 5. pale electric streak sparks spitting off in every direction
	Common.emitter(
		att,
		FR.streaks(Common.seq(el.Core, el.Secondary, el.Primary), {
			Rate = 50 * lod,
			Speed = NumberRange.new(10, 22),
			SpreadAngle = Vector2.new(180, 180),
			Drag = 4,
			Acceleration = Vector3.new(0, -20, 0),
			Lifetime = NumberRange.new(0.15, 0.35),
		})
	)
	-- 6. a white-to-amber streak behind it
	local function trail(width: number, life: number, color: ColorSequence, transparency: NumberSequence)
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, width / 2, 0)
		a0.Parent = heart
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -width / 2, 0)
		a1.Parent = heart
		local t = Instance.new("Trail")
		t.Attachment0 = a0
		t.Attachment1 = a1
		t.Lifetime = life
		t.FaceCamera = true
		t.LightEmission = 1
		t.Brightness = 2
		t.Color = color
		t.Transparency = transparency
		t.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
		t.Parent = heart
	end
	trail(0.6, 0.1, Common.seq(el.Core, el.Secondary), Common.nseq({ { 0, 0 }, { 1, 1 } }))
	trail(1.8, 0.16, Common.seq(el.Secondary, el.Primary), Common.nseq({ { 0, 0.45 }, { 1, 1 } }))
	if lod > 0.3 then
		local light = Common.light(heart, el.Light, 8, 1)
		task.spawn(function() -- it flickers like a spark gap
			while heart.Parent and light.Parent and light.Enabled do
				light.Brightness = 0.6 + math.random() * 0.7
				task.wait(0.04)
			end
		end)
	end
	return heart
end

function Plasma.step(entry, pos: Vector3, _dir: Vector3, _dt: number)
	local heart = entry.core
	placeGlobe(heart, heart:FindFirstChild("Fil"), heart:FindFirstChild("Fil2"), pos, RADIUS)
	local now = os.clock()
	if now >= (entry.nextArc or 0) then -- arcs leaping off the ball
		entry.nextArc = now + 0.05 + math.random() * 0.05
		local el = Common.element(entry.spell or "Plasma")
		Common.arc(pos, pos + randomUnit() * (2 + math.random() * 1.8), el.Secondary, 0.08, 0.05, nil, 4)
	end
end

function Plasma.stop(entry, _data)
	local core = entry.core
	core.Transparency = 1
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("PointLight") then
			c.Enabled = false
		elseif c:IsA("BasePart") then
			c.Transparency = 1
		elseif c:IsA("ParticleEmitter") and c.LockedToPart then
			c:Clear()
		end
	end
	Common.cleanup(core, 1.2)
end

-- ===== impact (it explodes) =====

local function overlay(entry, data, el)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		FR.overlay(data.victim, el.Primary)
	end
end

function Plasma.late(entry, data)
	overlay(entry, data, Common.element(data.spell))
end

-- lightning forks racing out over the ground from the blast
local function forks(point: Vector3, normal: Vector3, el, n: number, reach: number)
	local names = { "LightningForkA", "LightningForkB", "LightningForkC" }
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + math.random() * 0.6
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local name = names[math.random(1, 3)]
		if Mesh.has(name) then
			local len = reach * (0.55 + math.random() * 0.45)
			Mesh.play(name, {
				cf = Mesh.along(point + normal * 0.25 + out * len * 0.5, out, math.random() * 6),
				scale = Vector3.new(0.8, len / 2, 0.8),
				time = 0.14 + math.random() * 0.08,
				hold = 0.2,
				color = el.Secondary,
				alpha = { 0, 1 },
			})
		else
			Common.arc(point + normal * 0.3, point + normal * 0.3 + out * reach * 0.8, el.Secondary, 0.1, 0.12, nil, 6)
		end
	end
end

function Plasma.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(point, mine)
	local spell = Common.Config.Spells.List[data.spell]
	local radius = (spell and spell.Explode and spell.Explode.Radius) or 9

	if data.fizzle then -- burnt out at the end of its range: it pops with a crackle
		Kit.starFlash(point, el.Secondary, 3, 2, { pop = false })
		Kit.sparks(point, 16, { el = el, speed = { 12, 28 }, gravity = 40, life = { 0.2, 0.45 }, budget = budget })
		for _ = 1, 3 do
			Common.arc(point, point + randomUnit() * 3, el.Secondary, 0.06, 0.08, nil, 4)
		end
		Kit.flipBurst(
			point,
			"SmokeRoll",
			3,
			FR.smoke(el.Dark, {
				Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
				Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
				Speed = NumberRange.new(1, 3),
				Lifetime = NumberRange.new(0.8, 1.1),
			}),
			{ budget = budget }
		)
		return
	end

	local center = point + normal * 1.3
	local onFloor = normal.Y > 0.6 and not data.victim
	local _, att = Common.anchor(CFrame.lookAt(center, center + normal), 3)

	-- frame 1: the peak. A hard star, a white spike crown for 3 frames, a hot shell bursting
	Kit.starFlash(center, el.Secondary, 13, 3)
	Mesh.energy("SpikeBurst", { cf = Mesh.up(center, normal), scale = 3.6, time = 0.05, cut = true, dark = false }, el)
	Mesh.energy("PlasmaShell", {
		cf = Mesh.up(center, normal, math.random() * 6),
		scale = 2.4,
		grow = 2.2,
		time = 0.14,
		hold = 0,
		alpha = { 0.1, 1 },
		dark = false,
	}, el)
	-- fire and electricity together (the fire sheet keeps its own colours; the electric splash is pale yellow)
	Kit.flipBurst(att, "FireBurstHD", 9, {
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 200, 150)),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(90, 90),
		Speed = NumberRange.new(6, 15),
		Drag = 6,
		Acceleration = Vector3.new(0, 5, 0),
		Size = Common.nseq({ { 0, 6 }, { 0.4, 9 }, { 1, 11 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.55, 0.75),
		LightEmission = 0.55,
		Brightness = 1.5,
		ZOffset = 0.5,
	}, { budget = budget })
	Kit.flipBurst(att, "ElectricSplash", 3, {
		Color = Common.seq(el.Core, el.Secondary),
		Size = NumberSequence.new(radius * 1.3),
		Lifetime = NumberRange.new(0.12, 0.16),
		LightEmission = 1,
		ZOffset = 1,
	}, { budget = budget })
	Kit.floorLight(point, el.Light, 16, 2.4, 0.55, { budget = budget })
	overlay(entry, data, el)
	Common.sound("OrbImpact", point)
	Common.sound("ZapStrike", point)
	Common.shake(0.35, 0.25, point, 40)

	-- +35 ms: streak sparks and lightning forks racing over the ground
	task.delay(0.035, function()
		Kit.sparks(center, 44, {
			el = el,
			dir = normal,
			spread = 85,
			speed = { 50, 100 },
			life = { 0.18, 0.4 },
			gravity = 50,
			size = 0.24,
			budget = budget,
		})
		local ground = if onFloor then point else FR.ground(point, 8)
		forks(ground, Vector3.yAxis, el, if budget.lod >= 0.5 then 7 else 4, radius)
	end)
	-- +60 ms: a thin shock ring, molten debris, arcs snapping to points round the blast
	task.delay(0.06, function()
		Mesh.play("RingThin", {
			cf = Mesh.up(point + normal * 0.15, normal),
			scale = Vector3.new(1.5, 4, 1.5),
			grow = Vector3.new(radius * 0.75, 0.15, radius * 0.75),
			time = 0.3,
			hold = 0.1,
			color = el.Secondary,
			alpha = { 0, 1 },
		})
		if Mesh.has("EmberChunk") then
			for _ = 1, (if budget.lod >= 1 then 7 elseif budget.lod >= 0.5 then 4 else 2) do
				local out = (normal + Vector3.new(math.random() - 0.5, math.random() * 0.4, math.random() - 0.5) * 1.8).Unit
				Mesh.play("EmberChunk", {
					cf = CFrame.new(point + normal * 0.5) * Mesh.randomTurn(),
					scale = 0.35 + math.random() * 0.4,
					vel = out * (22 + math.random() * 22),
					gravity = 90,
					drag = 0.6,
					spin = randomUnit() * 16,
					time = 0.8 + math.random() * 0.5,
					hold = 0.75,
					color = el.Secondary,
					colorTo = el.Primary:Lerp(el.Dark, 0.65),
					alpha = { 0, 1 },
				})
			end
		end
	end)
	local arcCalls = {}
	for i = 1, 6 do
		arcCalls[i] = function()
			local to = center + randomUnit() * radius * (0.5 + math.random() * 0.5)
			Common.arc(center, to, el.Secondary, 0.09, 0.08, nil, 6)
		end
	end
	task.delay(0.08, function()
		Kit.spread(arcCalls, 2)
	end)
	-- +200 ms: dark smoke column
	task.delay(0.2, function()
		Kit.flipBurst(
			point + normal * 2.5,
			"SmokeRoll",
			7,
			FR.smoke(el.Dark, {
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(28, 28),
				Speed = NumberRange.new(5, 10),
				Drag = 1.2,
				Acceleration = Vector3.new(0, 4, 0),
				Size = Common.nseq({ { 0, 3 }, { 1, 8 } }),
				Transparency = Common.nseq({ { 0, 0.7 }, { 0.25, 0.3 }, { 0.6, 0.45 }, { 1, 1 } }),
				Lifetime = NumberRange.new(1.2, 1.7),
				ZOffset = -1.5,
			}),
			{ budget = budget }
		)
	end)
	-- the ground: a magma scorch with cracks cooling white -> amber -> dark
	if onFloor then
		Kit.groundMark("gouge", point, normal, 7, { el = el, budget = budget, coolTime = 2.4 })
	else
		Kit.groundMark("magma", point, Vector3.yAxis, 6, { el = el, budget = budget, reach = 8, coolTime = 2.4 })
	end
	-- the tail: crackling embers and a few last arcs
	task.delay(0.15, function()
		local n = budget:take("particles", 24)
		if n > 0 and budget:take("emitters", 1) > 0 then
			local _, a = Common.anchor(CFrame.lookAt(point + Vector3.yAxis * 0.3, point + Vector3.yAxis * 2), 2.6)
			Common.burst(
				a,
				n,
				FR.embers(el, {
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(50, 50),
					Speed = NumberRange.new(3, 9),
					Drag = 1,
					Acceleration = Vector3.new(0, 3, 0),
					Lifetime = NumberRange.new(1, 1.8),
				})
			)
		end
		for k = 1, 4 do
			task.delay(k * 0.18, function()
				local from = point + Vector3.new(0, 0.4, 0) + randomUnit() * 1.5
				Common.arc(from, from + randomUnit() * 2.5, el.Secondary, 0.05, 0.05, nil, 4)
			end)
		end
	end)
end

-- ===== a struck body =====

function Plasma.hit(point: Vector3, el, data)
	local budget = Kit.budget.new(point, false)
	Kit.starFlash(point, el.Secondary, 2.4, 2, { pop = false })
	for _ = 1, 4 do
		Common.arc(point + randomUnit() * 1.2, point + randomUnit() * 1.6, el.Secondary, 0.06, 0.07, nil, 4)
	end
	Kit.flipBurst(point, "FireBurstHD", 3, {
		Color = Common.seq(el.Secondary, el.Primary),
		Size = Common.nseq({ { 0, 1.2 }, { 1, 2.6 } }),
		Speed = NumberRange.new(1, 3),
		Acceleration = Vector3.new(0, 6, 0),
		Lifetime = NumberRange.new(0.35, 0.5),
	}, { budget = budget })
	Kit.sparks(point, 10, { el = el, speed = { 18, 36 }, gravity = 30, life = { 0.15, 0.35 }, budget = budget })
	FR.overlay(data and data.victim, el.Primary)
end

return Plasma
