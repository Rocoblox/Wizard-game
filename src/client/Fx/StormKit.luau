-- Storm family kit (Epic wave 4: Storm = Lightning + Wind carried into each Form; Shock + Knockback). The shared
-- pieces of Storm Bolt / Slam / Beam / Orb / Wall / Hook / Dash, from the Rare Storm (Fx/Storm.luau) and the approved
-- pilot Storm Rain (Fx/StormRain.luau): steel-blue lightning, pale electric white-blue, a slate thundercloud, wind
-- ribbons and grey-beige dust.
-- The family's look rule (owner 2026-12-10): a storm cloud is DARK and SEE-THROUGH, lit from inside by its own
-- lightning. It is never an opaque mass that hides a body or the caster: every cloud here is thinned to at most
-- SK.CLOUD_OPACITY and hangs high or small; the body of the storm is its lightning and its wind.
--
--   SK.cloud(o) -> handle            a see-through thundercloud lit from inside (flickers, sheet lightning, a dim
--                                    flickering light), wind ribbons under its belly; handle.want / flash / stop
--   SK.leaders(top, ground)          stepped leaders feeling their way down (the beat just before a strike)
--   SK.strike(top, ground, n, el, o) the return stroke and everything it does at the ground (Storm's strike)
--   SK.gust(pos, dir, el, size, b)   a gust: a wind crescent, pale streaks, a blue-white arc, a puff of dust
--   SK.whirl(o) -> { stop }          a whirl of storm wind round a body the wind carries (W-046): ribbons, streaks
--                                    whipping round, lightning crackling through it; thin, the body always shows
--   SK.palmCharge(data, windUp, o)   Storm's charge: current in the palm(s), a whirl of wind round the hands
--   SK.groundCharge(data, windUp, o) wind swirling in low over the ground round a point, static crawling over it
--   SK.overlay(victim)               the steel-blue hit overlay, at most once a second per body
--   SK.hit(point, el, data)          a struck body: overlay, current crawling over it, a crescent of wind past it

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)
local Wind = require(script.Parent.Wind)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local SK = {}

local WHITE = Color3.new(1, 1, 1)
SK.WHITE = WHITE
SK.CLOUD = Color3.fromRGB(46, 52, 66) -- Storm's slate (Fx/Storm.luau)
SK.DUST = Color3.fromRGB(196, 190, 176)
SK.EL = Common.Config.Spells.Elements.Storm
-- how opaque a storm cloud may get at its thickest (1 = solid): see-through, a body under or in it shows
SK.CLOUD_OPACITY = 0.42

function SK.randomFlat(): Vector3
	local a = math.random() * math.pi * 2
	return Vector3.new(math.cos(a), 0, math.sin(a))
end

local function merge(base, props)
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	return base
end

-- ===== bodies =====

local lastOverlay: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any

function SK.overlay(victim: Model?): boolean
	if not victim then
		return false
	end
	local t = os.clock()
	if t - (lastOverlay[victim] or -9) < 1 then
		return false
	end
	lastOverlay[victim] = t
	Kit.hitOverlay(victim, SK.EL.Primary, 0.35)
	return true
end

function SK.overlayNear(center: Vector3, r: number, caster: Instance?)
	for _, body in ipairs(Targets.all()) do
		local br = body ~= caster and Targets.root(body)
		if br and (br.Position - center).Magnitude <= r then
			SK.overlay(body)
		end
	end
end

-- a struck body: the steel-blue overlay with current crawling over it (once a second at most), a crescent of wind
-- blowing past it along the hit
function SK.hit(_point: Vector3, el, data)
	local victim: Model? = data and data.victim
	if not victim then
		return
	end
	local t = os.clock()
	if t - (lastOverlay[victim] or -9) < 1 then
		return
	end
	lastOverlay[victim] = t
	Shock.hit(victim, el, { color = el.Primary, star = false, arcs = 3 })
	local r = Targets.root(victim)
	if not r then
		return
	end
	local dir: Vector3 = (data and data.dir) or SK.randomFlat()
	local d = Vector3.new(dir.X, 0, dir.Z)
	d = if d.Magnitude > 1e-3 then d.Unit else Vector3.zAxis
	local budget = Kit.budget.new(r.Position, Kit.isMine(data and data.caster, victim))
	Wind.crescent(CFrame.lookAt(r.Position - d, r.Position + d) * CFrame.Angles(0, 0, (math.random() - 0.5) * 0.6), {
		el = el,
		size = 4,
		time = 0.22,
		sweep = if math.random() < 0.5 then 1.1 else -1.1,
		drift = d * 16,
		color = el.Secondary,
		alpha = 0.55,
		dark = false,
		budget = budget,
		minor = true,
	})
end

-- ===== a gust =====

function SK.gust(pos: Vector3, dir: Vector3, el, size: number, budget, opts: any?)
	local o = opts or {}
	local d = if dir.Magnitude > 1e-3 then dir.Unit else Vector3.zAxis
	local lod = if budget then budget.lod else 1
	local _, att = Common.anchor(CFrame.lookAt(pos, pos + d), 1.5)
	-- pale streaks of air racing along it
	Common.burst(att, Kit.budget.count(math.floor(9 * size), lod), {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3.5 }, { 1, 2 } }),
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 0.6,
		Size = Common.nseq({ { 0, 0.1 * size }, { 1, 0.04 } }),
		Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
		Speed = NumberRange.new(30 * size, 48 * size),
		Drag = 3,
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(22, 22),
		Lifetime = NumberRange.new(0.25, 0.4),
	})
	if o.dust ~= false and lod >= 0.5 then
		Wind.dust(att, 2, SK.DUST, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(30, 30),
			Speed = NumberRange.new(8 * size, 14 * size),
			Size = Common.nseq({ { 0, 1 * size }, { 1, 3 * size } }),
			Lifetime = NumberRange.new(0.45, 0.7),
		}, { budget = budget })
	end
	if o.crescent ~= false then
		Wind.crescent(CFrame.lookAt(pos, pos + d) * CFrame.Angles(0, 0, (math.random() - 0.5) * 0.8), {
			el = el,
			size = 2.6 * size,
			time = 0.22,
			sweep = if math.random() < 0.5 then 1 else -1,
			drift = d * 16 * size,
			color = el.Secondary,
			alpha = 0.6,
			dark = false,
			budget = budget,
			minor = true,
		})
	end
	if o.arc ~= false then
		Shock.fork(pos, pos + d * 2.5 * size + Shock.randomUnit() * 0.8, 0.14 * size, WHITE, 0, 0.07)
	end
end

-- ===== the thundercloud =====

-- o: el, pos (Vector3), radius, life (safety seconds), budget, ring (true: a thin steel-blue ring on the ground under
-- it, sliding with it), ground (Vector3? where the ring starts), ribbons (count, default 3; 0 = none), thick (0..1:
-- how dense, default 1). Returns a handle: handle.want (Vector3: where it drifts to, smoothed), handle.pos,
-- handle.flash(size), handle.stop(), handle.alive.
local function groundBelow(pos: Vector3): (Vector3, Vector3)
	local g = Kit.findGround(pos, Vector3.yAxis, 60)
	if g then
		return g.position, g.normal
	end
	return pos - Vector3.new(0, 20, 0), Vector3.yAxis
end
SK.groundBelow = groundBelow

function SK.cloud(o)
	local el = o.el
	local r: number = o.radius
	local budget = o.budget
	local lod = if budget then budget.lod else 1
	local life: number = o.life or 6
	local thick: number = o.thick or 1
	local holder = Common.part({
		Size = Vector3.new(r * 2.2, r * 0.35 + 1, r * 2.2),
		CFrame = CFrame.new(o.pos),
		Transparency = 1,
	})
	Common.cleanup(holder, life + 3)
	local emitters: { ParticleEmitter } = {}
	-- 1. the cloud: slow rolling slate smoke (a real flipbook), thinned so it never hides anything
	local alphaTop = 1 - SK.CLOUD_OPACITY * thick
	table.insert(
		emitters,
		Common.emitter(
			holder,
			Kit.flip("SmokeRoll", {
				Color = Common.seq(SK.CLOUD, el.Dark),
				LightEmission = 0,
				LightInfluence = 0.25,
				Size = Common.nseq({ { 0, r * 0.7 }, { 1, r * 1.15 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.25, alphaTop }, { 0.75, alphaTop + 0.1 }, { 1, 1 } }),
				Speed = NumberRange.new(0.4, 1.2),
				SpreadAngle = Vector2.new(180, 30),
				RotSpeed = NumberRange.new(-25, 25),
				Lifetime = NumberRange.new(1.3, 1.7),
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = (if lod >= 0.5 then 14 else 7) * math.max(thick, 0.5),
			})
		)
	)
	-- 2. lit from inside: a faint steel-blue glow deep in it that flickers (driven below)
	local inner = Common.emitter(holder, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		Color = Common.seq(Shock.ARC, el.Primary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, r * 0.9 }, { 1, r * 1.3 } }),
		Transparency = Common.nseq({ { 0, 0.88 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.15, 0.25),
		Shape = Enum.ParticleEmitterShape.Box,
		Rate = 0,
		ZOffset = -0.5,
	})
	table.insert(emitters, inner)
	if budget then
		budget:take("emitters", #emitters)
	end
	local belly = Instance.new("Attachment")
	belly.Position = Vector3.new(0, -r * 0.2, 0)
	belly.Parent = holder
	local light = if lod > 0.3 and (not budget or budget:take("lights", 1) > 0)
		then Common.light(holder, Shock.ARC, r * 3, 0)
		else nil
	local ribbons = if (o.ribbons or 3) > 0
		then Wind.vortex({ n = if lod >= 0.5 then (o.ribbons or 3) else 2, color = el.Secondary, life = life + 2 })
		else nil

	-- the ring on the ground under it
	local ring, ringDark = nil, nil
	if o.ring and Mesh.has("RingThin") then
		ring = Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = el.Primary, Transparency = 0.5 })
		ringDark =
			Mesh.clone("RingThin", { Material = Enum.Material.SmoothPlastic, Color = el.Dark, Transparency = 0.5 })
		if ring and ringDark then
			local s = ring.Size
			local rr = o.ringRadius or r
			ring.Size = Vector3.new(s.X * rr, s.Y * 2, s.Z * rr)
			ringDark.Size = Vector3.new(s.X * rr * 1.06, s.Y * 3, s.Z * rr * 1.06)
			Common.cleanup(ring, life + 1)
			Common.cleanup(ringDark, life + 1)
		end
	end

	local h = {
		pos = o.pos,
		want = o.pos,
		alive = true,
		holder = holder,
		radius = r,
	}
	-- a flash inside: the whole cloud lights up from within for a frame or two
	function h.flash(size: number, at: Vector3?)
		local att = belly
		if at then
			att = Instance.new("Attachment")
			att.WorldPosition = at
			att.Parent = holder
			task.delay(0.3, function()
				att:Destroy()
			end)
		end
		Common.burst(att, 1, {
			Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
			Color = ColorSequence.new(Shock.ARC),
			LightEmission = 1,
			Size = NumberSequence.new(size),
			Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
			Speed = NumberRange.new(0.01),
			Lifetime = NumberRange.new(0.08, 0.12),
		})
		if light then
			light.Brightness = 2.2
		end
	end
	function h.stop()
		if not h.alive then
			return
		end
		h.alive = false
		for _, e in ipairs(emitters) do
			e.Enabled = false
		end
		if light then
			Common.tween(light, 0.3, { Brightness = 0 })
		end
		if ribbons then
			ribbons.stop()
		end
		-- a last flicker inside as it breaks up
		Shock.fork(h.pos + SK.randomFlat() * r * 0.4, h.pos + SK.randomFlat() * r, 0.3, Shock.ARC, 0.3, 0.1, true)
		for _, p in ipairs({ ring, ringDark }) do
			if p then
				Kit.fade(p, 0.3, { thin = "XZ" })
			end
		end
		Common.cleanup(holder, 2)
	end

	local nextFlicker = 0
	local t0 = os.clock()
	Kit.every(function(dt, t)
		if not h.alive or not holder.Parent then
			return false
		end
		if os.clock() - t0 > life then
			h.stop()
			return false
		end
		h.pos = h.pos:Lerp(h.want, math.min(dt * 6, 1))
		holder.CFrame = CFrame.new(h.pos)
		if ribbons then
			ribbons.update(h.pos - Vector3.new(0, r * 0.3 + 0.8, 0), r * 0.95, 4.5, 1.6, 0)
		end
		if light then
			light.Brightness = math.max(light.Brightness - dt * 12, 0.15)
		end
		if ring and ringDark then
			local gp, gn = groundBelow(h.pos)
			local cf = Mesh.up(gp + gn * 0.08, gn) * CFrame.Angles(0, t * 0.6, 0)
			ring.CFrame = cf
			ringDark.CFrame = cf - gn * 0.02
		end
		if t >= nextFlicker then
			-- sheet lightning crawling through it, and now and then the whole of it lit up from inside
			nextFlicker = t + 0.08 + math.random() * 0.16
			local a = h.pos + SK.randomFlat() * r * (0.15 + math.random() * 0.75)
			Shock.fork(a, a + SK.randomFlat() * (2 + math.random() * r * 0.8), 0.28, Shock.ARC, 0.35, 0.08, true)
			inner:Emit(1)
			if lod >= 0.5 and math.random() < 0.35 then
				h.flash(r * (1.2 + math.random() * 0.8), a)
			end
		end
		return true
	end)
	return h
end

-- stepped leaders feeling their way down from the cloud (three short forks, 50 ms apart), static on the ground
function SK.leaders(top: Vector3, ground: Vector3, el, radius: number?)
	local p = top
	for k = 1, 3 do
		task.delay((k - 1) * 0.05, function()
			local q = p:Lerp(ground, 0.25) + SK.randomFlat() * 1.2
			Shock.fork(p, q, 0.16, Shock.ARC, 0.55, 0.07)
			p = q
		end)
	end
	for _ = 1, 3 do
		local s = ground + SK.randomFlat() * math.random() * (radius or 4) * 0.8 + Vector3.new(0, 0.1, 0)
		Common.arc(s, s + SK.randomFlat() * (0.8 + math.random()), el.Primary, 0.06, 0.07, nil, 3)
	end
end

-- ===== the strike (Storm's return stroke, Fx/Storm.luau) =====

-- top: where it leaves the cloud; gp, gn: the ground. o: radius (studs it hits round the spot, 5), size (1), budget,
-- mine, look (Kit.findGround result, for debris), burn (true), sound (true), gustSound (true), shake (true).
function SK.strike(top: Vector3, gp: Vector3, gn: Vector3, el, o: any?)
	o = o or {}
	local size: number = o.size or 1
	local radius: number = o.radius or 5
	local budget = o.budget or Kit.budget.new(gp, o.mine)
	-- the return stroke: white-hot channel, steel-blue rim, re-striking and thinning; side forks off it
	local pts = Shock.channel(
		top,
		gp,
		{ width = 1 * size, time = 0.32, every = 0.06, sheath = 1.6 * size, afterglow = 0.28, rim = el.Primary }
	)
	for _ = 1, if budget.lod >= 0.5 then 2 else 1 do
		local from = pts[math.random(2, math.max(2, #pts - 1))] or top:Lerp(gp, 0.5)
		Shock.bolt(
			from,
			from + SK.randomFlat() * (3 + math.random() * 4) - Vector3.new(0, 3 + math.random() * 5, 0),
			0.35 * size,
			0.12,
			false,
			el.Primary
		)
	end
	Kit.starFlash(gp + gn * 1.2, el.Primary, 8 * size, 3)
	Shock.spark(gp + gn, 3 * size, 3, el.Primary)
	if o.sound ~= false then
		Common.sound("ZapStrike", gp)
	end
	if o.gustSound ~= false then
		Common.sound("GustCast", gp)
	end
	if o.shake ~= false then
		Common.shake(if o.mine then 0.3 else 0.12, 0.2, gp, 45)
	end
	task.delay(0.035, function()
		Shock.splash(gp + gn * 0.8, 5 * size, budget)
	end)
	task.delay(0.06, function()
		-- the gust: a ring of air blasting outward, crescents of wind, streak sparks, a jagged shock ring, stones
		Wind.ring(Mesh.up(gp + gn * 0.4, gn), 0.8, radius * 2.2, 0.36, el.Secondary, 0.2)
		Wind.crescentRing(gp + gn * 0.9, gn, if budget.lod >= 0.5 then 3 else 2, radius * 0.9, {
			el = el,
			color = Wind.AIR,
			time = 0.26,
			sweep = 1.2,
			budget = budget,
			minor = true,
		})
		Kit.sparks(gp + gn * 0.5, math.floor(20 * size), {
			el = el,
			dir = gn,
			spread = 80,
			speed = { 35, 70 },
			life = { 0.18, 0.4 },
			gravity = 60,
			budget = budget,
		})
		Shock.ring(gp, gn, 0.6, radius * 1.2, 0.28, { dark = el.Dark, rim = el.Primary })
		Earth.debris(gp, gn, 2, { look = o.look, size = { 0.3, 0.7 }, up = { 18, 30 }, budget = budget })
	end)
	if o.burn ~= false then
		Shock.burn(gp, gn, 4 * size, el, { cracks = o.cracks })
	end
	task.delay(0.1, function()
		local _, att = Common.anchor(CFrame.lookAt(gp + gn * 0.4, gp + gn * 2), 2)
		Wind.dust(att, 3, SK.DUST, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(80, 80),
			Speed = NumberRange.new(8, 14),
			Size = Common.nseq({ { 0, 1.5 * size }, { 1, 4 * size } }),
			Lifetime = NumberRange.new(0.6, 0.9),
		}, { budget = budget })
	end)
	return budget
end

-- ===== the whirl round a carried body (W-046) =====

-- o: el, center (() -> Vector3?: e.g. a body's root; nil = it ends), radius (2.6), height (5), duration (s), budget,
-- ribbons (2). Thin pale streaks whip round it, wind ribbons race round it, lightning crackles across it, a little
-- dust is thrown off the bottom. Returns { stop() }.
function SK.whirl(o)
	local el = o.el
	local r: number = o.radius or 2.6
	local hgt: number = o.height or 5
	local duration: number = o.duration or 1
	local budget = o.budget
	local lod = if budget then budget.lod else 1
	local c0 = o.center() or Vector3.zero
	local life = duration + 2
	-- spokes: emitters on a turning circle, throwing pale streaks along its tangent, so the air whips round
	local spokes = {}
	for i = 1, (if lod >= 0.5 then 3 else 2) do
		local holder, att = Common.anchor(CFrame.new(c0), life)
		local e = Common.emitter(att, {
			Texture = Common.Tex.Square,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Squash = Common.nseq({ { 0, 3.5 }, { 1, 2 } }),
			Color = Common.seq(WHITE, el.Secondary),
			LightEmission = 0.6,
			Size = Common.nseq({ { 0, 0.09 }, { 1, 0.04 } }),
			Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
			Speed = NumberRange.new(r * 4 + 8, r * 5 + 12),
			SpreadAngle = Vector2.new(15, 25),
			Lifetime = NumberRange.new(0.2, 0.3),
			Rate = 30 * math.max(lod, 0.4),
		})
		table.insert(spokes, { holder = holder, e = e, phase = i / 3 * math.pi * 2, y = hgt * (0.2 + 0.3 * (i - 1)) })
	end
	if budget then
		budget:take("emitters", #spokes)
	end
	local ribbons = Wind.vortex({ n = o.ribbons or (if lod >= 0.5 then 3 else 2), color = el.Secondary, life = life })
	local t0 = os.clock()
	local handle = { alive = true }
	local nextArc, nextDust = 0, 0.1
	function handle.stop()
		if not handle.alive then
			return
		end
		handle.alive = false
		for _, sp in ipairs(spokes) do
			sp.e.Enabled = false
			Common.cleanup(sp.holder, 0.5)
		end
		ribbons.stop()
	end
	Kit.every(function(dt, t)
		if not handle.alive then
			return false
		end
		local c = o.center()
		if not c or os.clock() - t0 > duration then
			handle.stop()
			return false
		end
		local fadeIn = math.min(t / 0.15, 1)
		for _, sp in ipairs(spokes) do
			local a = sp.phase + t * 7
			local pos = c + Vector3.new(math.cos(a) * r * fadeIn, sp.y, math.sin(a) * r * fadeIn)
			local tangent = Vector3.new(-math.sin(a), 0.15, math.cos(a))
			sp.holder.CFrame = CFrame.lookAt(pos, pos + tangent)
		end
		ribbons.update(c + Vector3.new(0, hgt * 0.45, 0), r * fadeIn, 8, hgt * 0.6, 0)
		nextArc -= dt
		if nextArc <= 0 then
			-- lightning crackling across the whirl, round the body (never on its face: short and thin)
			nextArc = 0.1 + math.random() * 0.08
			local a = math.random() * math.pi * 2
			local p = c + Vector3.new(math.cos(a) * r, hgt * (0.15 + math.random() * 0.7), math.sin(a) * r)
			local b = a + 0.8 + math.random() * 0.8
			local q = c + Vector3.new(math.cos(b) * r, hgt * (0.15 + math.random() * 0.7), math.sin(b) * r)
			Shock.fork(p, q, 0.16, WHITE, 0, 0.06)
			Shock.fork(p, q, 0.32, Shock.ARC, 0.55, 0.05)
		end
		nextDust -= dt
		if nextDust <= 0 and lod >= 0.5 then
			nextDust = 0.3
			local _, att = Common.anchor(CFrame.lookAt(c, c + SK.randomFlat()), 1.5)
			Wind.dust(att, 1, SK.DUST, {
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(30, 30),
				Speed = NumberRange.new(6, 10),
				Size = Common.nseq({ { 0, 1 }, { 1, 2.5 } }),
				Lifetime = NumberRange.new(0.4, 0.6),
			})
		end
		return true
	end)
	return handle
end

-- a whirl that rides on a body's root for `time` s (one at a time per body)
local whirling: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
function SK.whirlBody(victim: Model?, el, time: number, budget)
	if not victim then
		return
	end
	local now = os.clock()
	if (whirling[victim] or 0) > now then
		return
	end
	whirling[victim] = now + time
	SK.whirl({
		el = el,
		center = function()
			local r = Targets.root(victim)
			if not r or not victim.Parent then
				return nil
			end
			return r.Position - Vector3.new(0, 2.2, 0)
		end,
		radius = 2.6,
		height = 5,
		duration = time,
		budget = budget,
	})
end

-- ===== charges =====

-- Storm's charge (Fx/Storm.luau): current crackling in the palm, a whirl of pale wind ribbons round it, tightening and
-- speeding up. o.scale, o.other ("Left": current bridging both palms), o.point (function(char) -> Vector3?).
function SK.palmCharge(data, windUp: number, o: any?)
	o = o or {}
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local h = Shock.palm(char, data.spell, windUp, { scale = o.scale or 1, other = o.other, point = o.point })
	if not h then
		return nil
	end
	local function where(): Vector3?
		if o.point then
			return o.point(char)
		end
		return Common.castPoint(char, data.spell)
	end
	local p0 = where()
	local lod = Kit.budget.lod(p0, Kit.isMine(char))
	local vortex = Wind.vortex({ n = if lod >= 0.5 then 4 else 2, color = el.Secondary, life = windUp + 1 })
	local t0 = os.clock()
	local done = false
	local s: number = o.scale or 1
	Kit.every(function()
		if done or not char.Parent then
			return false
		end
		local p = where()
		if p then
			local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
			vortex.update(p, (2.2 - 1.1 * k) * s, 7 + 10 * k, 1.2 * s, 0)
		end
		return true
	end)
	local inner = h.stop
	function h.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		vortex.stop()
		inner(cancelled)
	end
	return h
end

-- wind swirling in low over the ground round a point, dust combed along, static crawling over the floor and up the
-- caster's arms. o.center () -> Vector3? (on the ground), o.radius, o.light (range), o.arms (true: arcs crawl up both
-- forearms).
function SK.groundCharge(data, windUp: number, o)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local c0 = o.center()
	if not char or not c0 then
		return nil
	end
	local budget = Kit.budget.new(c0, Kit.isMine(char))
	local r: number = o.radius or 4
	local swirl = Wind.vortex({ n = if budget.lod >= 0.5 then 4 else 2, color = el.Secondary, life = windUp + 1 })
	local light = Kit.floorLight(c0, el.Light, o.light or r * 2.5, 1.3, 0.4, { budget = budget, grow = windUp })
	Common.sound("GustCast", c0)
	Common.sound("ZapCharge", c0)
	local done = false
	local nextComb, nextStatic, nextArm = 0, 0, 0
	Kit.every(function(dt, t)
		if done or not char.Parent then
			return false
		end
		local c = o.center() or c0
		local k = math.min(t / math.max(windUp, 0.05), 1)
		swirl.update(c + Vector3.new(0, 0.8, 0), r * (1.2 - 0.5 * k), 5 + 8 * k, 1.2, 0)
		nextComb -= dt
		if nextComb <= 0 and budget.lod >= 0.5 then
			nextComb = 0.18
			local a = math.random() * math.pi * 2
			local p = c + Vector3.new(math.cos(a), 0, math.sin(a)) * r
			Wind.streaks(p, Vector3.new(-math.sin(a), 0, math.cos(a)), 1, r * 0.8, { life = 0.6, spread = 0.5 })
		end
		nextStatic -= dt
		if nextStatic <= 0 then
			nextStatic = 0.12 - 0.05 * k
			local s = c + SK.randomFlat() * math.random() * r + Vector3.new(0, 0.1, 0)
			Common.arc(s, s + SK.randomFlat() * (0.8 + math.random() * 1.2), el.Primary, 0.06, 0.07, nil, 3)
		end
		if o.arms ~= false then
			nextArm -= dt
			if nextArm <= 0 then
				nextArm = 0.09 - 0.04 * k
				Shock.armArc(char, if math.random() < 0.5 then "Right" else "Left")
			end
		end
		return true
	end)
	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		swirl.stop()
		if cancelled then
			Kit.popLight(light, true)
			local c = o.center() or c0
			Shock.fork(c + Vector3.new(0, 0.5, 0), c + SK.randomFlat() * 2, 0.12, WHITE, 0, 0.06)
			Common.sound("CastFizzle", c)
		else
			Kit.popLight(light)
		end
	end
	return handle
end

-- props for a see-through puff of storm cloud (a real flipbook), for one-off bursts; props override
function SK.cloudPuff(el, props)
	return Kit.flip(
		"SmokeRoll",
		merge({
			Color = Common.seq(SK.CLOUD, el.Dark),
			LightEmission = 0,
			LightInfluence = 0.25,
			Size = Common.nseq({ { 0, 2 }, { 1, 4 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 1 - SK.CLOUD_OPACITY }, { 1, 1 } }),
			Speed = NumberRange.new(1, 3),
			Lifetime = NumberRange.new(0.8, 1.1),
		}, props)
	)
end

return SK
