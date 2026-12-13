-- Shared look pieces for the Prism family of Epics (Epic wave 4, 2026-12-10: Prism Bolt, Slam, Beam, Orb, Wall, Rain,
-- Hook, Dash). Prism's palette and recipe come from the Rare (Fx/Prism.luau): real clear ice (the PrismCrystal mesh
-- with its ice texture, lit from inside), white light caught in it, and the light leaving it as thin, clean beams: a
-- white-hot core, a coloured rim, a soft halo, and hair-thin cold / warm fringes either side (a subtle spectrum, not a
-- rainbow). The fan runs cold to warm: ice cyan, pale teal, white, gold, amber. Never pink or violet (W-027).
-- Every spell still draws its own shapes in its own module (W-038); only the recipe and the shared beats live here.
--
--   PK.fanColor(i, n) -> { rim, overlay }       the i-th of n beams' colour (cold to warm)
--   PK.crystal(cf, length, wide?) -> Crystal?    a clear PrismCrystal (Frost.crystal), its foot at cf; hidden until
--                                                PK.show(c) (no lavender accent: the shell cools white -> ice)
--   PK.ray(from, to, col, opts) -> Ray            a beam of light (core, rim, halo, fringes); ray.set(from, to),
--                                                ray.fade(t); opts.time = auto fade after that many seconds
--   PK.strike(at, normal, col, budget, size)     where a beam ends on a surface: a star, sparks, a small sun mark
--   PK.hit(point, el, data)                       a struck body: its ice-blue flash (once a second), a star, glints
--   PK.charge(data, windUp, o)                    a crystal growing at a point (palm / between the palms / over the
--                                                hands) out of light motes drawn into it, gold glints catching in it
--   PK.groundCharge(data, windUp, o)              light gathering in frost round points on the floor
--   PK.shatter(at, n, size, el, budget)           a crystal bursting into ice chips and lit motes

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Radiance = require(script.Parent.Radiance)
local FR = require(script.Parent.FireReactions)

local PK = {}

PK.WHITE = Color3.new(1, 1, 1)
PK.ICE = Color3.fromRGB(190, 232, 250) -- clear ice
PK.EDGE = Frost.EDGE
PK.COLD = Color3.fromRGB(110, 210, 255) -- the cold fringe
PK.WARM = Color3.fromRGB(255, 196, 96) -- the warm fringe
PK.OVERLAY = Color3.fromRGB(40, 160, 255) -- a struck body's flash: saturated ice blue (never near-white)
-- the fan's colours, cold to warm (rim, saturated overlay): the Rare's
PK.FAN = {
	{ rim = Color3.fromRGB(90, 205, 255), overlay = Color3.fromRGB(40, 160, 255) },
	{ rim = Color3.fromRGB(140, 238, 225), overlay = Color3.fromRGB(40, 200, 185) },
	{ rim = Color3.fromRGB(255, 246, 215), overlay = Color3.fromRGB(255, 200, 80) },
	{ rim = Color3.fromRGB(255, 212, 110), overlay = Color3.fromRGB(255, 180, 40) },
	{ rim = Color3.fromRGB(255, 170, 70), overlay = Color3.fromRGB(255, 140, 30) },
}

local WHITE = PK.WHITE

function PK.fanColor(i: number, n: number)
	local k = if n > 1 then (i - 1) / (n - 1) else 0.5
	return PK.FAN[math.clamp(math.floor(k * (#PK.FAN - 1) + 0.5) + 1, 1, #PK.FAN)]
end

-- a random colour of the fan (for single rays)
function PK.anyColor()
	return PK.FAN[math.random(1, #PK.FAN)]
end

-- ===== the crystal =====

function PK.crystal(cf: CFrame, length: number, wide: number?)
	return Frost.crystal("PrismCrystal", cf, length, wide)
end

-- Show a crystal: the frost pop (70 % -> overshoot -> settle), the shell white -> ice, no lavender.
function PK.show(c, settle: number?)
	if c then
		Frost.grow(c, { lavender = false, settle = settle })
	end
end

-- Show a crystal at once at full size (one that is moved every frame): a white shell for 2 frames cooling to ice,
-- the inner glow from white-hot to its steady level. (Frost.flashIn without its lavender accent.)
function PK.flashIn(c)
	if not c then
		return
	end
	c.part.Transparency = 0
	c.shell.Transparency = 0
	c.shell.Color = WHITE
	c.place(1)
	local frames = 0
	local shellEnd = if c.look then 1 else 0.72
	Kit.every(function(_dt, t)
		if not c.part.Parent then
			return false
		end
		frames += 1
		if frames > 2 then
			local q = math.min((t - 0.04) / 0.18, 1)
			c.shell.Color = WHITE:Lerp(PK.ICE, q)
			c.shell.Transparency = shellEnd * q ^ 0.6
			c.glow(7 + (Frost.EMIT_HOLD - 7) * q, WHITE:Lerp(PK.ICE, q))
		end
		return t < 0.25
	end)
end

-- ===== a beam of light =====

export type Ray = {
	holder: BasePart,
	beams: { Beam },
	set: (from: Vector3, to: Vector3) -> (),
	fade: (time: number) -> (),
	done: boolean,
}

-- opts: width (core, 0.26), halo (3.2), alpha (0.05), fringe (true), time (auto fade after it), flicker (true)
function PK.ray(from: Vector3, to: Vector3, col, opts: any?): Ray
	local o = opts or {}
	local holder = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(from) })
	local function att(): Attachment
		local a = Instance.new("Attachment")
		a.Parent = holder
		return a
	end
	local a0, a1 = att(), att()
	local w = o.width or 0.26
	local beams = Kit.beam(a0, a1, {
		core = WHITE,
		color = col.rim,
		width = w,
		halo = o.halo or 3.2,
		alpha = o.alpha or 0.05,
	})
	-- the fringes: a hair-thin cold line on one side, a warm one on the other (subtle; the spectrum's edge)
	local fringes = {}
	if o.fringe ~= false then
		for _, f in ipairs({ { PK.COLD, 1 }, { PK.WARM, -1 } }) do
			local f0, f1 = att(), att()
			for _, b in
				ipairs(Kit.beam(f0, f1, { core = f[1], color = f[1], width = w * 0.22, soft = "none", alpha = 0.55 }))
			do
				table.insert(beams, b)
			end
			table.insert(fringes, { a0 = f0, a1 = f1, side = f[2] })
		end
	end
	local widths: { [Beam]: number } = {}
	for _, b in ipairs(beams) do
		widths[b] = b.Width0
	end
	local r = { holder = holder, beams = beams, done = false } :: any
	function r.set(p0: Vector3, p1: Vector3)
		a0.WorldPosition = p0
		a1.WorldPosition = p1
		local d = p1 - p0
		local side = if d.Magnitude > 1e-3 then d.Unit:Cross(Vector3.yAxis) else Vector3.xAxis
		side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
		for _, f in ipairs(fringes) do
			local off = side * f.side * w * 0.9 + Vector3.new(0, f.side * w * 0.3, 0)
			f.a0.WorldPosition = p0 + off
			f.a1.WorldPosition = p1 + off
		end
	end
	function r.fade(t: number)
		if r.done then
			return
		end
		r.done = true
		Kit.fade(beams, t)
		Common.cleanup(holder, t + 0.3)
	end
	r.set(from, to)
	if o.flicker ~= false then
		Kit.every(function(_dt, t)
			if r.done or not holder.Parent then
				return false
			end
			local k = 1 + 0.16 * math.sin(t * 41 + w) + 0.08 * math.sin(t * 13)
			for b, w0 in pairs(widths) do
				b.Width0 = w0 * k
				b.Width1 = b.Width0
			end
			return true
		end)
	end
	if o.time then
		task.delay(o.time, function()
			r.fade(o.fadeTime or 0.12)
		end)
	end
	Common.cleanup(holder, (o.time or 6) + 2) -- safety
	return r :: Ray
end

-- Where a beam ends on a surface or a body: a small star in its colour, white sparks, a little sun mark on the floor.
function PK.strike(at: Vector3, normal: Vector3?, col, budget, size: number?)
	local s = size or 1
	local n = normal or Vector3.yAxis
	Kit.starFlash(at, col.rim, 2.4 * s, 2, { pop = false })
	Kit.sparks(at, 8, {
		core = WHITE,
		color = col.rim,
		dir = n,
		spread = 70,
		speed = { 14, 30 },
		gravity = 30,
		size = 0.13,
		budget = budget,
	})
	if n.Y > 0.6 then
		Radiance.sunMark(at, n, 1.8 * s, { Primary = col.rim, Secondary = WHITE, Dark = Color3.fromRGB(30, 50, 80) }, {
			life = 1.2,
		})
	end
end

-- ===== a struck body =====

function PK.hit(point: Vector3, el, data)
	local victim: Model? = data and data.victim
	local mine = Kit.isMine(data and data.caster, victim)
	local budget = Kit.budget.new(point, mine)
	FR.overlay(victim, PK.OVERLAY, 0.4)
	Kit.starFlash(point, WHITE, 2.6, 2, { pop = false })
	Radiance.glints(point, 6, el, { budget = budget, size = 0.7 })
	local _, att = Common.anchor(CFrame.new(point), 1.5)
	Frost.chips(att, budget:take("particles", 8), { SpreadAngle = Vector2.new(180, 180) })
	Frost.streaks(point, 5, { spread = 180, budget = budget, color = PK.COLD })
end

-- ===== a crystal shattering =====

function PK.shatter(at: Vector3, n: number, size: number, el, budget)
	Frost.shatter(at, Vector3.yAxis, Kit.budget.count(n, budget and budget.lod), size, 20)
	Radiance.motes(at, 12, el, { budget = budget, speed = { 2, 5 } })
	Radiance.glints(at, 6, el, { budget = budget })
	Common.sound("ShardImpact", at)
end

-- ===== charges =====

-- A clear crystal growing at a point out of light drawn into it: white motes and thin light streaks pulled in, gold
-- glints catching in it, a faint floor light growing. Low contrast on purpose: the release is the first big bright
-- shape. o: point(char) -> Vector3?, length (crystal size, 1.3), dir(char) -> Vector3? (the way it points, default up,
-- spin), motes (count, 22), formAt (0.3). Returns { stop(cancelled), position() }.
function PK.charge(data, windUp: number, o: any)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = o.point(char)
	if not p0 then
		return nil
	end
	local mine = Kit.isMine(char)
	local budget = Kit.budget.new(p0, mine)
	local holder, att = Common.anchor(CFrame.new(p0), windUp + 2)
	local t0 = os.clock()
	local done = false
	local len = o.length or 1.3
	local crystal = nil
	local last = p0
	local motes = Common.emitter(att, {
		Texture = Common.Tex.Spark4,
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0 }, { 0.3, 0.24 }, { 1, 0.06 } }),
		Speed = NumberRange.new(-10, -7),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.22, 0.26),
		Rate = math.max(budget:take("particles", o.motes or 22) / math.max(windUp, 0.1), 1),
		LockedToPart = true,
	})
	motes.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local pull = Common.emitter(att, { -- thin streaks of light drawn in
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 1.8 } }),
		Color = Common.seq(WHITE, PK.ICE),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.05 }, { 1, 0.09 } }),
		Speed = NumberRange.new(-14, -10),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.14),
		Rate = 30 * budget.lod,
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	att.Parent.Size = Vector3.one * 3
	local light = if o.floor ~= false
		then Kit.floorLight(p0, el.Light, 8, 1, 0.3, { grow = windUp, budget = budget })
		else nil
	Common.sound("ShardCast", holder)
	local formAt = (o.formAt or 0.3) * windUp
	local nextGlint = 0
	Kit.every(function(_dt, t)
		if done or Common.cancelledSince(char, t0) then
			return false
		end
		if not char.Parent then
			return false
		end
		local p = o.point(char) or last
		last = p
		holder.CFrame = CFrame.new(p)
		local up = (o.dir and o.dir(char)) or Vector3.yAxis
		if not crystal and t >= formAt then
			crystal = PK.crystal(Mesh.along(p - up * len * 0.5, up, 0), len, 1)
			if crystal then
				PK.show(crystal, 0.6)
			end
			Kit.starFlash(p, el.Primary, 1.4, 2, { pop = false, streak = false })
		end
		if crystal and crystal.part.Parent then
			local k = math.clamp((t - formAt) / math.max(windUp - formAt, 0.05), 0, 1)
			if t - formAt > 0.33 then
				crystal.place(0.6 + 0.4 * k)
			end
			local size = len * crystal.k
			crystal.setBase(Mesh.along(p - up * size * 0.5, up, t * 2.4))
		end
		if t >= nextGlint and t > windUp * 0.4 then
			nextGlint = t + 0.12
			Kit.starFlash(
				p + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * len * 0.5,
				el.Secondary,
				0.6,
				2,
				{ pop = false, streak = false }
			)
		end
		return true
	end)
	local h = {}
	function h.position(): Vector3
		return last
	end
	function h.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		motes.Enabled = false
		pull.Enabled = false
		if light then
			Kit.popLight(light, cancelled)
		end
		if crystal and crystal.part.Parent then
			if cancelled then
				Kit.removeInOrder(
					{ crystal.part },
					0,
					"ice",
					{ el = el, color = PK.ICE, core = PK.EDGE, budget = budget }
				)
				Common.sound("CastFizzle", last)
			else
				crystal.part:Destroy() -- released: the spell's own release covers the swap
			end
		elseif cancelled then
			Common.sound("CastFizzle", last)
		end
	end
	return h
end

-- Light gathering in frost round points on the floor (Slam, Wall, Dash): white frost marks, glints rising off them
-- faster as the charge fills, thin streaks of light drawn down into them, a cold floor light growing.
-- o: points() -> { Vector3 }, light (Vector3), lightRange. Returns { stop(cancelled) }.
function PK.groundCharge(data, windUp: number, o: any)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local budget = Kit.budget.new(root.Position, Kit.isMine(char, nil))
	local points = o.points()
	local feet = o.light or root.Position - Vector3.new(0, 3, 0)
	local light = Kit.floorLight(feet, el.Light, o.lightRange or 10, 1.4, 0.4, { grow = windUp, budget = budget })
	for _, p in ipairs(points) do
		Kit.groundMark("frost", p, Vector3.yAxis, 2, { el = el, life = windUp + 1, budget = budget })
	end
	Common.sound("ShardCast", feet)
	local t0 = os.clock()
	local done = false
	local nextGlint = 0
	Kit.every(function(_dt, t)
		if done or Common.cancelledSince(char, t0) then
			return false
		end
		local k = math.clamp(t / windUp, 0, 1)
		if os.clock() >= nextGlint then
			nextGlint = os.clock() + 0.14 - k * 0.07
			local p = points[math.random(1, #points)]
			Kit.starFlash(p + Vector3.new(0, 0.4 + math.random() * 0.6, 0), el.Secondary, 0.8 + k, 2, {
				pop = false,
				streak = false,
			})
			Kit.sparks(p + Vector3.new(0, 0.3, 0), 2, {
				core = WHITE,
				color = PK.ICE,
				dir = Vector3.yAxis,
				spread = 15,
				speed = { 6, 12 },
				life = { 0.2, 0.35 },
				size = 0.08,
				budget = budget,
			})
		end
		return k < 1
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			Kit.popLight(light, cancelled)
			if cancelled then
				Common.sound("CastFizzle", feet)
			end
		end,
	}
end

return PK
