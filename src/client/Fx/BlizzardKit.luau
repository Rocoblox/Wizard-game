-- Blizzard family kit (Epic wave 3: Blizzard = Frost + Wind carried into each Form; Strong Slow). The shared pieces
-- of Blizzard Bolt / Slam / Beam / Orb / Wall / Hook / Dash, from the Rare Blizzard's look (Fx/Blizzard.luau): white
-- driven snow with pale blue shadows, grey storm cloud, wind ribbons.
-- The family's look rule (owner 2026-12-10): snow is SEE-THROUGH driving snow with wind streaks. It is never a
-- white mass that hides players or the caster: the body of every storm is thin fast streaks, small flakes and wind
-- ribbons; any mist is thinned to BK.OPACITY.
--
--   BK.snow(el, props)          driven snow: thin white streaks stretched along their flight (VelocityParallel)
--   BK.flakes(el, props)        small soft flakes tumbling and drifting
--   BK.mist(el, props)          a thin snow mist (Frost.mist), never more opaque than BK.OPACITY
--   BK.overlay(victim)          the ice-blue hit overlay, at most once a second per body
--   BK.overlayNear(c, r, caster)  that on every body (not the caster) within r of c
--   BK.gust(pos, dir, el, size, budget)   a burst of driven snow blown along dir with a wind crescent
--   BK.storm(o) -> { stop(fade) }         a whirl of driving snow round a centre (fixed or following a body):
--                               spokes of streaks whipping round, wind ribbons, flakes, a thin mist; see there
--   BK.palmCharge(data, windUp, o)  a knot of snow whirled together at the palm / between the hands
--   BK.groundCharge(data, windUp, o) snow swirling in low over the ground round a point (Slam, Wall, Dash)
--   BK.hit(point, el, data)     a struck body: overlay, snow bursting off it, a crescent of wind past it

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Wind = require(script.Parent.Wind)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local BK = {}

local WHITE = Color3.new(1, 1, 1)
BK.WHITE = WHITE
-- the hit overlay: a saturated ice blue (a pale fill reads as a white ghost: review 2026-12-10)
BK.OVERLAY = Color3.fromRGB(80, 170, 245)
-- how opaque any snow mist may get (a share of what the caller asks; 0.2 asked becomes about 0.7)
BK.OPACITY = 0.38

function BK.randomUnit(): Vector3
	local v = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	return if v.Magnitude > 1e-3 then v.Unit else Vector3.yAxis
end

local function merge(base, props)
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	return base
end

local function thin(seq: NumberSequence, o: number): NumberSequence
	local kps = {}
	for _, kp in ipairs(seq.Keypoints) do
		table.insert(kps, NumberSequenceKeypoint.new(kp.Time, 1 - (1 - kp.Value) * o, kp.Envelope))
	end
	return NumberSequence.new(kps)
end

-- ===== presets =====

-- driven snow: thin streaks stretched along their flight, white with a pale blue tail
function BK.snow(el, props)
	return merge({
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Color = Common.seq(WHITE, el.Secondary, el.Primary),
		LightEmission = 0.85,
		LightInfluence = 0,
		Squash = Common.nseq({ { 0, 2.6 }, { 1, 1.4 } }),
		Size = Common.nseq({ { 0, 0.14 }, { 1, 0.05 } }),
		Transparency = Common.nseq({ { 0, 0.1 }, { 0.7, 0.35 }, { 1, 1 } }),
		Speed = NumberRange.new(30, 45),
		Drag = 1,
		Acceleration = Vector3.new(0, -4, 0),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(15, 15),
		Lifetime = NumberRange.new(0.35, 0.5),
	}, props)
end

-- small soft flakes tumbling and drifting (4-point glints)
function BK.flakes(el, props)
	return merge({
		Texture = Common.Tex.Spark4,
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 0.9,
		LightInfluence = 0,
		Size = Common.nseq({ { 0, 0 }, { 0.2, 0.22 }, { 1, 0.08 } }),
		Rotation = NumberRange.new(0, 90),
		RotSpeed = NumberRange.new(-120, 120),
		Speed = NumberRange.new(2, 6),
		Drag = 1.5,
		Acceleration = Vector3.new(0, -3, 0),
		SpreadAngle = Vector2.new(180, 180),
		Lifetime = NumberRange.new(0.6, 1.1),
	}, props)
end

-- a thin snow mist (the FrostMist flipbook), always see-through
function BK.mist(el, props)
	local p = merge({
		Color = Common.seq(el.Secondary, el.Primary),
		LightEmission = 0.3,
		LightInfluence = 0.3,
		Size = Common.nseq({ { 0, 2 }, { 1, 4 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.35 }, { 0.75, 0.5 }, { 1, 1 } }),
		Speed = NumberRange.new(1, 3),
		Lifetime = NumberRange.new(0.8, 1.2),
	}, props)
	p.Transparency = thin(p.Transparency, BK.OPACITY)
	return Frost.mist(p)
end

-- ===== bodies =====

local lastOverlay: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any

function BK.overlay(victim: Model?): boolean
	if not victim then
		return false
	end
	local t = os.clock()
	if t - (lastOverlay[victim] or -9) < 1 then
		return false
	end
	lastOverlay[victim] = t
	Kit.hitOverlay(victim, BK.OVERLAY, 0.35)
	return true
end

function BK.overlayNear(center: Vector3, r: number, caster: Instance?)
	for _, body in ipairs(Targets.all()) do
		local br = body ~= caster and Targets.root(body)
		if br and (br.Position - center).Magnitude <= r then
			BK.overlay(body)
		end
	end
end

-- ===== a gust: driven snow blown along dir, a crescent of wind =====

function BK.gust(pos: Vector3, dir: Vector3, el, size: number, budget, opts: any?)
	local o = opts or {}
	local d = if dir.Magnitude > 1e-3 then dir.Unit else Vector3.zAxis
	local _, att = Common.anchor(CFrame.lookAt(pos, pos + d), 1.5)
	local lod = if budget then budget.lod else 1
	Common.burst(
		att,
		Kit.budget.count(math.floor(10 * size), lod),
		BK.snow(el, {
			SpreadAngle = Vector2.new(22, 22),
			Speed = NumberRange.new(24 * size, 40 * size),
			Drag = 2.5,
			Lifetime = NumberRange.new(0.3, 0.5),
		})
	)
	Common.burst(
		att,
		Kit.budget.count(math.floor(5 * size), lod),
		BK.flakes(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(35, 35),
			Speed = NumberRange.new(8 * size, 16 * size),
		})
	)
	-- a thin crescent of wind (kept small and faint: many gusts at once must not add up to a white mass,
	-- review 2026-12-10 Blizzard Slam); o.crescent = false leaves it out
	if o.crescent ~= false then
		Wind.crescent(CFrame.lookAt(pos, pos + d) * CFrame.Angles(0, 0, (math.random() - 0.5) * 0.8), {
			el = el,
			size = 2.4 * size,
			time = 0.2,
			sweep = if math.random() < 0.5 then 1 else -1,
			drift = d * 14 * size,
			color = el.Secondary,
			alpha = 0.7,
			dark = false,
			budget = budget,
			minor = true,
		})
	end
end

-- ===== the storm whirl =====

-- o: el, center (Vector3 | () -> Vector3?: a body's root, follows it; nil = the storm ends), radius, height,
-- duration (s), budget, spokes (3), ribbons (2), spin (radians/s, 3.2), mist (true), flakes (true),
-- rate (1: scales the streaks), grow (s to reach full size, 0.2), up (Vector3, default Y).
-- The streaks are thin and fast and the mist thin, so a body inside always shows. Returns { stop(fade?) }.
function BK.storm(o)
	local el = o.el
	local budget = o.budget
	local r: number = o.radius
	local h: number = o.height
	local duration: number = o.duration
	local life = duration + 2
	local lod = if budget then budget.lod else 1
	local function centerNow(): Vector3?
		if typeof(o.center) == "function" then
			return o.center()
		end
		return o.center
	end
	local c0 = centerNow() or Vector3.zero
	local rateK = (o.rate or 1) * math.max(lod, 0.35)

	-- the spokes: emitters on a turning circle, each throwing streaks along its tangent, so the snow whips round
	local spokes = {}
	local n = o.spokes or 3
	for i = 1, n do
		local holder, att = Common.anchor(CFrame.new(c0), life)
		local e = Common.emitter(
			att,
			BK.snow(el, {
				Speed = NumberRange.new(r * 2.6 + 10, r * 3.6 + 14),
				SpreadAngle = Vector2.new(18, 28),
				Lifetime = NumberRange.new(0.3, 0.45),
				Rate = (20 + r * 7) * rateK,
			})
		)
		table.insert(spokes, {
			holder = holder,
			e = e,
			phase = i / n * math.pi * 2,
			rad = r * (0.45 + 0.4 * ((i - 1) % 2)),
			y = h * (0.15 + 0.6 * (i - 0.5) / n),
		})
	end
	-- wind ribbons racing round it
	local ribbons = {}
	for i = 1, (o.ribbons or 2) do
		table.insert(ribbons, {
			v = Wind.vortex({ n = 3, color = el.Primary, life = life }),
			y = h * (0.2 + 0.45 * (i - 1)),
			rad = r * (0.95 - 0.15 * (i - 1)),
			speed = 4.5 + i,
		})
	end
	-- the volume: flakes hanging and drifting, and a thin mist low in it
	local vol =
		Common.part({ Size = Vector3.new(r * 1.6, h * 0.8, r * 1.6), Transparency = 1, CFrame = CFrame.new(c0) })
	Common.cleanup(vol, life)
	local fill: { ParticleEmitter } = {}
	if o.flakes ~= false then
		table.insert(
			fill,
			Common.emitter(
				vol,
				BK.flakes(el, {
					Shape = Enum.ParticleEmitterShape.Box,
					Rate = (8 + r * 3) * rateK,
					Speed = NumberRange.new(3, 7),
				})
			)
		)
	end
	if o.mist ~= false and lod >= 0.5 then
		table.insert(
			fill,
			Common.emitter(
				vol,
				BK.mist(el, {
					Shape = Enum.ParticleEmitterShape.Box,
					Size = Common.nseq({ { 0, r * 0.5 }, { 1, r * 0.9 } }),
					Rate = math.max(1.5, r * 0.6) * rateK,
				})
			)
		)
	end
	if budget then
		budget:take("emitters", #spokes + #fill)
	end

	local up: Vector3 = o.up or Vector3.yAxis
	local t0 = os.clock()
	local spin = o.spin or 3.2
	local grow = o.grow or 0.2
	local ending = false
	local fadeK = 0
	local alive = true
	local handle = {}
	local function finish()
		if not alive then
			return
		end
		alive = false
		for _, sp in ipairs(spokes) do
			sp.e.Enabled = false
			Common.cleanup(sp.holder, 0.6)
		end
		for _, e in ipairs(fill) do
			e.Enabled = false
		end
		Common.cleanup(vol, 1.3)
		for _, rb in ipairs(ribbons) do
			rb.v.stop()
		end
	end
	function handle.stop(fade: number?)
		if ending then
			return
		end
		ending = true
		local f = fade or 0.5
		for _, sp in ipairs(spokes) do
			sp.e.Enabled = false
		end
		for _, e in ipairs(fill) do
			e.Enabled = false
		end
		local te = os.clock()
		Kit.every(function()
			fadeK = math.min((os.clock() - te) / f, 1)
			if fadeK >= 1 then
				finish()
				return false
			end
			return true
		end)
	end
	Kit.every(function()
		if not alive then
			return false
		end
		local t = os.clock() - t0
		local c = centerNow()
		if not c then
			handle.stop(0.3)
			c = vol.Position
		end
		local g = math.min(t / grow, 1)
		local gk = 0.4 + 0.6 * (1 - (1 - g) ^ 2)
		vol.CFrame = CFrame.new(c + up * h * 0.4)
		for _, sp in ipairs(spokes) do
			local a = sp.phase + t * spin
			local pos = c + Vector3.new(math.cos(a) * sp.rad * gk, sp.y, math.sin(a) * sp.rad * gk)
			local tangent = Vector3.new(-math.sin(a), -0.08, math.cos(a))
			sp.holder.CFrame = CFrame.lookAt(pos, pos + tangent)
		end
		for _, rb in ipairs(ribbons) do
			rb.v.update(c + Vector3.new(0, rb.y, 0), rb.rad * gk * (1 + 0.3 * fadeK), rb.speed, h * 0.25, fadeK)
		end
		if not ending and t >= duration then
			handle.stop(0.5)
		end
		return true
	end)
	return handle
end

-- ===== charges =====

-- a knot of snow whirled together at the palm (o.both: between both hands). o.size (studs), o.lift.
function BK.palmCharge(data, windUp: number, o: any?)
	o = o or {}
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local function point(): Vector3?
		if not char or not char.Parent then
			return nil
		end
		if o.both then
			local rh = char:FindFirstChild("RightHand") :: BasePart?
			local lh = char:FindFirstChild("LeftHand") :: BasePart?
			if rh and lh and rh:IsA("BasePart") and lh:IsA("BasePart") then
				return rh.Position:Lerp(lh.Position, 0.5)
			end
			return Common.castPoint(char, data.spell)
		end
		local p = Frost.palm(char, data.spell, o.lift)
		return p or Common.castPoint(char, data.spell)
	end
	local p0 = point()
	if not root or not p0 then
		return nil
	end
	local mine = Kit.isMine(char)
	local budget = Kit.budget.new(p0, mine)
	local size: number = o.size or 1
	local holder, att = Common.anchor(CFrame.new(p0), windUp + 1.5)
	local vortex = Wind.vortex({ n = 4, color = el.Primary, life = windUp + 1 })
	-- snow specks sucked in to the knot
	local motes = Common.emitter(att, {
		Texture = Common.Tex.Spark4,
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 0.9,
		Size = Common.nseq({ { 0, 0 }, { 0.3, 0.18 }, { 1, 0.05 } }),
		Speed = NumberRange.new(-10 * size, -6 * size),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.25, 0.3),
		Rate = math.max(budget:take("particles", 30) / math.max(windUp, 0.1), 1),
		LockedToPart = true,
	})
	motes.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	-- the knot itself: a small white glint spinning in a soft pale glow (small, it is a palm charge)
	local glint = Common.emitter(att, {
		Texture = Common.Tex.Spark4,
		Color = Common.seq(WHITE),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.3 * size }, { 0.5, 0.9 * size }, { 1, 0 } }),
		Rotation = NumberRange.new(0, 30),
		RotSpeed = NumberRange.new(120, 200),
		Lifetime = NumberRange.new(0.15, 0.2),
		Rate = 8,
		LockedToPart = true,
	})
	local glow = Common.emitter(att, {
		Texture = Common.Tex.Glow,
		Color = Common.seq(el.Light, el.Primary),
		LightEmission = 0.6,
		Size = Common.nseq({ { 0, 1.4 * size }, { 1, 2 * size } }),
		Transparency = Common.nseq({ { 0, 0.75 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.2, 0.25),
		Rate = 12,
		LockedToPart = true,
	})
	-- cold breath spilling down off it
	local spill = Common.emitter(
		att,
		BK.mist(el, {
			Size = Common.nseq({ { 0, 0.5 * size }, { 1, 1.6 * size } }),
			Speed = NumberRange.new(0.3, 1),
			Acceleration = Vector3.new(0, -5, 0),
			Lifetime = NumberRange.new(0.5, 0.7),
			Rate = 8,
		})
	)
	local light = Kit.floorLight(root.Position, el.Light, 9, 1.4, 0.4, { budget = budget, grow = windUp })
	Common.sound("GustCast", holder)
	local done = false
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		local p = point()
		if not p then
			return true
		end
		holder.CFrame = CFrame.new(p)
		local k = math.min(t / windUp, 1)
		vortex.update(p, (1.6 - 0.9 * k) * size, 8 + 10 * k, 0.8 * size, 0)
		return true
	end)
	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		motes.Enabled = false
		glint.Enabled = false
		glow.Enabled = false
		spill.Enabled = false
		vortex.stop()
		if cancelled then
			Kit.popLight(light, true)
			Frost.puff(holder.Position, 2, 0.8, budget, { Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }) })
			Common.sound("CastFizzle", holder)
		else
			Kit.popLight(light)
		end
	end
	return handle
end

-- snow swirling in low over the ground round a point: o.center () -> Vector3 (on the ground), o.radius,
-- o.light (range). The swirl tightens as the charge grows; thin wind streaks are combed over the floor.
function BK.groundCharge(data, windUp: number, o)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local c0 = o.center()
	if not char or not c0 then
		return nil
	end
	local budget = Kit.budget.new(c0, Kit.isMine(char))
	local r: number = o.radius or 4
	local holder = Common.anchor(CFrame.new(c0), windUp + 1.5)
	holder.Size = Vector3.new(r * 1.6, 0.5, r * 1.6)
	local swirl = Wind.vortex({ n = 4, color = el.Primary, life = windUp + 1 })
	local flakes = Common.emitter(
		holder,
		BK.flakes(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 2, 0),
			Rate = math.max(budget:take("particles", 30) / math.max(windUp, 0.1), 1),
		})
	)
	local light = Kit.floorLight(c0, el.Light, o.light or r * 2.5, 1.3, 0.4, { budget = budget, grow = windUp })
	Kit.groundMark("frost", c0, Vector3.yAxis, r * 1.6, { el = el, life = windUp + 0.8 })
	Common.sound("GustCast", holder)
	local done = false
	local nextComb = 0
	Kit.every(function(dt, t)
		if done then
			return false
		end
		local c = o.center() or c0
		holder.CFrame = CFrame.new(c + Vector3.new(0, 0.4, 0))
		local k = math.min(t / windUp, 1)
		swirl.update(c + Vector3.new(0, 0.8, 0), r * (1.2 - 0.5 * k), 5 + 8 * k, 1.2, 0)
		nextComb -= dt
		if nextComb <= 0 and budget.lod >= 0.5 then
			nextComb = 0.18
			local a = math.random() * math.pi * 2
			local p = c + Vector3.new(math.cos(a), 0, math.sin(a)) * r
			Wind.streaks(p, Vector3.new(-math.sin(a), 0, math.cos(a)), 1, r * 0.8, { life = 0.6, spread = 0.5 })
		end
		return true
	end)
	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		flakes.Enabled = false
		swirl.stop()
		if cancelled then
			Kit.popLight(light, true)
			Frost.puff(holder.Position, 2, 1, budget, { Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }) })
			Common.sound("CastFizzle", holder)
		else
			Kit.popLight(light)
		end
	end
	return handle
end

-- ===== a struck body =====

function BK.hit(point: Vector3, el, data)
	local victim: Model? = data and data.victim
	if victim and not BK.overlay(victim) then
		return -- (lingering hits flash a body at most once a second)
	end
	local budget = Kit.budget.new(point, Kit.isMine(data and data.caster, victim))
	local dir: Vector3 = (data and data.dir) or BK.randomUnit()
	local flat = Vector3.new(dir.X, 0, dir.Z)
	flat = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.zAxis
	BK.gust(point - flat * 1, flat, el, 0.8, budget)
	local _, att = Common.anchor(CFrame.new(point), 1.2)
	Frost.chips(att, Kit.budget.count(6, budget.lod), {
		Texture = Common.Tex.Spark4,
		Color = Common.seq(WHITE, el.Secondary),
		Size = Common.nseq({ { 0, 0.3 }, { 1, 0 } }),
		SpreadAngle = Vector2.new(180, 180),
		Speed = NumberRange.new(6, 12),
	})
	if Mesh.has("RingThin") then
		Wind.ring(Mesh.up(point, flat), 0.6, 2.6, 0.2, el.Secondary, 0.3)
	end
end

return BK
