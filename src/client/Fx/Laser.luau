-- Laser look (Rare, Lightning + Light: "an instant, long, thin beam; high damage, no effect", Wizard Combo Spells §4
-- row 18). Server: Forms/Laser.luau (SpellFx "SpellStep" fx "Laser", step "fire"). Phase C/E look rules; colours:
-- Config Elements.Laser (deep red body, hot red-orange, white-hot core, near-black red edge and scorch).
--
-- Owner review 2026-12-10: "laser actually needs to look like a laser, red preferably with black outlines, make it
-- look cool. make it slightly look like a light saber effect if anything, not a straight line laser. almost like a
-- plasma." So it is a red PLASMA BLADE fired out of the fingertips: a white-hot core inside a saturated red body,
-- wrapped in a thin black sheath with a soft red glow outside it (red - black - red glow, like a saber's edge), and
-- its surface never sits still: every layer flickers in width, a streaky texture races along it, and two plasma
-- threads (one hot red, one black) coil and boil round it. Still instant (full length on frame one, no travel).
--
-- In plain words, phase by phase:
--   charge   (pose "Laser": side-on stance, the right arm straight out at the target, two fingers pointing, the
--            left hand steadying the right wrist) red light is drawn in to a needle point at the fingertips: thin
--            red streaks converge on it, a white-hot point grows inside a red halo with a dark rim, a thin lens streak
--            widens across it, small red and black arcs snap off it; near the end a hair-thin red sight line
--            flickers ahead of the hand.
--   fire     frame one: the whole blade at once (white core, red body, black sheath, red glow), a red star and a
--            lens streak at the fingertips, a tiny world dim. For ~0.25 s the blade boils: widths flicker, the
--            plasma threads coil and writhe, black and red crackle snaps off it, the fingertips spit sparks and dark
--            heat smoke, and the far end burns in (sparks and a red glow). Then the whole blade thins to nothing in
--            ~0.3 s, leaving a faint red afterimage line.
--   hit      a red 3-frame star, an electric splash, molten red sparks spraying back; on a wall or floor a glowing
--            dot cools to a black scorch with magma cracks and dark smoke. A struck body flashes deep red, and
--            sparks burst out of its back along the beam.
--
-- Interface: Laser.charge(data, windUp) (Fx/Charge.luau OWN), Laser.fire(data) (SpellStep).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)

local Laser = {}

local HOLD = 0.26 -- seconds the blade burns at full strength
local THIN = 0.3 -- seconds it takes to thin away

-- ===== charge: red light drawn to a needle point =====

function Laser.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = Common.castPoint(char, data.spell)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char))
	local holder, att = Common.anchor(CFrame.new(p0), windUp + 1.5)
	holder.Size = Vector3.one * 5
	local core = Common.emitter(att, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		Color = ColorSequence.new(el.Core),
		LightEmission = 1,
		Brightness = 3,
		Size = NumberSequence.new(0.2),
		Transparency = Common.nseq({ { 0, 0.05 }, { 1, 0.5 } }),
		Lifetime = NumberRange.new(0.06, 0.08),
		Rate = 45,
		LockedToPart = true,
		ZOffset = 1.2,
	})
	local halo = Common.emitter(att, {
		Texture = Common.Tex.Glow,
		Color = Common.seq(el.Secondary, el.Primary),
		LightEmission = 1,
		Size = NumberSequence.new(0.6),
		Transparency = Common.nseq({ { 0, 0.45 }, { 1, 0.9 } }),
		Lifetime = NumberRange.new(0.08, 0.12),
		Rate = 24,
		LockedToPart = true,
		ZOffset = 1,
	})
	-- the dark rim round the point (unlit, drawn behind the halo): the black outline
	local rim = Common.emitter(att, {
		Texture = Common.Tex.Glow,
		Color = ColorSequence.new(el.Dark),
		LightEmission = 0,
		LightInfluence = 0,
		Size = NumberSequence.new(0.9),
		Transparency = Common.nseq({ { 0, 0.35 }, { 1, 0.85 } }),
		Lifetime = NumberRange.new(0.08, 0.12),
		Rate = 20,
		LockedToPart = true,
		ZOffset = 0.8,
	})
	local inward = Common.emitter(holder, { -- thin red streaks converging on the point
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 5 }, { 1, 2 } }),
		Color = Common.seq(el.Primary, el.Secondary, el.Core),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.05 }, { 1, 0.09 } }),
		Transparency = Common.nseq({ { 0, 0.7 }, { 0.5, 0 }, { 1, 0 } }),
		Speed = NumberRange.new(-14, -10),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.16, 0.2),
		Rate = 0,
		LockedToPart = true,
	})
	-- the lens streak across the point (a short soft beam, widening)
	local s0 = Instance.new("Attachment")
	local s1 = Instance.new("Attachment")
	s0.Parent, s1.Parent = holder, holder
	local streak = Kit.beam(s0, s1, { el = el, soft = "glow", width = 0.05, alpha = 0.2 })
	-- the sight line (near the end): hair-thin, faint red
	local sight0 = Instance.new("Attachment")
	local sight1 = Instance.new("Attachment")
	sight0.Parent, sight1.Parent = holder, holder
	local sight = Kit.beam(sight0, sight1, {
		color = el.Primary,
		core = el.Secondary,
		width = 0.02,
		halo = 3,
		alpha = 0.6,
		transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) }),
	})
	for _, b in ipairs(sight) do
		b.Enabled = false
	end
	Kit.starFlash(p0, el.Primary, 1.2, 2, { pop = false, streak = false })
	local light = Kit.floorLight(p0, el.Light, 8, 1.2, 0.25, { grow = windUp })
	Common.sound("BeamCharge", holder)
	local t0 = os.clock()
	local done = false
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	Kit.every(function()
		if done or not char.Parent then
			return false
		end
		local p = Common.castPoint(char, data.spell)
		if not p then
			return true
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		holder.CFrame = CFrame.new(p)
		local flick = 1 + (math.random() - 0.5) * 0.25
		core.Size = NumberSequence.new((0.15 + 0.45 * e) * flick)
		halo.Size = NumberSequence.new((0.5 + 1.2 * e) * flick)
		rim.Size = NumberSequence.new((0.8 + 1.7 * e) * flick)
		inward.Rate = (40 + 120 * k) * lod
		local side = if root then root.CFrame.RightVector else Vector3.xAxis
		local len = 0.3 + 2.2 * e
		s0.WorldPosition = p - side * len
		s1.WorldPosition = p + side * len
		for _, b in ipairs(streak) do
			b.Width0 = (0.04 + 0.12 * e) * flick
			b.Width1 = b.Width0
		end
		if k >= 0.6 and root then
			local fwd = root.CFrame.LookVector
			sight0.WorldPosition = p + fwd * 0.4
			sight1.WorldPosition = p + fwd * 40
			for _, b in ipairs(sight) do
				b.Enabled = math.random() < 0.75
			end
		end
		if math.random() < 0.35 then -- plasma snapping off the point: red arcs, every so often a black one
			local d = Shock.randomUnit()
			local dark = math.random() < 0.35
			Shock.fork(
				p,
				p + d * (0.3 + 0.7 * e),
				if dark then 0.08 else 0.06,
				if dark then el.Dark else el.Secondary,
				0,
				0.05
			)
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			for _, em in ipairs({ core, halo, rim, inward }) do
				em.Enabled = false
				em:Clear()
			end
			Kit.fade(streak, 0.06)
			Kit.fade(sight, 0.05)
			Common.cleanup(holder, 0.5)
			if cancelled then
				Kit.popLight(light, true)
				Kit.sparks(
					holder.Position,
					8,
					{ el = el, speed = { 6, 12 }, gravity = 40, life = { 0.2, 0.35 }, lod = lod }
				)
				Common.sound("CastFizzle", holder.Position)
			else
				Kit.popLight(light)
			end
		end,
	}
end

-- ===== the blade's layers =====

-- One straight Beam layer of the blade. lit = false draws it unlit (the black sheath); z orders the layers.
local function layer(
	a0: Attachment,
	a1: Attachment,
	width: number,
	color: Color3,
	alpha: number,
	z: number,
	lit: boolean?
)
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = a0, a1
	b.FaceCamera = true
	b.Segments = 1
	b.Width0, b.Width1 = width, width
	b.Color = ColorSequence.new(color)
	b.Transparency = NumberSequence.new(alpha)
	b.LightEmission = if lit == false then 0 else 1
	b.LightInfluence = 0
	b.ZOffset = z
	if lit ~= false then
		pcall(function()
			(b :: any).Brightness = 2
		end)
	end
	b.Parent = a0.Parent
	return b
end

-- A plasma thread coiling round the blade: a chain of short curved Beams whose nodes sit on the blade's line and
-- whose bulges (the attachments' axes) turn round it and boil every frame. Smooth through every node (the control
-- points either side of a node are on one line). Returns the beams and an update(from, t) function.
local function thread(holder: BasePart, dir: Vector3, len: number, n: number, o)
	local side = dir:Cross(Vector3.yAxis)
	side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
	local up = side:Cross(dir).Unit
	local w = len / n
	local nodes: { Attachment } = {}
	local beams: { Beam } = {}
	for k = 0, n do
		local a = Instance.new("Attachment")
		a.Parent = holder
		nodes[k] = a
	end
	for k = 0, n - 1 do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = nodes[k], nodes[k + 1]
		b.FaceCamera = true
		b.Segments = 8
		b.Width0, b.Width1 = o.width, o.width
		b.Color = ColorSequence.new(o.color)
		b.Transparency = NumberSequence.new(o.alpha)
		b.LightEmission = if o.lit == false then 0 else 1
		b.LightInfluence = 0
		b.ZOffset = o.z
		b.Parent = holder
		beams[k + 1] = b
	end
	local sizes = table.create(n + 1, 0)
	local function update(from: Vector3, t: number)
		for k = 0, n do
			local theta = k * (math.pi + o.twist) + t * o.spin + o.phase
			local nrm = side * math.cos(theta) + up * math.sin(theta)
			-- starts tight at the fingertips, boils (random strength) along the blade
			local amp = o.amp * (if k == 0 then 0.25 else 0.55 + math.random() * 0.9)
			local tan = dir * (w * 0.38) + nrm * amp
			local x = tan.Unit
			local y = dir:Cross(x)
			y = if y.Magnitude > 1e-3 then y.Unit else up
			nodes[k].WorldCFrame = CFrame.fromMatrix(from + dir * (w * k), x, y)
			sizes[k + 1] = tan.Magnitude
		end
		for k = 1, n do
			local b = beams[k]
			b.CurveSize0 = sizes[k]
			b.CurveSize1 = sizes[k + 1]
		end
	end
	return beams, update
end

-- ===== fire: the instant plasma blade =====

function Laser.fire(data)
	local caster: Model = data.caster
	local el = Common.element(data.spell)
	local from: Vector3 = Common.castPoint(caster, data.spell) or data.from
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or (from - point).Unit
	local dir = (point - from)
	if dir.Magnitude < 0.1 then
		return
	end
	dir = dir.Unit
	local mine = Kit.isMine(caster, data.victim)
	local budget = Kit.budget.new(point, mine)
	local lod = budget.lod
	local len = (point - from).Magnitude

	-- the blade, full length on frame one: red glow, black sheath, red body, racing streaks, hot red, white core
	local holder = Common.anchor(CFrame.new(from), HOLD + THIN + 1)
	local a0 = Instance.new("Attachment")
	local a1 = Instance.new("Attachment")
	a0.Parent, a1.Parent = holder, holder
	a0.WorldPosition = from
	a1.WorldPosition = point
	local glowOuter = layer(a0, a1, 3.2, el.Primary, 0.88, 0)
	local glowInner = layer(a0, a1, 2.0, el.Primary, 0.72, 0.005)
	local sheath = layer(a0, a1, 1.05, el.Dark, 0.06, 0.01, false)
	local body = layer(a0, a1, 0.7, el.Primary, 0, 0.02)
	local flow = layer(a0, a1, 0.62, el.Secondary, 0.2, 0.025)
	flow.Color = Common.seq(el.Secondary, el.Primary)
	flow.Texture = Common.Tex.SlashGradient or Common.Tex.Swoosh
	flow.TextureMode = Enum.TextureMode.Wrap
	flow.TextureLength = 5
	flow.TextureSpeed = 9
	local hot = layer(a0, a1, 0.34, el.Secondary, 0, 0.03)
	local core = layer(a0, a1, 0.13, el.Core, 0, 0.04)
	local layers = {
		{ b = glowOuter, w = 3.2, j = 0.1 },
		{ b = glowInner, w = 2.0, j = 0.12 },
		{ b = sheath, w = 1.05, j = 0.14 },
		{ b = body, w = 0.7, j = 0.1 },
		{ b = flow, w = 0.62, j = 0.15 },
		{ b = hot, w = 0.34, j = 0.18 },
		{ b = core, w = 0.13, j = 0.25 },
	}
	-- the plasma threads: one hot red, one black, coiling the other way (fewer, coarser at low detail)
	local n = math.clamp(math.ceil(len / 3), 2, if lod >= 0.5 then 30 else 12)
	local redBeams, redUpdate = thread(holder, dir, len, n, {
		width = 0.09,
		color = el.Secondary,
		alpha = 0.1,
		z = 0.035,
		amp = 0.55,
		twist = 0.7,
		spin = 26,
		phase = 0,
	})
	local blackBeams, blackUpdate = nil, nil
	if lod >= 0.5 then
		blackBeams, blackUpdate = thread(holder, dir, len, n, {
			width = 0.12,
			color = el.Dark,
			alpha = 0.15,
			z = 0.022,
			lit = false,
			amp = 0.7,
			twist = -0.55,
			spin = -19,
			phase = math.pi / 2,
		})
	end

	-- at the fingertips: a red star, a lens streak, spitting sparks, a heat glow and dark heat smoke
	Kit.starFlash(from, el.Primary, 4.5, 2, { core = el.Core })
	local f0 = Instance.new("Attachment")
	local f1 = Instance.new("Attachment")
	f0.Parent, f1.Parent = holder, holder
	local sideV = dir:Cross(Vector3.yAxis)
	sideV = if sideV.Magnitude > 1e-3 then sideV.Unit else Vector3.xAxis
	f0.WorldPosition = from - sideV * 3.5
	f1.WorldPosition = from + sideV * 3.5
	local flare = Kit.beam(f0, f1, { el = el, soft = "glow", width = 0.5, alpha = 0.1 })
	Kit.fade(flare, 0.12)
	local handAtt = Instance.new("Attachment")
	handAtt.Parent = holder
	handAtt.WorldCFrame = CFrame.lookAt(from, from + dir)
	local handEmitters: { ParticleEmitter } = {}
	if budget:take("emitters", 1) >= 1 then
		table.insert(
			handEmitters,
			Common.emitter(handAtt, { -- the heat glow, flickering
				Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
				Color = Common.seq(el.Secondary, el.Primary),
				LightEmission = 1,
				Size = Common.nseq({ { 0, 1.6 }, { 1, 2.4 } }),
				Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.06, 0.1),
				Rate = 40,
				LockedToPart = true,
				ZOffset = 0.5,
			})
		)
	end
	if budget:take("emitters", 1) >= 1 then
		table.insert(
			handEmitters,
			Common.emitter(handAtt, { -- sparks spitting off the fingertips
				Texture = Common.Tex.Square,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Squash = Common.nseq({ { 0, 3 }, { 1, 1.8 } }),
				Color = Common.seq(el.Core, el.Secondary, el.Primary),
				LightEmission = 1,
				Brightness = 2,
				Size = Common.nseq({ { 0, 0.12 }, { 1, 0 } }),
				Speed = NumberRange.new(10, 26),
				Drag = 5,
				Acceleration = Vector3.new(0, -40, 0),
				Lifetime = NumberRange.new(0.12, 0.28),
				SpreadAngle = Vector2.new(60, 60),
				EmissionDirection = Enum.NormalId.Back,
				Rate = budget:take("particles", 70 * lod) / (HOLD + 0.05),
			})
		)
	end
	if lod >= 0.5 and budget:take("emitters", 1) >= 1 then
		table.insert(
			handEmitters,
			Common.emitter(
				handAtt,
				Kit.flip("SmokeRoll", { -- dark heat smoke curling up off the hand
					Color = ColorSequence.new(el.Dark),
					LightEmission = 0,
					LightInfluence = 0.2,
					Size = Common.nseq({ { 0, 0.3 }, { 1, 1.4 } }),
					Speed = NumberRange.new(0.5, 1.5),
					Acceleration = Vector3.new(0, 4, 0),
					Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.55 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.5, 0.8),
					Rate = 18,
				})
			)
		)
	end
	if mine then
		Kit.stage({ from = from, hold = 0.05, dim = 0.08 })
	end
	Common.sound("BeamFire", from)
	Common.sound("ZapStrike", point)
	Kit.floorLight(point, el.Light, 10, 1.4, HOLD + 0.2, { budget = budget })

	-- the far end burns in while the blade lasts: sparks spraying back and a red glow
	local endHolder, endAtt = Common.anchor(CFrame.lookAt(point, point + normal), HOLD + 1.2)
	local endEmitters: { ParticleEmitter } = {}
	if budget:take("emitters", 1) >= 1 then
		table.insert(
			endEmitters,
			Common.emitter(endAtt, {
				Texture = Common.Tex.Square,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Squash = Common.nseq({ { 0, 3 }, { 1, 1.8 } }),
				Color = Common.seq(el.Core, el.Secondary, el.Primary),
				LightEmission = 1,
				Brightness = 2,
				Size = Common.nseq({ { 0, 0.16 }, { 1, 0 } }),
				Speed = NumberRange.new(20, 45),
				Drag = 4,
				Acceleration = Vector3.new(0, -60, 0),
				Lifetime = NumberRange.new(0.15, 0.35),
				SpreadAngle = Vector2.new(65, 65),
				EmissionDirection = Enum.NormalId.Front,
				Rate = budget:take("particles", 60 * lod) / HOLD,
			})
		)
	end
	if budget:take("emitters", 1) >= 1 then
		table.insert(
			endEmitters,
			Common.emitter(endAtt, {
				Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
				Color = Common.seq(el.Core, el.Secondary),
				LightEmission = 1,
				Size = Common.nseq({ { 0, 1.4 }, { 1, 2.2 } }),
				Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.06, 0.1),
				Rate = 40,
				LockedToPart = true,
				ZOffset = 0.5,
			})
		)
	end
	Common.cleanup(endHolder, HOLD + 1.2)

	-- the blade boils for HOLD seconds (follows the hand), then everything thins away
	local t0 = os.clock()
	local nextCrackle = 0
	local crackles = if lod >= 0.5 then 0.035 else 0.08
	Kit.every(function(dt, _t)
		local t = os.clock() - t0
		if not holder.Parent then
			return false
		end
		if t >= HOLD then
			for _, l in ipairs(layers) do -- back to the base widths so the thinning starts from them
				l.b.Width0, l.b.Width1 = l.w, l.w
			end
			local all = { glowOuter, glowInner, sheath, body, flow, hot, core }
			for _, b in ipairs(redBeams) do
				table.insert(all, b)
			end
			for _, b in ipairs(blackBeams or {}) do
				table.insert(all, b)
			end
			Kit.fade(all, THIN)
			Kit.fade(handEmitters, 0.1)
			Kit.fade(endEmitters, 0.05)
			-- a faint red afterimage line that lingers a little longer
			local ghost = Kit.beam(
				a0,
				a1,
				{ color = el.Primary, core = el.Secondary, width = 0.05, halo = 2, alpha = 0.55, soft = "none" }
			)
			Kit.fade(ghost, THIN + 0.25, { delay = 0.05 })
			return false
		end
		local hand = Common.castPoint(caster, data.spell)
		local f = from
		if hand and (hand - from).Magnitude < 3 then
			f = hand
			a0.WorldPosition = f
			handAtt.WorldCFrame = CFrame.lookAt(f, f + dir)
		end
		-- the plasma surface: every layer's width flickers, a little differently at each end
		for _, l in ipairs(layers) do
			l.b.Width0 = l.w * (1 + (math.random() - 0.5) * 2 * l.j)
			l.b.Width1 = l.w * (0.88 + (math.random() - 0.5) * 2 * l.j)
		end
		redUpdate(f, t)
		if blackUpdate then
			blackUpdate(f, t)
		end
		-- red and black crackle snapping off the blade
		nextCrackle -= dt
		if nextCrackle <= 0 then
			nextCrackle = crackles
			local at = f + dir * (len * math.random() ^ 1.3)
			local out = Shock.randomUnit()
			out = (out - dir * out:Dot(dir))
			out = if out.Magnitude > 1e-3 then out.Unit else sideV
			local dark = math.random() < 0.45
			Shock.fork(
				at + out * 0.3,
				at + out * (0.9 + math.random() * 1.1) + dir * (math.random() - 0.5),
				if dark then 0.09 else 0.07,
				if dark then el.Dark else el.Secondary,
				0,
				0.06
			)
		end
		return true
	end)

	-- the hit: a red star, an electric splash, molten sparks spraying back, a molten dot cooling to a scorch
	Kit.starFlash(point, el.Primary, 6, 3, { core = el.Core })
	Kit.flipBurst(point + normal * 0.3, "ElectricSplash", 1, {
		Color = Common.seq(el.Secondary, el.Primary),
		Size = NumberSequence.new(3.5),
		Lifetime = NumberRange.new(0.14),
	}, { budget = budget })
	Kit.sparks(point, 30, {
		el = el,
		dir = if data.victim then dir else normal,
		spread = if data.victim then 35 else 60,
		speed = { 35, 75 },
		life = { 0.15, 0.4 },
		gravity = 70,
		size = 0.16,
		budget = budget,
	})
	if data.victim then
		if data.outcome == "hit" then
			Kit.hitOverlay(data.victim, el.Primary)
			local torso = Shock.torsoOf(data.victim)
			if torso then
				-- sparks burst out of its back along the beam
				Kit.sparks(
					torso.Position + dir * 0.8,
					14,
					{ el = el, dir = dir, spread = 25, speed = { 30, 60 }, budget = budget }
				)
			end
		end
	elseif data.hitWorld then
		Mesh.play("Blob", {
			cf = CFrame.new(point + normal * 0.05),
			scale = Vector3.new(0.35, 0.08, 0.35),
			time = 1.4,
			hold = HOLD + 0.3,
			color = el.Core,
			colorTo = el.Dark,
			alpha = { 0, 1 },
		})
		Kit.groundMark("magma", point, normal, 1.8, { el = el, coolTime = 1.4, budget = budget })
		Kit.flipBurst(point + normal * 0.3, "SmokeRoll", 2, {
			Color = ColorSequence.new(el.Dark),
			LightEmission = 0,
			LightInfluence = 0.3,
			Size = Common.nseq({ { 0, 0.6 }, { 1, 2 } }),
			Speed = NumberRange.new(1, 2),
			Acceleration = Vector3.new(0, 3, 0),
			Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.7, 1),
		}, { budget = budget })
	end
end

return Laser
