-- Shadow Grab look (Shadow + Hook, Source "RightHand", Phase E 2026-12-10; look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1, Shadow's palette in Fx/Void.luau). The caster's shadow reaches
-- out for them: a clawed hand of darkness (Blender "ShadowHand") shoots out of the open palm on a long arm of
-- smoke, closes on the target and drags it in. No chain, whip, rope of fire or lightning (the other hooks).
--
-- In plain words, phase by phase:
--   charge   (pose "ShadowGrab": the arm drawn back low, fingers spread) darkness winds round the right forearm and
--            hand: navy smoke spiralling up the arm into the palm, cold streaks sucked in, a void knot in the palm.
--   release  a cold 2-frame star at the palm, a thin cold ring, a burst of smoke thrown forward.
--   flight   the shadow hand, fingers spread and reaching (dark see-through body with a thin cold rim), on an arm of
--            darkness that ripples like a living thing: a navy core, a faint violet sheath and a thin cold thread
--            inside it, smoke shedding off its whole length and drifting, cold specks.
--   grab     a cold 2-frame star, the hand clenches shut (it narrows), a dark puff and cold streaks, the struck body
--            flashes the cold rim colour and dark wisps cling to it while it is dragged in; then the arm pulls back
--            into the palm and the hand breaks apart into smoke.
--
-- Interface: Fx/Bolt.luau's look (muzzle / make / step / stop / impact / late) and ShadowGrab.charge for Fx/Charge.

local Common = require(script.Parent.Common)
local HookRig = require(script.Parent.HookRig)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Void = require(script.Parent.Void)

local ShadowGrab = {}

local COLD = Void.COLD
local N = 9 -- arm segments
local HAND = 1.5 -- hand scale (the mesh is ~2.8 long)

type Arm = { points: { BasePart }, hand: { BasePart }, sizes: { Vector3 }, clench: number }
local arms: { [BasePart]: Arm } = setmetatable({}, { __mode = "k" }) :: any

-- ===== charge: darkness winding round the forearm into the palm =====

function ShadowGrab.charge(data, windUp: number)
	local char: Model = data.caster
	local p0 = Void.palm(char, 0.1, data.spell)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char))
	local knot = Void.knot(p0, 0.15, { lod = lod, violet = 0.5 })
	local arm = char:FindFirstChild("RightLowerArm") :: BasePart?
	local coil: ParticleEmitter? = nil
	local coilAtt: Attachment? = nil
	if arm and arm:IsA("BasePart") then
		coilAtt = Instance.new("Attachment")
		coilAtt.Parent = arm
		coil = Common.emitter(
			coilAtt :: Attachment,
			Void.smoke({ -- smoke wrapping the forearm, drawn down it toward the hand
				Color = Common.seq(Void.DEEP, Void.MID),
				Shape = Enum.ParticleEmitterShape.Cylinder,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
				Size = Common.nseq({ { 0, 0.5 }, { 1, 0.9 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.35 }, { 1, 1 } }),
				Speed = NumberRange.new(0.5, 1),
				RotSpeed = NumberRange.new(-120, 120),
				Acceleration = Vector3.new(0, -2, 0),
				Lifetime = NumberRange.new(0.3, 0.45),
				Rate = 30 * lod,
				LockedToPart = true,
			})
		)
	end
	Kit.starFlash(p0, COLD, 1.2, 2, { pop = false, streak = false })
	local done = false
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		if not char.Parent or t > windUp + 2 then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local r = 0.08 + 0.2 * k
		local p = Void.palm(char, r, data.spell)
		if p then
			knot:set(p, r * 2 * (1 + math.sin(t * 30) * 0.06))
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			done = true
			knot:stop(cancelled)
			if coil then
				coil.Enabled = false
			end
			if coilAtt then
				Common.cleanup(coilAtt, 0.6)
			end
		end,
	}
end

-- ===== release =====

function ShadowGrab.muzzle(origin: Vector3, dir: Vector3, _el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, COLD, 3, 2)
	Mesh.play("RingThin", {
		cf = Mesh.up(origin, dir),
		scale = Vector3.new(0.4, 3, 0.4),
		grow = Vector3.new(2.4, 0.2, 2.4),
		time = 0.14,
		hold = 0,
		color = COLD,
		alpha = { 0, 1 },
	})
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.5)
	Common.burst(
		att,
		Kit.budget.count(4, lod),
		Void.smoke({
			Color = Common.seq(Void.MID, Void.EDGE),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(25, 25),
			Speed = NumberRange.new(8, 14),
			Drag = 5,
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
			Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.4, 0.6),
		})
	)
	Common.sound("HookCast", origin)
end

-- ===== flight =====

local function handLayer(color: Color3, mat: Enum.Material, alpha: number, k: number): (BasePart?, Vector3?)
	local p = Mesh.clone("ShadowHand", { Color = color, Material = mat, Transparency = alpha })
	if not p then
		return nil, nil
	end
	p.Size *= HAND * k
	return p, p.Size
end

function ShadowGrab.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local head =
		Common.part({ Size = Vector3.one * 0.4, CFrame = CFrame.lookAt(origin, origin + dir), Transparency = 1 })
	local att = Instance.new("Attachment")
	att.Parent = head
	-- the hand: a dark see-through body, a darker copy behind, a thin cold rim
	local hand: { BasePart } = {}
	local sizes: { Vector3 } = {}
	for _, spec in ipairs({
		{ Void.DEEP, Enum.Material.SmoothPlastic, 0.15, 1 },
		{ COLD, Enum.Material.Neon, 0.72, 1.05 },
	}) do
		local p, s = handLayer(spec[1], spec[2], spec[3], spec[4])
		if p and s then
			table.insert(hand, p)
			table.insert(sizes, s)
		end
	end
	if #hand == 0 then -- no mesh: a dark knot with a cold rim stands in for the hand
		local knot = Void.knot(origin, 1, { suck = false })
		knot.part.Parent = head
		table.insert(hand, knot.part)
		table.insert(sizes, knot.part.Size)
	end
	-- smoke peeling off the hand and the violet glow round it
	Common.emitter(
		att,
		Void.smoke({
			Color = Common.seq(Void.DEEP, Void.MID),
			Rate = 30,
			Size = Common.nseq({ { 0, 1.2 }, { 1, 2.6 } }),
			Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(180, 180),
			Lifetime = NumberRange.new(0.35, 0.55),
		})
	)
	Common.emitter(att, {
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Color = Common.seq(el.Primary),
		Size = NumberSequence.new(3.4),
		Transparency = Common.nseq({ { 0, 0.65 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
		Rate = 20,
	})
	-- the arm: points kept outside the head so its smoke keeps drifting after it pulls back
	local points: { BasePart } = {}
	local atts: { Attachment } = {}
	for i = 0, N do
		local p = Common.part({ Size = Vector3.one * 0.2, CFrame = CFrame.new(origin), Transparency = 1 })
		local a = Instance.new("Attachment")
		a.Parent = p
		table.insert(points, p)
		table.insert(atts, a)
		if i > 0 then
			Common.emitter(
				a,
				Void.smoke({ -- shedding smoke along its whole length
					Color = Common.seq(Void.MID, Void.EDGE),
					Size = Common.nseq({ { 0, 0.9 }, { 1, 2.2 } }),
					Transparency = Common.nseq({ { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } }),
					Speed = NumberRange.new(0.3, 1),
					SpreadAngle = Vector2.new(180, 180),
					Acceleration = Vector3.new(0, 1.2, 0),
					Lifetime = NumberRange.new(0.5, 0.8),
					Rate = 9 * math.max(lod, 0.5),
				})
			)
			if i % 3 == 0 and lod > 0.3 then
				Common.emitter(a, Void.specks({ Rate = 6 }))
			end
			-- navy core, faint violet sheath, thin cold thread; thicker at the hand like a reaching arm
			for _, w in ipairs({
				{ 0.85, Common.seq(Void.DEEP, Void.MID), 0.15, 0 },
				{ 1.5, Common.seq(el.Primary), 0.78, 1 },
				{ 0.1, Common.seq(COLD), 0.1, 1 },
			}) do
				local b = Instance.new("Beam")
				b.Attachment0 = atts[i]
				b.Attachment1 = a
				b.Width0 = w[1] * (0.55 + (i - 1) / N * 0.45)
				b.Width1 = w[1] * (0.55 + i / N * 0.45)
				b.FaceCamera = true
				b.LightEmission = w[4]
				b.LightInfluence = 0
				b.Segments = 1
				b.Color = w[2]
				b.Transparency = NumberSequence.new(w[3])
				b.Parent = p
			end
		end
	end
	arms[head] = { points = points, hand = hand, sizes = sizes, clench = 0 }
	return head
end

local function draw(entry, pos: Vector3, facing: Vector3, dt: number)
	local head = entry.core
	head.CFrame = CFrame.lookAt(pos, pos + facing)
	local arm = arms[head]
	if not arm then
		return
	end
	entry.phase = (entry.phase or 0) + dt * 9
	local tip = HookRig.tip(entry)
	local amp = math.min((pos - tip).Magnitude * 0.05, 1)
	local pts = HookRig.rope(tip, pos - facing * 1.2, N, amp, 2.2, entry.phase, 0.6)
	for i, p in ipairs(arm.points) do
		p.CFrame = CFrame.new(pts[i])
	end
	-- the hand: fingers forward (the mesh reaches along its -Z), a slow wrist roll; clench narrows it
	local cf = CFrame.lookAt(pos, pos + facing) * CFrame.Angles(0, 0, math.sin(entry.phase * 0.4) * 0.25)
	local c = arm.clench
	for i, part in ipairs(arm.hand) do
		local s = arm.sizes[i]
		part.Size = Vector3.new(s.X * (1 - 0.45 * c), s.Y * (1 + 0.2 * c), s.Z * (1 - 0.2 * c))
		part.CFrame = cf
	end
end

function ShadowGrab.step(entry, pos: Vector3, dir: Vector3, dt: number)
	draw(entry, pos, dir, dt)
end

-- dark wisps clinging to a caught body while it is dragged in
local function cling(victim: Model?, time: number)
	local root = victim and victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local att = Instance.new("Attachment")
	att.Parent = root
	local e = Common.emitter(
		att,
		Void.smoke({
			Rate = 22,
			Color = Common.seq(Void.DEEP, Void.MID),
			Shape = Enum.ParticleEmitterShape.Box,
			Size = Common.nseq({ { 0, 1.2 }, { 1, 2.2 } }),
			Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 1.5),
			Lifetime = NumberRange.new(0.35, 0.5),
		})
	)
	task.delay(time, function()
		e.Enabled = false
	end)
	Common.cleanup(att, time + 0.8)
end

function ShadowGrab.stop(entry, data)
	local last = os.clock()
	local arm = arms[entry.core]
	local caught = data.victim ~= nil
	if caught then
		cling(data.victim, Common.Config.Spells.List[data.spell].Knockback.PushTime)
	end
	HookRig.stop(entry, data, function(pos, facing)
		local now = os.clock()
		if arm then
			-- clenches on a catch; a miss closes on nothing a little slower
			arm.clench = math.min(1, arm.clench + (now - last) * (if caught or entry.victim then 14 else 6))
		end
		draw(entry, pos, facing, now - last)
		last = now
	end, function()
		local a = arms[entry.core]
		arms[entry.core] = nil
		if a then
			for _, p in ipairs(a.points) do
				for _, c in ipairs(p:GetDescendants()) do
					if c:IsA("ParticleEmitter") or c:IsA("Beam") then
						c.Enabled = false
					end
				end
				Common.cleanup(p, 0.9) -- the shed smoke finishes drifting
			end
			for _, h in ipairs(a.hand) do
				Kit.fade(h, 0.18, { thin = "X" })
			end
		end
		-- back in the palm: the hand breaks apart into a puff
		local tip = HookRig.tip(entry)
		local _, att = Common.anchor(CFrame.new(tip), 1.5)
		Common.burst(
			att,
			3,
			Void.smoke({
				Color = Common.seq(Void.MID),
				Size = Common.nseq({ { 0, 0.6 }, { 1, 1.8 } }),
				Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
				Speed = NumberRange.new(1, 3),
				Lifetime = NumberRange.new(0.4, 0.6),
			})
		)
		entry.core:Destroy()
	end)
end

function ShadowGrab.late(entry, data)
	local had = entry and entry.victim
	HookRig.late(entry, data)
	if data.victim and not had then
		Void.overlay(data.victim)
		cling(data.victim, Common.Config.Spells.List[data.spell].Knockback.PushTime)
	end
end

-- ===== the grab =====

function ShadowGrab.impact(data, _el, _entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then -- reached the end of its reach: the hand closes on nothing and frays
		Kit.starFlash(point, COLD, 2.5, 2, { pop = false })
		Void.burst(point, { size = 0.5, budget = budget })
		return
	end
	Void.burst(point, { size = 0.9, normal = normal, victim = data.victim, budget = budget, sound = "HookGrab" })
	if not data.victim and normal.Y > 0.6 then
		Void.stain(point, normal, 3, 2)
	end
	Kit.floorLight(point, Void.VIOLET, 10, 1.1, 0.35, { budget = budget })
end

return ShadowGrab
