-- Dark Flame Bolt look (Epic wave 2, Fire + Shadow + Bolt = a Bolt made of Dark Flame, Wizard Combo Spells §6; Long
-- Burn). Server: Forms/Bolt.luau (BoltFire / BoltEnd) + Forms/AfterBurst.luau with Follow (SpellStep "dark" = the
-- black fire clings to the struck body, "burst" = it flares off that body later, setting the bodies next to it
-- alight). Colours: Config Elements.DarkFlame; family pieces in Fx/DarkFlameKit.luau. Reads as Dark Flame (black
-- fire on a violet edge) but is its own spell (W-038): not a cone, a fast knot of black fire with a comet tail.
--
-- In plain words, phase by phase:
--   charge   (pose "DarkFlameBolt": the right hand drawn back low by the hip, palm up, the left hand forward) black
--            fire catches in the right palm round a pale violet heart, violet sparks sucked in, a wisp of black smoke.
--   release  (a sidearm throw) a 2-frame violet star, a thin violet slash along the throw, a dark puff.
--   flight   a knot of black fire round a small pale-violet heart, violet flame licking round its edge, a long
--            black-and-violet comet tail of flame and thin smoke, violet streak sparks shed behind.
--   impact   a black-fire blast (size ~1.1), violet cracks on the ground; the struck body flashes violet.
--   cling    (AfterBurst "dark") on a body: black fire keeps burning on it and grows over AfterBurst.Delay s, a
--            thin violet ring at its feet marks how far it will spread (the warning). On the ground: a patch of
--            black fire burns where it struck and grows the same way.
--   flare    (AfterBurst "burst") the clinging fire flares: a column of black fire bursts up off the body, a ring of
--            black flame rolls out over the floor to the radius, violet sparks; bodies it reaches catch alight.
--   hit      black fire licks off the body; it flashes violet (once a second at most).
--
-- Interface: charge (Fx/Charge.luau OWN), muzzle / make / step / stop / impact / late (Fx/Bolt.luau Own), dark /
-- burst (SpellStep), hit (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local DK = require(script.Parent.DarkFlameKit)

local DarkFlameBolt = {}

local KNOT = 1.5 -- studs across, the knot of black fire

local function merge(base, props)
	local c = table.clone(base)
	for k, v in pairs(props) do
		c[k] = v
	end
	return c
end

-- ===== charge =====

function DarkFlameBolt.charge(data, windUp: number)
	return DK.charge(data, windUp, {
		size = 1.1,
		where = function()
			return FR.palm(data.caster, data.spell, 0.4)
		end,
	})
end

-- ===== the bolt (Fx/Bolt.luau Own) =====

function DarkFlameBolt.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster))
	Kit.starFlash(origin, el.Primary, 4, 2, { core = el.Core })
	local _, mz = Common.anchor(CFrame.lookAt(origin, origin + dir), 1)
	DK.flipBurst(
		mz,
		DK.FLAME,
		3,
		DK.violet(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(25, 25),
			Speed = NumberRange.new(6, 10),
			Drag = 6,
			Acceleration = Vector3.new(0, 5, 0),
			Size = Common.nseq({ { 0, 1 }, { 1, 2.2 } }),
			Lifetime = NumberRange.new(0.22, 0.3),
		}),
		{ budget = budget }
	)
	DK.flipBurst(
		origin,
		"SmokeRoll",
		2,
		DK.smoke(el, {
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 4, 0),
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
			Lifetime = NumberRange.new(0.5, 0.7),
		}),
		{ budget = budget }
	)
	Common.sound("BoltCast", origin)
	Common.sound("FlameCast", origin)
end

function DarkFlameBolt.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster))
	local core = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * KNOT * 0.28,
		Color = el.Core,
		Material = Enum.Material.Neon,
		CFrame = CFrame.lookAt(origin, origin + dir),
	})
	local mid = Instance.new("Attachment")
	mid.Parent = core
	-- the knot: violet flame round the edge, black fire over it (locked to it so it stays a tight ball)
	Common.emitter(
		mid,
		DK.violet(el, {
			LockedToPart = true,
			Rate = 45,
			Size = Common.nseq({ { 0, KNOT * 1.05 }, { 1, KNOT * 0.7 } }),
			Transparency = Common.nseq({ { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 0.8),
			RotSpeed = NumberRange.new(-300, 300),
			Lifetime = NumberRange.new(0.12, 0.18),
		})
	)
	Common.emitter(
		mid,
		DK.black(el, {
			LockedToPart = true,
			Rate = 45,
			Size = Common.nseq({ { 0, KNOT * 0.8 }, { 1, KNOT * 0.55 } }),
			Transparency = Common.nseq({ { 0, 0.05 }, { 0.6, 0.2 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 0.8),
			RotSpeed = NumberRange.new(-300, 300),
			Lifetime = NumberRange.new(0.12, 0.18),
			ZOffset = 0.3,
		})
	)
	-- the comet tail: flame left behind in the air (not locked), black over violet, thin smoke, sparks
	Common.emitter(
		mid,
		DK.violet(el, {
			Rate = 60 * math.max(lod, 0.5),
			Speed = NumberRange.new(0.5, 1.5),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, 4, 0),
			Size = Common.nseq({ { 0, KNOT * 0.9 }, { 1, 0.2 } }),
			Lifetime = NumberRange.new(0.22, 0.32),
		})
	)
	Common.emitter(
		mid,
		DK.black(el, {
			Rate = 50 * math.max(lod, 0.5),
			Speed = NumberRange.new(0.5, 1.5),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, 4, 0),
			Size = Common.nseq({ { 0, KNOT * 0.7 }, { 1, 0.15 } }),
			Lifetime = NumberRange.new(0.2, 0.3),
			ZOffset = 0.2,
		})
	)
	if lod > 0.3 then
		Common.emitter(
			mid,
			DK.smoke(el, {
				Rate = 18,
				Speed = NumberRange.new(0.3, 1),
				Acceleration = Vector3.new(0, 3, 0),
				Size = Common.nseq({ { 0, KNOT * 0.8 }, { 1, KNOT * 2 } }),
				Lifetime = NumberRange.new(0.5, 0.8),
				ZOffset = -1,
			})
		)
	end
	Common.emitter(
		mid,
		DK.streaks(Common.seq(el.Core, el.Secondary, el.Primary), {
			Rate = 30 * lod,
			Speed = NumberRange.new(2, 6),
			SpreadAngle = Vector2.new(180, 180),
			Drag = 2,
			Lifetime = NumberRange.new(0.15, 0.3),
		})
	)
	-- a violet streak behind it (readable from the showcase camera on a dark floor)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.35, 0)
	a0.Parent = core
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.35, 0)
	a1.Parent = core
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.16
	trail.LightEmission = 1
	trail.Texture = Common.Tex.Swoosh
	trail.Color = Common.seq(el.Core, el.Primary)
	trail.Transparency = Common.nseq({ { 0, 0.2 }, { 1, 1 } })
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.3 } })
	trail.FaceCamera = true
	trail.Parent = core
	return core
end

function DarkFlameBolt.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	local core = entry.core
	local t = os.clock()
	core.CFrame = CFrame.lookAt(pos, pos + dir)
	core.Size = Vector3.one * KNOT * 0.28 * (1 + math.sin(t * 31) * 0.12)
end

function DarkFlameBolt.stop(entry, _data)
	entry.core.Transparency = 1
	Common.cleanup(entry.core, 0.6)
end

function DarkFlameBolt.impact(data, el, entry)
	local point: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then
		Kit.starFlash(point, el.Primary, 2.5, 2, { pop = false, streak = false })
		DK.flipBurst(point, "SmokeRoll", 2, DK.smoke(el, { Size = Common.nseq({ { 0, 1 }, { 1, 2.5 } }) }))
		return
	end
	DK.burst(point, n, el, budget, { size = 1.1 })
	local g = Ground.find(point + n, Vector3.yAxis, 5)
	if g then
		DK.scorch(g.position, g.normal, 4, el, budget, 2)
	end
	Common.sound("OrbImpact", point)
	Common.shake(0.2, 0.2, point, 35)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		FR.overlay(data.victim, el.Primary)
	end
end

function DarkFlameBolt.late(entry, data)
	if data.victim and not entry.overlaid then
		entry.overlaid = true
		FR.overlay(data.victim, Common.element(data.spell).Primary)
	end
end

-- ===== the cling and the flare (Forms/AfterBurst.luau with Follow, SpellStep) =====

local pending: { [Instance]: { any } } = setmetatable({}, { __mode = "k" }) :: any

function DarkFlameBolt.dark(data)
	local el = Common.element(data.spell)
	local delay: number = data.delay or 1
	local r: number = data.radius or 7
	local victim: Model? = data.victim
	local budget = Kit.budget.new(data.point, Kit.isMine(data.caster, victim))
	local torso = victim
		and (victim:FindFirstChild("UpperTorso") or victim:FindFirstChild("HumanoidRootPart")) :: BasePart?
	local holder: BasePart
	local follow: () -> Vector3?
	if torso then
		-- black fire clinging to the body: a box over the torso, moving with it
		holder = Common.part({ Size = Vector3.new(1.6, 2.2, 1), CFrame = torso.CFrame, Transparency = 1 })
		follow = function()
			return if torso.Parent then torso.Position else nil
		end
	else
		local gp, gn = FR.ground(data.point, 6)
		holder = Common.part({
			Size = Vector3.new(2.2, 0.4, 2.2),
			CFrame = CFrame.lookAt(gp + gn * 0.3, gp + gn * 0.3 + Vector3.new(0, 0, 1)),
			Transparency = 1,
		})
		follow = function()
			return gp + gn * 0.3
		end
	end
	Common.cleanup(holder, delay + 2)
	local fire = DK.burnOn(holder, el, { size = 1.4, rate = 16, lod = budget.lod })
	budget:take("emitters", #fire.emitters)
	-- a thin violet ring at the feet: how far it will spread (look rule 10)
	local ring = Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = el.Primary, Transparency = 0.55 })
	if ring then
		local s = ring.Size
		ring.Size = Vector3.new(s.X * r, s.Y * 2, s.Z * r)
		Common.cleanup(ring, delay + 1)
	end
	local t0 = os.clock()
	local entry = { fire = fire, holder = holder, ring = ring, follow = follow, done = false }
	Kit.every(function()
		if entry.done or not holder.Parent then
			return false
		end
		local p = follow()
		if not p then
			return false
		end
		local k = math.clamp((os.clock() - t0) / delay, 0, 1)
		holder.CFrame = if torso then CFrame.new(p) else holder.CFrame
		fire.scale(1 + k * 0.8 + math.sin(os.clock() * 18) * 0.08 * k)
		if ring then
			local g = Ground.find(p, Vector3.yAxis, 8)
			local floor = if g then g.position else p - Vector3.new(0, 3, 0)
			ring.CFrame = Mesh.up(floor + Vector3.new(0, 0.08, 0), Vector3.yAxis, (os.clock() - t0) * 0.8)
			ring.Transparency = 0.55 - 0.25 * k + 0.1 * math.sin(os.clock() * (8 + 20 * k))
		end
		return true
	end)
	Common.sound("FlameCast", follow() or data.point)
	local list = pending[data.caster]
	if not list then
		list = {}
		pending[data.caster] = list
	end
	table.insert(list, entry)
	task.delay(delay + 1, function() -- safety: if the flare never comes, the fire still goes out
		if not entry.done then
			entry.done = true
			fire.stop()
			if ring then
				Kit.fade(ring, 0.2)
			end
		end
	end)
end

function DarkFlameBolt.burst(data)
	local el = Common.element(data.spell)
	local r: number = data.radius or 7
	local list = pending[data.caster]
	local entry = list and table.remove(list, 1)
	local mine = Kit.isMine(data.caster)
	for _, h in ipairs(data.hits or {}) do
		mine = mine or Kit.isMine(nil, h.victim)
	end
	local budget = Kit.budget.new(data.point, mine)
	if entry and not entry.done then
		entry.done = true
		entry.fire.scale(0.6)
		task.delay(0.5, entry.fire.stop)
		if entry.ring then
			Kit.fade(entry.ring, 0.1, { thin = "XZ" })
		end
	end
	local g = Ground.find(data.point + Vector3.yAxis, Vector3.yAxis, 8)
	local floor = if g then g.position else data.point - Vector3.new(0, 3, 0)
	local n = if g then g.normal else Vector3.yAxis
	-- a column of black fire bursting up off the body / the spot
	local mid = floor + n * 2.5
	Kit.starFlash(mid, el.Primary, 6, 2, { core = el.Core })
	local _, up = Common.anchor(CFrame.lookAt(floor + n * 0.5, floor + n * 3), 2)
	DK.flipBurst(
		up,
		DK.FLAME,
		5,
		DK.violet(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(14, 14),
			Speed = NumberRange.new(14, 22),
			Drag = 3,
			Size = Common.nseq({ { 0, 2 }, { 0.5, 3.6 }, { 1, 2.2 } }),
			Lifetime = NumberRange.new(0.4, 0.55),
		}),
		{ budget = budget }
	)
	DK.flipBurst(
		up,
		DK.FLAME,
		4,
		DK.black(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(12, 12),
			Speed = NumberRange.new(12, 20),
			Drag = 3,
			Size = Common.nseq({ { 0, 1.6 }, { 0.5, 2.8 }, { 1, 1.6 } }),
			Lifetime = NumberRange.new(0.4, 0.55),
			ZOffset = 0.3,
		}),
		{ budget = budget }
	)
	-- a ring of black flame rolling out over the floor to the radius
	local jobsV, jobsB = {}, {}
	local count = if budget.lod >= 0.75 then 12 elseif budget.lod >= 0.4 then 8 else 5
	for i = 1, count do
		local a = i / count * math.pi * 2
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local p = floor + n * 0.8 + out * 1.2
		local cf = CFrame.lookAt(p, p + out + n * 0.15)
		table.insert(jobsV, { at = cf, n = 1 })
		table.insert(jobsB, { at = cf, n = 1 })
	end
	local roll = {
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(10, 5),
		Speed = NumberRange.new(r * 1.6, r * 2),
		Drag = 3.5,
		Acceleration = Vector3.new(0, 4, 0),
		Lifetime = NumberRange.new(0.45, 0.6),
	}
	local ring = Kit.budget.new(data.point, mine) -- (the rolling ring gets its own share)
	Kit.emitMany(
		DK.violet(el, merge(roll, { Size = Common.nseq({ { 0, 1.4 }, { 0.5, 2.6 }, { 1, 1.2 } }) })),
		jobsV,
		{ budget = ring, lanes = 2 }
	)
	Kit.emitMany(
		DK.black(el, merge(roll, { Size = Common.nseq({ { 0, 1 }, { 0.5, 2 }, { 1, 0.9 } }), ZOffset = 0.3 })),
		jobsB,
		{ budget = ring, lanes = 2 }
	)
	Mesh.play("RingThin", {
		cf = Mesh.up(floor + n * 0.12, n),
		scale = Vector3.new(0.8, 3, 0.8),
		grow = Vector3.new(r * 0.75, 0.2, r * 0.75),
		time = 0.32,
		hold = 0.05,
		color = el.Primary,
		alpha = { 0.15, 1 },
		dark = el.Dark,
	})
	task.delay(0.04, function()
		DK.sparks(mid, 22, { el = el, dir = n, spread = 80, speed = { 25, 50 }, gravity = 40, budget = budget })
	end)
	DK.scorch(floor, n, r * 0.9, el, budget, 2.5)
	Kit.floorLight(floor, el.Light, r * 1.4, 2, 0.45, { budget = budget })
	Common.sound("FlameCast", floor)
	Common.sound("OrbImpact", floor)
	Common.shake(if mine then 0.3 else 0.12, 0.2, floor, 40)
end

-- ===== a struck body (the bolt's, and the bodies the flare catches) =====

function DarkFlameBolt.hit(point: Vector3, el, data)
	DK.hit(point, el, data)
end

return DarkFlameBolt
