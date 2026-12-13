-- Shared pieces for the Epic Frostbite family (Epic wave 3, Frost + Shadow + a Form: Fx/FrostbiteBolt, Slam, Beam,
-- Orb, Wall, Rain, Hook, Dash). Palette: Config Elements.Frostbite and the Rare's recipe (Fx/Frostbite.luau): a cold
-- dark mist, deep blue-black (navy, never pure black and NEVER violet or pink), lit a little from inside so it reads
-- on a dark floor, with pale ice-blue edges and white frost glints in it. Look rules for the whole family:
--   * the mist is see-through: never more opaque than FK.OPACITY of what a caller asks (bodies inside stay visible as
--     silhouettes, the caster is never hidden), and no wider than the gameplay zone;
--   * frost is the "it gets worse" read: frost needles crust up on the ground and on bodies, more the longer they
--     stay (the server's bite level);
--   * every spawn and hit gets a 2-frame cold star (pale ice, white core); no lavender streaks (Frost's default
--     accent is replaced by the pale ice blue).
-- Each spell still draws its own shapes (W-038); this only holds what they share.
--
-- FK.mist(el, props) / FK.rim(el, props) / FK.glints(el, props)   emitter presets: dark navy mist (thinned),
--                              pale ice frost mist (thinned), white-to-ice glints
-- FK.star(at, el, size, opts)  the cold star (Kit.starFlash, pale ice with a white core)
-- FK.streaks(at, n, opts)      pale ice streak sparks (Kit.sparks)
-- FK.charge(data, windUp, o)   cold darkness gathering at a point that follows the caster (palm, fists, between the
--                              palms): a small void knot with a pale rim, frost specks and dark breath drawn in, glints
-- FK.burst(point, n, el, budget, o)   a cold dark blast: star, dark mist thrown out (see-through), a pale frost puff,
--                              ice chips, ice streaks, a thin pale ring, frost on the ground
-- FK.needles(at, n, el, o)     frost needles crusting up out of the ground (they pop one by one on :stop())
-- FK.cloud(el, o)              the lingering mist (round / following / a strip / a rolling bank) -> handle
-- FK.bite(data)                SpellStep "bite": every bitten body flashes cold indigo and crusts with frost
--                              needles, more the higher its level (once a second per body)
-- FK.hit(point, el, data, size) a struck body: a puff of cold dark mist and ice streaks off it; it flashes (<= 1/s)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Void = require(script.Parent.Void)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local FK = {}

FK.WHITE = Color3.new(1, 1, 1)
-- the hit overlay: a saturated cold indigo-blue (the Rare's; a pale fill reads as a white ghost)
FK.OVERLAY = Color3.fromRGB(85, 105, 235)
-- the mist's colours: Void's cold navy-greys, a touch of the element's blue in the middle (never violet)
FK.DEEP = Void.DEEP
FK.MID = Void.MID
FK.EDGE = Void.EDGE
-- how opaque the mist may get, as a share of what a caller asks (so a caller's 0.2 becomes 0.6)
FK.OPACITY = 0.5

local WHITE = FK.WHITE
local LIMBS = { "UpperTorso", "LeftUpperArm", "RightUpperArm", "LeftLowerLeg", "RightLowerLeg", "Head", "Torso" }

local lastFlash: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any

-- scale a Transparency sequence so it is never more opaque than `o` (1 stays 1)
function FK.thin(seq: NumberSequence, o: number?): NumberSequence
	local op = o or FK.OPACITY
	local kps = {}
	for _, kp in ipairs(seq.Keypoints) do
		table.insert(kps, NumberSequenceKeypoint.new(kp.Time, 1 - (1 - kp.Value) * op, kp.Envelope))
	end
	return NumberSequence.new(kps)
end

-- ===== emitter presets =====

-- the dark mist: cold navy smoke (SmokeRoll flipbook), a touch of blue, lit a little so it reads on a dark floor
function FK.mist(el, props)
	local p = Void.smoke({
		-- (review: on the dark showcase floor the old near-black mist vanished; lifted to a lit navy, still dark)
		Color = Common.seq(FK.MID:Lerp(el.Primary, 0.3), FK.DEEP:Lerp(el.Primary, 0.2)),
		LightEmission = 0.12,
		LightInfluence = 0.6,
		Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.2 }, { 0.7, 0.35 }, { 1, 1 } }),
	})
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	p.Transparency = FK.thin(p.Transparency)
	return p
end

-- the pale ice rim: frost mist in the element's pale ice blue, glowing a little
function FK.rim(el, props)
	local p = Frost.mist({
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.6,
		Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.4 }, { 1, 1 } }),
	})
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	p.Transparency = FK.thin(p.Transparency, 0.75)
	return p
end

-- frost glints hanging in the dark (4-point white sparkles cooling to pale ice)
function FK.glints(el, props)
	local p = Frost.glitterProps({
		Color = Common.seq(WHITE, el.Secondary),
		-- they twinkle: flaring and dimming a few times over their life
		Size = Common.nseq({
			{ 0, 0 },
			{ 0.12, 0.5 },
			{ 0.24, 0.12 },
			{ 0.4, 0.55 },
			{ 0.55, 0.1 },
			{ 0.72, 0.45 },
			{ 1, 0 },
		}),
		Lifetime = NumberRange.new(0.8, 1.4),
		Acceleration = Vector3.new(0, -0.6, 0),
		LightInfluence = 0,
	})
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	return p
end

function FK.star(at: any, el, size: number, opts: any?)
	local o = table.clone(opts or {})
	o.core = o.core or WHITE
	return Kit.starFlash(at, el.Secondary, size, o.frames or 2, o)
end

function FK.streaks(at: any, n: number, opts: any?)
	local o = table.clone(opts or {})
	o.core = o.core or WHITE
	o.color = o.color or (o.el and o.el.Secondary) or Color3.fromRGB(175, 205, 240)
	o.el = nil
	o.size = o.size or 0.16
	return Kit.sparks(at, n, o)
end

-- ===== the charge =====

-- o: where() -> Vector3? (the point it gathers at, each frame), size (final knot size, 0.8), light (false: none),
-- pull (false: no frost drawn in). Returns { stop(cancelled), at() }.
function FK.charge(data, windUp: number, o: any?)
	o = o or {}
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local where = o.where or function()
		return Common.castPoint(char, data.spell)
	end
	local p0 = where()
	if not p0 then
		return nil
	end
	local size: number = o.size or 0.8
	local budget = Kit.budget.new(p0, Kit.isMine(char))
	local knot = Void.knot(p0, size * 0.35, { lod = budget.lod, rim = 0.7, violet = 0 })
	local holder, att = Common.anchor(CFrame.new(p0), windUp + 1.2)
	local list: { ParticleEmitter } = {}
	if o.pull ~= false then
		local frost = Common.emitter(att, {
			Texture = Common.Tex.Spark4,
			Color = Common.seq(WHITE, el.Secondary),
			LightEmission = 1,
			Size = Common.nseq({ { 0, 0 }, { 0.3, 0.2 * size + 0.05 }, { 1, 0.04 } }),
			Speed = NumberRange.new(-9 * size, -6 * size),
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Lifetime = NumberRange.new(0.25, 0.3),
			Rate = math.max(budget:take("particles", 26) / math.max(windUp, 0.1), 1),
			LockedToPart = true,
		})
		frost.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
		table.insert(list, frost)
	end
	table.insert(
		list,
		Common.emitter(
			att,
			FK.mist(el, { -- dark breath curling off it and sinking (cold air falls)
				Size = Common.nseq({ { 0, 0.4 * size }, { 1, 1.6 * size } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.2 }, { 1, 1 } }),
				Speed = NumberRange.new(0.3, 1),
				Acceleration = Vector3.new(0, -3, 0),
				Lifetime = NumberRange.new(0.5, 0.7),
				Rate = 10,
			})
		)
	)
	local light = if o.light ~= false
		then Kit.floorLight(p0, el.Light, 9, 1.2, 0.35, { budget = budget, grow = windUp })
		else nil
	Common.sound("CastCharge", holder)
	local t0 = os.clock()
	local done = false
	local nextGlint = 0
	local now = p0
	Kit.every(function(_dt, t)
		if done or Common.cancelledSince(char, t0) then
			return false
		end
		local p = where()
		if p then
			now = p
			local k = math.min(t / math.max(windUp, 0.05), 1)
			knot:set(p, size * (0.35 + 0.65 * k))
			holder.CFrame = CFrame.new(p)
			if t >= nextGlint then
				nextGlint = t + 0.12
				local g = p + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 1.3 * size
				Kit.starFlash(g, el.Secondary, 0.5 + 0.4 * size, 2, { pop = false, streak = false })
			end
		end
		return true
	end)
	return {
		at = function()
			return now
		end,
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			for _, e in ipairs(list) do
				e.Enabled = false
			end
			knot:stop(cancelled)
			Kit.popLight(light, cancelled)
		end,
	}
end

-- ===== a cold dark blast =====

-- o: size (1 = a bolt hit; ~1.3 an orb), victim (flashes), ring (false: none), chips (count; 0 = none), mark (false:
-- no frost on the ground), sound (a Config.Sounds name)
function FK.burst(point: Vector3, n: Vector3, el, budget, o: any?)
	o = o or {}
	local s: number = o.size or 1
	local _, att = Common.anchor(CFrame.lookAt(point, point + n), 3)
	FK.star(point, el, 6 * s, { frames = 2 })
	-- the darkness bursting out, see-through, slowing fast
	if budget:take("emitters", 1) > 0 then
		Kit.flipBurst(
			att,
			"SmokeRoll",
			math.max(budget:take("particles", math.floor(7 * s + 0.5)), 2),
			FK.mist(el, {
				Size = Common.nseq({ { 0, 1.6 * s }, { 1, 4.2 * s } }),
				Transparency = Common.nseq({ { 0, 0.1 }, { 0.5, 0.35 }, { 1, 1 } }),
				Speed = NumberRange.new(8 * s, 15 * s),
				Drag = 5,
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, -1, 0),
				RotSpeed = NumberRange.new(-50, 50),
				Lifetime = NumberRange.new(0.7, 1),
			})
		)
	end
	-- the pale frost edge of it
	Frost.puff(att, math.max(math.floor(3 * s), 2), 1.6 * s, budget, {
		Color = Common.seq(el.Core, el.Secondary),
		Transparency = FK.thin(Common.nseq({ { 0, 0.3 }, { 0.6, 0.6 }, { 1, 1 } }), 0.7),
		Speed = NumberRange.new(5 * s, 10 * s),
	})
	task.delay(0.035, function()
		FK.streaks(point, math.floor(16 * s + 0.5), {
			el = el,
			dir = n,
			spread = 80,
			speed = { 25 * s, 55 * s },
			life = { 0.15, 0.32 },
			gravity = 20,
			budget = budget,
		})
	end)
	local chips = o.chips or math.floor(3 * s + 0.5)
	if chips > 0 and budget.lod >= 0.5 then
		Frost.shatter(point + n * 0.3, n, chips, 0.35 * s, 16 * s)
	end
	if o.ring ~= false then
		local g = Kit.findGround(point + n, Vector3.yAxis, 6)
		if g then
			Mesh.play("RingThin", {
				cf = Mesh.up(g.position + g.normal * 0.12, g.normal),
				scale = Vector3.new(0.6 * s, 3, 0.6 * s),
				grow = Vector3.new(5, 0.2, 5),
				time = 0.3,
				hold = 0.05,
				color = el.Secondary,
				alpha = { 0.25, 1 },
				dark = el.Dark,
			})
		end
	end
	if o.mark ~= false then
		Kit.groundMark("frost", point, n, 5 * s, { el = el, coolDark = true, budget = budget })
	end
	Kit.floorLight(point, el.Light, 10 * s, 1.6, 0.35, { budget = budget })
	if o.victim then
		Kit.hitOverlay(o.victim, FK.OVERLAY, 0.35)
		lastFlash[o.victim] = os.clock()
	end
	if o.sound then
		Common.sound(o.sound, point)
	end
end

-- ===== frost needles =====

-- `count` frost needles crusting up out of the ground round `at` (within o.radius, default 3), leaning out; they
-- stand until handle.stop() (then pop one by one), or o.life seconds. o.size: needle length (0.9). o.normal.
function FK.needles(at: Vector3, count: number, el, o: any?)
	o = o or {}
	local n: Vector3 = o.normal or Vector3.yAxis
	local r: number = o.radius or 3
	local list = {}
	for _ = 1, count do
		local a = math.random() * math.pi * 2
		local d = r * math.sqrt(math.random())
		local out = Frost.outDir(n, a)
		local foot = Frost.groundUnder(at + out * d + n * 3, nil, 8)
		local c = Frost.crystal(
			"CrystalShardC",
			Mesh.along(foot - n * 0.15, (n * 1.5 + out * (0.4 + math.random() * 0.5)).Unit, a),
			(o.size or 0.9) * (0.7 + math.random() * 0.6),
			1.2
		)
		if c then
			Frost.grow(c, { lavender = false, hold = 1 })
			table.insert(list, c)
		end
	end
	local h = { list = list, done = false }
	function h.stop(gap: number?)
		if h.done then
			return
		end
		h.done = true
		Frost.popInOrder(list, gap or 0.03, el, nil, 0.08)
		task.delay(3, function()
			for _, c in ipairs(list) do
				if c.part.Parent then
					c.part:Destroy()
				end
			end
		end)
	end
	if o.life then
		task.delay(o.life, h.stop)
	end
	return h
end

-- ===== the lingering mist =====

-- o.duration, o.height (default 8), o.budget / o.mine, and one of:
--   radius + at (a fixed round mist on the ground) or radius + follow() -> Vector3? (a body's root: the mist moves
--   with it, sitting on the ground under it; nil = gone)
--   cf (a frame on the ground, -Z = forward) + width (X) + length (Z) (a strip), optional drift (studs/s along cf's
--   look: a rolling bank)
-- o.needles: frost needles crust up inside it in waves (fixed mists only), o.ring (default on; false = none): a pale
-- rim ring on the ground (round mists), o.hollow (round mists: the dark mist only round the edge, open in the middle), o.wisps (count of
-- pale wisps curling up). Returns { stop(), center() }.
function FK.cloud(el, o)
	local duration: number = o.duration or 3
	local h: number = o.height or 8
	local strip = o.cf ~= nil
	local follow: (() -> Vector3?)? = o.follow
	local r: number = o.radius or 4
	local sx: number = if strip then o.width or 6 else r * 1.7
	local sz: number = if strip then o.length or 6 else r * 1.7
	local base: CFrame = if strip then o.cf else CFrame.new(o.at or Vector3.zero)
	local drift: number = o.drift or 0
	local t0 = os.clock()

	local function ground(p: Vector3): Vector3
		local g = Kit.findGround(p + Vector3.new(0, 1, 0), Vector3.yAxis, 8)
		return if g then g.position else p - Vector3.new(0, 3, 0)
	end
	local function frame(): CFrame?
		if follow then
			local p = follow()
			return if p then CFrame.new(ground(p)) else nil
		end
		if drift ~= 0 then
			return base + base.LookVector * drift * (os.clock() - t0)
		end
		return base
	end
	local f0 = frame() or base
	local budget = o.budget or Kit.budget.new(f0.Position, o.mine)
	local lod = math.max(budget.lod, 0.4)
	local area = sx * sz
	local puff = math.clamp(math.sqrt(area) * 0.45, 2.5, 6)

	local vol = Common.part({
		Size = Vector3.new(sx * 0.9, math.max(h * 0.3, 1.5), sz * 0.9),
		CFrame = f0 * CFrame.new(0, h * 0.15, 0),
		Transparency = 1,
	})
	Common.cleanup(vol, duration + 4)
	local list: { ParticleEmitter } = {}
	-- the pale ice rim's part: low along its edge (round: a ring; strip: along the box's sides)
	local rimPart = Common.part({
		Shape = if strip then Enum.PartType.Block else Enum.PartType.Cylinder,
		Size = if strip then Vector3.new(sx, 0.4, sz) else Vector3.new(0.4, r * 2, r * 2),
		CFrame = if strip
			then f0 * CFrame.new(0, 0.4, 0)
			else f0 * CFrame.new(0, 0.4, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Transparency = 1,
	})
	Common.cleanup(rimPart, duration + 4)
	-- the low dark mist rolling in place (o.hollow: only round its edge, open in the middle, e.g. round the caster)
	local hollow = o.hollow and not strip
	local dark = Common.emitter(
		if hollow then rimPart else vol,
		FK.mist(el, {
			Shape = if hollow then Enum.ParticleEmitterShape.Cylinder else Enum.ParticleEmitterShape.Box,
			ShapeStyle = if hollow
				then Enum.ParticleEmitterShapeStyle.Surface
				else Enum.ParticleEmitterShapeStyle.Volume,
			Rate = math.clamp(area * 0.06, 4, 16) * lod,
			Size = if hollow
				then Common.nseq({ { 0, puff * 0.45 }, { 0.5, puff * 0.65 }, { 1, puff * 0.8 } })
				else Common.nseq({ { 0, puff * 0.7 }, { 0.5, puff }, { 1, puff * 1.25 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.25 }, { 0.75, 0.35 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 1.2),
			Acceleration = Vector3.new(0, -0.3, 0),
			RotSpeed = NumberRange.new(-20, 20),
			Lifetime = NumberRange.new(1.3, 1.9),
		})
	)
	table.insert(list, dark)
	-- the lighter tops: pale cold-lit puffs riding on top of the dark mist, so it separates from the floor
	local tops = Common.part({
		Size = Vector3.new(sx * 0.85, 0.6, sz * 0.85),
		CFrame = f0 * CFrame.new(0, h * 0.3, 0),
		Transparency = 1,
	})
	Common.cleanup(tops, duration + 4)
	table.insert(
		list,
		Common.emitter(
			if hollow then rimPart else tops,
			FK.rim(el, {
				Shape = if hollow then Enum.ParticleEmitterShape.Cylinder else Enum.ParticleEmitterShape.Box,
				ShapeStyle = if hollow
					then Enum.ParticleEmitterShapeStyle.Surface
					else Enum.ParticleEmitterShapeStyle.Volume,
				Color = Common.seq(el.Secondary, el.Primary:Lerp(el.Secondary, 0.4)),
				Rate = math.clamp(area * 0.04, 3, 10) * lod,
				Size = Common.nseq({ { 0, puff * 0.5 }, { 0.5, puff * 0.75 }, { 1, puff * 0.9 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.55 }, { 0.7, 0.65 }, { 1, 1 } }),
				Speed = NumberRange.new(0.2, 0.7),
				Acceleration = Vector3.new(0, 0.3, 0),
				RotSpeed = NumberRange.new(-15, 15),
				Lifetime = NumberRange.new(1.2, 1.7),
				ZOffset = 0.4,
			})
		)
	)
	-- the lit edge: a soft pale ice-blue glow band all round the zone's edge (it says where the mist ends). Round: the
	-- cylinder's side; strip: four thin boxes along its sides (a flat box's surface would fill the whole strip)
	local edges: { { part: BasePart, off: CFrame } } = {}
	if strip then
		for _, e in ipairs({
			{ CFrame.new(sx / 2, 0.4, 0), Vector3.new(0.3, 0.3, sz) },
			{ CFrame.new(-sx / 2, 0.4, 0), Vector3.new(0.3, 0.3, sz) },
			{ CFrame.new(0, 0.4, sz / 2), Vector3.new(sx, 0.3, 0.3) },
			{ CFrame.new(0, 0.4, -sz / 2), Vector3.new(sx, 0.3, 0.3) },
		}) do
			local ep = Common.part({ Size = e[2], CFrame = f0 * e[1], Transparency = 1 })
			Common.cleanup(ep, duration + 4)
			table.insert(edges, { part = ep, off = e[1] })
		end
	else
		table.insert(edges, { part = rimPart, off = CFrame.new(0, 0.4, 0) * CFrame.Angles(0, 0, math.pi / 2) })
	end
	local perimeter = if strip then 2 * (sx + sz) else 2 * math.pi * r
	for _, e in ipairs(edges) do
		local len = if strip then math.max(e.part.Size.X, e.part.Size.Z) else perimeter
		table.insert(
			list,
			Common.emitter(e.part, {
				Texture = Common.Tex.Glow,
				Shape = if strip then Enum.ParticleEmitterShape.Box else Enum.ParticleEmitterShape.Cylinder,
				ShapeStyle = if strip
					then Enum.ParticleEmitterShapeStyle.Volume
					else Enum.ParticleEmitterShapeStyle.Surface,
				Color = Common.seq(el.Secondary, el.Primary),
				LightEmission = 1,
				LightInfluence = 0,
				Size = Common.nseq({ { 0, 1.6 }, { 0.5, 2.4 }, { 1, 2.8 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.72 }, { 0.7, 0.78 }, { 1, 1 } }),
				Speed = NumberRange.new(0, 0.3),
				Lifetime = NumberRange.new(0.8, 1.1),
				Rate = math.clamp(len * 0.35, 3, 24) * lod,
			})
		)
	end
	local rim = Common.emitter(
		rimPart,
		FK.rim(el, {
			Shape = if strip then Enum.ParticleEmitterShape.Box else Enum.ParticleEmitterShape.Cylinder,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Rate = math.clamp(math.sqrt(area) * 1.2, 4, 12) * lod,
			Size = Common.nseq({ { 0, 1.2 }, { 1, 2.6 } }),
			Speed = NumberRange.new(0.2, 0.8),
			Lifetime = NumberRange.new(0.9, 1.3),
		})
	)
	table.insert(list, rim)
	-- cold glints hanging in the dark
	table.insert(
		list,
		Common.emitter(
			vol,
			FK.glints(el, {
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = math.clamp(area * 0.14, 6, 28) * lod,
				Size = Common.nseq({
					{ 0, 0 },
					{ 0.12, 0.65 },
					{ 0.24, 0.15 },
					{ 0.4, 0.7 },
					{ 0.55, 0.12 },
					{ 0.72, 0.55 },
					{ 1, 0 },
				}),
			})
		)
	)
	-- a dim cold light inside it (indigo, so the dark reads as cold, not black)
	local light = if budget:take("lights", 1) >= 1
		then Common.light(vol, el.Secondary:Lerp(el.Light, 0.5), math.max(sx, sz) * 0.8, 1.6)
		else nil
	budget:take("emitters", #list)

	local alive = true
	-- thin pale wisps curling up out of it
	local wisps = o.wisps or (if lod >= 0.75 then 6 else 3)
	task.spawn(function()
		for _ = 1, wisps do
			if not alive then
				break
			end
			local c = frame()
			if c then
				local start = (c * CFrame.new((math.random() - 0.5) * sx * 0.8, 0.6, (math.random() - 0.5) * sz * 0.8)).Position
				local holder = Common.anchor(CFrame.new(start), 1.8)
				local tr = Frost.trail(holder, 0.1, 0.5, 0.25)
				tr.Color = ColorSequence.new(el.Secondary, el.Primary)
				local a = math.random() * math.pi * 2
				local curl = (math.random() - 0.5) * 4
				Kit.every(function(_dt, t)
					if not holder.Parent then
						return false
					end
					holder.CFrame = CFrame.new(
						start
							+ Vector3.new(0, t * 4, 0)
							+ Vector3.new(math.cos(a + t * curl), 0, math.sin(a + t * curl)) * math.sin(t * 3) * 0.8
					)
					if t > 1.1 then
						tr.Enabled = false
						return false
					end
					return true
				end)
			end
			task.wait(duration / wisps)
		end
	end)
	-- the frost thickens: more needles crust up every wave (fixed mists only)
	local waves = {}
	if o.needles and not follow and drift == 0 then
		task.spawn(function()
			local wave = 0
			local nWaves = math.max(math.floor(duration / 0.8), 1)
			while alive and wave < nWaves do
				wave += 1
				local count = math.max(1, math.floor((1 + wave) * budget.lod * (o.needles or 1) + 0.5))
				local c = frame() or base
				if strip then -- spread along the strip, not just its middle
					for _ = 1, count do
						local at = (c * CFrame.new(
							(math.random() - 0.5) * sx * 0.85,
							0,
							(math.random() - 0.5) * sz * 0.85
						)).Position
						table.insert(waves, FK.needles(at, 1, el, { radius = 0.5, size = 0.6 + wave * 0.16 }))
					end
				else
					table.insert(
						waves,
						FK.needles(c.Position, count, el, { radius = r * 0.85, size = 0.6 + wave * 0.16 })
					)
				end
				task.wait(0.8)
			end
		end)
	end
	-- the ring on the ground (round mists): a thin pale ring at its edge, breathing
	local ringPart = nil
	if o.ring ~= false and not strip then
		ringPart = Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = el.Secondary, Transparency = 0.5 })
		if ringPart then
			local s = ringPart.Size
			ringPart.Size = Vector3.new(s.X * r, s.Y * 2, s.Z * r)
			Common.cleanup(ringPart, duration + 1)
		end
	end
	local stopped = false
	local handle = {}
	local moving = follow ~= nil or drift ~= 0
	local nextCrust = 0
	local function crustGround(c: CFrame)
		local life = if moving then 1.6 else duration + 1.2
		if strip then -- tiles along the strip
			local n = math.max(1, math.ceil(sz / math.max(sx, 3)))
			for i = 1, n do
				local z = ((i - 0.5) / n - 0.5) * sz
				Frost.frostSheet(
					(c * CFrame.new(0, 0, z)).Position,
					Vector3.yAxis,
					math.max(sx, sz / n) * 1.15,
					life,
					el
				)
			end
		else
			Frost.frostSheet(c.Position, Vector3.yAxis, r * 2.1, life, el)
		end
	end
	Kit.every(function(dt)
		if stopped then
			return false
		end
		local c = frame()
		if not c then
			handle.stop()
			return false
		end
		nextCrust -= dt
		if nextCrust <= 0 then
			nextCrust = if moving then 0.3 else math.huge
			crustGround(c)
		end
		vol.CFrame = c * CFrame.new(0, h * 0.15, 0)
		tops.CFrame = c * CFrame.new(0, h * 0.3, 0)
		if strip then
			for _, e in ipairs(edges) do
				e.part.CFrame = c * e.off
			end
		end
		rimPart.CFrame = if strip
			then c * CFrame.new(0, 0.4, 0)
			else c * CFrame.new(0, 0.4, 0) * CFrame.Angles(0, 0, math.pi / 2)
		if ringPart then
			local tt = os.clock() - t0
			ringPart.CFrame = Mesh.up(c.Position + Vector3.new(0, 0.1, 0), Vector3.yAxis, tt * 0.6)
			ringPart.Transparency = 0.5 + 0.1 * math.sin(tt * 5)
		end
		return true
	end)
	function handle.center(): Vector3?
		local c = frame()
		return c and c.Position
	end
	function handle.stop()
		if stopped then
			return
		end
		stopped = true
		alive = false
		for _, e in ipairs(list) do
			e.Enabled = false
		end
		if light then
			Kit.fade(light, 0.6)
		end
		if ringPart then
			Kit.fade(ringPart, 0.3, { thin = "XZ" })
		end
		for _, w in ipairs(waves) do
			w.stop(0.025)
		end
	end
	task.delay(duration, handle.stop)
	return handle
end

-- ===== bites and hits on bodies =====

-- frost needles on the body: `n` small crystals on limbs, riding them for `life` seconds, then popping (the Rare's)
local function crust(victim: Model, n: number, life: number, el)
	local pieces = {}
	for i = 1, n do
		local limb = victim:FindFirstChild(LIMBS[(i - 1) % #LIMBS + 1]) :: BasePart?
		if limb and limb:IsA("BasePart") then
			local out = Vector3.new(math.random() - 0.5, math.random() * 0.6, math.random() - 0.5).Unit
			local rel = CFrame.new(out * limb.Size.X * 0.4)
			local c = Frost.crystal("CrystalShardC", Mesh.along(limb.Position, out, i), 0.6 + math.random() * 0.3, 1.1)
			if c then
				Frost.grow(c, { lavender = false })
				table.insert(pieces, { c = c, limb = limb, rel = rel, out = out })
			end
		end
	end
	local t0 = os.clock()
	Kit.every(function()
		for _, p in ipairs(pieces) do
			if p.c.part.Parent and p.limb.Parent then
				local cf = p.limb.CFrame * p.rel
				p.c.setBase(Mesh.along(cf.Position, p.limb.CFrame:VectorToWorldSpace(p.out), 0))
			end
		end
		return os.clock() - t0 < life + 0.4
	end)
	task.delay(life, function()
		local list = {}
		for _, p in ipairs(pieces) do
			table.insert(list, p.c)
		end
		Frost.popInOrder(list, 0.02, el, nil, 0.08)
	end)
end
FK.crust = crust

-- SpellStep "bite" (Forms/FrostbiteMist): data = { caster, spell, point, hits = { { victim, level, damage } } }.
-- Deeper frostbite = more needles and a bigger cold star (level = bites in a row, from the server).
function FK.bite(data)
	local el = Common.element(data.spell)
	for _, h in ipairs(data.hits or {}) do
		local victim: Model? = h.victim
		local vr = victim and Targets.root(victim)
		if victim and vr then
			local t = os.clock()
			if t - (lastFlash[victim] or -9) >= 1 then
				lastFlash[victim] = t
				local level = math.clamp(h.level or 1, 1, 6)
				Kit.hitOverlay(victim, FK.OVERLAY, 0.35)
				crust(victim, level, 0.9, el)
				Kit.starFlash(vr.Position, el.Secondary, 1.5 + level * 0.3, 2, { pop = false, streak = false })
			end
		end
	end
end

-- BodyHit: a struck body (by the spell itself, or a bite). Cold dark mist and ice streaks off it; it flashes at most
-- once a second (the bite and the hit share the limit).
function FK.hit(point: Vector3, el, data, size: number?)
	local victim = data and data.victim
	local s = size or 1
	local budget = Kit.budget.new(point, Kit.isMine(data and data.caster, victim))
	local dir: Vector3 = (data and data.dir) or Vector3.yAxis
	if dir.Magnitude < 0.1 then
		dir = Vector3.yAxis
	end
	local _, att = Common.anchor(CFrame.lookAt(point, point + dir.Unit), 1.5)
	Kit.flipBurst(
		att,
		"SmokeRoll",
		2,
		FK.mist(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(50, 50),
			Size = Common.nseq({ { 0, 1 * s }, { 1, 2.6 * s } }),
			Speed = NumberRange.new(2, 5),
			Lifetime = NumberRange.new(0.5, 0.7),
		}),
		{ budget = budget }
	)
	FK.streaks(point, 6, { el = el, dir = dir, spread = 60, speed = { 16, 32 }, gravity = 20, budget = budget })
	if victim then
		local now = os.clock()
		if now - (lastFlash[victim] or -9) >= 1 then
			lastFlash[victim] = now
			FK.star(point, el, 2.4 * s, { pop = false })
			Kit.hitOverlay(victim, FK.OVERLAY, 0.35)
		end
	end
end

return FK
