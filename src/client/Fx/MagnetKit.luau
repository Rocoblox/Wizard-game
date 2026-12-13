-- The Magnet family's shared look pieces (Epic wave 4, Magnet = Lightning + Earth: "pulls nearby players
-- together"; Docs/VfxReference/EPIC_WAVES_BRIEF.md). The Rare's palette (Config Elements.Magnet: cobalt field,
-- pale current, white core, lodestone-iron dark) and its language (Fx/Magnet.luau), made more physical:
--   * the lodestone: a heavy rock of dark iron (Slate, a faint metal sheen), never a Neon hull over it; the current
--     shows only as thin crackles running over its surface and a small cold light;
--   * iron filings and metal grit streaming over the ground toward whatever pulls, small stones skidding after them;
--   * field lines: thin, soft blue-white arcs that fade out at both ends (never a solid neon loop).
-- Every module of the family (Fx/Magnet<Form>.luau) builds its own shape from these.

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)
local FR = require(script.Parent.FireReactions)

local MK = {}

MK.WHITE = Color3.new(1, 1, 1)
MK.IRON = Color3.fromRGB(46, 46, 52) -- lodestone
MK.GRIT = Color3.fromRGB(84, 84, 92) -- iron filings
MK.DUST = Color3.fromRGB(150, 144, 136) -- ground dust (mid grey: self-lit flipbooks)

local ROCKS = { "Rock1", "Rock2", "Rock3", "Rock4" }

local function randomUnit(): Vector3
	return Shock.randomUnit()
end
MK.randomUnit = randomUnit

local function randomFlat(): Vector3
	local a = math.random() * math.pi * 2
	return Vector3.new(math.cos(a), 0, math.sin(a))
end
MK.randomFlat = randomFlat

-- ===== the lodestone =====

-- A rock of dark lodestone iron. name: a mesh name (default a random Rock); falls back to a ball.
function MK.lodestone(cf: CFrame, size: number, name: string?): BasePart
	local rock: BasePart? = Mesh.clone(name or ROCKS[math.random(1, #ROCKS)], {
		Material = Enum.Material.Slate,
		Color = MK.IRON,
		Reflectance = 0.04,
		CFrame = cf,
	})
	if not rock then
		rock = Common.part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one,
			CFrame = cf,
			Color = MK.IRON,
			Material = Enum.Material.Slate,
		})
	end
	local r = rock :: BasePart
	r.CastShadow = false
	r:SetAttribute("Tpl", r.Size / math.max(r.Size.X, r.Size.Y, r.Size.Z, 0.01))
	MK.place(r, cf, size)
	return r
end

function MK.place(rock: BasePart, cf: CFrame, size: number)
	local tpl = rock:GetAttribute("Tpl") :: Vector3?
	rock.Size = if tpl then tpl * size else Vector3.one * size
	rock.CFrame = cf
end

-- a thin crackle of current running over a stone's surface (a few studs of white-blue, thins out fast)
function MK.crackle(center: Vector3, radius: number, el, width: number?)
	local d = randomUnit()
	local a = center + d * radius
	local b = center + (d + randomUnit() * 0.9).Unit * radius
	Shock.fork(a, b, width or 0.07, MK.WHITE, 0, 0.06)
	Shock.fork(a, b, (width or 0.07) * 2, el.Secondary, 0.6, 0.05)
end

-- ===== field lines =====

-- A soft field arc between two attachments: hair-thin white core, pale current rim, faint halo, fading out at both
-- ends; bent (curve) like a field line. Returns its Beams (Kit.fade them).
function MK.fieldArc(a0: Attachment, a1: Attachment, el, opts: any?): { Beam }
	local o = opts or {}
	local bend = o.bend or 2
	return Kit.beam(a0, a1, {
		color = el.Secondary,
		core = MK.WHITE,
		width = o.width or 0.05,
		halo = o.halo or 6,
		transparency = Common.nseq({
			{ 0, 1 },
			{ 0.18, o.alpha or 0.35 },
			{ 0.82, o.alpha or 0.35 },
			{ 1, 1 },
		}),
		segments = 14,
		curve0 = bend,
		curve1 = -bend * (o.twist or 1),
		parent = o.parent,
	})
end

-- Arcs from a point (a function returning it, or a Vector3) to each body's torso for `time` s, re-bent now and
-- then, crackles flicking along them. Returns stop().
function MK.bodyLines(from: any, bodies: { Model }, el, time: number, budget: any?): () -> ()
	local holder = Common.part({ Size = Vector3.one * 0.2, Transparency = 1 })
	Common.cleanup(holder, time + 1)
	local fromAtt = Instance.new("Attachment")
	fromAtt.Parent = holder
	local function src(): Vector3?
		return if type(from) == "function" then from() else from
	end
	local lines = {}
	for i, v in ipairs(bodies) do
		local torso = Shock.torsoOf(v)
		if torso and (not budget or budget.lod >= 0.5 or i <= 3) then
			local a1 = Instance.new("Attachment")
			a1.Parent = torso
			local beams = MK.fieldArc(fromAtt, a1, el, { bend = (if i % 2 == 0 then 1 else -1) * 2.4, parent = holder })
			table.insert(lines, { a1 = a1, beams = beams, torso = torso, bend = 2.4 })
		end
	end
	local alive = true
	local nextFlick = 0
	Kit.every(function(_dt, t)
		if not alive or t > time or not holder.Parent then
			return false
		end
		local p = src()
		if not p then
			return false
		end
		fromAtt.WorldPosition = p
		if t >= nextFlick then
			nextFlick = t + 0.09
			local l = lines[math.random(1, math.max(#lines, 1))]
			if l and l.torso.Parent then
				local a = p:Lerp(l.torso.Position, 0.2 + math.random() * 0.6)
				Shock.fork(a, a + randomUnit() * 0.9, 0.06, MK.WHITE, 0, 0.05)
				local b = (math.random() - 0.5) * 5
				for _, bm in ipairs(l.beams) do
					bm.CurveSize0 = b
					bm.CurveSize1 = -b * 0.6
				end
			end
		end
		return true
	end)
	local function stop()
		if not alive then
			return
		end
		alive = false
		for _, l in ipairs(lines) do
			Kit.fade(l.beams, 0.12)
			task.delay(0.25, function()
				l.a1:Destroy()
			end)
		end
		Common.cleanup(holder, 0.4)
	end
	task.delay(time, stop)
	return stop
end

-- ===== filings, grit and stones on the ground =====

-- iron filings streaming over the floor inward to `center` across a disc of `radius` (a flat disc emitter, flakes
-- stretched along their flight). Returns the emitter and its part (stop it with .Enabled = false).
function MK.filings(center: Vector3, normal: Vector3, radius: number, time: number, lod: number, rate: number?)
	local disc = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, radius * 2, radius * 2),
		CFrame = Mesh.up(center + normal * 0.25, normal) * CFrame.Angles(0, 0, math.pi / 2),
		Transparency = 1,
	})
	Common.cleanup(disc, time + 1.5)
	local em = Common.emitter(disc, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3.5 }, { 1, 2 } }),
		Color = Common.seq(MK.GRIT:Lerp(Color3.fromRGB(165, 200, 255), 0.35), MK.IRON),
		LightEmission = 0.15,
		LightInfluence = 0.5,
		Size = Common.nseq({ { 0, 0.09 }, { 1, 0.05 } }),
		Shape = Enum.ParticleEmitterShape.Disc,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		Speed = NumberRange.new(radius * 0.8, radius * 1.3),
		Lifetime = NumberRange.new(0.55, 0.8),
		Rate = (rate or 70) * math.max(lod, 0.3),
	})
	task.delay(time, function()
		em.Enabled = false
	end)
	return em, disc
end

-- small stones skidding over the ground from round `center` (out to radius) in toward it
function MK.skid(center: Vector3, normal: Vector3, radius: number, n: number, lod: number, time: number?)
	local count = math.max(1, math.floor(n * lod + 0.5))
	for _ = 1, count do
		local out = randomFlat()
		local d = radius * (0.5 + math.random() * 0.5)
		local from = center + out * d + normal * 0.15
		local life = time or (0.35 + math.random() * 0.2)
		Mesh.play(ROCKS[math.random(1, #ROCKS)], {
			cf = CFrame.new(from) * Mesh.randomTurn(),
			scale = 0.08 + math.random() * 0.1,
			vel = -out * (d * 0.85 / life),
			spin = randomUnit() * 8,
			time = life,
			hold = 0.75,
			color = MK.IRON,
			material = Enum.Material.Slate,
			alpha = { 0, 1 },
		})
	end
end

-- a burst of iron grit and specks off a point (dir: thrown mostly that way)
function MK.grit(at: Vector3, n: number, dir: Vector3?, speed: number?)
	local holder, att = Common.anchor(if dir then CFrame.lookAt(at, at + dir) else CFrame.new(at), 1.4)
	holder.Size = Vector3.one * 0.5
	Common.burst(att, n, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(MK.GRIT, MK.IRON),
		LightEmission = 0.1,
		LightInfluence = 0.6,
		Size = Common.nseq({ { 0, 0.22 }, { 1, 0.08 } }),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = if dir then Vector2.new(45, 45) else Vector2.new(180, 180),
		Speed = NumberRange.new((speed or 14) * 0.5, speed or 14),
		Acceleration = Vector3.new(0, -40, 0),
		Drag = 1,
		Lifetime = NumberRange.new(0.4, 0.7),
	})
end

-- ===== charges =====

-- A lodestone pulling itself together at a point (the palm, between the palms, over the hands): grit and filings
-- streaming in from all round, the stone growing and turning, thin current crackling over it; with `both`, arcs
-- jump palm to palm. opts: size (stone at the end, default 1), both, point(char) -> Vector3?, scale (Shock.palm).
function MK.heldCharge(data, windUp: number, opts: any?)
	local o = opts or {}
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local h = Shock.palm(char, data.spell, windUp, {
		scale = o.scale or 0.6,
		other = if o.both then "Left" else nil,
		glint = false,
		point = o.point,
	})
	if not h then
		return nil
	end
	local function where(): Vector3?
		return if o.point then o.point(char) else Common.castPoint(char, data.spell)
	end
	local p0 = where() or (Common.castPoint(char, data.spell) :: Vector3)
	local lod = Kit.budget.lod(p0, Kit.isMine(char))
	local size = o.size or 1
	local rock = MK.lodestone(CFrame.new(p0), size * 0.2)
	local holder = Common.anchor(CFrame.new(p0), windUp + 1.5)
	holder.Size = Vector3.one * (3 + size * 2)
	local grit = Common.emitter(holder, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(MK.GRIT, MK.IRON),
		LightEmission = 0.05,
		LightInfluence = 0.6,
		Size = Common.nseq({ { 0, 0.16 }, { 1, 0.07 } }),
		Speed = NumberRange.new(-9, -6),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.3, 0.42),
		Rate = 55 * lod,
		LockedToPart = true,
	})
	local filings = Common.emitter(holder, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 2 } }),
		Color = Common.seq(el.Secondary, MK.GRIT),
		LightEmission = 0.25,
		LightInfluence = 0.4,
		Size = Common.nseq({ { 0, 0.07 }, { 1, 0.04 } }),
		Speed = NumberRange.new(-11, -8),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.25, 0.35),
		Rate = 30 * lod,
		LockedToPart = true,
	})
	local t0 = os.clock()
	local done = false
	local nextCrackle = 0
	Kit.every(function()
		if done or not char.Parent then
			return false
		end
		local p = where()
		if not p then
			return true
		end
		local t = os.clock() - t0
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		holder.CFrame = CFrame.new(p)
		local s = size * (0.25 + 0.75 * e)
		MK.place(rock, CFrame.new(p) * CFrame.Angles(t * 1.3, t * 2.1, 0), s)
		if t >= nextCrackle then
			nextCrackle = t + 0.08
			MK.crackle(p, s * 0.5, el)
		end
		return true
	end)
	local inner = h.stop
	function h.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		grit.Enabled = false
		filings.Enabled = false
		Common.cleanup(holder, 0.6)
		local p = rock.Position
		rock:Destroy()
		inner(cancelled)
		if cancelled then -- it falls apart: grit and chips dropping
			Earth.debris(p, Vector3.yAxis, 3, { size = { 0.12, 0.25 }, up = { 3, 6 }, speed = { 2, 5 }, lod = lod })
			MK.grit(p, 12)
		end
	end
	return h
end

-- The ground answering round the caster's feet (or along points): filings racing in over the floor, small stones
-- skidding inward, thin arcs flicking over the ground, a floor light growing. opts: radius (default 5), points()
-- -> { Vector3 } (centres; default the feet), light (Vector3).
function MK.groundCharge(data, windUp: number, opts: any?)
	local o = opts or {}
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el = Common.element(data.spell)
	local feet, up = FR.ground(root.Position, 8)
	local lod = Kit.budget.lod(feet, Kit.isMine(char))
	local radius = o.radius or 5
	local centres = if o.points then o.points() else { feet }
	local made = {}
	for _, c in ipairs(centres) do
		local em, disc = MK.filings(c, up, radius, windUp + 0.1, lod, 45 / math.max(#centres, 1) * 1.6)
		table.insert(made, { em = em, disc = disc })
	end
	local light = Kit.floorLight(o.light or feet, el.Light, radius * 2, 1.2, 0.4, { grow = windUp })
	local done = false
	local nextSkid, nextArc = 0, 0
	local t0 = os.clock()
	Kit.every(function()
		if done or not root.Parent then
			return false
		end
		local t = os.clock() - t0
		if t >= nextSkid then
			nextSkid = t + 0.12
			local c = centres[math.random(1, #centres)]
			MK.skid(c, up, radius, 2, lod)
		end
		if t >= nextArc then
			nextArc = t + 0.1
			local c = centres[math.random(1, #centres)]
			local s = c + randomFlat() * radius * (0.3 + math.random() * 0.6) + up * 0.12
			Shock.fork(s, s + (c - s).Unit * (1 + math.random() * 1.5), 0.06, el.Secondary, 0.2, 0.06, true)
		end
		return t < windUp + 0.3
	end)
	local h = {}
	function h.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		for _, m in ipairs(made) do
			m.em.Enabled = false
			Common.cleanup(m.disc, 1)
		end
		if light then
			Kit.popLight(light, cancelled)
		end
	end
	return h
end

-- ===== clashes and hits =====

-- Two bodies (or a body and stone) crashing together: a star, an electric spark, streak sparks, grit thrown out,
-- a puff of dust and a small jagged shock ring on the ground under it.
function MK.clash(point: Vector3, el, budget: any, mine: boolean?)
	Kit.starFlash(point, el.Core, 4.5, 2)
	Shock.spark(point, 1.8, 2, el.Primary)
	Kit.sparks(point, 22, { el = el, speed = { 30, 60 }, life = { 0.15, 0.3 }, gravity = 50, budget = budget })
	MK.grit(point, budget:take("particles", 18), nil, 18)
	local g, n = FR.ground(point, 6)
	task.delay(0.04, function()
		Shock.ring(g + n * 0.1, n, 0.4, 5, 0.25, { dark = el.Dark, rim = el.Secondary })
		Kit.flipBurst(g + n * 0.4, "DustBurst", 1, {
			Color = ColorSequence.new(MK.DUST),
			Size = Common.nseq({ { 0, 1.2 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
			Speed = NumberRange.new(2, 5),
			Lifetime = NumberRange.new(0.5, 0.7),
		}, { budget = budget })
	end)
	Common.sound("BoltImpact", point)
	Common.sound("ZapStrike", point)
	Common.shake(if mine then 0.35 else 0.12, 0.18, point, 35)
end

-- A struck body: it flashes cobalt (once a second at most), grit bursts off it, current crawls over it briefly.
function MK.hit(point: Vector3, el, data)
	local victim: Model? = data and data.victim
	FR.overlay(victim, el.Primary)
	MK.grit(point, 10, nil, 10)
	if victim then
		local torso = Shock.torsoOf(victim)
		if torso then
			for k = 0, 2 do
				task.delay(k * 0.05, function()
					if torso.Parent then
						local c = torso.Position
						Shock.fork(c + randomUnit() * 1.1, c + randomUnit() * 1.3, 0.06, MK.WHITE, 0, 0.06)
					end
				end)
			end
		end
	end
end

return MK
