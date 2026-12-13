-- Fire Whip look (Fire + Hook, Source "RightHand"; VFX overhaul Phase C, look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1). No wand: a conjured lash of living flame uncoils out of the
-- right palm, cracks onto its target and drags it in. No claw, chain or lightning (Arcane Hook, Shock Whip).
--
-- In plain words, phase by phase:
--   charge   fire coils round the open right hand: a 2-frame spark, a curled lash of flame (Blender
--            "FireLash", see-through) spinning round the palm and tightening, a flame tongue in the palm,
--            streak sparks sucked in, a soot wisp, a small warm light under the hand.
--   release  a star flash at the palm and the curled lash snapping open (white core, orange rim), a thin ring,
--            sparks thrown forward.
--   flight   the whip: a thin white-hot cord inside an orange glow that waves like a real whip, burning along
--            its length (small real flames and embers left hanging in the air behind it), a flaring white-hot
--            tip with a thin flame blade (Blender "FlameBlade") cutting forward and a spray of streak sparks.
--   crack    where it lands: a hard star, the crack itself (a flat curled FireLash snapping open and thinning),
--            a fan of flame, streak sparks, dark soot, a small magma burn on the ground; a caught body flashes
--            fire orange and burns while it is dragged in, then the lash whips back into the palm.

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Flame = require(script.Parent.Flame)
local HookRig = require(script.Parent.HookRig)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local FireWhip = {}

local N = 10 -- rope segments
local ropes: { [BasePart]: { BasePart } } = setmetatable({}, { __mode = "k" }) :: any -- head -> rope points

-- ===== charge: fire coiling round the hand =====

function FireWhip.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = Common.castPoint(char, data.spell)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local t0 = os.clock()
	local done = false
	local holder = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(p0) })
	local att = Instance.new("Attachment")
	att.Parent = holder

	local function follow(): CFrame?
		if done or not char.Parent then
			return nil
		end
		local p = Common.castPoint(char, data.spell)
		return p and CFrame.new(p)
	end
	-- the curled lash of flame spinning round the palm and tightening (two copies: white core, orange rim)
	local lashes = {}
	if Mesh.has("FireLash") then
		for i, c in ipairs({ el.Secondary, el.Core }) do
			table.insert(
				lashes,
				Mesh.play("FireLash", {
					cf = CFrame.new(p0),
					follow = function()
						local cf = follow()
						return cf
							and cf
								* CFrame.Angles(0.5, os.clock() * (if i == 1 then 9 else 11), 0.3)
								* CFrame.Angles(0, 0, 0.25)
					end,
					scale = 0.55 - (i - 1) * 0.12,
					grow = 0.45,
					growEase = "linear",
					time = windUp + 0.3,
					hold = 0.9,
					color = c,
					colorTo = if i == 1 then el.Primary else el.Secondary,
					alpha = { if i == 1 then 0.45 else 0.3, 0.6 },
				})
			)
		end
	end
	local tongue = Common.emitter(
		att,
		Flame.loop({
			LockedToPart = true,
			Rate = 30,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(10, 10),
			Speed = NumberRange.new(0.5, 1),
			Size = Common.nseq({ { 0, 0.5 }, { 1, 0.8 } }),
			Transparency = Common.nseq({ { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.16, 0.22),
			Rotation = NumberRange.new(-8, 8),
			RotSpeed = NumberRange.new(0),
		})
	)
	local pull = Common.emitter(
		att,
		Flame.streaks(el, {
			Rate = 30 * lod,
			Color = Flame.HOT,
			Size = Common.nseq({ { 0, 0.1 }, { 1, 0.03 } }),
			Speed = NumberRange.new(-11, -8),
			Drag = 0,
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Lifetime = NumberRange.new(0.13),
			LockedToPart = true,
		})
	)
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local wisp = Common.emitter(
		att,
		Flame.smoke(el.Dark, {
			Rate = if lod > 0.3 then 10 else 0,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(15, 15),
			Speed = NumberRange.new(2, 3),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 0.3 }, { 1, 1.1 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.45, 0.6),
		})
	)
	local light: PointLight? = if lod > 0.3 then Common.light(holder, el.Light, 5, 0.4) else nil
	Kit.starFlash(p0, el.Secondary, 1.4, 2, { pop = false, streak = false })
	Common.sound("FlameCast", holder)

	local conn
	conn = RunService.RenderStepped:Connect(function()
		local cf = follow()
		if not cf then
			return
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		holder.CFrame = cf
		pull.Rate = (20 + 60 * k) * lod
		if light then
			light.Brightness = (0.4 + 0.6 * k) * (1 + (math.random() - 0.5) * 0.2)
		end
	end)

	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true -- the lashes' follow() now returns nil: they are gone this frame
		conn:Disconnect()
		local p = holder.Position
		tongue.Enabled = false
		tongue:Clear()
		pull.Enabled = false
		pull:Clear()
		wisp.Enabled = false
		for _, l in ipairs(lashes) do
			if l then
				l:Destroy()
			end
		end
		if light then
			light.Enabled = false
		end
		Common.cleanup(holder, 1)
		if cancelled then
			Kit.sparks(p, 10, { el = el, speed = { 6, 14 }, gravity = 50, life = { 0.25, 0.45 }, lod = lod })
			Common.burst(
				att,
				3,
				Flame.smoke(el.Dark, {
					Speed = NumberRange.new(1, 3),
					Acceleration = Vector3.new(0, 4, 0),
					Size = Common.nseq({ { 0, 0.6 }, { 1, 2 } }),
					Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.5, 0.7),
				})
			)
			Common.sound("CastFizzle", p)
		end
	end
	return handle
end

-- ===== release =====

-- the curled lash snapping open (a flat FireLash, white core then orange rim, thinning as it opens)
local function crack(cf: CFrame, el, scale: number, time: number)
	if not Mesh.has("FireLash") then
		return
	end
	Mesh.play("FireLash", {
		cf = cf,
		scale = Vector3.new(scale, scale * 1.4, scale),
		grow = Vector3.new(1.5, 0.3, 1.5),
		time = time,
		hold = 0.2,
		color = el.Secondary,
		colorTo = el.Primary,
		alpha = { 0.1, 1 },
		spin = Vector3.new(0, 5, 0),
	})
	Mesh.play("FireLash", {
		cf = cf * CFrame.Angles(0, 0.3, 0),
		scale = Vector3.new(scale * 0.8, scale, scale * 0.8),
		grow = Vector3.new(1.4, 0.2, 1.4),
		time = time * 0.55,
		hold = 0.1,
		color = el.Core,
		colorTo = el.Secondary,
		alpha = { 0, 1 },
		spin = Vector3.new(0, 6, 0),
	})
end

function FireWhip.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, el.Primary, 3.5, 2)
	crack(Mesh.up(origin, dir, math.random() * 6), el, 0.6, 0.14)
	Mesh.play("RingThin", {
		cf = Mesh.up(origin, dir),
		scale = Vector3.new(0.35, 3, 0.35),
		grow = Vector3.new(2.4, 0.2, 2.4),
		time = 0.14,
		hold = 0,
		color = el.Secondary,
		alpha = { 0, 1 },
	})
	Kit.sparks(origin, 14, { el = el, dir = dir, spread = 25, speed = { 40, 75 }, life = { 0.1, 0.22 }, lod = lod })
	Common.sound("HookCast", origin)
	Common.sound("FlameCast", origin)
end

-- ===== flight =====

function FireWhip.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local head =
		Common.part({ Size = Vector3.one * 0.4, CFrame = CFrame.lookAt(origin, origin + dir), Transparency = 1 })
	local tipAtt = Instance.new("Attachment")
	tipAtt.Parent = head
	-- the flaring white-hot tip
	Common.emitter(
		tipAtt,
		Flame.fire({
			Color = Flame.HOT,
			LockedToPart = true,
			Size = Common.nseq({ { 0, 2.2 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 2),
			Lifetime = NumberRange.new(0.16, 0.24),
			Rate = 45,
			LightEmission = 0.6,
			ZOffset = 0.5,
		})
	)
	Common.emitter(
		tipAtt,
		Flame.streaks(el, {
			Rate = 40 * lod,
			SpreadAngle = Vector2.new(180, 180),
			Speed = NumberRange.new(6, 16),
			Acceleration = Vector3.new(0, -30, 0),
			Lifetime = NumberRange.new(0.15, 0.35),
		})
	)
	if lod > 0.3 then
		Common.light(head, el.Light, 9, 1)
	end
	-- a thin flame blade riding the tip, cutting forward (stays on the head until the crack)
	Flame.blade(origin, dir, el, {
		len = 3.6,
		width = 1.3,
		time = 60 / 140 + 0.2,
		alpha = 0.3,
		follow = function()
			if not head.Parent or head:GetAttribute("Cracked") then
				return nil
			end
			local f = head.CFrame.LookVector
			return Mesh.along(head.Position - f * 0.4, f, os.clock() * 8)
		end,
	})
	-- the rope: points kept outside the head so they keep burning after the head stops
	local atts = {}
	local parts = {}
	for i = 0, N do
		local p = Common.part({ Size = Vector3.one * 0.2, CFrame = CFrame.new(origin), Transparency = 1 })
		local a = Instance.new("Attachment")
		a.Parent = p
		table.insert(atts, a)
		table.insert(parts, p)
		if i > 0 then
			-- burning along its whole length, leaving a long trail of flames hanging in the air behind it
			Common.emitter(
				a,
				Flame.fire({
					Size = Common.nseq({ { 0, 1.3 }, { 0.4, 2 }, { 1, 1.1 } }),
					Transparency = Common.nseq({ { 0, 0.05 }, { 0.6, 0.35 }, { 1, 1 } }),
					Speed = NumberRange.new(0.5, 1.5),
					SpreadAngle = Vector2.new(180, 180),
					Acceleration = Vector3.new(0, 7, 0),
					Lifetime = NumberRange.new(0.45, 0.65),
					Rate = 14 * math.max(lod, 0.5),
				})
			)
			if i % 2 == 1 and lod > 0.3 then
				Common.emitter(
					a,
					Flame.embers(el, {
						Rate = 8,
						Speed = NumberRange.new(1, 3),
						Acceleration = Vector3.new(0, 4, 0),
						Lifetime = NumberRange.new(0.4, 0.7),
					})
				)
			end
			-- a white-hot cord inside a strong orange glow sheath and a soft outer heat haze, tapering to the tip
			-- (thick enough to read from ~25 studs)
			for _, w in ipairs({ { 0.42, Flame.HOT, 0 }, { 1.4, Flame.COOL, 0.15 }, { 2.6, Flame.COOL, 0.7 } }) do
				local b = Instance.new("Beam")
				b.Attachment0 = atts[i]
				b.Attachment1 = a
				b.Width0 = w[1] * (1 - (i - 1) / N * 0.45)
				b.Width1 = w[1] * (1 - i / N * 0.45)
				b.FaceCamera = true
				b.LightEmission = 1
				b.LightInfluence = 0
				b.Segments = 1
				b.Color = w[2]
				b.Transparency = NumberSequence.new(w[3])
				b.Parent = p
			end
		end
	end
	ropes[head] = parts
	return head
end

local function draw(entry, pos: Vector3, facing: Vector3, dt: number)
	local head = entry.core
	local rope = ropes[head]
	head.CFrame = CFrame.lookAt(pos, pos + facing)
	if not rope then
		return
	end
	entry.phase = (entry.phase or 0) + dt * 16
	local tip = HookRig.tip(entry)
	local amp = math.min((pos - tip).Magnitude * 0.07, 1.4)
	local pts = HookRig.rope(tip, pos, N, amp, 1.6, entry.phase, 0.4)
	for i, p in ipairs(rope) do
		p.CFrame = CFrame.new(pts[i])
	end
end

function FireWhip.step(entry, pos: Vector3, dir: Vector3, dt: number)
	draw(entry, pos, dir, dt)
end

-- flames clinging to a caught body while it is dragged in
local function burnBody(victim: Model?, _el, time: number)
	local root = victim and victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local att = Instance.new("Attachment")
	att.Parent = root
	local e = Common.emitter(
		att,
		Flame.fire({
			Rate = 34,
			Shape = Enum.ParticleEmitterShape.Box,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(25, 25),
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 7, 0),
			Size = Common.nseq({ { 0, 1.6 }, { 1, 2.6 } }),
			Transparency = Common.nseq({ { 0, 0.05 }, { 0.6, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.35, 0.55),
		})
	)
	task.delay(time, function()
		e.Enabled = false
	end)
	Common.cleanup(att, time + 0.6)
end

function FireWhip.stop(entry, data)
	local last = os.clock()
	local el = Common.element(data.spell)
	entry.core:SetAttribute("Cracked", true) -- the blade riding the tip is gone at the crack
	if data.victim then
		burnBody(data.victim, el, Common.Config.Spells.List[data.spell].Knockback.PushTime)
	end
	-- while it pulls: the cord flares up, flames lick along it and thin flame blades flick off it
	local rope0 = ropes[entry.core]
	if rope0 then
		for _, p in ipairs(rope0) do
			for _, c in ipairs(p:GetDescendants()) do
				if c:IsA("ParticleEmitter") then
					c.Rate *= 1.6
				end
			end
		end
	end
	local nextLick = 0
	HookRig.stop(entry, data, function(pos, facing)
		local now = os.clock()
		draw(entry, pos, facing, now - last)
		last = now
		local rope = ropes[entry.core]
		if rope and now >= nextLick then
			nextLick = now + 0.07
			local i = math.random(2, #rope)
			local a, b = rope[i - 1].Position, rope[i].Position
			local along = b - a
			if along.Magnitude > 0.05 then
				local side = along.Unit:Cross(Vector3.yAxis)
				local up = (Vector3.yAxis + side * (math.random() - 0.5) * 1.2).Unit
				Flame.blade(a:Lerp(b, math.random()), up, el, { len = 2.4, width = 0.8, time = 0.22, alpha = 0.25 })
			end
		end
	end, function()
		local rope = ropes[entry.core]
		ropes[entry.core] = nil
		if rope then
			for _, p in ipairs(rope) do
				for _, c in ipairs(p:GetDescendants()) do
					if c:IsA("ParticleEmitter") or c:IsA("Beam") then
						c.Enabled = false
					end
				end
				Common.cleanup(p, 0.8) -- the hanging flames finish burning out
			end
		end
		-- back in the palm: a last puff of sparks
		local tip = HookRig.tip(entry)
		Kit.sparks(tip, 8, { el = el, speed = { 8, 18 }, gravity = 40, life = { 0.15, 0.3 } })
		entry.core:Destroy()
	end)
end

-- the server's BoltEnd arrived late: hold on to the victim and flash it
function FireWhip.late(entry, data)
	local had = entry and entry.victim
	HookRig.late(entry, data)
	if data.victim and not had then
		local el = Common.element(data.spell)
		Flame.overlay(data.victim, el, 0.2)
		burnBody(data.victim, el, Common.Config.Spells.List[data.spell].Knockback.PushTime)
	end
end

-- ===== the crack =====

function FireWhip.impact(data, el, _entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then -- reached the end of its reach: the tip snaps in a little crack of sparks
		Kit.starFlash(point, el.Secondary, 4, 2, { pop = false })
		crack(Mesh.up(point, -(data.normal or Vector3.yAxis)), el, 0.8, 0.14)
		Kit.sparks(point, 12, { el = el, speed = { 14, 30 }, gravity = 40, life = { 0.15, 0.35 }, budget = budget })
		return
	end
	local _, att = Common.anchor(CFrame.lookAt(point, point + normal), 2)
	-- frame 1: a hard star and the crack itself snapping open on the surface
	Kit.starFlash(point, el.Primary, 9, 3)
	crack(Mesh.up(point + normal * 0.3, normal, math.random() * 6), el, 1.4, 0.2)
	if Mesh.has("FlameCrown") then -- a white-hot crown of flame bursting off the crack
		Mesh.play("FlameCrown", {
			cf = Mesh.up(point + normal * 0.8, normal, math.random() * 6),
			scale = Vector3.new(0.9, 1.6, 0.9),
			grow = Vector3.new(2.2, 0.4, 2.2),
			time = 0.22,
			hold = 0.1,
			color = el.Core,
			colorTo = el.Primary,
			alpha = { 0.05, 1 },
		})
	end
	for k = 1, 4 do -- a fan of flame blades flung off the crack
		local a = k / 4 * math.pi * 2 + math.random() * 0.6
		local side = normal:Cross(if math.abs(normal.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis).Unit
		local other = normal:Cross(side)
		local d = (normal * 1.4 + side * math.cos(a) + other * math.sin(a)).Unit
		Flame.blade(point, d, el, { len = 3.2, width = 1.1, time = 0.24, alpha = 0.2 })
	end
	if data.victim then
		Flame.overlay(data.victim, el, 0)
	end
	-- +35 ms: a fan of flame, streak sparks; +120 ms: soot
	task.delay(0.035, function()
		Kit.flipBurst(att, "FireBurstHD", 6, {
			Color = Flame.COOL,
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(70, 70),
			Speed = NumberRange.new(6, 12),
			Drag = 5,
			Acceleration = Vector3.new(0, 5, 0),
			Size = Common.nseq({ { 0, 2.4 }, { 1, 4.4 } }),
			Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.4, 0.6),
		}, { budget = budget })
		Kit.sparks(point, 24, {
			el = el,
			dir = normal,
			spread = 70,
			speed = { 30, 70 },
			life = { 0.15, 0.35 },
			gravity = 40,
			budget = budget,
		})
	end)
	task.delay(0.12, function()
		Kit.flipBurst(
			point + normal,
			"SmokeRoll",
			3,
			Flame.smoke(el.Dark, {
				Speed = NumberRange.new(1, 3),
				Acceleration = Vector3.new(0, 4, 0),
				Size = Common.nseq({ { 0, 1.2 }, { 1, 3.5 } }),
				Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.8, 1.1),
				ZOffset = -1,
			}),
			{ budget = budget }
		)
	end)
	if normal.Y > 0.6 and not data.victim then
		Kit.groundMark("magma", point, normal, 3, { el = el, budget = budget, coolTime = 1.4 })
	end
	Kit.floorLight(point, el.Light, 14, 2, 0.4, { budget = budget })
	Common.sound("HookGrab", point)
end

return FireWhip
