-- Frostbite Bolt look (Epic wave 3, Frost + Shadow + Bolt = a Bolt made of Frostbite, Wizard Combo Spells §6; Slow +
-- Blind). Server: Forms/Bolt.luau (BoltFire / BoltEnd) + Forms/FrostbiteMist.luau option Mist, Shape "cling"
-- (SpellStep "mist" = the cold mist clings to the struck body, "bite" = every tick it bites someone). Colours: Config
-- Elements.Frostbite; family pieces in Fx/FrostbiteKit.luau. Reads as Frostbite (the Rare's cold dark mist with pale
-- ice edges) but is its own spell (W-038): a fast knot of cold darkness with a frozen comet tail.
--
-- In plain words, phase by phase:
--   charge   (pose "FrostbiteBolt": the right hand raised by the mouth, palm up, as if blowing on it; the left hand
--            low) a small knot of cold darkness gathers on the palm, frost specks drawn in, dark breath sinking off it.
--   release  (a straight, snapping throw) a 2-frame pale ice star, a short cone of dark mist and ice streaks.
--   flight   a dark knot with a thin pale-ice rim, wrapped in navy mist, a pale ice streak behind it (readable on a
--            dark floor), a frozen comet tail of thin dark mist with frost glints falling out of it.
--   impact   a cold dark blast (size ~1.1): star, see-through dark mist thrown out, ice chips, frost on the ground.
--   cling    (Mist "cling") on a body: a small cloud of the dark mist wraps round it and goes where it goes for
--            Mist.Duration s, a thin pale ring at its feet showing how far the cold reaches; anyone inside is bitten
--            (frost needles crust on them, more the longer they stay). On the ground: the cloud stays on the spot and
--            frost needles grow up out of it.
--   hit      dark mist and ice streaks off the body; it flashes cold indigo (once a second at most).
--
-- Interface: charge (Fx/Charge.luau OWN), muzzle / make / step / stop / impact / late (Fx/Bolt.luau Own), mist /
-- bite (SpellStep from Forms/FrostbiteMist), hit (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Void = require(script.Parent.Void)
local FK = require(script.Parent.FrostbiteKit)

local FrostbiteBolt = {}

local KNOT = 1.4 -- studs across, the knot of cold darkness

-- ===== charge =====

function FrostbiteBolt.charge(data, windUp: number)
	return FK.charge(data, windUp, {
		size = 0.9,
		where = function()
			return Void.palm(data.caster, 0.35, data.spell)
		end,
	})
end

-- ===== the bolt (Fx/Bolt.luau Own) =====

function FrostbiteBolt.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster))
	FK.star(origin, el, 4)
	local _, mz = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.2)
	Kit.flipBurst(
		mz,
		"SmokeRoll",
		3,
		FK.mist(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(22, 22),
			Speed = NumberRange.new(8, 14),
			Drag = 6,
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
			Lifetime = NumberRange.new(0.4, 0.55),
		}),
		{ budget = budget }
	)
	FK.streaks(origin, 10, { el = el, dir = dir, spread = 25, speed = { 30, 55 }, budget = budget })
	Common.sound("BoltCast", origin)
	Common.sound("ShardCast", origin)
end

function FrostbiteBolt.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster))
	-- the knot: a small near-black heart (not a shell), its pale rim drawn by particles round it
	local core = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * KNOT * 0.32,
		Color = Color3.fromRGB(8, 10, 20),
		Material = Enum.Material.SmoothPlastic,
		CFrame = CFrame.lookAt(origin, origin + dir),
	})
	local mid = Instance.new("Attachment")
	mid.Parent = core
	-- a pale ice glow just round the dark heart (the cold rim; thin, so the dark still reads)
	Common.emitter(mid, {
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Color = Common.seq(el.Secondary, el.Primary),
		LightEmission = 1,
		Size = NumberSequence.new(KNOT * 1.25),
		Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
		Rate = 30,
		ZOffset = -0.3,
	})
	-- cold dark mist wrapped tight round it (locked, so it stays a knot)
	Common.emitter(
		mid,
		FK.mist(el, {
			LockedToPart = true,
			Rate = 40,
			Size = Common.nseq({ { 0, KNOT * 0.9 }, { 1, KNOT * 0.6 } }),
			Transparency = Common.nseq({ { 0, 0.05 }, { 0.6, 0.2 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 0.8),
			RotSpeed = NumberRange.new(-200, 200),
			Lifetime = NumberRange.new(0.14, 0.2),
			ZOffset = 0.2,
		})
	)
	-- the frozen comet tail: thin dark mist left in the air, frost glints falling out of it
	Common.emitter(
		mid,
		FK.mist(el, {
			Rate = 40 * math.max(lod, 0.5),
			Speed = NumberRange.new(0.3, 1),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -1.5, 0),
			Size = Common.nseq({ { 0, KNOT * 0.8 }, { 1, KNOT * 1.6 } }),
			Lifetime = NumberRange.new(0.35, 0.5),
			ZOffset = -0.5,
		})
	)
	Common.emitter(
		mid,
		FK.glints(el, {
			Rate = 35 * lod,
			Speed = NumberRange.new(0.5, 2),
			Acceleration = Vector3.new(0, -6, 0),
			Lifetime = NumberRange.new(0.35, 0.6),
		})
	)
	-- the pale streak behind it (readable from the showcase camera on a dark floor)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.3, 0)
	a0.Parent = core
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.3, 0)
	a1.Parent = core
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.18
	trail.LightEmission = 1
	trail.Texture = Common.Tex.Swoosh
	trail.Color = Common.seq(FK.WHITE, el.Secondary, el.Primary)
	trail.Transparency = Common.nseq({ { 0, 0.15 }, { 1, 1 } })
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.25 } })
	trail.FaceCamera = true
	trail.Parent = core
	return core
end

function FrostbiteBolt.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	local core = entry.core
	core.CFrame = CFrame.lookAt(pos, pos + dir)
	core.Size = Vector3.one * KNOT * 0.32 * (1 + math.sin(os.clock() * 29) * 0.1)
end

function FrostbiteBolt.stop(entry, _data)
	entry.core.Transparency = 1
	Common.cleanup(entry.core, 0.7)
end

function FrostbiteBolt.impact(data, el, entry)
	local point: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then
		Kit.starFlash(point, el.Secondary, 2.5, 2, { pop = false, streak = false })
		Kit.flipBurst(point, "SmokeRoll", 2, FK.mist(el, { Size = Common.nseq({ { 0, 1 }, { 1, 2.5 } }) }))
		return
	end
	local victim = data.victim
	if entry and entry.overlaid then
		victim = nil
	elseif entry and victim then
		entry.overlaid = true
	end
	FK.burst(point, n, el, budget, { size = 1.1, victim = victim })
	Common.sound("OrbImpact", point)
	Common.sound("ShardImpact", point)
	Common.shake(0.2, 0.2, point, 35)
end

function FrostbiteBolt.late(entry, data)
	if data.victim and not entry.overlaid then
		entry.overlaid = true
		Kit.hitOverlay(data.victim, FK.OVERLAY, 0.35)
	end
end

-- ===== the clinging mist (Forms/FrostbiteMist "cling" / "spot", SpellStep) =====

function FrostbiteBolt.mist(data)
	local el = Common.element(data.spell)
	local victim: Model? = data.victim
	local r: number = data.radius or 4
	local duration: number = data.duration or 3
	local mine = Kit.isMine(data.caster, victim)
	if victim then
		local root = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			return
		end
		FK.cloud(el, {
			radius = r,
			height = data.height,
			duration = duration,
			follow = function()
				return if root.Parent then root.Position else nil
			end,
			ring = true,
			wisps = 4,
			mine = mine,
		})
		-- a cold breath clings to the body itself: mist pouring off its shoulders and arms
		local torso = (victim:FindFirstChild("UpperTorso") or root) :: BasePart
		local _, att = Common.anchor(torso.CFrame, duration + 1)
		local holder = att.Parent :: BasePart
		local off = Common.emitter(
			att,
			FK.mist(el, {
				Rate = 12,
				Size = Common.nseq({ { 0, 1 }, { 1, 2.6 } }),
				Speed = NumberRange.new(0.5, 1.5),
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, -2.5, 0),
				Lifetime = NumberRange.new(0.6, 0.9),
			})
		)
		local glint = Common.emitter(att, FK.glints(el, { Rate = 10 }))
		local t0 = os.clock()
		Kit.every(function()
			if not holder.Parent or not torso.Parent or os.clock() - t0 > duration then
				off.Enabled = false
				glint.Enabled = false
				return false
			end
			holder.CFrame = torso.CFrame
			return true
		end)
		Common.sound("CloudCast", root)
	else
		local at: Vector3 = data.point
		FK.cloud(el, {
			radius = r,
			at = at,
			height = data.height,
			duration = duration,
			needles = 0.6,
			ring = true,
			wisps = 3,
			mine = mine,
		})
		Common.sound("CloudCast", at)
	end
end

FrostbiteBolt.bite = FK.bite

-- ===== a struck body =====

function FrostbiteBolt.hit(point: Vector3, el, data)
	FK.hit(point, el, data)
end

return FrostbiteBolt
