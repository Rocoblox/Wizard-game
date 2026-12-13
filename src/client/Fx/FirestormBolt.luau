-- Firestorm Bolt look (Epic wave 1, Fire + Wind + Bolt = a Bolt made of Firestorm, Wizard Combo Spells §6; Knockback +
-- Burn). Server: Forms/Bolt.luau (BoltFire / BoltEnd) + Forms/AfterBurst.luau (SpellStep "dark" = the whirl spins up,
-- "burst" = it blows outward). Colours: Config Elements.Firestorm; shared family pieces in Fx/FirestormKit.luau.
-- Reads as Firestorm (twisting flame ribbons, grey ash, a wall of fire wind pushing outward) but is its own spell
-- (W-038): not a ring round the caster, a spinning ball of fire wind thrown from the palm that leaves a fire whirl.
--
-- In plain words, phase by phase:
--   charge   (pose "FirestormBolt": the right hand circling at the shoulder, the left hand guarding) a small fire whirl
--            spins up on the right palm: flames corkscrewing round it, a thin flame ribbon, a white-hot heart, ash
--            and embers drawn in.
--   release  a 2-frame orange star at the palm, a cone of flame thrown forward, a thin pale ring punched along the
--            throw, a puff of ash.
--   flight   a ball of fire wind tumbling along: flames carried round the flight line as they stream back off a
--            white-hot heart, thin flame ribbons corkscrewing round it, an orange streak behind, a wake of flame
--            and grey ash, embers shed.
--   impact   the fire explosion (Kit.impact, a little under a Fireball's), a magma scorch; a struck body flashes.
--   whirl    (AfterBurst "dark") a fire whirl spins up out of the impact over AfterBurst.Delay s, growing, ash and
--            dust pulled in round its foot, a thin orange ring marking how far it will blow (the warning).
--   burst    (AfterBurst "burst") it blows apart outward: a skirt of flame and ash smoke rolling over the floor, a
--            ring of air, crescents of fire wind, embers, a spiral scorch; bodies caught are pushed out and flash.
--   hit      flames and a wind streak rip past the body along the push; it flashes deep orange.
--
-- Interface: charge (Fx/Charge.luau OWN), muzzle / make / step / stop / impact (Fx/Bolt.luau Own), dark / burst
-- (SpellStep), hit (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local FK = require(script.Parent.FirestormKit)

local FirestormBolt = {}

local BALL = 2.2 -- studs across, the ball of fire wind

-- ===== charge =====

function FirestormBolt.charge(data, windUp: number)
	return FK.palmCharge(data, windUp, { size = 1.3 })
end

-- ===== the bolt (Fx/Bolt.luau Own) =====

function FirestormBolt.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster))
	Kit.starFlash(origin, el.Primary, 4.5, 2, { core = el.Core })
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.5)
	Kit.flipBurst(att, "FireBurstHD", 4, {
		Color = Common.seq(el.Secondary, el.Primary),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(22, 22),
		Speed = NumberRange.new(14, 22),
		Drag = 6,
		Size = Common.nseq({ { 0, 1.2 }, { 1, 2.8 } }),
		Lifetime = NumberRange.new(0.25, 0.35),
		LightEmission = 0.5,
	}, { budget = budget })
	Common.burst(
		att,
		3,
		FK.ash({
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(35, 35),
			Speed = NumberRange.new(4, 8),
			Drag = 3,
			Size = Common.nseq({ { 0, 1 }, { 1, 2.6 } }),
			Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.4, 0.6),
		})
	)
	Mesh.play("RingThin", {
		cf = Mesh.up(origin + dir * 1.5, dir),
		scale = Vector3.new(0.6, 3, 0.6),
		grow = Vector3.new(2.6, 0.2, 2.6),
		vel = dir * 12,
		time = 0.18,
		hold = 0,
		color = el.Secondary,
		alpha = { 0.1, 1 },
	})
	Common.sound("BoltCast", origin)
	Common.sound("GustCast", origin)
end

type Ball = { spin: FK.Spinner, t: number, nextScorch: number }
local balls: { [BasePart]: Ball } = setmetatable({}, { __mode = "k" }) :: any

function FirestormBolt.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster))
	local core = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * BALL * 0.36,
		Color = el.Core,
		Material = Enum.Material.Neon,
		CFrame = CFrame.lookAt(origin, origin + dir),
	})
	-- the spin: flames carried round the flight line as they stream back off the ball (no mesh cage), thin
	-- ribbons of flame corkscrewing round it
	local spin = FK.spinFire(el, {
		spin = 16,
		life = 12,
		alpha = 0.5,
		ribbons = if lod >= 0.5 then 2 else 1,
		climb = 3,
		rings = {
			{
				y = 0.3,
				r = 0.38,
				n = if lod >= 0.75 then 3 else 2,
				props = FK.whirlFlame(el, BALL * 0.55, -BALL * 3.5, { 0.22, 0.3 }, 18 * math.max(lod, 0.5)),
			},
		},
	})
	-- the orange streak behind it
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.5, 0)
	a0.Parent = core
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.5, 0)
	a1.Parent = core
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.18
	trail.LightEmission = 1
	trail.Texture = Common.Tex.Swoosh
	trail.Color = Common.seq(el.Core, el.Primary)
	trail.Transparency = Common.nseq({ { 0, 0.15 }, { 1, 1 } })
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.3 } })
	trail.FaceCamera = true
	trail.Parent = core
	local mid = Instance.new("Attachment")
	mid.Parent = core
	-- the wake: flame, grey ash, embers
	Common.emitter(
		mid,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 55 * math.max(lod, 0.5),
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(180, 180),
			Size = Common.nseq({ { 0, 1.6 }, { 1, 0.5 } }),
			Lifetime = NumberRange.new(0.18, 0.28),
			LightEmission = 0.45,
		})
	)
	Common.emitter(
		mid,
		FK.ash({
			Rate = 26 * math.max(lod, 0.4),
			Speed = NumberRange.new(0.3, 1.5),
			Size = Common.nseq({ { 0, 1 }, { 1, 2.6 } }),
			Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.35, 0.55),
			RotSpeed = NumberRange.new(-200, 200),
		})
	)
	Common.emitter(
		mid,
		FR.embers(el, {
			Rate = 30 * lod,
			Speed = NumberRange.new(1, 4),
			SpreadAngle = Vector2.new(180, 180),
			Drag = 2,
			Lifetime = NumberRange.new(0.3, 0.5),
		})
	)
	balls[core] = { spin = spin, t = 0, nextScorch = 0 }
	return core
end

function FirestormBolt.step(entry, pos: Vector3, dir: Vector3, dt: number)
	local core = entry.core
	core.CFrame = CFrame.lookAt(pos, pos + dir)
	local b = balls[core]
	if not b then
		return
	end
	b.t += dt
	-- the spin turns round the flight line (its Y axis along it), tumbling a little
	b.spin.place(Mesh.along(pos, dir) * CFrame.Angles(math.sin(b.t * 9) * 0.15, 0, 0), BALL * 1.2, BALL, dt)
	b.nextScorch -= dt
	if b.nextScorch <= 0 then -- flying low: a faint scorch on the floor under it
		b.nextScorch = 0.07
		local g = Ground.find(pos, Vector3.yAxis, 4)
		if g then
			Ground.scorch(g.position, g.normal, 1.8, 0.8, 0.7)
		end
	end
end

function FirestormBolt.stop(entry, _data)
	local b = balls[entry.core]
	if b then
		balls[entry.core] = nil
		b.spin.off()
		Common.cleanup(b.spin.part, 0.3)
	end
	entry.core.Transparency = 1
	Common.cleanup(entry.core, 0.5)
end

function FirestormBolt.impact(data, el, entry)
	local point: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	if data.fizzle then
		Kit.starFlash(point, el.Primary, 3, 2, { pop = false, streak = false })
		Common.burst(select(2, Common.anchor(CFrame.new(point), 1.5)), 4, FK.ash({}))
		return
	end
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.impact(point, {
		el = el,
		normal = n,
		size = 1.1,
		mine = mine,
		mark = "magma",
		markOpts = { coolTime = 1.8 },
		sound = "OrbImpact",
		shake = 0.25,
	})
	Kit.slash(CFrame.lookAt(point + n * 1.2, point + n * 1.2 + (if entry then entry.dir else -n)), {
		el = el,
		size = 6,
		time = 0.18,
		sweep = 1.3,
		budget = budget,
	})
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		FR.overlay(data.victim, el.Primary)
	end
end

function FirestormBolt.late(entry, data)
	if data.victim and not entry.overlaid then
		entry.overlaid = true
		FR.overlay(data.victim, Common.element(data.spell).Primary)
	end
end

-- ===== the fire whirl and its blow-out (Forms/AfterBurst.luau, SpellStep) =====

local whirls: { [string]: any } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. math.floor(data.point.X) .. ":" .. math.floor(data.point.Z)
end

function FirestormBolt.dark(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local r: number = data.radius or 9
	local delay: number = data.delay or 0.4
	local look = Ground.find(point + Vector3.yAxis, Vector3.yAxis, 6)
	local floor = if look then look.position else point
	local up = if look then look.normal else Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	-- the whirl spins up out of the impact, growing over the delay
	local w = FK.whirl(el, {
		where = function()
			return floor
		end,
		time = delay + 0.6,
		height = 9,
		width = 4.5,
		grow = delay,
		lod = budget.lod,
		spin = 13,
	})
	-- ash and dust pulled in round its foot
	local holder = Common.anchor(CFrame.new(floor + up * 0.6), delay + 2)
	holder.Size = Vector3.new(r * 1.6, 0.4, r * 1.6)
	local inward = Common.emitter(
		holder,
		FK.ash({
			Shape = Enum.ParticleEmitterShape.Cylinder,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
			Speed = NumberRange.new(r * 1.4, r * 1.8),
			Size = Common.nseq({ { 0, r * 0.25 }, { 1, r * 0.12 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.45 }, { 1, 0.85 } }),
			Lifetime = NumberRange.new(delay * 0.7, delay),
			Rate = 26 * math.max(budget.lod, 0.5),
		})
	)
	budget:take("emitters", 1)
	-- a thin orange ring marks how far it will blow (look rule 10)
	local ring = Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = el.Primary, Transparency = 0.45 })
	if ring then
		local s = ring.Size
		ring.Size = Vector3.new(s.X * r, s.Y * 2, s.Z * r)
		ring.CFrame = Mesh.up(floor + up * 0.08, up)
		Common.cleanup(ring, delay + 1)
	end
	local light = Kit.floorLight(floor, el.Light, r * 1.4, 2.2, 0.4, { grow = delay, budget = budget })
	Common.sound("GustCast", floor)
	Common.sound("FlameCast", floor)
	whirls[key(data)] = { whirl = w, inward = inward, ring = ring, light = light }
	task.delay(delay + 1, function() -- safety: if the burst never comes, the whirl still ends
		local p = whirls[key(data)]
		if p then
			whirls[key(data)] = nil
			p.whirl.stop()
			p.inward.Enabled = false
			if p.ring then
				Kit.fade(p.ring, 0.2)
			end
		end
	end)
end

function FirestormBolt.burst(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local r: number = data.radius or 9
	local look = Ground.find(point + Vector3.yAxis, Vector3.yAxis, 6)
	local floor = if look then look.position else point
	local n = if look then look.normal else Vector3.yAxis
	local mine = Kit.isMine(data.caster)
	for _, h in ipairs(data.hits or {}) do
		mine = mine or Kit.isMine(nil, h.victim)
	end
	local budget = Kit.budget.new(point, mine)
	local p = whirls[key(data)]
	whirls[key(data)] = nil
	if p then
		p.whirl.flare()
		p.inward.Enabled = false
		if p.ring then
			Kit.fade(p.ring, 0.1)
		end
		Kit.popLight(p.light)
	end
	FK.blowOut(floor, n, r, el, budget, { time = 0.28 })
	FK.scorch(floor, n, r, el, 2.5)
	Ground.scorch(floor, n, r * 1.2, 3, 0.4)
	Common.sound("SlamImpact", floor)
	Common.shake(if mine then 0.4 else 0.18, 0.25, floor, 45)
end

-- ===== a struck body (the bolt's, and the bodies the blow-out catches) =====

function FirestormBolt.hit(point: Vector3, el, data)
	FK.hit(point, el, data)
end

return FirestormBolt
