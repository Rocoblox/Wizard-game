-- Gale Lasso look (Wind + Bolt "Hook", Source "RightHand"; Phase C rebuild to the reel look). A lasso of twisted
-- air thrown from the open right hand.
--
-- In plain words, phase by phase:
--   charge   (Charge.start -> GaleLasso.charge, the hand swings round at the hip) a loop of twisted air whirls
--            round the palm, wind ribbons circle it, streaks are drawn in; a small white glint at the end.
--   release  a 2-frame star at the palm, a small shock cone and a thin ring snapping off the hand.
--   flight   the rope: pieces of three-strand twisted air (AirRope mesh) laid along a corkscrewing line from the
--            hand to the head, a thin white core line inside two pale strands, streaks peeling off; the head is
--            a spinning loop of air (LassoLoop) with a white razor ring round it and grey crescents whipping off.
--   catch    the loop snaps tight: a 2-frame star, a white ring shrinking hard onto the point, then the air bursts
--            out in a ring of grey crescents with streak sparks and a puff of dust; a caught body flashes storm
--            teal. The rope then hauls them in (HookRig) and unwinds back into the hand.
-- Interface: Bolt.luau's look (muzzle / make / step / stop / impact / late) and Charge.luau's charge().

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local HookRig = require(script.Parent.HookRig)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Wind = require(script.Parent.Wind)

local GaleLasso = {}

local WHITE = Color3.new(1, 1, 1)
local PLAIN = Enum.Material.SmoothPlastic
local N = 12 -- rope points
local PIECES = 6 -- twisted-air pieces along the rope

type Rope = { strands: { { BasePart } }, pieces: { MeshPart }, ring: MeshPart?, loop: MeshPart?, lod: number }
local ropes: { [BasePart]: Rope } = setmetatable({}, { __mode = "k" }) :: any

-- ===== charge: the loop of air whirled round the hand =====

function GaleLasso.charge(data, windUp: number)
	local char: Model = data.caster
	local p0 = Common.castPoint(char, data.spell)
	if not p0 then
		return nil
	end
	local el = Common.element(data.spell)
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local loopName = if Mesh.has("LassoLoop") then "LassoLoop" else "RingThin"
	local loop = Mesh.clone(loopName, { Material = PLAIN, Color = Wind.AIR, Transparency = 0.5 })
	local tplSize = loop and loop.Size
	local vortex = Wind.vortex({ n = if lod >= 1 then 3 else 2, life = windUp + 2 })
	local holder = Common.anchor(CFrame.new(p0), windUp + 2)
	holder.Size = Vector3.one * 2.5
	local pull = Common.emitter(holder, {
		Texture = Common.Tex.Swoosh,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Rate = 30 * lod,
		Color = Common.seq(WHITE, Wind.AIR),
		LightEmission = 0.35,
		LightInfluence = 0.4,
		Size = Common.nseq({ { 0, 1 }, { 1, 0.3 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.45 }, { 1, 0.9 } }),
		Speed = NumberRange.new(-10, -7),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.2),
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	Kit.starFlash(p0, el.Primary, 1.2, 2, { pop = false, streak = false })
	Common.sound("GustCast", holder)
	local t0 = os.clock()
	local glinted, done = false, false
	local conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local p = Common.castPoint(char, data.spell) or p0
		holder.CFrame = CFrame.new(p)
		vortex.update(p, 1.4 - 0.4 * k, 14 + 10 * k, 0.5, 0)
		if loop and tplSize then
			local s = 0.7 + 0.6 * k
			loop.Size = tplSize * s
			loop.CFrame = CFrame.new(p) * CFrame.Angles(0.35, t * 20, 0)
		end
		if not glinted and k >= 0.75 then
			glinted = true
			Kit.starFlash(p, WHITE, 1.6, 2, { pop = false })
		end
	end)
	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		conn:Disconnect()
		pull.Enabled = false
		vortex.stop()
		if loop then
			loop:Destroy()
		end
		if cancelled then
			Wind.crescent(CFrame.new(holder.Position), { size = 2.5, time = 0.25, alpha = 0.5, dark = false })
			Common.sound("CastFizzle", holder.Position)
		end
		Common.cleanup(holder, 0.5)
	end
	return handle
end

-- ===== release =====

function GaleLasso.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	Wind.peak(origin, 2.6, 2, budget)
	Wind.cone(origin + dir * 0.4, dir, { size = 2.5, time = 0.14, alpha = 0.35, speed = 20, white = true })
	Wind.ring(Mesh.up(origin + dir * 0.6, dir, 0), 0.5, 2.2, 0.16, WHITE, 0.2)
	Kit.sparks(origin, 10, {
		color = el.Secondary,
		dir = dir,
		spread = 25,
		speed = { 30, 55 },
		life = { 0.08, 0.16 },
		size = 0.12,
		budget = budget,
	})
	Common.sound("GustCast", origin)
end

-- ===== flight: the rope of twisted air and its loop =====

-- kind: "core" (solid white line), "air" (pale streaming strand, sheds streaks and dust), "haze" (wide faint grey)
local function strand(origin: Vector3, el, color: Color3, width: number, emission: number, kind: string): { BasePart }
	local dc = Wind.dustColor(origin)
	local atts = {}
	local parts = {}
	for i = 0, N do
		local p = Common.part({ Size = Vector3.one * 0.2, CFrame = CFrame.new(origin), Transparency = 1 })
		local a = Instance.new("Attachment")
		a.Parent = p
		table.insert(atts, a)
		table.insert(parts, p)
		if i > 0 then
			local b = Instance.new("Beam") -- rushing air: streak texture scrolling along the strand
			b.Attachment0 = atts[i]
			b.Attachment1 = a
			b.Width0 = width
			b.Width1 = width
			b.FaceCamera = true
			if kind ~= "core" then -- the core is a solid line; the others stream
				b.Texture = if kind == "haze" then Common.Tex.Smoke else Common.Tex.Swoosh
				b.TextureMode = Enum.TextureMode.Stretch
				b.TextureLength = 1
				b.TextureSpeed = if kind == "haze" then 1.2 else 3
			end
			b.LightEmission = emission
			b.LightInfluence = 1 - emission
			b.Segments = 1
			b.Color = ColorSequence.new(color)
			b.Transparency = NumberSequence.new(if kind == "core" then 0.05 elseif kind == "air" then 0.15 else 0.55)
			b.Parent = p
			if kind == "air" and i % 6 == 3 then -- dust carried along the rope
				Common.emitter(
					a,
					Kit.flip("DustBurst", {
						Color = ColorSequence.new(dc),
						LightEmission = 0,
						LightInfluence = 0.3,
						Size = Common.nseq({ { 0, 1 }, { 1, 2.6 } }),
						Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.5 }, { 1, 1 } }),
						Speed = NumberRange.new(1, 3),
						SpreadAngle = Vector2.new(180, 180),
						Lifetime = NumberRange.new(0.4, 0.6),
						Rate = 14,
					})
				)
			end
			if kind == "air" and i % 4 == 0 then
				Common.emitter(a, { -- curved streaks peeling off the rope
					Texture = Common.Tex.Swoosh,
					Color = Common.seq(el.Core, el.Secondary),
					LightEmission = 0.35,
					Orientation = Enum.ParticleOrientation.VelocityParallel,
					Size = Common.nseq({ { 0, 1.6 }, { 1, 2.8 } }),
					Transparency = Common.nseq({ { 0, 0.25 }, { 1, 1 } }),
					Speed = NumberRange.new(4, 8),
					SpreadAngle = Vector2.new(180, 180),
					Lifetime = NumberRange.new(0.18, 0.26),
					Rate = 18,
				})
			end
		end
	end
	return parts
end

function GaleLasso.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local head =
		Common.part({ Size = Vector3.one * 0.4, CFrame = CFrame.lookAt(origin, origin + dir), Transparency = 1 })
	local loopName = if Mesh.has("LassoLoop") then "LassoLoop" else "Swirl"
	local loop = Mesh.clone(loopName, { Material = PLAIN, Color = Wind.AIR, Transparency = 0.2 })
	if loop then -- big enough to read at 25 studs: about 3.5 studs across
		loop.Size *= 3.5 / math.max(loop.Size.X, loop.Size.Z, 0.1)
	end
	local ring = Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = WHITE, Transparency = 0.1 })
	if ring then
		local k = 4 / math.max(ring.Size.X, 0.1)
		ring.Size = Vector3.new(ring.Size.X * k, ring.Size.Y * 3, ring.Size.Z * k)
	end
	local pieces = {}
	if Mesh.has("AirRope") then
		for i = 1, (if lod >= 0.5 then PIECES else 3) do
			pieces[i] = Mesh.clone("AirRope", {
				Material = PLAIN,
				Color = if i % 2 == 0 then WHITE else Wind.AIR,
				Transparency = if i % 2 == 0 then 0.35 else 0.15,
			}) :: MeshPart
		end
	end
	ropes[head] = {
		strands = {
			strand(origin, el, WHITE, 0.3, 1, "core"), -- the white core line
			strand(origin, el, Wind.AIR, 1.3, 0.35, "air"), -- pale strands of air round it
			strand(origin, el, el.Dark:Lerp(Wind.DUST, 0.5), 2.6, 0, "haze"), -- the grey dust haze (dark neighbour)
		},
		pieces = pieces,
		ring = ring,
		loop = loop,
		lod = lod,
	}
	return head
end

local function draw(entry, pos: Vector3, facing: Vector3, dt: number)
	local head = entry.core
	head.CFrame = CFrame.lookAt(pos, pos + facing)
	local rope = ropes[head]
	if not rope then
		return
	end
	entry.phase = (entry.phase or 0) + dt * 12
	local tip = HookRig.tip(entry)
	local amp = math.min((pos - tip).Magnitude * 0.04, 0.6)
	for s, parts in ipairs(rope.strands) do
		local pts = HookRig.rope(tip, pos, N, amp, 3, entry.phase + (s - 1) * math.pi, 1)
		for i, p in ipairs(parts) do
			p.CFrame = CFrame.new(pts[i])
		end
	end
	-- the twisted-air pieces laid end to end along the line, spinning
	local np = #rope.pieces
	if np > 0 then
		local pts = HookRig.rope(tip, pos, np, amp, 3, entry.phase, 1)
		for i, piece in ipairs(rope.pieces) do
			local a, b = pts[i], pts[i + 1]
			local d = b - a
			local len = d.Magnitude
			if len > 0.05 then
				piece.Size = Vector3.new(1.9, len * 1.08, 1.9)
				piece.CFrame = Mesh.along((a + b) / 2, d.Unit, entry.phase * (if i % 2 == 0 then 1.6 else -1.3))
				piece.LocalTransparencyModifier = 0
			else
				piece.LocalTransparencyModifier = 1
			end
		end
	end
	-- the loop at the head: its axis along the flight, spinning, a white razor ring round it
	local loopCf = head.CFrame * CFrame.Angles(-math.pi / 2, 0, 0)
	if rope.loop then
		rope.loop.CFrame = loopCf * CFrame.Angles(0, entry.phase * 2, 0)
	end
	if rope.ring then
		rope.ring.CFrame = loopCf * CFrame.Angles(0.25, -entry.phase * 1.5, 0)
	end
	-- grey crescents whipping off the loop
	entry.whip = (entry.whip or 0) - dt
	if entry.whip <= 0 then
		entry.whip = if rope.lod >= 1 then 0.08 else 0.16
		local cf = loopCf * CFrame.Angles(0, math.random() * math.pi * 2, 0) * CFrame.new(0, 0, -1)
		Wind.crescent(cf, { size = 4, time = 0.22, sweep = 2, drift = -facing * 5, alpha = 0.3, core = true })
	end
end

function GaleLasso.step(entry, pos: Vector3, dir: Vector3, dt: number)
	draw(entry, pos, dir, dt)
end

local function overlay(entry, data)
	local victim = data.victim or entry.victim
	if victim and not entry.overlaid then
		entry.overlaid = true
		Wind.hitBody(victim, -(entry.dir or Vector3.zAxis), nil)
	end
end

function GaleLasso.stop(entry, data)
	local last = os.clock()
	HookRig.stop(entry, data, function(pos, facing)
		local now = os.clock()
		draw(entry, pos, facing, now - last)
		last = now
	end, function()
		local rope = ropes[entry.core]
		ropes[entry.core] = nil
		if rope then
			for _, parts in ipairs(rope.strands) do
				for _, p in ipairs(parts) do
					for _, c in ipairs(p:GetDescendants()) do
						if c:IsA("ParticleEmitter") or c:IsA("Beam") then
							c.Enabled = false
						end
					end
					Common.cleanup(p, 0.3)
				end
			end
			for _, piece in ipairs(rope.pieces) do
				piece:Destroy()
			end
			if rope.ring then
				rope.ring:Destroy()
			end
			if rope.loop then
				-- the loop unwinds into the hand: a last small crescent
				Wind.crescent(rope.loop.CFrame, { size = 2.4, time = 0.22, alpha = 0.5, dark = false })
				rope.loop:Destroy()
			end
		end
		entry.core:Destroy()
	end)
end

function GaleLasso.late(entry, data)
	HookRig.late(entry, data)
	overlay(entry, data)
end

function GaleLasso.impact(data, el, entry)
	if data.fizzle then
		return
	end
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	local axis = if entry and entry.dir then entry.dir else -normal
	-- the loop snaps tight: star, and a white ring shrinking hard onto the point
	Kit.starFlash(point, el.Primary, 4, 2)
	Wind.ring(Mesh.up(point, axis, 0), 2.4, 0.3, 0.1, WHITE, 0)
	if entry then
		overlay(entry, data)
	elseif data.victim then
		Wind.hitBody(data.victim, -axis, budget)
	end
	-- then the air bursts out: a ring of grey crescents, streak sparks, a puff of dust
	task.delay(0.09, function()
		Wind.crescentRing(point, axis, if budget.lod >= 1 then 5 else 3, 1.8, {
			size = 3.4,
			time = 0.32,
			sweep = 1.4,
			alternate = true,
			alpha = 0.35,
			budget = budget,
		})
		Kit.sparks(
			point,
			18,
			{ color = el.Secondary, speed = { 30, 55 }, life = { 0.1, 0.22 }, size = 0.14, budget = budget }
		)
		Wind.dust(point, 3, Wind.dustColor(point), {
			Speed = NumberRange.new(4, 8),
			Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
			Lifetime = NumberRange.new(0.6, 0.9),
		}, { budget = budget })
	end)
	Common.sound("GustCast", point)
end

return GaleLasso
