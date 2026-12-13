-- Flame Beam look (Fire + Beam, Source "BothHands"; VFX overhaul Phase C, look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1). No wand: dragon breath poured out of both palms held
-- together in front of the chest (CastPose "FlameBeam").
--
-- In plain words, phase by phase:
--   charge   a flame catches in each palm and the two are drawn together into a white-hot knot between the hands:
--            streak sparks sucked in from all round, flame tongues licking up, a soot wisp, a warm light growing
--            (FlameBeam.charge, called by Fx/Charge.luau).
--   release  a star flash between the palms, a fan of thin flame blades and a thin ring snapping forward.
--   stream   for BeamTime: a white-hot core near the hands fading out along it, a turbulent body of real flame
--            (FireBurstHD) rushing along and swelling as it goes, a twisting see-through sheath of flame tongues
--            (Blender "FlameJet"), thin flame blades lashing out along it and thinning away, dark soot curling
--            up off the top (drawn behind) and embers spraying out; one modest flickering light rides the end.
--            Where it hits: fire splashing off the surface, streak sparks, scorched ground with small fires left
--            burning; a body in the stream flashes fire orange.
--   end      the stream breaks off at the hands in a puff of soot; what is already flying burns out on its way.
-- Each computer measures the beam itself (it stops at the first thing in its way, like the server:
-- Forms/Beam.luau). Drawn from BeamCast (Fx/Beam.luau Own).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Flame = require(script.Parent.Flame)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local FlameBeam = {}

local STREAM_SPEED = 75 -- studs/s the flames rush along the beam
local MAX_FIRES = 4 -- small fires left burning where it hits

-- the two palms (R15) or the spell's Source point between them
local function palms(char: Model): (Vector3?, Vector3?)
	local function palm(side: string): Vector3?
		local hand = char:FindFirstChild(side .. "Hand") :: BasePart?
		if not hand or not hand:IsA("BasePart") then
			return nil
		end
		local grip = hand:FindFirstChild(side .. "GripAttachment") :: Attachment?
		local at = if grip then grip.WorldPosition else hand.Position
		return at - hand.CFrame.UpVector * 0.3
	end
	return palm("Right"), palm("Left")
end

-- ===== charge: the two flames drawn together between the palms =====

function FlameBeam.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = Common.castPoint(char, data.spell)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local t0 = os.clock()
	local done = false

	local knot =
		Common.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.1, CFrame = CFrame.new(p0), Color = el.Core })
	local att = Instance.new("Attachment")
	att.Parent = knot
	local hands = {}
	for _ = 1, 2 do
		local h = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(p0) })
		local a = Instance.new("Attachment")
		a.Parent = h
		table.insert(hands, { part = h, att = a })
		Common.emitter(
			a,
			Flame.loop({
				Rate = 26,
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(10, 10),
				Speed = NumberRange.new(0.5, 1.5),
				Size = Common.nseq({ { 0, 0.5 }, { 1, 0.8 } }),
				Transparency = Common.nseq({ { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.16, 0.22),
				Rotation = NumberRange.new(-8, 8),
				RotSpeed = NumberRange.new(0),
			})
		)
	end
	local inner = Common.emitter(
		att,
		Flame.loop({
			LockedToPart = true,
			Color = Flame.HOT,
			Rate = 30,
			Size = NumberSequence.new(0.3),
			Speed = NumberRange.new(0),
			Transparency = Common.nseq({ { 0, 0.05 }, { 0.7, 0.2 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.12, 0.16),
			Rotation = NumberRange.new(-6, 6),
			RotSpeed = NumberRange.new(0),
			LightEmission = 0.6,
			ZOffset = 0.3,
		})
	)
	local pull = Common.emitter(
		att,
		Flame.streaks(el, {
			Rate = 40 * lod,
			Color = Flame.HOT,
			Size = Common.nseq({ { 0, 0.12 }, { 1, 0.03 } }),
			Speed = NumberRange.new(-14, -9),
			Drag = 0,
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Lifetime = NumberRange.new(0.15),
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
			Size = Common.nseq({ { 0, 0.4 }, { 1, 1.4 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.7),
		})
	)
	local light: PointLight? = if lod > 0.3 then Common.light(knot, el.Light, 5, 0.3) else nil
	Kit.starFlash(p0, el.Secondary, 1.6, 2, { pop = false, streak = false })
	Common.sound("BeamCharge", knot)

	local conn
	conn = RunService.RenderStepped:Connect(function()
		if not char.Parent then
			return
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local c = Common.castPoint(char, data.spell)
		if not c then
			return
		end
		local r, l = palms(char)
		-- the palm flames slide in toward the knot as the charge fills
		if r then
			hands[1].part.CFrame = CFrame.new(r:Lerp(c, e * 0.8))
		end
		if l then
			hands[2].part.CFrame = CFrame.new(l:Lerp(c, e * 0.8))
		end
		local flicker = 1 + (math.random() - 0.5) * 0.15
		knot.CFrame = CFrame.new(c)
		knot.Size = Vector3.one * (0.1 + 0.35 * e) * flicker
		inner.Size = NumberSequence.new(0.3 + 0.7 * e)
		pull.Rate = (30 + 80 * k) * lod
		if light then
			light.Range = 5 + 5 * e
			light.Brightness = (0.3 + 0.9 * e) * flicker
		end
	end)

	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		conn:Disconnect()
		local p = knot.Position
		for _, obj in ipairs({ knot, hands[1].part, hands[2].part }) do
			for _, d in ipairs(obj:GetDescendants()) do
				if d:IsA("ParticleEmitter") then
					d.Enabled = false
					if d ~= wisp then
						d:Clear()
					end
				end
			end
			Common.cleanup(obj, 1)
		end
		knot.Transparency = 1
		if light then
			light.Enabled = false
		end
		if cancelled then
			Kit.sparks(p, 12, { el = el, speed = { 6, 14 }, gravity = 50, life = { 0.25, 0.45 }, lod = lod })
			Common.burst(
				att,
				3,
				Flame.smoke(el.Dark, {
					Speed = NumberRange.new(1, 3),
					Acceleration = Vector3.new(0, 4, 0),
					Size = Common.nseq({ { 0, 0.7 }, { 1, 2.4 } }),
					Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.5, 0.7),
				})
			)
			Common.sound("CastFizzle", p)
		end
	end
	return handle
end

-- ===== the beam =====

-- A small fire left burning on the ground for `life` seconds.
local function groundFire(pos: Vector3, normal: Vector3, el, life: number)
	local _, att = Common.anchor(CFrame.lookAt(pos + normal * 0.2, pos + normal * 2), life + 1.4)
	local flames = Common.emitter(
		att,
		Flame.fire({
			Size = Common.nseq({ { 0, 1.2 }, { 0.5, 2.2 }, { 1, 0.6 } }),
			Transparency = Common.nseq({ { 0, 0.15 }, { 0.6, 0.4 }, { 1, 1 } }),
			Rate = 8,
			Speed = NumberRange.new(1.5, 3),
			Acceleration = Vector3.new(0, 5, 0),
			SpreadAngle = Vector2.new(15, 15),
			EmissionDirection = Enum.NormalId.Front,
			Lifetime = NumberRange.new(0.6, 0.85),
		})
	)
	local smoke = Common.emitter(
		att,
		Flame.smoke(el.Dark, {
			Color = Common.seq(el.Dark, Flame.SMOKE_GREY),
			Size = Common.nseq({ { 0, 1.2 }, { 1, 3.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.55 }, { 1, 1 } }),
			Rate = 3,
			Speed = NumberRange.new(2, 4),
			Acceleration = Vector3.new(0, 4, 0),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(10, 10),
			Lifetime = NumberRange.new(1, 1.4),
			ZOffset = -1,
		})
	)
	task.delay(life, function()
		flames.Enabled = false
		smoke.Enabled = false
	end)
end

function FlameBeam.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local dir: Vector3 = data.dir
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local function startPos(): Vector3
		return Common.castPoint(char, data.spell) or root.Position
	end
	local mine = Kit.isMine(char, nil)
	local budget = Kit.budget.new(root.Position, mine)
	local lod = budget.lod

	local startPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(startPos()) })
	local endPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(startPos()) })
	-- the long box the smoke and embers come off (sized to the beam every frame)
	local body = Common.part({ Size = Vector3.new(1.6, 1.6, 2), Transparency = 1, CFrame = CFrame.new(startPos()) })
	local a0 = Instance.new("Attachment")
	a0.Parent = startPart
	local a1 = Instance.new("Attachment")
	a1.Parent = endPart
	local endAtt = Instance.new("Attachment")
	endAtt.Parent = endPart
	local light: PointLight? = nil

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char, Common.Folder }

	local emitters: { ParticleEmitter } = {}
	local beams: { Beam } = {}
	local jets: { MeshPart } = {}
	local stream: ParticleEmitter?, streamCore: ParticleEmitter?
	local firing = false
	local fires = 0
	local lastFireAt: Vector3? = nil
	local wasHit = false
	local nextBlade = 0
	local t0 = os.clock()
	local conn

	local function beam(width: number, color: ColorSequence, alpha: NumberSequence, emission: number): Beam
		local b = Instance.new("Beam")
		b.Attachment0 = a0
		b.Attachment1 = a1
		b.FaceCamera = true
		b.LightEmission = emission
		b.LightInfluence = 0
		b.Segments = 1
		b.Width0 = width * 0.35
		b.Width1 = width
		b.Color = color
		b.Transparency = alpha
		b.Parent = startPart
		table.insert(beams, b)
		return b
	end
	local function add(e: ParticleEmitter)
		table.insert(emitters, e)
		return e
	end

	local function startFiring(s: Vector3)
		firing = true
		-- the release frame: a star between the palms, a fan of flame blades, a ring snapping forward
		Kit.starFlash(s, el.Primary, 6, 2)
		for i = 1, 3 do
			local yaw = (i - 2) * 0.25
			local d = (CFrame.lookAt(s, s + dir) * CFrame.Angles(0, yaw, 0)).LookVector
			Flame.blade(s, d, el, { len = 4, width = 1.4, vel = d * 45, drag = 3, time = 0.2, alpha = 0.15 })
		end
		Mesh.play("RingThin", {
			cf = Mesh.up(s, dir),
			scale = Vector3.new(0.6, 3, 0.6),
			grow = Vector3.new(2.4, 0.2, 2.4),
			time = 0.16,
			hold = 0,
			color = el.Secondary,
			alpha = { 0, 1 },
		})
		-- the white-hot core near the hands (fades out along the beam: further out it is all flame)
		beam(1, Flame.HOT, Common.nseq({ { 0, 0 }, { 0.35, 0.5 }, { 1, 1 } }), 1)
		local flow = beam(3, Flame.COOL, Common.nseq({ { 0, 0.35 }, { 0.6, 0.55 }, { 1, 0.9 } }), 0.8)
		flow.Texture = Common.Tex.Swoosh
		flow.TextureMode = Enum.TextureMode.Wrap
		flow.TextureLength = 6
		flow.TextureSpeed = 4
		-- the stream of real flame rushing along the beam and swelling as it goes
		stream = add(Common.emitter(
			startPart,
			Flame.fire({
				Color = Flame.OWN,
				Size = Common.nseq({ { 0, 1.1 }, { 0.5, 3.4 }, { 1, 5.2 } }),
				Transparency = Common.nseq({ { 0, 0.1 }, { 0.75, 0.3 }, { 1, 1 } }),
				Rate = 90 * math.max(lod, 0.5),
				Speed = NumberRange.new(STREAM_SPEED * 0.9, STREAM_SPEED * 1.1),
				SpreadAngle = Vector2.new(4, 4),
				EmissionDirection = Enum.NormalId.Front,
				Lifetime = NumberRange.new(0.4),
				LightEmission = 0.45,
				ZOffset = 1,
			})
		))
		streamCore = add(Common.emitter(
			startPart,
			Flame.fire({ -- a brighter, tighter white-hot inner flame
				Color = Flame.HOT,
				Brightness = 1.5,
				Size = Common.nseq({ { 0, 0.6 }, { 1, 1.8 } }),
				Transparency = Common.nseq({ { 0, 0.05 }, { 0.5, 0.35 }, { 1, 1 } }),
				Rate = 50 * math.max(lod, 0.5),
				Speed = NumberRange.new(STREAM_SPEED),
				SpreadAngle = Vector2.new(2, 2),
				EmissionDirection = Enum.NormalId.Front,
				Lifetime = NumberRange.new(0.25),
				LightEmission = 0.7,
				ZOffset = 2,
			})
		))
		-- muzzle flare: flames bursting out round the hands
		add(Common.emitter(
			startPart,
			Flame.fire({
				Size = Common.nseq({ { 0, 1 }, { 1, 2.2 } }),
				Transparency = Common.nseq({ { 0, 0.15 }, { 1, 1 } }),
				Rate = 24,
				Speed = NumberRange.new(4, 8),
				SpreadAngle = Vector2.new(50, 50),
				EmissionDirection = Enum.NormalId.Front,
				Lifetime = NumberRange.new(0.2, 0.3),
			})
		))
		-- soot curling up off the top of the stream (behind it), embers spraying out of it
		if lod > 0.3 then
			add(Common.emitter(
				body,
				Flame.smoke(el.Dark, {
					Color = Common.seq(Flame.SMOKE_GREY, el.Dark),
					Size = Common.nseq({ { 0, 1.5 }, { 1, 5 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.5 }, { 1, 1 } }),
					Rate = 20,
					Shape = Enum.ParticleEmitterShape.Box,
					SpreadAngle = Vector2.new(20, 20),
					EmissionDirection = Enum.NormalId.Top,
					Speed = NumberRange.new(1, 3),
					Acceleration = Vector3.new(0, 7, 0),
					Lifetime = NumberRange.new(1, 1.5),
					ZOffset = -1.5,
				})
			))
		end
		add(Common.emitter(
			body,
			Flame.embers(el, {
				Rate = 45 * lod,
				Shape = Enum.ParticleEmitterShape.Box,
				Speed = NumberRange.new(4, 12),
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, 6, 0),
				Drag = 1.5,
				Lifetime = NumberRange.new(0.5, 1.1),
			})
		))
		-- the splash of fire off the surface it hits, streak sparks
		add(Common.emitter(
			endAtt,
			Flame.fire({
				Size = Common.nseq({ { 0, 2 }, { 1, 4.5 } }),
				Transparency = Common.nseq({ { 0, 0.05 }, { 0.6, 0.35 }, { 1, 1 } }),
				Rate = 32 * math.max(lod, 0.5),
				Speed = NumberRange.new(8, 16),
				SpreadAngle = Vector2.new(75, 75),
				EmissionDirection = Enum.NormalId.Front,
				Drag = 3,
				Acceleration = Vector3.new(0, 8, 0),
				Lifetime = NumberRange.new(0.35, 0.55),
			})
		))
		add(Common.emitter(
			endAtt,
			Flame.streaks(el, {
				Rate = 50 * lod,
				Speed = NumberRange.new(20, 40),
				SpreadAngle = Vector2.new(80, 80),
				EmissionDirection = Enum.NormalId.Front,
				Acceleration = Vector3.new(0, -30, 0),
				Lifetime = NumberRange.new(0.2, 0.45),
			})
		))
		-- the twisting sheath of flame tongues (see-through: particles carry the fire, the mesh the shape)
		for i, c in ipairs({ el.Secondary, el.Primary }) do
			local m = Mesh.clone("FlameJet", {
				Color = c,
				Material = Enum.Material.Neon,
				Transparency = if i == 1 then 0.74 else 0.84,
			})
			if m then
				table.insert(jets, m)
			end
		end
		if budget:take("lights", 1) > 0 then
			light = Common.light(endPart, el.Light, 18, 1.6)
		end
		Common.sound("FlameCast", root)
		Common.sound("BeamFire", root)
	end

	conn = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - t0
		local hum = char:FindFirstChildOfClass("Humanoid")
		local stopped = char.Parent == nil
			or not hum
			or hum.Health <= 0
			or char:GetAttribute("Ragdolled")
			or Common.cancelledSince(char, t0) -- hit while charging (W-037)
		local s = startPos()
		if not firing and t >= spell.WindUp and not stopped then
			startFiring(s)
		end
		if firing then
			local hit = workspace:Spherecast(s, spell.Radius * 0.5, dir * spell.Range, params)
			local e = if hit then hit.Position else s + dir * spell.Range
			local n = if hit then hit.Normal else -dir
			local len = math.max((e - s).Magnitude, 0.5)
			startPart.CFrame = CFrame.lookAt(s, e)
			endPart.CFrame = CFrame.lookAt(e, e + n)
			body.Size = Vector3.new(2.2, 1.6, len * 0.85)
			body.CFrame = CFrame.lookAt(s, e) * CFrame.new(0, 0.4, -len * 0.5)
			-- the flames live exactly as long as they need to reach the end
			if stream then
				stream.Lifetime = NumberRange.new(len / STREAM_SPEED)
			end
			if streamCore then
				streamCore.Lifetime = NumberRange.new(math.min(len / STREAM_SPEED, 0.3))
			end
			local roar = 1 + math.sin(t * 31) * 0.08 + math.sin(t * 13) * 0.06
			for i, m in ipairs(jets) do
				local w = (if i == 1 then 2.2 else 3.3) * roar
				m.Size = Vector3.new(w, len, w)
				local spin = if i == 1 then t * 9 else -t * 6 + 1.3
				m.CFrame = Mesh.along(s + (e - s) * 0.5, (e - s).Unit, spin)
			end
			for i, b in ipairs(beams) do
				local w = ({ 1, 3 })[i] * roar
				b.Width0, b.Width1 = w * 0.35, w
			end
			-- thin flame blades lashing out along the stream and thinning away
			nextBlade -= dt
			if nextBlade <= 0 and lod > 0.3 then
				nextBlade = 0.07
				local along = math.random() * math.min(len, 30)
				local side = (CFrame.lookAt(s, e) * CFrame.Angles(0, 0, math.random() * math.pi * 2)).UpVector
				local d = ((e - s).Unit + side * 0.45).Unit
				Flame.blade(s + (e - s).Unit * along, d, el, {
					len = 2.5 + math.random() * 2,
					width = 1.1,
					vel = (e - s).Unit * STREAM_SPEED * 0.5,
					drag = 2,
					time = 0.2,
					alpha = 0.35,
				})
			end
			if light then
				light.Brightness = (if hit then 1.7 else 0.9) * (0.8 + math.random() * 0.4)
			end
			if hit then
				if not wasHit then -- first contact: a star where the fire lands
					Kit.starFlash(e, el.Secondary, 4, 2, { pop = false })
				end
				local bodyHit = Flame.bodyOf(hit.Instance)
				if bodyHit then
					Flame.overlay(bodyHit, el, 0.3)
				end
				-- scorch and leave small fires where the flames land on the ground
				if hit.Normal.Y > 0.55 and fires < MAX_FIRES and (not lastFireAt or (e - lastFireAt).Magnitude > 3) then
					fires += 1
					lastFireAt = e
					local look = Ground.find(e, hit.Normal, 3)
					if look then
						Ground.scorch(look.position, look.normal, 5 + math.random() * 2)
						if fires == 1 then
							Kit.groundMark("magma", look.position, look.normal, 4, { el = el, budget = budget })
						end
						groundFire(look.position, look.normal, el, spell.WindUp + spell.BeamTime - t + 1.2)
					end
				end
			end
			wasHit = hit ~= nil
		end
		if t >= spell.WindUp + spell.BeamTime or stopped then
			conn:Disconnect()
			for _, em in ipairs(emitters) do
				em.Enabled = false
			end
			-- the stream breaks off at the hands; what's already flying burns out on its way (thins, not fades)
			local fadeStart = os.clock()
			local fade
			fade = RunService.RenderStepped:Connect(function()
				local k = math.clamp((os.clock() - fadeStart) / 0.25, 0, 1)
				for _, b in ipairs(beams) do
					b.Width0 *= 1 - k * 0.5
					b.Width1 *= 1 - k * 0.3
				end
				if k >= 1 then
					fade:Disconnect()
					for _, b in ipairs(beams) do
						b:Destroy()
					end
				end
			end)
			for _, m in ipairs(jets) do
				Common.tween(m, 0.3, { Transparency = 1, Size = m.Size * Vector3.new(0.3, 1, 0.3) })
				Common.cleanup(m, 0.4)
			end
			if firing then
				Common.burst(
					startPart,
					Kit.budget.count(4, lod),
					Flame.smoke(el.Dark, { -- a last puff of soot at the hands
						Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
						Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
						Speed = NumberRange.new(1, 3),
						Acceleration = Vector3.new(0, 4, 0),
						Lifetime = NumberRange.new(0.8, 1.1),
					})
				)
			end
			if light then
				Common.tween(light, 0.4, { Brightness = 0 })
			end
			for _, p in ipairs({ startPart, endPart, body }) do
				Common.cleanup(p, 2)
			end
		end
	end)
	Common.shake(0.18, spell.WindUp + spell.BeamTime, root.Position, 25)
end

return FlameBeam
