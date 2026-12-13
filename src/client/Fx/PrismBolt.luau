-- Prism Bolt look (Epic wave 4, Frost + Light + Bolt: "fast, dodgeable projectile, made of Prism"; Slow, Heal).
-- Server: Forms/Bolt.luau (BoltFire / BoltEnd) + option Split (Forms/PrismSplit.luau fromBolt: where it strikes, its
-- light splits into a fan of beams; SpellStep "split"). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md).
-- Prism's palette and recipe (Fx/PrismKit.luau, from the Rare Prism), its own shape: not a crystal hanging in the air
-- (the Rare), a shard of clear ice thrown spinning, with white light caught inside it.
--
-- In plain words, phase by phase:
--   charge   (pose "PrismBolt" = the Rare's: palm up at the shoulder) a clear crystal grows on the palm out of light
--            motes drawn into it; gold glints catch in it.
--   release  (the fingers flick it forward) a small white-gold star, a thin ring, glints.
--   flight   the crystal (PrismCrystal, real clear ice) spinning point first; a white-hot line of light inside it
--            (a short sheath: readable on the dark floor), a thin white trail cooling to ice cyan, glitter in its wake.
--   impact   a white star; the crystal bursts into ice chips and lit motes.
--   split    (the new behaviour) out of the strike a fan of thin beams snaps out at full length (cyan, white, gold:
--            the cold-to-warm fan), each with faint cold / warm fringes; each ends in a small star and sparks, a
--            struck body flashes ice blue. They hold ~0.3 s and thin away.
--   hit      the body flashes ice blue (once a second), a white star, glints and ice chips.
--
-- Interface: charge (Fx/Charge.luau OWN), muzzle / make / step / stop / late / impact (Fx/Bolt.luau Own), split
-- (SpellStep), hit (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Radiance = require(script.Parent.Radiance)
local FR = require(script.Parent.FireReactions)
local PK = require(script.Parent.PrismKit)

local PrismBolt = {}

local LEN = 2.2 -- studs long, the flying crystal

-- ===== charge =====

function PrismBolt.charge(data, windUp: number)
	return PK.charge(data, windUp, {
		point = function(ch: Model): Vector3?
			return FR.palm(ch, data.spell, 0.7)
		end,
		length = 1.4,
	})
end

-- ===== release =====

function PrismBolt.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, el.Secondary, 3, 2, { pop = false })
	Mesh.play("RingThin", {
		cf = Mesh.up(origin + dir * 0.6, dir),
		scale = Vector3.new(0.4, 2.5, 0.4),
		grow = Vector3.new(2.2, 0.2, 2.2),
		time = 0.15,
		hold = 0,
		color = PK.ICE,
		alpha = { 0.2, 1 },
	})
	Radiance.glints(origin, 5, el, { lod = lod, speed = { 6, 14 } })
	Common.sound("BoltCast", origin)
	Common.sound("ShardCast", origin)
end

-- ===== flight =====

local crystals: { [BasePart]: any } = setmetatable({}, { __mode = "k" }) :: any

function PrismBolt.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local core =
		Common.part({ Size = Vector3.one * 0.3, Transparency = 1, CFrame = CFrame.lookAt(origin, origin + dir) })
	-- 1. the clear crystal, point first
	local c = PK.crystal(Mesh.along(origin - dir * LEN * 0.5, dir, 0), LEN, 1)
	if c then
		PK.flashIn(c)
		crystals[core] = c
	end
	-- 2. the light caught inside it: a short white-hot sheath with a warm rim
	Kit.beam(
		(function()
			local a = Instance.new("Attachment")
			a.Position = Vector3.new(0, 0, LEN * 0.45)
			a.Parent = core
			return a
		end)(),
		(function()
			local a = Instance.new("Attachment")
			a.Position = Vector3.new(0, 0, -LEN * 0.45)
			a.Parent = core
			return a
		end)(),
		{ core = PK.WHITE, color = el.Secondary, width = 0.2, halo = 3, alpha = 0.15, taper = 0.5 }
	)
	local att = Instance.new("Attachment")
	att.Parent = core
	Common.emitter(att, { -- the soft glow carrying its size on the dark floor
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 20,
		Color = Common.seq(PK.WHITE, el.Primary),
		LightEmission = 0.8,
		Size = NumberSequence.new(2.6),
		Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.15),
		ZOffset = -0.5,
	})
	-- 3. a thin white trail cooling to ice cyan
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.22, 0)
	a0.Parent = core
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.22, 0)
	a1.Parent = core
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.FaceCamera = true
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.Lifetime = 0.18
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.1 } })
	trail.Color = Common.seq(PK.WHITE, PK.ICE, el.Primary)
	trail.Transparency = Common.nseq({ { 0, 0.05 }, { 1, 1 } })
	trail.Parent = core
	-- 4. glitter left hanging in its wake, a few gold glints
	Common.emitter(att, Frost.glitterProps({ Rate = 28 * lod, Speed = NumberRange.new(0.5, 2) }))
	Common.emitter(att, {
		Texture = Common.Tex.Spark4,
		Color = Common.seq(PK.WHITE, el.Secondary),
		LightEmission = 1,
		Rate = 10 * lod,
		Size = Common.nseq({ { 0, 0 }, { 0.3, 0.5 }, { 1, 0 } }),
		Speed = NumberRange.new(0.5, 1.5),
		Lifetime = NumberRange.new(0.2, 0.35),
	})
	if lod > 0.3 then
		Common.light(core, el.Light, 9, 1)
	end
	return core
end

function PrismBolt.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	local core = entry.core
	local t = os.clock()
	core.CFrame = CFrame.lookAt(pos, pos + dir)
	local c = crystals[core]
	if c and c.part.Parent then
		c.setBase(Mesh.along(pos - dir * LEN * 0.5, dir, t * 14))
	end
end

function PrismBolt.stop(entry, _data)
	local core = entry.core
	local c = crystals[core]
	crystals[core] = nil
	if c and c.part.Parent then
		c.part:Destroy()
	end
	for _, d in ipairs(core:GetDescendants()) do
		if d:IsA("PointLight") or d:IsA("Trail") or d:IsA("Beam") then
			d.Enabled = false
		elseif d:IsA("ParticleEmitter") then
			d.Enabled = false
			if d.LockedToPart then
				d:Clear()
			end
		end
	end
	Common.cleanup(core, 1)
end

-- ===== impact =====

function PrismBolt.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		FR.overlay(data.victim, PK.OVERLAY)
	end
end

function PrismBolt.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then -- out of range: it breaks up into glitter
		Radiance.motes(point, 10, el, { budget = budget })
		Frost.puff(point, 1, 1.2, budget, { Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }) })
		return
	end
	PrismBolt.late(entry or {}, data)
	Kit.starFlash(point + normal * 0.3, PK.WHITE, 4, 2)
	Kit.starFlash(point + normal * 0.3, el.Secondary, 5.5, 3, { pop = false })
	PK.shatter(point + normal * 0.4, 6, 0.7, el, budget)
	if not data.victim and normal.Y > 0.6 then
		Kit.groundMark("frost", point, normal, 3.5, { el = el, life = 2.2, budget = budget })
	end
	Kit.floorLight(point, el.Light, 10, 1.4, 0.35, { budget = budget })
	Common.sound("BoltImpact", point)
	Common.shake(0.15, 0.15, point, 30)
end

-- ===== the split (Forms/PrismSplit.luau fromBolt, SpellStep) =====

-- data: caster, spell, from, ends, hits = { { victim, point, beam, outcome } }
function PrismBolt.split(data)
	local el = Common.element(data.spell)
	local from: Vector3 = data.from
	local ends: { Vector3 } = data.ends or {}
	local mine = Kit.isMine(data.caster)
	for _, h in ipairs(data.hits or {}) do
		mine = mine or Kit.isMine(nil, h.victim)
	end
	local budget = Kit.budget.new(from, mine)
	Radiance.flare(from, el, 5, { budget = budget, frames = 2 })
	Common.sound("BeamFire", from)
	local struck: { [number]: Vector3 } = {}
	for _, h in ipairs(data.hits or {}) do
		if h.point then
			struck[h.beam] = h.point
		end
	end
	for i, e in ipairs(ends) do
		local col = PK.fanColor(i, #ends)
		local to = struck[i] or e
		local r = PK.ray(from, from, col, { width = 0.22, time = 0.3 })
		-- snaps out at full length in two frames
		Kit.afterFrames(1, function()
			r.set(from, from:Lerp(e, 0.6))
		end)
		Kit.afterFrames(2, function()
			r.set(from, e)
			PK.strike(to, (from - to).Unit, col, budget, 0.8)
		end)
	end
	Common.shake(if mine then 0.2 else 0.08, 0.15, from, 35)
end

-- ===== a struck body =====

function PrismBolt.hit(point: Vector3, el, data)
	PK.hit(point, el, data)
end

return PrismBolt
