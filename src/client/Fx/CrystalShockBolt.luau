-- Crystal Shock Bolt look (Epic wave 2, Bolt + Frost + Lightning: "fast, dodgeable projectile, made of Crystal Shock";
-- Slow, Shock). Server: Forms/Bolt.luau with option Crystals (Forms/ShockCrystals.luau, Shape "cluster": a small
-- cluster of shock crystals bursts up where it strikes and shocks whoever touches it). Epic waves brief
-- (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Crystal Shock's palette and pieces (Fx/CrystalShockKit.luau), its own
-- shape: a spear-point of clear quartz ice with blue-white current running up inside it, shot point first.
--
-- In plain words, phase by phase:
--   charge   (pose "CrystalShockBolt": the right palm turned up at the chest, the left hand cupped over it) a quartz
--            point with two small crystals at its foot grows on the palm out of frost motes; current crawls up the
--            forearm and snaps between its points, and flickers inside it.
--   release  (the right arm thrown straight out) a white and a gold star at the palm, a thin electric ring, a
--            spray of gold sparks, a crack.
--   flight   the real ice point flies tip first (the ShockCrystal mesh, lit from inside), current running up
--            inside it in jolts, a white-hot spark at its tip, a thin cyan frost trail plus a bright blue-white
--            streak behind it (readable on the dark floor), little arcs snapping off it, glitter shed.
--   impact   a white + gold star, an electric ring over the ground, frost, ice chips, gold sparks; then the cluster
--            of crystals punches up there (the server's Crystals) and hums with current until it pops.
--   hit      the body flashes electric blue with current crawling over it (once a second at most), ice chips.
--
-- Interface: charge (Fx/Charge.luau OWN), muzzle / make / step / stop / impact / late (Fx/Bolt.luau Own),
-- crystals / touch (SpellStep from Forms/ShockCrystals), hit(point, el, data) (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)
local CSK = require(script.Parent.CrystalShockKit)

local CrystalShockBolt = {}

local LEN = 2.6 -- the flying point's length (studs): big enough to read from the showcase camera
local WHITE = CSK.WHITE
local ARC = CSK.ARC

local points: { [BasePart]: any } = setmetatable({}, { __mode = "k" }) :: any

-- ===== charge =====

function CrystalShockBolt.charge(data, windUp: number)
	return CSK.palmCharge(data, windUp, { length = 0.95, side = 2 })
end

-- ===== release =====

function CrystalShockBolt.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, WHITE, 2.4, 2, { pop = false })
	Kit.starFlash(origin, el.Secondary, 3.5, 2)
	Shock.ring(origin + dir * 0.5, dir, 0.4, 2.6, 0.16, { color = el.Secondary })
	Kit.sparks(origin, 10, { el = el, core = WHITE, color = el.Secondary, dir = dir, spread = 25, budget = budget })
	Common.arc(origin, origin + dir * 3 + CSK.randomUnit() * 0.6, ARC, 0.12, 0.07, nil, 4)
	Common.sound("BoltCast", origin)
	Common.sound("ZapCharge", origin)
end

-- ===== flight =====

function CrystalShockBolt.make(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	local lod = budget.lod
	local core =
		Common.part({ Size = Vector3.one * 0.3, Transparency = 1, CFrame = CFrame.lookAt(origin, origin + dir) })
	local att = Instance.new("Attachment")
	att.Parent = core
	-- the white-hot spark at its tip
	local tipAtt = Instance.new("Attachment")
	tipAtt.Position = Vector3.new(0, 0, -LEN * 0.45)
	tipAtt.Parent = core
	Common.emitter(tipAtt, {
		Texture = Common.Tex.Spark4,
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 1.1 }, { 1, 0 } }),
		Lifetime = NumberRange.new(0.05, 0.07),
		Rate = 60,
		Speed = NumberRange.new(0),
		Rotation = NumberRange.new(0, 90),
		LockedToPart = true,
	})
	-- a thin cyan frost trail and a bright blue-white streak behind it
	Frost.trail(core, 0.45, 0.18, 0)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.3, 0)
	a0.Parent = core
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.3, 0)
	a1.Parent = core
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.FaceCamera = true
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.Lifetime = 0.2
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.15 } })
	trail.Color = Common.seq(WHITE, ARC, el.Primary)
	trail.Transparency = Common.nseq({ { 0, 0.15 }, { 1, 1 } })
	trail.Parent = core
	-- glitter shed off it
	Common.emitter(
		att,
		Frost.glitterProps({
			Rate = 30 * math.max(lod, 0.4),
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(180, 180),
			Lifetime = NumberRange.new(0.25, 0.4),
		})
	)
	if lod > 0.3 then
		Common.light(core, el.Light, 10, 1.2)
	end
	-- the real ice point (its foot behind, its tip leading)
	local c = CSK.crystal(origin - dir * LEN * 0.55, dir, LEN, 0.85)
	if c then
		Frost.flashIn(c)
	end
	points[core] = { c = c, spin = math.random() * 6.28, lod = lod }
	return core
end

function CrystalShockBolt.step(entry, pos: Vector3, dir: Vector3, dt: number)
	local core = entry.core
	core.CFrame = CFrame.lookAt(pos, pos + dir)
	local p = points[core]
	if not p then
		return
	end
	p.spin += dt * 9
	if p.c and p.c.part.Parent then
		p.c.setBase(Mesh.along(pos - dir * LEN * 0.55, dir, p.spin))
	end
	local t = os.clock()
	if t >= (entry.nextArc or 0) then
		entry.nextArc = t + 0.05 + math.random() * 0.05
		if p.c and math.random() < 0.5 then
			CSK.current(p.c, nil, false)
		end
		local out = (CSK.randomUnit() - dir * 0.6).Unit
		local from = pos - dir * math.random() * LEN * 0.6
		Common.arc(from, from + out * (1.2 + math.random() * 1.2), ARC, 0.09, 0.06, nil, 3)
	end
end

function CrystalShockBolt.stop(entry, _data)
	local core = entry.core
	local p = points[core]
	points[core] = nil
	if p and p.c and p.c.part.Parent then
		p.c.part:Destroy()
	end
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("PointLight") or c:IsA("Trail") then
			c.Enabled = false
		elseif c:IsA("ParticleEmitter") and c.LockedToPart then
			c:Clear()
		end
	end
	Common.cleanup(core, 1)
end

-- ===== impact =====

function CrystalShockBolt.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		CSK.overlay(data.victim, Common.element(data.spell))
	end
end

function CrystalShockBolt.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then -- out of range: the point shatters harmlessly
		local _, att = Common.anchor(CFrame.new(point), 1.2)
		Frost.chips(att, budget:take("particles", 10), { Speed = NumberRange.new(4, 10) })
		Shock.spark(point, 1.5, 2, ARC)
		return
	end
	CSK.burst(point, normal, el, 1, budget)
	CrystalShockBolt.late(entry or {}, data)
	Common.sound("BoltImpact", point)
	Common.shake(0.15, 0.15, point, 30)
end

-- ===== the standing crystals, a struck body =====

CrystalShockBolt.crystals = CSK.field
CrystalShockBolt.touch = CSK.touch

function CrystalShockBolt.hit(point: Vector3, el, data)
	CSK.hit(point, el, data)
end

return CrystalShockBolt
