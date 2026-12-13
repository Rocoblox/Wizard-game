-- Glacier Bolt look (Epic wave 3, Frost + Earth + Bolt: "fast, dodgeable projectile, made of Glacier"; Launch, Slow).
-- Server: Forms/Bolt.luau (BoltFire / BoltEnd) + Forms/AfterBurst.luau (SpellStep "dark" = the ground frosts and
-- trembles, "burst" = the giant spike). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Glacier's palette
-- and pieces (Fx/GlacierKit.luau), its own shape: not a field of spikes (the Rare) nor a ring (Glacier Slam), a
-- spearhead of glacier ice thrown from the palm that wakes ONE giant spike where it strikes.
--
-- In plain words, phase by phase:
--   charge   (pose "GlacierBolt": the right palm drawn back low, the left hand guarding) a shard of glacier ice
--            forms in the palm and grows, cold motes drawn in, a cold breath sinking off the hand.
--   release  (the palm thrust forward) a 2-frame star, a cone of ice chips, a puff of frost, a thin ring.
--   flight   a spearhead of blue-white glacier ice, tip first, turning slowly, in a bright white-blue streak
--            (readable on the dark floor), shedding ice chips and a thin frost mist.
--   impact   it shatters: a star, ice chunks flung off the surface, chips and a puff of frost; a struck body flashes.
--   warning  (AfterBurst "dark") where it struck, frost spreads over the ground for AfterBurst.Delay s, the ground
--            trembles (dust, pebbles hopping) and a cold light grows under it (dodgeable).
--   spike    (AfterBurst "burst") ONE giant glacier spike (~12 studs) bursts straight up out of the ground with a
--            few smaller shards round its foot: a white ground flash, a short world dim, rock and dirt thrown high,
--            dust rolling out, chips and speed streaks off the tip. It stands ~1.4 s with cold mist curling off it,
--            then heats and bursts. Bodies on it are launched.
--   hit      ice chips and frost burst off the body; it flashes glacier blue (once a second).
--
-- Interface: charge (Fx/Charge.luau OWN), muzzle / make / step / stop / late / impact (Fx/Bolt.luau Own), dark /
-- burst (SpellStep), hit (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Frost = require(script.Parent.Frost)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local GK = require(script.Parent.GlacierKit)

local GlacierBolt = {}

local LEN = 3.4 -- studs, the flying spearhead
local HOLD = 1.4 -- seconds the giant spike stands

-- ===== charge =====

function GlacierBolt.charge(data, windUp: number)
	return GK.palmCharge(data, windUp, { len = 1.5, alongAim = true })
end

-- ===== release =====

function GlacierBolt.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.4)
	Kit.starFlash(origin, el.Core, 3, 2)
	Frost.chips(att, Kit.budget.count(14, lod), {
		SpreadAngle = Vector2.new(22, 22),
		Speed = NumberRange.new(14, 26),
	})
	Frost.puff(origin + dir * 0.6, 2, 0.9, nil, { EmissionDirection = Enum.NormalId.Front })
	Mesh.play("RingThin", {
		cf = Mesh.up(origin + dir * 0.6, dir),
		scale = Vector3.new(0.5, 3, 0.5),
		grow = Vector3.new(2.4, 0.2, 2.4),
		time = 0.16,
		hold = 0,
		color = el.Secondary,
		alpha = { 0.1, 1 },
	})
	Common.sound("BoltCast", origin)
	Common.sound("ShardCast", origin)
end

-- ===== flight =====

local heads: { [BasePart]: any } = setmetatable({}, { __mode = "k" }) :: any

function GlacierBolt.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local core =
		Common.part({ Size = Vector3.one * 0.3, Transparency = 1, CFrame = CFrame.lookAt(origin, origin + dir) })
	local c = Frost.crystal("GlacierSpike", Mesh.along(origin - dir * LEN * 0.55, dir, 0), LEN, 0.75)
	if c then
		Frost.flashIn(c)
		task.delay(0.26, function()
			GK.settle(c)
		end)
		heads[core] = c
	end
	-- the bright streak trailing it (white core, pale-blue rim, soft halo), set back behind the spearhead so the ice
	-- itself stays visible at its head
	Frost.sheath(core, LEN * 1.5, 0.55, el, 0.35)
	for _, a in ipairs(core:GetChildren()) do
		if a:IsA("Attachment") then
			a.Position += Vector3.new(0, 0, LEN * 0.8)
		end
	end
	local att = Instance.new("Attachment")
	att.Parent = core
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.45, 0)
	a0.Parent = core
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.45, 0)
	a1.Parent = core
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.FaceCamera = true
	trail.LightEmission = 0.6
	trail.LightInfluence = 0
	trail.Lifetime = 0.2
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.15 } })
	trail.Color = Common.seq(el.Core, el.Secondary, el.Primary)
	trail.Transparency = Common.nseq({ { 0, 0.15 }, { 1, 1 } })
	trail.Parent = core
	-- ice chips shed in its wake and a thin frost mist
	Common.emitter(att, {
		Texture = Common.Tex.Shard,
		Color = Common.seq(Frost.EDGE, Frost.ICE),
		LightEmission = 0.5,
		LightInfluence = 0.3,
		Rate = 30 * lod,
		Speed = NumberRange.new(1, 4),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -20, 0),
		Size = Common.nseq({ { 0, 0.35 }, { 1, 0.1 } }),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-200, 200),
		Lifetime = NumberRange.new(0.4, 0.6),
	})
	if lod > 0.3 then
		Common.emitter(
			att,
			Frost.mist({
				Rate = 16,
				LightEmission = 0.25,
				Speed = NumberRange.new(0.3, 1),
				Size = Common.nseq({ { 0, 0.6 }, { 1, 2 } }),
				Transparency = Common.nseq({ { 0, 0.6 }, { 0.5, 0.8 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.35, 0.5),
			})
		)
		Common.light(core, el.Light, 9, 0.9)
	end
	return core
end

function GlacierBolt.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	local core = entry.core
	core.CFrame = CFrame.lookAt(pos, pos + dir)
	local c = heads[core]
	if c and c.part.Parent then
		c.setBase(Mesh.along(pos - dir * LEN * 0.55, dir, os.clock() * 4))
	end
end

function GlacierBolt.stop(entry, _data)
	local core = entry.core
	local c = heads[core]
	heads[core] = nil
	if c then
		c.part:Destroy()
	end
	for _, d in ipairs(core:GetDescendants()) do
		if d:IsA("PointLight") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("ParticleEmitter") then
			d.Enabled = false
		end
	end
	Common.cleanup(core, 1)
end

-- ===== impact =====

function GlacierBolt.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		FR.overlay(data.victim, Common.element(data.spell).Primary)
	end
end

function GlacierBolt.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	Frost.shatter(point + normal * 0.4, normal, if budget.lod >= 0.5 then 5 else 3, 0.55, 18)
	Frost.puff(point + normal * 0.5, 2, 1.4, budget)
	if data.fizzle then -- out of range: it just shatters in the air
		return
	end
	Kit.starFlash(point + normal * 0.6, el.Core, 4, 2)
	local _, att = Common.anchor(Mesh.up(point + normal * 0.3, normal), 1.5)
	Frost.chips(att, budget:take("particles", 14), {
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(70, 70),
		Speed = NumberRange.new(10, 20),
	})
	GlacierBolt.late(entry or {}, data)
	Common.sound("BoltImpact", point)
	Common.sound("ShardImpact", point)
	Common.shake(0.15, 0.15, point, 30)
end

-- ===== the warning, then the giant spike (Forms/AfterBurst.luau, SpellStep) =====

local pending: { [string]: any } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. math.floor(data.point.X) .. ":" .. math.floor(data.point.Z)
end

-- where the spike stands: the ground under the point (a bolt that struck a body or a wall still bursts below it)
local function floorOf(point: Vector3): (Vector3, Vector3)
	local look = Ground.find(point + Vector3.yAxis, Vector3.yAxis, 8)
	if look then
		return look.position, look.normal
	end
	return FR.ground(point, 8)
end

function GlacierBolt.dark(data)
	local el = Common.element(data.spell)
	local floor, up = floorOf(data.point)
	local budget = Kit.budget.new(floor, Kit.isMine(data.caster))
	local delay: number = data.delay or 0.45
	local light = GK.warn(floor, up, data.radius or 5.5, delay, el, budget)
	pending[key(data)] = { light = light }
	Common.sound("PillarWarn", floor)
	Common.shake(0.1, delay, floor, 25)
	task.delay(delay + 1, function() -- safety: the burst never came
		local p = pending[key(data)]
		if p then
			pending[key(data)] = nil
			Kit.popLight(p.light, true)
		end
	end)
end

function GlacierBolt.burst(data)
	local el = Common.element(data.spell)
	local floor, up = floorOf(data.point)
	local r: number = data.radius or 5.5
	local mine = Kit.isMine(data.caster)
	for _, h in ipairs(data.hits or {}) do
		mine = mine or Kit.isMine(nil, h.victim)
	end
	local budget = Kit.budget.new(floor, mine)
	local p = pending[key(data)]
	pending[key(data)] = nil
	if p then
		Kit.popLight(p.light)
	end

	-- f0: a white flash on the ground, a short world dim, a star, a cold light
	Frost.groundFlash(floor, up, r * 1.6)
	Kit.starFlash(floor + up * 3, el.Core, 10, 2)
	Kit.stage({ from = floor, hold = 0.12, worldOnly = true, world = 0.2, tint = el.Light, desaturate = 0.1 })
	Kit.floorLight(floor, el.Light, r * 2.2, 2, 0.8, { budget = budget })
	Common.sound("PillarRise", floor)
	Common.sound("ShardImpact", floor)
	Common.shake(if mine then 0.45 else 0.2, 0.3, floor, 50)

	-- the ONE giant spike, near upright, with smaller shards round its foot
	local made = {}
	local tilt = Frost.outDir(up, math.random() * math.pi * 2)
	local main = GK.spike(
		"GlacierSpike",
		Mesh.along(floor - up * 0.8, (up + tilt * 0.12).Unit, math.random() * 6.28),
		12 + math.random() * 1.5,
		1.35
	)
	if main then
		table.insert(made, main)
	end
	Kit.afterFrames(2, function()
		local spin = math.random() * math.pi * 2
		local n = if budget.lod >= 0.5 then 5 else 3
		for i = 1, n do
			local a = spin + i / n * math.pi * 2
			local out = Frost.outDir(up, a)
			local e = math.rad(48 + math.random() * 18)
			local c = GK.spike(
				if i % 2 == 0 then "CrystalShardC" else "CrystalSpireB",
				Mesh.along(floor + out * (1.6 + math.random()) - up * 0.4, (out * math.cos(e) + up * math.sin(e)).Unit),
				2.4 + math.random() * 1.6,
				if i % 2 == 0 then 1.3 else 0.9
			)
			if c then
				table.insert(made, c)
			end
		end
	end)
	-- rock and dirt thrown high, dust rolling out, chips and streaks off the tip
	Kit.afterFrames(2, function()
		GK.foot(floor, up, 2, el, budget, { rocks = 7 })
		Earth.dustRoll(floor, up, r * 1.6, { color = GK.DUST, budget = budget })
	end)
	Kit.afterFrames(4, function()
		if main then
			Frost.streaks(main.tip(), 6, { dir = up, spread = 25, budget = budget })
			Kit.starFlash(main.tip(), GK.WHITE, 3, 2, { pop = false, streak = false })
		end
	end)
	task.delay(0.04, function()
		Frost.frostSheet(floor, up, r * 2.4, HOLD + 2, el)
	end)

	-- the hold: cold mist curling off the ice, a glint on the tip
	local _, mistAtt = Common.anchor(Mesh.up(floor + up * 2.5, up), HOLD + 1.5)
	mistAtt.Parent.Size = Vector3.new(4, 4, 4)
	local curl = Common.emitter(
		mistAtt.Parent,
		Frost.mist({
			LightEmission = 0.3,
			Size = Common.nseq({ { 0, 1.2 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.72 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 1),
			Acceleration = Vector3.new(0, -1.2, 0),
			Lifetime = NumberRange.new(1, 1.4),
			Rate = math.max(budget:take("particles", 14) / HOLD, 1),
		})
	)
	task.delay(0.8, function()
		if main and main.part.Parent then
			Kit.starFlash(main.tip(), GK.WHITE, 2, 2, { pop = false, streak = false })
		end
	end)
	task.delay(HOLD, function()
		curl.Enabled = false
	end)
	GK.release(made, HOLD, el, floor, mine)
end

-- ===== a struck body =====

function GlacierBolt.hit(point: Vector3, el, data)
	GK.hit(point, el, data)
end

return GlacierBolt
