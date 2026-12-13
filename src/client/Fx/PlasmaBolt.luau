-- Plasma Bolt look (Epic, Fire + Lightning + Bolt: "fast, dodgeable projectile, made of Plasma"; Burn, Shock).
-- Server: Forms/Bolt.luau (Explode Radius 5: a tight plasma burst where it hits). Epic pilot brief
-- (Docs/VfxReference/EPIC_PILOT_BRIEF.md). Plasma's palette and pieces (Fx/Plasma.luau: PlasmaFilaments, PlasmaShell,
-- lightning forks, amber fire, storm soot), but its own shapes: Plasma is a slow crackling globe; Plasma Bolt is a
-- stretched white-hot spindle, a lance of plasma thrown like a javelin.
--
-- In plain words, phase by phase:
--   charge   (pose "PlasmaBolt": the right arm drawn back past the ear like a javelin thrower, the left hand
--            pointing at the target) a spindle of plasma grows lengthwise along the open right palm: a white-hot
--            needle core inside filaments spinning round it, amber fire licking off it, arcs snapping from it up the
--            forearm and to the fingers, sparks sucked in faster and faster; at the end it squeezes thin and white
--            (the "compression" beat) and the floor light swells.
--   release  a 2-frame amber star, two thin rings punched one after the other along the throw, a cone of pale
--            electric streaks, a dark puff, the arm crackling.
--   flight   a long white-hot spindle (core + filaments stretched along the flight) with a white/amber streak, a
--            double helix of arcs coiling round its wake, fire tongues stripped off backwards, sparks shed; flying
--            low it scorches a thin glowing line on the ground under it and arcs lick down to the floor.
--   impact   tight and violent (radius 5): a hard white star for 3 frames, a white-hot plasma shell bursting, fire
--            and electric flipbooks, short lightning forks over the ground, molten droplets, streak sparks; then the
--            plasma COLLAPSES back into a white point (sparks sucked in for 0.12 s) and pops a second time (the
--            Epic's own end beat), leaving a glowing star scorch with cooling cracks, crackling embers and smoke.
--   hit      bodies in the burst: arcs crawl over them with licks of flame; they flash amber (once a second).
--
-- Interface: PlasmaBolt.charge (Fx/Charge.luau OWN), muzzle / make / step / stop / impact / late (Fx/Bolt.luau
-- Own), PlasmaBolt.hit(point, el, data) (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local Shock = require(script.Parent.Shock)

local PlasmaBolt = {}

local randomUnit = Shock.randomUnit

-- a frame whose Z axis runs along dir (Parts stretched along their length)
local function lengthwise(pos: Vector3, dir: Vector3): CFrame
	return CFrame.lookAt(pos, pos + (if dir.Magnitude > 1e-3 then dir.Unit else Vector3.zAxis))
end

-- the spindle: a white-hot needle core (Neon), two sets of filaments stretched along it
local function spindle(pos: Vector3, dir: Vector3, len: number, thick: number, el)
	local core = Common.part({ Size = Vector3.new(thick, thick, len), CFrame = lengthwise(pos, dir), Color = el.Core })
	local fil = Mesh.clone("PlasmaFilaments", {
		Size = Vector3.new(thick * 2.6, thick * 2.6, len * 1.05),
		CFrame = core.CFrame,
		Material = Enum.Material.Neon,
		Color = el.Secondary,
		Transparency = 0.1,
		Parent = core,
	})
	local fil2 = Mesh.clone("PlasmaFilaments", {
		Size = Vector3.new(thick * 2, thick * 2, len * 0.8),
		CFrame = core.CFrame,
		Material = Enum.Material.Neon,
		Color = el.Primary,
		Transparency = 0.3,
		Parent = core,
	})
	if fil then
		fil.Name = "Fil"
	end
	if fil2 then
		fil2.Name = "Fil2"
	end
	return core
end

local function placeSpindle(core: BasePart, pos: Vector3, dir: Vector3, len: number, thick: number)
	local t = os.clock()
	local cf = lengthwise(pos, dir)
	local wob = 1 + (math.random() - 0.5) * 0.15
	core.CFrame = cf
	core.Size = Vector3.new(thick * wob, thick * wob, len)
	local fil = core:FindFirstChild("Fil") :: BasePart?
	if fil then
		fil.CFrame = cf * CFrame.Angles(0, 0, t * 14)
		fil.Size = Vector3.new(thick * 2.6, thick * 2.6, len * 1.05)
	end
	local fil2 = core:FindFirstChild("Fil2") :: BasePart?
	if fil2 then
		fil2.CFrame = cf * CFrame.Angles(0, 0, -t * 19 + 1.3)
		fil2.Size = Vector3.new(thick * 2, thick * 2, len * 0.8)
	end
end

-- ===== charge: the spindle forming along the palm =====

function PlasmaBolt.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = FR.palm(char, data.spell, 0.3)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local t0 = os.clock()
	local done = false
	local function along(): Vector3
		local hand = char:FindFirstChild("RightHand") :: BasePart?
		local lower = char:FindFirstChild("RightLowerArm") :: BasePart?
		if hand and lower then
			local d = hand.Position - lower.Position
			if d.Magnitude > 0.1 then
				return d.Unit
			end
		end
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		return if root then root.CFrame.LookVector else Vector3.zAxis
	end
	local core = spindle(p0, along(), 0.3, 0.08, el)
	local att = Instance.new("Attachment")
	att.Parent = core
	local skin = Common.emitter(
		att,
		FR.flame({
			LockedToPart = true,
			Rate = 40,
			Color = Common.seq(el.Secondary, el.Primary),
			Size = NumberSequence.new(0.4),
			Transparency = Common.nseq({ { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.12, 0.18),
			Speed = NumberRange.new(0.3, 1),
			RotSpeed = NumberRange.new(-300, 300),
			LightEmission = 0.35,
		})
	)
	local glow = Common.emitter(att, {
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 18,
		Color = Common.seq(el.Core, el.Secondary),
		Size = NumberSequence.new(1.2),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.08, 0.12),
	})
	local pull = Common.emitter(att, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.8 }, { 1, 2 } }),
		Rate = 30 * lod,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.1 }, { 1, 0.03 } }),
		Speed = NumberRange.new(-14, -9),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.13),
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local wisp = Common.emitter(
		att,
		FR.smoke(el.Dark, {
			Rate = if lod > 0.3 then 8 else 0,
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(1.5, 3),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 0.3 }, { 1, 1.1 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.55 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.7),
		})
	)
	Kit.starFlash(p0, el.Secondary, 1.4, 2, { pop = false, streak = false })
	local light = Kit.floorLight(p0, el.Light, 10, 1.8, 0.35, { grow = windUp })
	Common.sound("ZapCharge", core)

	local nextArc, nextArm = 0, 0
	local squeezed = false
	Kit.every(function()
		if done or not char.Parent then
			return false
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local p = FR.palm(char, data.spell, 0.3)
		if not p then
			return true
		end
		-- grows lengthwise; in the last 15 % it squeezes thinner and whiter (the compression beat)
		local len = 0.3 + 1.6 * e
		local thick = 0.08 + 0.22 * e
		if k > 0.85 then
			thick *= 1 - (k - 0.85) / 0.15 * 0.5
			if not squeezed then
				squeezed = true
				Kit.starFlash(p, el.Core, 1.6, 2, { pop = false, streak = false })
				Kit.sparks(p, 8, { el = el, speed = { 6, 12 }, life = { 0.08, 0.15 }, lod = lod })
			end
		end
		placeSpindle(core, p, along(), len, thick)
		skin.Size = Common.nseq({ { 0, thick * 3 }, { 1, thick * 4 } })
		glow.Size = NumberSequence.new(len * 1.6)
		pull.Rate = (20 + 90 * k) * lod
		local now = os.clock()
		if now >= nextArc then -- arcs snapping off the spindle to the fingers and the air
			nextArc = now + 0.05 + math.random() * 0.05
			local hand = char:FindFirstChild("RightHand") :: BasePart?
			local to = if hand and math.random() < 0.55
				then hand.Position + randomUnit() * 0.4
				else p + randomUnit() * (len + 0.6)
			Common.arc(p + along() * (math.random() - 0.5) * len, to, el.Secondary, 0.05, 0.05, nil, 4)
		end
		if now >= nextArm and k > 0.3 then -- current crawling up the forearm
			nextArm = now + 0.09
			Shock.armArc(char, "Right")
		end
		return true
	end)

	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		local p = core.Position
		for _, d in ipairs(core:GetDescendants()) do
			if d:IsA("ParticleEmitter") then
				d.Enabled = false
				if d ~= wisp then
					d:Clear()
				end
			elseif d:IsA("BasePart") then
				d.Transparency = 1
			end
		end
		core.Transparency = 1
		Common.cleanup(core, 1)
		if cancelled then
			Kit.popLight(light, true)
			Kit.sparks(p, 12, { el = el, speed = { 8, 18 }, gravity = 50, life = { 0.2, 0.4 }, lod = lod })
			for _ = 1, 3 do
				Common.arc(p, p + randomUnit() * 2, el.Secondary, 0.05, 0.06, nil, 3)
			end
			Common.sound("CastFizzle", p)
		end
	end
	return handle
end

-- ===== release =====

function PlasmaBolt.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.5)
	Kit.starFlash(origin, el.Secondary, 4, 2)
	-- two thin rings punched one after the other along the throw
	for i = 0, 1 do
		task.delay(i * 0.035, function()
			Mesh.play("RingThin", {
				cf = Mesh.up(origin + dir * (0.6 + i * 1.6), dir),
				scale = Vector3.new(0.4 + i * 0.25, 3, 0.4 + i * 0.25),
				grow = Vector3.new(2.6, 0.2, 2.6),
				time = 0.14,
				hold = 0,
				color = if i == 0 then el.Core else el.Secondary,
				alpha = { 0, 1 },
			})
		end)
	end
	Kit.sparks(att, 20, { el = el, dir = dir, spread = 18, speed = { 55, 95 }, life = { 0.08, 0.18 }, lod = lod })
	Common.burst(
		att,
		Kit.budget.count(4, lod),
		FR.burst({
			Color = Common.seq(el.Secondary, el.Primary),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(14, 14),
			Speed = NumberRange.new(18, 30),
			Drag = 8,
			Size = Common.nseq({ { 0, 1.1 }, { 1, 2 } }),
			Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.18, 0.26),
			LightEmission = 0.45,
		})
	)
	Common.burst(
		att,
		Kit.budget.count(3, lod),
		FR.smoke(el.Dark, {
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 4, 0),
			Size = Common.nseq({ { 0, 0.7 }, { 1, 2.2 } }),
			Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.7),
		})
	)
	if data and data.caster then
		Shock.armArc(data.caster, "Right")
	end
	Common.sound("BoltCast", origin)
	Common.sound("ZapStrike", origin)
end

-- ===== flight =====

local LEN, THICK = 3.2, 0.45

function PlasmaBolt.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local core = spindle(origin, dir, LEN, THICK, el)
	local att = Instance.new("Attachment")
	att.Parent = core
	local back = Instance.new("Attachment")
	back.Position = Vector3.new(0, 0, LEN * 0.45)
	back.Parent = core
	-- 1. the electric glow round the head, flickering
	Common.emitter(att, {
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 30,
		Color = Common.seq(el.Core, el.Secondary),
		Size = Common.nseq({ { 0, 3.2 }, { 1, 2.6 } }),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.05, 0.08),
	})
	-- 2. fire tongues stripped off backwards
	Common.emitter(
		back,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 140 * math.max(lod, 0.5),
			EmissionDirection = Enum.NormalId.Back,
			SpreadAngle = Vector2.new(5, 5),
			Speed = NumberRange.new(4, 8),
			Drag = 2,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Squash = Common.nseq({ { 0, 1 }, { 1, 2 } }),
			Rotation = NumberRange.new(-6, 6),
			RotSpeed = NumberRange.new(0),
			Size = Common.nseq({ { 0, 1 }, { 0.5, 0.6 }, { 1, 0.1 } }),
			Transparency = Common.nseq({ { 0, 0.05 }, { 0.6, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.12, 0.18),
			LightEmission = 0.4,
		})
	)
	-- 3. storm-soot tail (the dark neighbour)
	if lod > 0.3 then
		Common.emitter(
			back,
			FR.smoke(el.Dark, {
				Rate = 30,
				Speed = NumberRange.new(0.5, 1.5),
				Acceleration = Vector3.new(0, 3, 0),
				Size = Common.nseq({ { 0, 0.8 }, { 1, 2.6 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.5 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.5, 0.8),
			})
		)
	end
	-- 4. pale electric sparks shed off it
	Common.emitter(
		att,
		FR.streaks(Common.seq(el.Core, el.Secondary, el.Primary), {
			Rate = 40 * lod,
			Speed = NumberRange.new(8, 18),
			SpreadAngle = Vector2.new(180, 180),
			Drag = 4,
			Acceleration = Vector3.new(0, -25, 0),
			Lifetime = NumberRange.new(0.15, 0.3),
		})
	)
	-- 5. a white streak inside a wider amber one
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
	trail(0.4, 0.12, Common.seq(el.Core, el.Secondary), Common.nseq({ { 0, 0 }, { 1, 1 } }))
	trail(1.3, 0.2, Common.seq(el.Secondary, el.Primary), Common.nseq({ { 0, 0.45 }, { 1, 1 } }))
	if lod > 0.3 then
		local light = Common.light(core, el.Light, 8, 1)
		task.spawn(function()
			while core.Parent and light.Parent and light.Enabled do
				light.Brightness = 0.6 + math.random() * 0.7
				task.wait(0.04)
			end
		end)
	end
	core:SetAttribute("Lod", lod)
	return core
end

local GROUND = RaycastParams.new()
GROUND.FilterType = Enum.RaycastFilterType.Exclude

function PlasmaBolt.step(entry, pos: Vector3, dir: Vector3, dt: number)
	local core = entry.core
	placeSpindle(core, pos, dir, LEN, THICK)
	local el = entry.el
	local now = os.clock()
	entry.phase = (entry.phase or 0) + dt * 26
	-- a double helix of arcs coiling round the wake
	if now >= (entry.nextHelix or 0) then
		entry.nextHelix = now + 0.03
		local side = dir:Cross(Vector3.yAxis)
		side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
		local up = side:Cross(dir).Unit
		for s = 0, 1 do
			local a = entry.phase + s * math.pi
			local p1 = pos - dir * 1.2 + (side * math.cos(a) + up * math.sin(a)) * 0.7
			local p2 = pos - dir * 3.6 + (side * math.cos(a - 1.4) + up * math.sin(a - 1.4)) * 1.1
			Common.arc(p1, p2, el.Secondary, 0.06, 0.06, 0.25, 3)
		end
	end
	-- flying low: a thin scorch line on the floor and an arc licking down to it
	if now >= (entry.nextGround or 0) then
		entry.nextGround = now + 0.07
		GROUND.FilterDescendantsInstances = { entry.caster, Common.Folder }
		local hit = workspace:Raycast(pos, Vector3.new(0, -7, 0), GROUND)
		if hit and (core:GetAttribute("Lod") or 1) >= 0.5 then
			if math.random() < 0.6 then
				Common.arc(pos, hit.Position, el.Secondary, 0.05, 0.06, nil, 4)
				Kit.starFlash(hit.Position + hit.Normal * 0.2, el.Secondary, 1.2, 2, { pop = false, streak = false })
			end
			Shock.burn(hit.Position, hit.Normal, 1.4 + math.random() * 0.8, el, { cool = 0.4, life = 1.8 })
		end
	end
end

function PlasmaBolt.stop(entry, _data)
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

-- ===== impact: a tight burst, a collapse, a second pop =====

function PlasmaBolt.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		FR.overlay(data.victim, Common.element(data.spell).Primary)
	end
end

function PlasmaBolt.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(point, mine)
	local spell = Common.Config.Spells.List[data.spell]
	local radius = (spell and spell.Explode and spell.Explode.Radius) or 5

	if data.fizzle then -- spent at the end of its range: the spindle snaps with a crackle
		Kit.starFlash(point, el.Secondary, 2.5, 2, { pop = false })
		Kit.sparks(point, 14, { el = el, speed = { 12, 26 }, gravity = 40, life = { 0.15, 0.35 }, budget = budget })
		for _ = 1, 3 do
			Common.arc(point, point + randomUnit() * 2.5, el.Secondary, 0.05, 0.07, nil, 4)
		end
		return
	end

	local center = point + normal * 0.8
	local _, att = Common.anchor(CFrame.lookAt(center, center + normal), 3)
	-- frame 1: the peak
	Kit.starFlash(center, el.Core, 9, 3)
	Kit.starFlash(center, el.Secondary, 12, 2, { streak = false })
	Mesh.energy("SpikeBurst", { cf = Mesh.up(center, normal), scale = 2.4, time = 0.05, cut = true, dark = false }, el)
	Mesh.energy("PlasmaShell", {
		cf = Mesh.up(center, normal, math.random() * 6),
		scale = 1.4,
		grow = 2.4,
		time = 0.12,
		hold = 0,
		alpha = { 0.05, 1 },
		dark = false,
	}, el)
	Kit.flipBurst(att, "FireBurstHD", 6, {
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 200, 150)),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(80, 80),
		Speed = NumberRange.new(8, 16),
		Drag = 8,
		Size = Common.nseq({ { 0, 4 }, { 0.4, 6 }, { 1, 7 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.4, 0.55),
		LightEmission = 0.55,
		Brightness = 1.5,
		ZOffset = 0.5,
	}, { budget = budget })
	Kit.flipBurst(att, "ElectricSplash", 2, {
		Color = Common.seq(el.Core, el.Secondary),
		Size = NumberSequence.new(radius * 1.6),
		Lifetime = NumberRange.new(0.1, 0.14),
		LightEmission = 1,
		ZOffset = 1,
	}, { budget = budget })
	Kit.floorLight(point, el.Light, 13, 2.2, 0.6, { budget = budget })
	PlasmaBolt.late(entry or {}, data)
	Common.sound("BoltImpact", point)
	Common.sound("OrbImpact", point)
	Common.shake(0.3, 0.2, point, 35)

	-- +35 ms: streak sparks and short forks over the ground
	task.delay(0.035, function()
		Kit.sparks(center, 34, {
			el = el,
			dir = normal,
			spread = 80,
			speed = { 50, 95 },
			life = { 0.15, 0.32 },
			gravity = 50,
			size = 0.2,
			budget = budget,
		})
		local ground = if normal.Y > 0.6 then point else FR.ground(point, 6)
		for i = 1, (if budget.lod >= 0.5 then 6 else 3) do
			local a = (i / 6) * math.pi * 2 + math.random() * 0.5
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local name = "LightningFork" .. ({ "A", "B", "C" })[math.random(1, 3)]
			local len = radius * (0.6 + math.random() * 0.5)
			if Mesh.has(name) then
				Mesh.play(name, {
					cf = Mesh.along(ground + Vector3.yAxis * 0.25 + out * len * 0.5, out, math.random() * 6),
					scale = Vector3.new(0.6, len / 2, 0.6),
					time = 0.12 + math.random() * 0.06,
					hold = 0.2,
					color = el.Secondary,
					alpha = { 0, 1 },
				})
			else
				Common.arc(
					ground + Vector3.yAxis * 0.3,
					ground + Vector3.yAxis * 0.3 + out * len,
					el.Secondary,
					0.08,
					0.1
				)
			end
		end
	end)
	-- +60 ms: a thin ring, molten droplets
	task.delay(0.06, function()
		Mesh.play("RingThin", {
			cf = Mesh.up(point + normal * 0.15, normal),
			scale = Vector3.new(1, 4, 1),
			grow = Vector3.new(radius * 0.9, 0.15, radius * 0.9),
			time = 0.24,
			hold = 0.1,
			color = el.Secondary,
			alpha = { 0, 1 },
		})
		if Mesh.has("EmberChunk") then
			for _ = 1, (if budget.lod >= 1 then 6 elseif budget.lod >= 0.5 then 3 else 1) do
				local out = (normal + Vector3.new(math.random() - 0.5, math.random() * 0.4, math.random() - 0.5) * 1.8).Unit
				Mesh.play("EmberChunk", {
					cf = CFrame.new(point + normal * 0.5) * Mesh.randomTurn(),
					scale = 0.2 + math.random() * 0.25,
					vel = out * (20 + math.random() * 18),
					gravity = 90,
					drag = 0.6,
					spin = randomUnit() * 16,
					time = 0.6 + math.random() * 0.4,
					hold = 0.7,
					color = el.Secondary,
					colorTo = el.Primary:Lerp(el.Dark, 0.65),
					alpha = { 0, 1 },
				})
			end
		end
	end)
	-- +150 ms: the plasma collapses back into a white point...
	task.delay(0.15, function()
		local jobs = {}
		for i = 1, (if budget.lod >= 0.5 then 12 else 6) do
			local p = center + randomUnit() * radius * 0.9
			jobs[i] = { at = CFrame.lookAt(p, center), n = 2 }
		end
		Kit.emitMany({
			Texture = Common.Tex.Square,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Squash = Common.nseq({ { 0, 2.6 }, { 1, 2 } }),
			Rate = 0,
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 1,
			Brightness = 2,
			Size = Common.nseq({ { 0, 0.16 }, { 1, 0.04 } }),
			Speed = NumberRange.new(radius * 6, radius * 8),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(6, 6),
			Lifetime = NumberRange.new(0.11),
		}, jobs, { lanes = 4, budget = budget })
	end)
	-- ...+270 ms: and pops a second time, smaller and white, with arcs snapping out
	task.delay(0.27, function()
		Kit.starFlash(center, el.Core, 5, 2)
		Shock.spark(center, 1.6, 2, el.Secondary)
		for _ = 1, 4 do
			Common.arc(
				center,
				center + randomUnit() * radius * (0.6 + math.random() * 0.4),
				el.Secondary,
				0.07,
				0.08,
				nil,
				5
			)
		end
		Common.sound("ZapStrike", center)
	end)
	-- +300 ms: smoke curling up out of the scorch
	task.delay(0.3, function()
		Kit.flipBurst(
			point + normal * 1.5,
			"SmokeRoll",
			5,
			FR.smoke(el.Dark, {
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(25, 25),
				Speed = NumberRange.new(4, 8),
				Drag = 1.2,
				Acceleration = Vector3.new(0, 4, 0),
				Size = Common.nseq({ { 0, 2 }, { 1, 5.5 } }),
				Transparency = Common.nseq({ { 0, 0.7 }, { 0.25, 0.35 }, { 1, 1 } }),
				Lifetime = NumberRange.new(1, 1.4),
				ZOffset = -1,
			}),
			{ budget = budget }
		)
	end)
	-- the ground: a star scorch with cracks cooling white -> amber -> dark, crackling embers
	if normal.Y > 0.6 then
		Kit.groundMark("gouge", point, normal, 4.5, { el = el, budget = budget, coolTime = 2 })
		Shock.burn(point, normal, 4, el, { cool = 0.8, life = 3 })
	else
		Kit.groundMark("magma", point, Vector3.yAxis, 4, { el = el, budget = budget, reach = 8, coolTime = 2 })
	end
	task.delay(0.2, function()
		local n = budget:take("particles", 18)
		if n > 0 and budget:take("emitters", 1) > 0 then
			local _, a = Common.anchor(CFrame.lookAt(point + Vector3.yAxis * 0.3, point + Vector3.yAxis * 2), 2.4)
			Common.burst(
				a,
				n,
				FR.embers(el, {
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(50, 50),
					Speed = NumberRange.new(3, 8),
					Acceleration = Vector3.new(0, 3, 0),
					Lifetime = NumberRange.new(0.9, 1.5),
				})
			)
		end
	end)
end

-- ===== a struck body =====

function PlasmaBolt.hit(point: Vector3, el, data)
	local budget = Kit.budget.new(point, false)
	for _ = 1, 4 do
		Common.arc(point + randomUnit() * 1.2, point + randomUnit() * 1.6, el.Secondary, 0.05, 0.07, nil, 4)
	end
	Kit.flipBurst(point, "FireBurstHD", 2, {
		Color = Common.seq(el.Secondary, el.Primary),
		Size = Common.nseq({ { 0, 1 }, { 1, 2.2 } }),
		Speed = NumberRange.new(1, 3),
		Acceleration = Vector3.new(0, 6, 0),
		Lifetime = NumberRange.new(0.3, 0.45),
	}, { budget = budget })
	Kit.sparks(point, 8, { el = el, speed = { 16, 30 }, gravity = 30, life = { 0.12, 0.3 }, budget = budget })
	FR.overlay(data and data.victim, el.Primary)
end

return PlasmaBolt
