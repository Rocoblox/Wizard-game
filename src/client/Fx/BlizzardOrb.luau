-- Blizzard Orb look (Epic wave 3, Frost + Orb + Wind: "Slow big ball, explodes on impact, made of Blizzard"; Strong
-- Slow). Server: Forms/Bolt.luau (Look Orb, Explode) with option Suck (while it rolls along it drags standing bodies
-- within Suck.Radius in toward it and slows them). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md).
-- Blizzard's palette and pieces (Fx/BlizzardKit.luau); its own shape: not a ball of ice, a small captive storm: a
-- dark grey-blue eye glowing pale inside, driven snow whipping round it on three spokes, wind ribbons, and snow
-- being sucked in toward it off the ground all round.
--
-- In plain words, phase by phase:
--   charge   (pose "BlizzardOrb": both palms facing each other at the chest, circling round each other) a knot of
--            snow whirled together between the hands, wind ribbons tightening round it.
--   release  (both palms shoved forward) a white star, a gust of driven snow shoved forward.
--   flight   the storm ball rolls slowly: a dark storm eye with a pale cold glow, snow whipping round it (thin
--            streaks, the bodies behind it show through), wind ribbons, flakes. All round it (Suck.Radius) snow is
--            pulled in off the floor toward it and the floor is combed with wind lines pointing at it.
--   burst    a white star, a short world dim (0.12 s), a thin wind ring racing out to the blast's edge, driven snow
--            blasted out all round, frost over the floor, a last whirl that thins away. Every body in the blast
--            flashes ice blue.
--   hit      the body flashes ice blue (once a second), snow bursts off it, a crescent of wind past it.
--
-- Interface: BlizzardOrb.charge (Fx/Charge.luau OWN), muzzle / make / step / stop / impact / late (Fx/Bolt.luau Own),
-- BlizzardOrb.hit(point, el, data) (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Wind = require(script.Parent.Wind)
local BK = require(script.Parent.BlizzardKit)

local BlizzardOrb = {}

local RADIUS = 2.6 -- the storm ball's look radius

-- ===== charge =====

function BlizzardOrb.charge(data, windUp: number)
	return BK.palmCharge(data, windUp, { both = true, size = 1.5 })
end

-- ===== release =====

function BlizzardOrb.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, el.Primary, 4, 2, { pop = false })
	BK.gust(origin, dir, el, 1.3, budget)
	Common.sound("OrbCast", origin)
	Common.sound("GustCast", origin)
end

-- ===== flight =====

local storms: { [BasePart]: any } = setmetatable({}, { __mode = "k" }) :: any

function BlizzardOrb.make(origin: Vector3, _dir: Vector3, el, data)
	local _, spell = Common.element(data.spell)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	local lod = budget.lod
	local core = Common.part({ -- invisible: the storm is drawn by particles round it
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * RADIUS,
		CFrame = CFrame.new(origin),
		Transparency = 1,
	})
	local att = Instance.new("Attachment")
	att.Parent = core
	-- the storm eye: a dark grey-blue knot with a pale cold glow inside (small, soft)
	Common.emitter(
		att,
		Kit.flip("SmokeRoll", {
			Color = Common.seq(el.Dark, el.Dark:Lerp(el.Primary, 0.35)),
			LightEmission = 0.05,
			LightInfluence = 0.3,
			Size = Common.nseq({ { 0, 2.2 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.45 }, { 0.75, 0.55 }, { 1, 1 } }),
			Speed = NumberRange.new(0.2, 0.6),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(80, 140),
			Lifetime = NumberRange.new(0.35, 0.5),
			Rate = 14,
			LockedToPart = true,
		})
	)
	Common.emitter(att, {
		Texture = Common.Tex.Glow,
		Color = Common.seq(el.Light, el.Primary),
		LightEmission = 0.9,
		Size = Common.nseq({ { 0, 2.4 }, { 1, 3 } }),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.12, 0.18),
		Rate = 26,
		LockedToPart = true,
		ZOffset = 0.5,
	})
	Common.emitter(att, { -- a white glint in its heart
		Texture = Common.Tex.Spark4,
		Color = Common.seq(BK.WHITE),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.6 }, { 0.5, 1.4 }, { 1, 0 } }),
		RotSpeed = NumberRange.new(90, 150),
		Lifetime = NumberRange.new(0.15, 0.2),
		Rate = 7,
		LockedToPart = true,
		ZOffset = 1,
	})
	Frost.trail(core, 1.4, 0.3, 0.35)
	if lod > 0.3 then
		Common.light(core, el.Light, 14, 1.2)
	end
	-- the storm round it: spokes of driven snow and wind ribbons following the ball
	local storm = BK.storm({
		el = el,
		center = function()
			return if core.Parent then core.Position - Vector3.new(0, RADIUS * 0.6, 0) else nil
		end,
		radius = RADIUS,
		height = RADIUS * 2,
		duration = (spell.Range / spell.Speed) + 1,
		budget = budget,
		spokes = 3,
		ribbons = 2,
		mist = false,
		spin = 6,
		rate = 1.2,
	})
	storms[core] = { storm = storm, budget = budget, nextPull = 0, reach = (spell.Suck and spell.Suck.Radius) or 12 }
	return core
end

-- snow pulled in off the floor toward the ball from the edge of its reach (the server's Suck)
local function pullIn(entry, pos: Vector3, s)
	local el = entry.el
	local reach: number = s.reach
	local g = Kit.findGround(pos, Vector3.yAxis, 10)
	local floor = if g then g.position else pos - Vector3.new(0, RADIUS + 1, 0)
	local n = if s.budget.lod >= 1 then 3 elseif s.budget.lod >= 0.5 then 2 else 1
	for _ = 1, n do
		local a = math.random() * math.pi * 2
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local from = floor + out * reach * (0.6 + math.random() * 0.4) + Vector3.new(0, 0.6, 0)
		local toward = (pos - from)
		local _, att = Common.anchor(CFrame.lookAt(from, from + toward), 1)
		Common.burst(
			att,
			3,
			BK.snow(el, {
				Speed = NumberRange.new(toward.Magnitude * 1.6, toward.Magnitude * 2.2),
				SpreadAngle = Vector2.new(8, 8),
				Drag = 1,
				Acceleration = Vector3.zero,
				Lifetime = NumberRange.new(0.35, 0.45),
			})
		)
		if s.budget.lod >= 0.5 then
			Wind.streaks(from, -out, 1, reach * 0.5, { life = 0.5, spread = 0.3 })
		end
	end
end

function BlizzardOrb.step(entry, pos: Vector3, _dir: Vector3, _dt: number)
	local core = entry.core
	core.CFrame = CFrame.new(pos)
	local s = storms[core]
	local t = os.clock()
	if s and t >= s.nextPull then
		s.nextPull = t + 0.12
		pullIn(entry, pos, s)
	end
end

function BlizzardOrb.stop(entry, _data)
	local core = entry.core
	local s = storms[core]
	storms[core] = nil
	if s then
		s.storm.stop(0.25)
	end
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("PointLight") or c:IsA("Trail") then
			c.Enabled = false
		elseif c:IsA("ParticleEmitter") then
			c.Enabled = false
			if c.LockedToPart then
				c:Clear()
			end
		end
	end
	Common.cleanup(core, 1)
end

-- ===== the burst =====

function BlizzardOrb.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		BK.overlay(data.victim)
	end
end

function BlizzardOrb.impact(data, el, _entry)
	local point: Vector3 = data.point
	local _, spell = Common.element(data.spell)
	local r: number = (spell.Explode and spell.Explode.Radius) or 11
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	local g = Kit.findGround(point + Vector3.new(0, 2, 0), Vector3.yAxis, 12)
	local ground = if g then g.position else point - Vector3.new(0, 3, 0)
	local n = if g then g.normal else Vector3.yAxis
	Kit.starFlash(point, el.Core, 7, 2, { pop = false })
	Kit.stage({ from = point, hold = 0.12, worldOnly = true, world = 0.2, tint = el.Light })
	Wind.ring(Mesh.up(ground + n * 0.4, n), 1.5, r, 0.35, el.Secondary, 0.1)
	Wind.ring(Mesh.up(ground + n * 2.2, n, 0.8), 1, r * 0.75, 0.3, el.Primary, 0.35)
	Kit.floorLight(ground, el.Light, r * 1.6, 1.6, 0.7, { budget = budget })
	Common.sound("OrbImpact", point)
	Common.sound("CloudCast", point)
	Common.shake(0.35, 0.25, point, 50)
	-- driven snow blasted out all round
	local spokes = if budget.lod >= 1 then 10 elseif budget.lod >= 0.5 then 6 else 3
	local a0 = math.random() * math.pi * 2
	for i = 1, spokes do
		local a = a0 + i / spokes * math.pi * 2
		local out = Vector3.new(math.cos(a), 0.2 + math.random() * 0.25, math.sin(a)).Unit
		BK.gust(ground + n * 1.5 + out * 1.5, out, el, 1.5, budget)
	end
	Kit.sparks(point, 24, {
		color = el.Secondary,
		core = el.Core,
		spread = 180,
		speed = { 35, 60 },
		life = { 0.15, 0.3 },
		size = 0.16,
		budget = budget,
	})
	-- frost over the floor, a last whirl that thins away
	Kit.groundMark("frost", ground, n, r * 1.8, { el = el, life = 3.5 })
	Frost.frostSheet(ground, n, r * 1.8, 3.5, el)
	BK.storm({
		el = el,
		center = ground,
		radius = r * 0.6,
		height = 7,
		duration = 0.7,
		budget = budget,
		spokes = 3,
		ribbons = 2,
		spin = 4.5,
		grow = 0.15,
	})
	BK.overlayNear(point, r + 1, data.caster)
end

-- ===== a struck body =====

function BlizzardOrb.hit(point: Vector3, el, data)
	BK.hit(point, el, data)
end

return BlizzardOrb
