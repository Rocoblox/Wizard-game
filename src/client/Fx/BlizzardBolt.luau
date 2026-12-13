-- Blizzard Bolt look (Epic wave 3, Bolt + Frost + Wind: "Fast, dodgeable projectile, made of Blizzard"; Strong
-- Slow). Server: Forms/Bolt.luau with option Splatter (when it strikes a body it bursts in a squall that shoves and
-- slows everyone right next to them, Forms/Splatter.luau). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md).
-- Blizzard's palette and pieces (Fx/BlizzardKit.luau, from the Rare Blizzard); its own shape: not a storm thrown on
-- a spot, a small fast knot of storm: a white core with wind ribbons spinning tight round it, driven snow streaming
-- off it, which bursts in a squall where it hits.
--
-- In plain words, phase by phase:
--   charge   (pose "BlizzardBolt": the right palm cupped at the shoulder, the left hand circling over it) a knot of
--            snow whirled together in the right palm: specks sucked in, wind ribbons tightening, cold breath.
--   release  (the right arm flung forward, palm first) a 2-frame white star, a gust of driven snow shoved forward.
--   flight   a bright white core in a soft ice-blue glow, two wind ribbons spinning tight round it, a long white
--            trail behind (readable on a dark floor), driven snow streaming back off it and flakes shed.
--   impact   on a body: the squall bursts (the server's Splatter): a small white star, a thin wind ring racing out
--            to the squall's reach, gusts of driven snow blasting out all round along the ground, a short whirl of
--            snow round the spot, frost on the floor. Those next to the victim are shoved and slowed.
--            On a wall or the floor: a smaller puff of snow and a gust.
--   hit      the body flashes ice blue (once a second at most), snow bursts off it, a crescent of wind past it.
--
-- Interface: BlizzardBolt.charge (Fx/Charge.luau OWN), muzzle / make / step / stop / impact / late (Fx/Bolt.luau Own),
-- BlizzardBolt.hit(point, el, data) (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Wind = require(script.Parent.Wind)
local BK = require(script.Parent.BlizzardKit)

local BlizzardBolt = {}

-- ===== charge =====

function BlizzardBolt.charge(data, windUp: number)
	return BK.palmCharge(data, windUp, { size = 0.8 })
end

-- ===== release =====

function BlizzardBolt.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, el.Primary, 3, 2, { pop = false })
	BK.gust(origin, dir, el, 1, budget)
	Common.sound("BoltCast", origin)
	Common.sound("GustCast", origin)
end

-- ===== flight =====

local vortices: { [BasePart]: any } = setmetatable({}, { __mode = "k" }) :: any

function BlizzardBolt.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local core = Common.part({ -- the bright white core (small Neon: the glow and snow carry the size)
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.6,
		CFrame = CFrame.lookAt(origin, origin + dir),
		Color = el.Core,
		Transparency = 0.1,
	})
	local att = Instance.new("Attachment")
	att.Parent = core
	-- 1. a soft ice-blue glow round it
	Common.emitter(att, {
		Texture = Common.Tex.Glow,
		Color = Common.seq(el.Light, el.Primary),
		LightEmission = 0.8,
		Size = Common.nseq({ { 0, 2.6 }, { 1, 3.2 } }),
		Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.08, 0.12),
		Rate = 40,
		LockedToPart = true,
	})
	-- 2. the long white trail (readable from the showcase camera)
	Frost.trail(core, 0.8, 0.25, 0)
	-- 3. driven snow streaming back off it
	local back = Instance.new("Attachment")
	back.CFrame = CFrame.lookAt(Vector3.zero, Vector3.new(0, 0, 1)) -- Front = behind the bolt
	back.Parent = core
	Common.emitter(
		back,
		BK.snow(el, {
			Rate = 70 * math.max(lod, 0.4),
			SpreadAngle = Vector2.new(30, 30),
			Speed = NumberRange.new(10, 22),
			Drag = 3,
			Lifetime = NumberRange.new(0.3, 0.45),
		})
	)
	-- 4. flakes shed into its wake
	Common.emitter(att, BK.flakes(el, { Rate = 30 * lod, Speed = NumberRange.new(1, 4) }))
	if lod > 0.3 then
		Common.light(core, el.Light, 9, 1)
	end
	-- 5. two wind ribbons spinning tight round it
	vortices[core] = Wind.vortex({ n = 2, color = el.Primary, life = 4 })
	return core
end

function BlizzardBolt.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	local core = entry.core
	core.CFrame = CFrame.lookAt(pos, pos + dir)
	local v = vortices[core]
	if v then
		v.update(pos - dir * 0.6, 1.1, 22, 0.6, 0)
	end
end

function BlizzardBolt.stop(entry, _data)
	local core = entry.core
	core.Transparency = 1
	local v = vortices[core]
	vortices[core] = nil
	if v then
		v.stop()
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

-- ===== impact: the squall =====

function BlizzardBolt.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		BK.overlay(data.victim)
	end
end

function BlizzardBolt.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then -- out of range: it scatters into flakes
		local _, att = Common.anchor(CFrame.new(point), 1.5)
		Common.burst(att, Kit.budget.count(12, budget.lod), BK.flakes(el, { Speed = NumberRange.new(4, 9) }))
		return
	end
	local g = Kit.findGround(point + Vector3.new(0, 2, 0), Vector3.yAxis, 12)
	local ground = if g then g.position else point - Vector3.new(0, 3, 0)
	Common.sound("BoltImpact", point)
	Common.sound("GustCast", point)
	-- (this screen's own hit test names no body: take the body right at the point; the server's BoltEnd confirms)
	local victim = data.victim or Wind.bodyAt(point, 3.5, data.caster)
	if not victim then
		-- a wall or the floor: a smaller puff of snow and a gust off the surface
		Kit.starFlash(point + normal * 0.5, el.Primary, 3, 2, { pop = false })
		BK.gust(point + normal * 0.5, normal, el, 1, budget)
		Kit.groundMark("frost", ground, Vector3.yAxis, 4, { el = el, life = 2.5 })
		return
	end
	if entry then
		entry.overlaid = true
	end
	BK.overlay(victim)
	-- the squall bursts round the victim (the server's Splatter: those next to them are shoved and slowed)
	local _, spell = Common.element(data.spell)
	local reach = (spell and spell.Splatter and spell.Splatter.Radius) or 7
	Kit.starFlash(point, el.Core, 4, 2, { pop = false })
	Wind.ring(Mesh.up(ground + Vector3.new(0, 0.4, 0), Vector3.yAxis), 1, reach, 0.3, el.Secondary, 0.15)
	Kit.floorLight(ground, el.Light, reach * 1.6, 1.3, 0.5, { budget = budget })
	Common.shake(0.2, 0.15, point, 35)
	local spokes = if budget.lod >= 1 then 6 elseif budget.lod >= 0.5 then 4 else 2
	local a0 = math.random() * math.pi * 2
	for i = 1, spokes do
		local a = a0 + i / spokes * math.pi * 2
		local out = Vector3.new(math.cos(a), 0.12, math.sin(a)).Unit
		BK.gust(ground + Vector3.new(0, 1.2, 0) + out * 1.2, out, el, 1.1, budget)
	end
	-- a short whirl of snow round the spot (thin: the bodies show through)
	BK.storm({
		el = el,
		center = ground,
		radius = reach * 0.55,
		height = 5,
		duration = 0.5,
		budget = budget,
		spokes = 2,
		ribbons = 1,
		mist = false,
		spin = 5,
		grow = 0.15,
	})
	Kit.groundMark("frost", ground, Vector3.yAxis, reach * 1.4, { el = el, life = 3 })
	BK.overlayNear(point, reach, data.caster)
end

-- ===== a struck body =====

function BlizzardBolt.hit(point: Vector3, el, data)
	BK.hit(point, el, data)
end

return BlizzardBolt
