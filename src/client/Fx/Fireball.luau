-- Fireball look (W-038, overhaul 2026-12-09: no wand, "a flaming ball from the hands"; look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1, kit in Docs/VfxReference/KIT.md).
--
-- In plain words, phase by phase:
--   charge   a real fireball is born in the open right palm: a 2-frame spark, then a white-hot heart wrapped in
--            looping flames that swells until the throw, tongues and embers rising off it, sparks sucked into it,
--            a thin dark smoke wisp above it and a small warm light on the floor under the hand.
--   release  the palm ball hands off to the projectile: a star flash, a cone of flame and streak sparks thrown
--            forward, a thin ring snapping out and a dark puff left at the hand.
--   flight   a dense rolling ball of fire round a white-hot core, a white-to-orange streak behind it, flame tongues
--            streaming back and thinning out, a dark smoke tail, sparks and embers dropping off.
--   impact   a hard 3-frame star and spiky fire crown, the explosion flipbook, streak sparks, a thin shock ring,
--            molten EmberChunk debris that cools to dark, a dark smoke column rising, a gouge with glowing cracks
--            (or a magma burn under a body / wall), a short floor light, the struck body flashing fire colour,
--            and a 1-2 s tail of embers and small flames.
--
-- Interface (called by Fx/Bolt.luau and Fx/Charge.luau):
--   Fireball.charge(data, windUp) -> { stop(cancelled) }    the palm ball (Charge.start hands Fireball to this)
--   Fireball.muzzle / make / step / stop / impact / late     the projectile (Bolt.luau's look interface)

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local Fireball = {}

local SMOKE_GREY = Color3.fromRGB(70, 62, 58) -- the column turns from soot to grey as it rises
local FIRE = Common.Config.Spells.Elements.Fire
-- fire tints over a particle's life (the flipbooks are near-white; colour only on the rim, look rule 1)
local FIRE_COOL = Common.seq(FIRE.Secondary, FIRE.Primary) -- flames: yellow-orange to deep orange
local FIRE_BLAST = ColorSequence.new({ -- the explosion: white-hot, then yellow, orange, and a dark red as it dies
	ColorSequenceKeypoint.new(0, FIRE.Core),
	ColorSequenceKeypoint.new(0.2, FIRE.Secondary),
	ColorSequenceKeypoint.new(0.6, FIRE.Primary),
	ColorSequenceKeypoint.new(1, FIRE.Primary:Lerp(FIRE.Dark, 0.55)),
})

-- ===== helpers =====

-- the ball's centre in the palm: resting on the open palm (R15 right hand: the palm faces the hand's -X),
-- pulled a little toward world-up so it sits *on* the hand whatever the wrist does; without an R15 hand, the
-- spell's Source point (CastPoint.live)
local function palmBall(char: Model, radius: number): Vector3?
	local hand = char:FindFirstChild("RightHand") :: BasePart?
	if hand and hand:IsA("BasePart") then
		local cf = hand.CFrame
		local out = (-cf.RightVector + Vector3.yAxis * 0.8).Unit
		return cf.Position - cf.UpVector * 0.15 + out * (hand.Size.X * 0.5 + radius)
	end
	return Common.castPoint(char, "Fireball")
end

-- the flame flipbook (FireLoop when uploaded, else the simulated FireSim burst) as an emitter preset
local function flame(props)
	return Kit.flip("FireLoop", props)
end

local function emberProps(el, props)
	local base = Kit.flip("EmberSpecks", {
		Color = Common.seq(el.Core, el.Secondary, el.Primary),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.16 }, { 0.6, 0.1 }, { 1, 0 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } }),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(0),
	})
	if not Kit.hasFlip("EmberSpecks") then -- the fallback (Specs) is a single dot: no flipbook grid
		base.FlipbookLayout = Enum.ParticleFlipbookLayout.None
		base.FlipbookMode = nil
	end
	for k, v in pairs(props) do
		base[k] = v
	end
	return base
end

local function smokeProps(color: Color3, props)
	local base = Kit.flip("SmokeRoll", {
		Color = ColorSequence.new(color),
		LightEmission = 0,
		LightInfluence = 0.55,
	})
	for k, v in pairs(props) do
		base[k] = v
	end
	return base
end

-- ===== charge: the fireball forming in the open palm =====

local R0, R1 = 0.12, 0.55 -- ball radius at the start / end of the charge (studs)

function Fireball.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local lod = Kit.budget.lod(char:GetPivot().Position, Kit.isMine(char, nil))
	local pos0 = palmBall(char, R0)
	if not pos0 then
		return nil
	end
	local t0 = os.clock()
	local done = false

	-- the white-hot heart (Neon, blooms) and a tight orange skin just outside it
	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * R0,
		CFrame = CFrame.new(pos0),
		Color = el.Core,
	})
	local skin = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * R0 * 1.6,
		CFrame = CFrame.new(pos0),
		Color = el.Secondary,
		Transparency = 0.55,
		Parent = heart,
	})
	local att = Instance.new("Attachment")
	att.Parent = heart
	local up = Instance.new("Attachment") -- emits straight up whatever the hand does
	up.Parent = heart

	-- 1. the ball of flame rolling round the heart (looping flame flipbook, locked to the hand): yellow-orange
	--    going deep orange at the rim
	local ball = Common.emitter(
		att,
		flame({
			LockedToPart = true,
			Rate = 55,
			Color = Common.seq(el.Secondary, el.Primary),
			Size = Common.nseq({ { 0, 0.5 }, { 1, 0.8 } }),
			Transparency = Common.nseq({ { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.16, 0.22),
			Speed = NumberRange.new(0.2, 0.6),
			RotSpeed = NumberRange.new(-260, 260),
			LightEmission = 0.2,
			Brightness = 1.2,
		})
	)
	-- 2. a hotter inner layer: white-yellow flame hugging the heart (white core -> yellow -> orange rim)
	local inner = Common.emitter(
		att,
		flame({
			LockedToPart = true,
			Rate = 35,
			Color = Common.seq(el.Core, el.Secondary),
			Size = NumberSequence.new(0.4),
			Transparency = Common.nseq({ { 0, 0.05 }, { 0.7, 0.2 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.12, 0.16),
			Speed = NumberRange.new(0),
			RotSpeed = NumberRange.new(-400, 400),
			LightEmission = 0.6,
			Brightness = 1.5,
			ZOffset = 0.2,
		})
	)
	-- 3. tongues licking up off the ball, and embers drifting up in the heat
	local tongues = Common.emitter(
		up,
		flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 14,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(20, 20),
			Speed = NumberRange.new(2, 4),
			Acceleration = Vector3.new(0, 6, 0),
			Size = Common.nseq({ { 0, 0.4 }, { 1, 0.1 } }),
			Transparency = Common.nseq({ { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.25, 0.35),
			LightEmission = 0.4,
		})
	)
	local embers = Common.emitter(
		up,
		emberProps(el, {
			Rate = math.floor(26 * lod + 0.5),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(45, 45),
			Speed = NumberRange.new(2, 6),
			Acceleration = Vector3.new(0, 4, 0),
			Drag = 1.5,
			Lifetime = NumberRange.new(0.45, 0.8),
		})
	)
	-- 4. streak sparks sucked into the palm from all round (the readable wind-up)
	local pull = Common.emitter(att, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.6 }, { 1, 2 } }),
		Rate = math.floor(40 * lod + 0.5),
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.12 }, { 1, 0.03 } }),
		Speed = NumberRange.new(-12, -8),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.14),
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	-- 5. the dark neighbour: a thin soot wisp curling up off the flame
	local wisp = Common.emitter(
		up,
		smokeProps(el.Dark, {
			Rate = if lod > 0.3 then 14 else 0,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(15, 15),
			Speed = NumberRange.new(2, 3),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 0.3 }, { 1, 1.2 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.7),
		})
	)
	-- 6. a small warm light that lights the floor under the hand (shadowless, grows with the ball)
	local light: PointLight? = nil
	if lod > 0.3 then
		light = Common.light(heart, el.Light, 4, 0.2)
	end

	-- the spawn: a tiny 2-frame star in the palm
	Kit.starFlash(pos0, el.Secondary, 1.6, 2, { pop = false, streak = false })
	Common.sound("FlameCast", heart)

	local conn
	conn = RunService.RenderStepped:Connect(function()
		if not char.Parent then
			return
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2 -- swells fast, then settles at full size
		local r = R0 + (R1 - R0) * e
		local flicker = 1 + (math.random() - 0.5) * 0.12
		local p = palmBall(char, r)
		if not p then
			return
		end
		local cf = CFrame.new(p) * CFrame.Angles(0, os.clock() * 9, 0)
		heart.CFrame = cf
		heart.Size = Vector3.one * r * 0.9 * flicker
		skin.CFrame = cf
		skin.Size = Vector3.one * r * 1.45 * flicker
		ball.Size = Common.nseq({ { 0, r * 1.7 }, { 1, r * 2.3 } })
		inner.Size = NumberSequence.new(r * 1.5)
		tongues.Size = Common.nseq({ { 0, r * 1.6 }, { 1, r * 0.4 } })
		tongues.Rate = 8 + 30 * e
		pull.Rate = (25 + 70 * k) * lod
		up.WorldCFrame = CFrame.new(p + Vector3.new(0, r * 0.6, 0))
		if light then
			light.Range = 4 + 4 * e
			light.Brightness = (0.2 + 0.8 * e) * flicker
		end
	end)

	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		conn:Disconnect()
		local p = heart.Position
		for _, d in ipairs(heart:GetDescendants()) do
			if d:IsA("ParticleEmitter") then
				d.Enabled = false
				if d ~= embers and d ~= wisp then
					d:Clear()
				end
			end
		end
		heart.Transparency = 1
		skin.Transparency = 1
		if light then
			light.Enabled = false
		end
		Common.cleanup(heart, 1)
		if cancelled then
			-- the flame chokes out in the palm: sparks drop, a puff of soot
			Kit.sparks(p, 12, { el = el, speed = { 6, 14 }, gravity = 50, life = { 0.25, 0.45 }, lod = lod })
			Common.burst(
				att,
				3,
				smokeProps(el.Dark, {
					Speed = NumberRange.new(1, 3),
					Acceleration = Vector3.new(0, 4, 0),
					Size = Common.nseq({ { 0, 0.6 }, { 1, 2.2 } }),
					Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.5, 0.7),
				})
			)
			Common.sound("CastFizzle", p)
		end
		-- released: nothing here; the projectile's muzzle takes over on the same frame (Fireball.muzzle)
	end
	return handle
end

-- ===== release =====

function Fireball.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local cf = CFrame.lookAt(origin, origin + dir)
	local _, att = Common.anchor(cf, 1.5)
	Kit.starFlash(origin, el.Primary, 4.5, 2)
	-- a cone of flame thrown forward with the ball
	Common.burst(
		att,
		Kit.budget.count(5, lod),
		Kit.flip("FireBurstHD", {
			Color = FIRE_COOL,
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(22, 22),
			Speed = NumberRange.new(14, 26),
			Drag = 7,
			Size = Common.nseq({ { 0, 1.6 }, { 1, 2.8 } }),
			Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.25, 0.35),
			LightEmission = 0.45,
		})
	)
	Kit.sparks(att, 16, { el = el, dir = dir, spread = 25, speed = { 40, 75 }, life = { 0.1, 0.22 }, lod = lod })
	-- a thin ring snapping out round the hand (fades by getting thinner)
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
		smokeProps(el.Dark, {
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 4, 0),
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.6 } }),
			Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 0.8),
		})
	)
	Common.sound("FlameCast", origin)
end

-- ===== flight =====

function Fireball.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local cf = CFrame.lookAt(origin, origin + dir)
	local core = Common.part({ -- the white-hot heart; the fire round it does the rest
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.95,
		CFrame = cf,
		Color = el.Core,
	})
	Common.part({ -- a thin hot skin just outside the heart
		Name = "Skin",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 1.45,
		CFrame = cf,
		Color = el.Secondary,
		Transparency = 0.5,
		Parent = core,
	})
	local att = Instance.new("Attachment")
	att.Parent = core
	local back = Instance.new("Attachment") -- the tail starts just behind the ball
	back.Position = Vector3.new(0, 0, 0.6)
	back.Parent = core

	-- 1. the ball: dense flame rolling round the heart
	Common.emitter(
		att,
		flame({
			Color = Common.seq(el.Secondary, el.Primary),
			LockedToPart = true,
			Rate = 70,
			Size = Common.nseq({ { 0, 2.2 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.12, 0.17),
			Speed = NumberRange.new(0.5, 1.2),
			RotSpeed = NumberRange.new(-320, 320),
			LightEmission = 0.35,
			Brightness = 1.15,
		})
	)
	-- 2. the hot glow round it
	Common.emitter(att, {
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 26,
		Color = Common.seq(el.Secondary, el.Primary),
		Size = NumberSequence.new(4.2),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
	})
	-- 3. flame tongues streaming back, stretched along the flight and thinning out
	Common.emitter(
		back,
		flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 220 * math.max(lod, 0.5),
			EmissionDirection = Enum.NormalId.Back,
			SpreadAngle = Vector2.new(5, 5),
			Speed = NumberRange.new(5, 9),
			Drag = 2,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Squash = Common.nseq({ { 0, 0.8 }, { 1, 1.6 } }),
			Rotation = NumberRange.new(-8, 8),
			RotSpeed = NumberRange.new(0),
			Size = Common.nseq({ { 0, 1.7 }, { 0.5, 1 }, { 1, 0.15 } }),
			Transparency = Common.nseq({ { 0, 0.05 }, { 0.6, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.14, 0.22),
			LightEmission = 0.4,
		})
	)
	-- 4. dark smoke tail (the dark neighbour)
	if lod > 0.3 then
		Common.emitter(
			back,
			smokeProps(el.Dark, {
				Rate = 42,
				Speed = NumberRange.new(0.5, 1.5),
				Acceleration = Vector3.new(0, 3, 0),
				Size = Common.nseq({ { 0, 1.3 }, { 1, 3.8 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.45 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 0.9),
			})
		)
	end
	-- 5. streak sparks and embers falling off it
	Common.emitter(back, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.6 }, { 1, 1.8 } }),
		Rate = 45 * lod,
		Color = Common.seq(el.Core, el.Secondary, el.Primary),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.14 }, { 1, 0 } }),
		Speed = NumberRange.new(5, 14),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 2,
		Acceleration = Vector3.new(0, -26, 0),
		Lifetime = NumberRange.new(0.3, 0.6),
	})
	-- 6. a white-to-orange streak behind it (thin and sharp), and a wider fading orange one
	local function trail(width: number, life: number, color: ColorSequence, transparency: NumberSequence)
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, width / 2, 0)
		a0.Parent = core
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -width / 2, 0)
		a1.Parent = core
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
		t.Parent = core
	end
	trail(0.55, 0.1, Common.seq(el.Core, el.Secondary), Common.nseq({ { 0, 0 }, { 1, 1 } }))
	trail(1.7, 0.16, Common.seq(el.Secondary, el.Primary), Common.nseq({ { 0, 0.45 }, { 1, 1 } }))
	-- 7. its firelight, modest and flickering (bodies must not wash out)
	if lod > 0.3 then
		local light = Common.light(core, el.Light, 8, 1)
		task.spawn(function()
			while core.Parent and light.Parent and light.Enabled do
				light.Brightness = 0.8 + math.random() * 0.4
				task.wait(0.05)
			end
		end)
	end
	return core
end

function Fireball.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	local cf = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, os.clock() * 12) -- it rolls
	entry.core.CFrame = cf
	local skin = entry.core:FindFirstChild("Skin") :: BasePart?
	if skin then
		skin.CFrame = cf
	end
end

function Fireball.stop(entry, _data)
	local core = entry.core
	core.Transparency = 1
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("PointLight") then
			c.Enabled = false
		elseif c:IsA("BasePart") then
			c.Transparency = 1
		elseif c:IsA("ParticleEmitter") and c.LockedToPart then
			c:Clear() -- the ball is gone at once; the tail, smoke and sparks already in the air play out
		end
	end
	Common.cleanup(core, 1.2)
end

-- ===== impact =====

local function overlay(entry, data, el)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		Kit.hitOverlay(data.victim, el.Primary)
	end
end

-- the server's BoltEnd arrived after this computer already drew the impact: add the hit overlay now
function Fireball.late(entry, data)
	local el = Common.element(data.spell)
	overlay(entry, data, el)
end

-- molten chunks thrown out of the blast, cooling from yellow-hot to a dark red-brown as they fly
local function chunks(point: Vector3, normal: Vector3, el, n: number)
	if not Mesh.has("EmberChunk") then
		return
	end
	for _ = 1, n do
		local out = (normal + Vector3.new(math.random() - 0.5, math.random() * 0.4, math.random() - 0.5) * 1.8).Unit
		local s = 0.35 + math.random() * 0.45
		Mesh.play("EmberChunk", {
			cf = CFrame.new(point + normal * 0.5) * Mesh.randomTurn(),
			scale = s,
			vel = out * (22 + math.random() * 22),
			gravity = 90,
			drag = 0.6,
			spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 16,
			time = 0.8 + math.random() * 0.5,
			hold = 0.75,
			color = el.Secondary,
			colorTo = el.Primary:Lerp(el.Dark, 0.65),
			alpha = { 0, 1 },
		})
	end
end

function Fireball.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(point, mine)
	local dir: Vector3 = (entry and entry.dir) or -normal

	if data.fizzle then -- burnt out at the end of its range: it gutters into a puff of soot and sparks
		Kit.starFlash(point, el.Primary, 2.5, 2, { pop = false })
		Kit.flipBurst(point, "FireBurstHD", 3, {
			Color = FIRE_COOL,
			Size = Common.nseq({ { 0, 1.6 }, { 1, 0.6 } }),
			Lifetime = NumberRange.new(0.25, 0.35),
			Speed = NumberRange.new(2, 5),
		}, { budget = budget })
		Kit.sparks(point, 12, { el = el, speed = { 10, 24 }, gravity = 40, life = { 0.25, 0.5 }, budget = budget })
		Kit.flipBurst(
			point,
			"SmokeRoll",
			4,
			smokeProps(el.Dark, {
				Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
				Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
				Speed = NumberRange.new(1, 3),
				Acceleration = Vector3.new(0, 4, 0),
				Lifetime = NumberRange.new(0.8, 1.1),
			}),
			{ budget = budget }
		)
		return
	end

	local center = point + normal * 1.3 -- the blast sits on the surface instead of half inside it
	local onFloor = normal.Y > 0.6 and not data.victim
	local _, att = Common.anchor(CFrame.lookAt(center, center + normal), 3)

	-- frame 1: the peak. A hard star, a spiky fire crown for 3 frames, a white-hot blast shell bursting
	Kit.starFlash(center, el.Primary, 11, 3)
	Mesh.energy("SpikeBurst", { cf = Mesh.up(center, normal), scale = 3.2, time = 0.05, cut = true, dark = false }, el)
	Mesh.energy("Blob", {
		cf = Mesh.up(center, normal),
		scale = 1.3,
		grow = 2.6,
		time = 0.16,
		hold = 0,
		alpha = { 0, 1 },
		dark = false,
	}, el)
	-- the explosion flipbook: full size on frame one, rolling outward over the whole half-sphere
	-- (FireBurstHD, not ExplosionHD: that sheet turns to grey smoke after a third of its frames and reads faint)
	-- The sheet carries its own fire colours, so the tint stays near white: an orange tint on orange goes muddy.
	Kit.flipBurst(att, "FireBurstHD", 10, {
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 190, 150)),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(90, 90),
		Speed = NumberRange.new(5, 14),
		Drag = 6,
		Acceleration = Vector3.new(0, 5, 0),
		Size = Common.nseq({ { 0, 6 }, { 0.4, 9 }, { 1, 11 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.6, 0.8),
		LightEmission = 0.55,
		Brightness = 1.5,
		ZOffset = 0.5,
	}, { budget = budget })
	-- the hot fire mass behind it (painted glow, Roblox bloom is weak): white-hot to orange in a quarter second
	if budget:take("emitters", 1) > 0 then
		Common.burst(att, 2, {
			Texture = Common.Tex.Glow,
			Color = FIRE_BLAST,
			Brightness = 1.5,
			Size = Common.nseq({ { 0, 8 }, { 1, 11 } }),
			Transparency = Common.nseq({ { 0, 0.15 }, { 0.5, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.25),
			ZOffset = 0.5,
		})
	end
	Kit.floorLight(point, el.Light, 14, 2.2, 0.55, { budget = budget })
	overlay(entry, data, el)
	Common.sound("OrbImpact", point)
	Common.shake(0.3, 0.22, point, 35)

	-- +35 ms: streak sparks spray out of the blast
	task.delay(0.035, function()
		Kit.sparks(center, 40, {
			el = el,
			dir = normal,
			spread = 80,
			speed = { 45, 95 },
			life = { 0.18, 0.4 },
			gravity = 50,
			size = 0.26,
			budget = budget,
		})
	end)
	-- +60 ms: a thin shock ring races over the surface (fades by thinning), molten debris flies
	task.delay(0.06, function()
		Mesh.play("RingThin", {
			cf = Mesh.up(point + normal * 0.15, normal),
			scale = Vector3.new(1.5, 4, 1.5),
			grow = Vector3.new(5.5, 0.15, 5.5),
			time = 0.3,
			hold = 0.1,
			color = el.Secondary,
			alpha = { 0, 1 },
		})
		chunks(point, normal, el, if budget.lod >= 1 then 8 elseif budget.lod >= 0.5 then 5 else 2)
	end)
	-- +200 ms: the dark smoke column rises out of the fire, drawn behind it (it must not cover the hot core)
	task.delay(0.2, function()
		Kit.flipBurst(
			point + normal * 2.5,
			"SmokeRoll",
			8,
			smokeProps(el.Dark, {
				Color = Common.seq(el.Dark, SMOKE_GREY),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(28, 28),
				Speed = NumberRange.new(5, 11),
				Drag = 1.2,
				Acceleration = Vector3.new(0, 4, 0),
				Size = Common.nseq({ { 0, 3 }, { 1, 8 } }),
				Transparency = Common.nseq({ { 0, 0.7 }, { 0.25, 0.3 }, { 0.6, 0.45 }, { 1, 1 } }),
				Lifetime = NumberRange.new(1.3, 1.9),
				ZOffset = -1.5,
			}),
			{ budget = budget }
		)
	end)
	-- the ground: a gouge along the flight with cracks cooling white -> orange -> dark, or a magma burn
	-- under a body / wall hit
	if onFloor then
		Kit.groundMark("gouge", point, normal, 6.5, { el = el, dir = dir, budget = budget, coolTime = 2.4 })
	else
		Kit.groundMark("magma", point, Vector3.yAxis, 5, { el = el, budget = budget, reach = 8, coolTime = 2.4 })
	end
	-- +150 ms to 2 s: the tail. Small flames left burning, embers drifting up in the heat
	task.delay(0.15, function()
		-- a flat invisible pad over the hit spot: emitters on a part spawn across its whole area, Front = up
		local pad = Common.part({
			Size = Vector3.new(3.5, 3.5, 0.2),
			CFrame = CFrame.lookAt(point + Vector3.yAxis * 0.3, point + Vector3.yAxis * 2),
			Transparency = 1,
		})
		Common.cleanup(pad, 2.6)
		local nf = budget:take("particles", 5)
		if nf > 0 and budget:take("emitters", 1) > 0 then
			Common.burst(
				pad,
				nf,
				Kit.flip("FireBurstHD", {
					Color = FIRE_COOL,
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(10, 10),
					Speed = NumberRange.new(1, 3),
					Acceleration = Vector3.new(0, 3, 0),
					Size = Common.nseq({ { 0, 1.2 }, { 0.5, 1.7 }, { 1, 0.3 } }),
					Transparency = Common.nseq({ { 0, 0.1 }, { 0.7, 0.35 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.9, 1.4),
				})
			)
		end
		local n = budget:take("particles", 26)
		if n > 0 and budget:take("emitters", 1) > 0 then
			Common.burst(
				pad,
				n,
				emberProps(el, {
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(40, 40),
					Speed = NumberRange.new(3, 9),
					Drag = 1,
					Acceleration = Vector3.new(0, 3, 0),
					Lifetime = NumberRange.new(1.1, 2),
				})
			)
		end
	end)
end

return Fireball
