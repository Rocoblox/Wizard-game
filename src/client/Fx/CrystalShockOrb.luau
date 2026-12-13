-- Crystal Shock Orb look (Epic wave 2, Frost + Lightning + Orb: "slow big ball, explodes on impact, made of Crystal
-- Shock"; Slow, Shock). Server: Forms/Bolt.luau (Look Orb, Explode) with option Crystals (Forms/ShockCrystals.luau,
-- Shape "scatter": its crystals are thrown out and stick in the ground round the blast as shock crystals). Epic waves
-- brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Crystal Shock's palette and pieces (Fx/CrystalShockKit.luau), its
-- own shape: not a glowing ball but a slowly turning geode, a star of real quartz crystals round a small white-hot
-- heart, current leaping between their points.
--
-- In plain words, phase by phase:
--   charge   (pose "CrystalShockOrb": both palms facing each other at the chest, then drawn back to one side) a geode
--            of crystals grows and turns between the palms out of frost motes; arcs snap from each hand into it.
--   release  (both palms shoved forward) a white and a gold star, an electric ring, sparks.
--   flight   the geode rolls slowly through the air: eight real ice crystals pointing out of a small white-hot heart,
--            current running up inside them, arcs leaping tip to tip and to the heart, glitter and a frost trail
--            behind it, a cold light on the floor under it.
--   impact   the heart lets go: a big white + gold star, a short world dim (0.12 s, world only), an electric ring
--            over the ground, frost, chips, gold sparks; the crystals are flung out (white seeds streaking to their
--            spots) and stick in the ground round the blast (the server's Crystals), humming with current.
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

local CrystalShockOrb = {}

local WHITE = CSK.WHITE
local ARC = CSK.ARC
local ARMS = 8 -- crystals in the geode
local ARM_LEN = 2.6

local geodes: { [BasePart]: any } = setmetatable({}, { __mode = "k" }) :: any

-- directions spread evenly over a sphere (a golden spiral)
local function spread(n: number): { Vector3 }
	local out = {}
	for i = 1, n do
		local y = 1 - (i - 0.5) / n * 2
		local r = math.sqrt(1 - y * y)
		local a = i * 2.39996
		out[i] = Vector3.new(math.cos(a) * r, y, math.sin(a) * r)
	end
	return out
end

-- ===== charge =====

function CrystalShockOrb.charge(data, windUp: number)
	return CSK.bothCharge(data, windUp, { size = 2.4, count = 6 })
end

-- ===== release =====

function CrystalShockOrb.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, WHITE, 3, 2, { pop = false })
	Kit.starFlash(origin, el.Secondary, 5, 2)
	Shock.ring(origin + dir, dir, 0.8, 4, 0.2, { color = el.Secondary })
	Kit.sparks(origin, 12, { el = el, core = WHITE, color = el.Secondary, dir = dir, spread = 40, budget = budget })
	Common.sound("OrbCast", origin)
	Common.sound("ZapCharge", origin)
end

-- ===== flight =====

function CrystalShockOrb.make(origin: Vector3, _dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	local lod = budget.lod
	local core = Common.part({ -- the small white-hot heart (the crystals carry the size)
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.7,
		CFrame = CFrame.new(origin),
		Color = WHITE,
		Material = Enum.Material.Neon,
		Transparency = 0.1,
	})
	local att = Instance.new("Attachment")
	att.Parent = core
	Common.emitter(att, { -- the soft cold glow round the heart
		Texture = Common.Tex.Glow,
		Color = Common.seq(el.Light, el.Primary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 3.4 }, { 1, 4 } }),
		Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.12, 0.16),
		Rate = 30,
		Speed = NumberRange.new(0),
		LockedToPart = true,
		ZOffset = -1,
	})
	Common.emitter(
		att,
		Frost.glitterProps({
			Shape = Enum.ParticleEmitterShape.Sphere,
			Rate = 40 * math.max(lod, 0.4),
			Speed = NumberRange.new(0.5, 2),
			Lifetime = NumberRange.new(0.3, 0.5),
		})
	)
	Frost.trail(core, 1.6, 0.3, 0.2)
	if lod > 0.3 then
		Common.light(core, el.Light, 14, 1.4)
	end
	local dirs = spread(ARMS)
	local arms = {}
	for i, d in ipairs(dirs) do
		local c = CSK.crystal(origin + d * 0.2, d, ARM_LEN * (0.8 + (i % 3) * 0.12), 0.9)
		if c then
			Frost.flashIn(c)
			arms[i] = c
		end
	end
	geodes[core] = { arms = arms, dirs = dirs, spin = 0, lod = lod, el = el }
	return core
end

function CrystalShockOrb.step(entry, pos: Vector3, dir: Vector3, dt: number)
	local core = entry.core
	core.CFrame = CFrame.new(pos)
	local g = geodes[core]
	if not g then
		return
	end
	g.spin += dt
	local turn = CFrame.Angles(g.spin * 1.3, g.spin * 0.8, 0)
	for i, c in pairs(g.arms) do
		if c.part.Parent then
			local d = turn:VectorToWorldSpace(g.dirs[i])
			c.setBase(Mesh.along(pos + d * 0.2, d, i))
		end
	end
	local t = os.clock()
	if t >= (entry.nextArc or 0) then
		entry.nextArc = t + 0.05 + math.random() * 0.05
		local a = g.arms[math.random(1, ARMS)]
		local b = g.arms[math.random(1, ARMS)]
		if a and b and a ~= b and a.part.Parent and b.part.Parent then
			Shock.bolt(a.tip(), b.tip(), 0.22, 0.08, false, ARC)
		end
		if a and a.part.Parent and math.random() < 0.6 then
			CSK.current(a, nil, false)
		end
		if math.random() < 0.4 then -- an arc off the back
			local out = (CSK.randomUnit() - dir * 0.8).Unit
			Common.arc(pos, pos + out * (ARM_LEN + 1.2), ARC, 0.1, 0.06, nil, 4)
		end
	end
end

function CrystalShockOrb.stop(entry, _data)
	local core = entry.core
	local g = geodes[core]
	geodes[core] = nil
	if g then
		for _, c in pairs(g.arms) do
			if c.part.Parent then
				c.part:Destroy()
			end
		end
	end
	core.Transparency = 1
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

function CrystalShockOrb.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		CSK.overlay(data.victim, Common.element(data.spell))
	end
end

function CrystalShockOrb.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	local _, spell = Common.element(data.spell)
	local radius = (spell.Explode and spell.Explode.Radius) or 11
	CSK.burst(point, normal, el, 1.4, budget)
	Kit.stage({ from = point, hold = 0.12, worldOnly = true, world = 0.2, tint = el.Light })
	local g = Kit.findGround(point, Vector3.yAxis, 8)
	if g then
		Shock.ring(g.position + g.normal * 0.15, g.normal, 2, radius, 0.3, { color = WHITE, rim = ARC })
		Frost.frostSheet(g.position, g.normal, radius * 1.6, 3, el)
	end
	-- the heart's last discharge: a few bolts lashing out to the edge of the blast
	for _ = 1, (if budget.lod >= 0.5 then 4 else 2) do
		local out = Frost.outDir(Vector3.yAxis, math.random() * 6.28)
		Shock.bolt(point + normal, point + out * radius * 0.8 + Vector3.new(0, 0.5, 0), 0.3, 0.12, false, ARC)
	end
	CrystalShockOrb.late(entry or {}, data)
	Common.sound("OrbImpact", point)
	Common.shake(0.4, 0.25, point, 45)
end

-- ===== the standing crystals, a struck body =====

CrystalShockOrb.crystals = CSK.field
CrystalShockOrb.touch = CSK.touch

function CrystalShockOrb.hit(point: Vector3, el, data)
	CSK.hit(point, el, data)
end

return CrystalShockOrb
