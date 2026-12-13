-- Chain Shock Orb look (Epic wave 4, Lightning + Orb + Water: "slow big ball, explodes on impact, made of Chain
-- Shock"; Shock, chains). Server: Forms/Bolt.luau (Look Orb, Explode) with option Conduct (Forms/Conduct.luau, Shape
-- "puddle": it bursts into a wide puddle of charged water that stays, and every Conduct.Every s the puddle discharges
-- into everyone standing in it at once). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Chain Shock's
-- palette and pieces (Fx/ChainShockKit.luau), its own shape: a heavy churning ball of water with a storm caught
-- inside it (built of spray and arcs, no glass shell), that crashes down into a live puddle.
--
-- In plain words, phase by phase:
--   charge   (pose "ChainShockOrb": both palms facing each other at the chest, drawn back to the right side) a ball of
--            water forming between the palms, droplets leaping up off the floor into it, current crawling over it
--            and up both arms, brighter and faster.
--   release  (both palms shoved forward) an aqua star, a cone of spray, a crack of current.
--   flight   a big churning knot of water (white foam heart, tumbling spray, aqua glow, droplets raining off it)
--            with the storm inside it: arcs crawling over its skin and snapping out of it, and every few frames a
--            bigger fork lashing out at the ground under it.
--   burst    a star and an electric starburst, a short world dim (0.12 s, world only), a crown of water and a ring of
--            splashes, a foam ring and a jagged electric ring racing out to the blast's reach.
--   puddle   (the new behaviour) a wide puddle of glassy water on dark wet ground stays where it burst, small arcs
--            skittering over its surface, an aqua light breathing under it. Each discharge: the whole puddle flashes,
--            a thin electric ring races over it, forks run out to its edge, and arcs leap up out of the water into
--            every body standing in it, then body to body (water bursting off each). It soaks away at the end.
--   hit      the body flashes aqua (once a second at most), current crawls over it, droplets.
--
-- Interface: charge (Fx/Charge.luau OWN), muzzle / make / step / stop / late / impact (Fx/Bolt.luau Own), puddle /
-- pulse / arc (SpellStep from Forms/Conduct), hit (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)
local Water = require(script.Parent.Water)
local CK = require(script.Parent.ChainShockKit)

local ChainShockOrb = {}

local SIZE = 3.2 -- the flying ball (studs across)

-- ===== charge =====

function ChainShockOrb.charge(data, windUp: number)
	return CK.orbCharge(data, windUp, { size = 2.4 })
end

-- ===== release =====

function ChainShockOrb.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, el.Primary, 4.5, 2)
	Shock.spark(origin, 2, 2, el.Primary)
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.4)
	Water.drops(att, Kit.budget.count(16, budget.lod), el, {
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(30, 30),
		Speed = NumberRange.new(10, 20),
	}, budget)
	Water.splash(origin, 1, el, { Size = NumberSequence.new(3), Lifetime = NumberRange.new(0.25, 0.35) }, budget)
	Common.sound("OrbCast", origin)
	Common.sound("ZapStrike", origin)
end

-- ===== flight =====

function ChainShockOrb.make(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	return CK.ball(origin, dir, el, SIZE, budget)
end

function ChainShockOrb.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	local t = os.clock()
	entry.core.CFrame = CFrame.new(pos) * CFrame.Angles(t * 2, t * 3, 0)
	entry.core.Size = Vector3.one * SIZE * 0.42 * (1 + math.sin(t * 24) * 0.08)
	CK.crackle(entry, pos, dir, SIZE)
	-- every few frames a bigger fork lashes out of it at the floor under it
	if t >= (entry.nextLash or 0) then
		entry.nextLash = t + 0.18 + math.random() * 0.15
		local g = CK.ground(pos, 9)
		if (g - pos).Magnitude < 9 then
			local foot = g + Vector3.new((math.random() - 0.5) * 3, 0.1, (math.random() - 0.5) * 3)
			Shock.fork(pos, foot, 0.28, CK.ARC, 0.1, 0.12)
			Water.glint(foot, entry.el, 1.4, 2)
		end
	end
end

function ChainShockOrb.stop(entry, _data)
	CK.stopBall(entry)
end

-- ===== burst =====

function ChainShockOrb.late(_entry, _data) end

function ChainShockOrb.impact(data, el, _entry)
	local _, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	local r = (spell.Explode and spell.Explode.Radius) or 10
	local g, n = CK.ground(point, 6)
	Kit.starFlash(point + normal * 0.8, CK.WHITE, 4, 2, { pop = false })
	Kit.starFlash(point + normal * 1, el.Primary, 7.5, 3)
	Shock.spark(point + normal * 0.8, 2.6, 2, el.Primary)
	Kit.stage({ from = point, hold = 0.12, worldOnly = true, world = 0.2, tint = el.Light })
	Kit.floorLight(g, el.Light, r * 1.5, 2.2, 0.7, { budget = budget })
	Common.sound("OrbImpact", point)
	Common.sound("SplashCast", point)
	Common.sound("ZapStrike", point)
	Common.shake(0.4, 0.3, point, 45)
	Water.crown(g, n, 5, el, { time = 0.5 })
	CK.ringOut(g, n, 1.5, r, 0.3, el)
	task.delay(0.03, function()
		Shock.splash(point + normal * 1.2, 6, budget, 2)
	end)
	local splashes = if budget.lod >= 1 then 6 elseif budget.lod >= 0.5 then 4 else 2
	local a0 = math.random() * math.pi * 2
	for i = 1, splashes do
		local a = a0 + i / splashes * math.pi * 2
		local p = g + Vector3.new(math.cos(a), 0, math.sin(a)) * r * (0.35 + math.random() * 0.2)
		task.delay(0.04 + 0.02 * i, function()
			Water.splash(p + n * 0.8, 1, el, { Size = Common.nseq({ { 0, 2.4 }, { 1, 3.6 } }) }, budget)
		end)
	end
	Kit.afterFrames(2, function()
		Water.drops(g + n, 20, el, { Speed = NumberRange.new(12, 24), SpreadAngle = Vector2.new(70, 70) }, budget)
		Water.dropMeshes(g + n, if budget.lod >= 0.5 then 6 else 3, el, n, 22)
	end)
	if data.victim then
		CK.wetBody(data.victim, el, budget, 1.2)
	end
end

-- ===== the charged puddle (SpellStep "puddle", then "pulse" every Conduct.Every s) =====

-- the puddles drawn here, by where they lie (a pulse finds its puddle by position)
local puddles: { any } = {}

function ChainShockOrb.puddle(data)
	local el = Common.element(data.spell)
	local p: Vector3 = data.point
	local radius: number = data.radius
	local life: number = data.duration
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new(p, mine)
	local c = Water.colors(el)
	-- the glassy film on a dark wet patch (irregular outline, see-through)
	Water.wetGround(p, Vector3.yAxis, radius * 2.3, life + 0.6, el)
	if Mesh.has("Puddle") then
		local s = radius / 1.05
		Mesh.play("Puddle", {
			cf = Mesh.up(p + Vector3.new(0, 0.04, 0), Vector3.yAxis, math.random() * 6.28),
			scale = Vector3.new(s * 0.6, 1, s * 0.6),
			grow = Vector3.new(1 / 0.6, 0.6, 1 / 0.6),
			growEase = "out",
			time = life,
			hold = 0.85,
			color = c.deep:Lerp(el.Primary, 0.25),
			material = Enum.Material.Glass,
			reflect = 0.6,
			alpha = { 0.35, 1 },
		})
	end
	-- an aqua light breathing under it
	local holder =
		Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(p + Vector3.new(0, 0.6, 0)) })
	local light = if budget.lod > 0.3 and budget:take("lights", 1) > 0
		then Common.light(holder, el.Light, radius * 1.6, 0.6)
		else nil
	Common.cleanup(holder, life + 1)
	local entry = { point = p, radius = radius, light = light, el = el, budget = budget, ends = os.clock() + life }
	table.insert(puddles, entry)
	-- small arcs skittering over the water until it soaks away
	local nextArc = 0
	Kit.every(function(_dt, t)
		if t >= life or not holder.Parent then
			for i, e in ipairs(puddles) do
				if e == entry then
					table.remove(puddles, i)
					break
				end
			end
			if light then
				Kit.fade(light, 0.4)
			end
			return false
		end
		if light then
			light.Brightness = 0.45 + 0.25 * math.sin(t * 9) + (entry.flash or 0)
			entry.flash = math.max((entry.flash or 0) - 0.08, 0)
		end
		if t >= nextArc then
			nextArc = t + (if budget.lod >= 1 then 0.07 else 0.14) + math.random() * 0.06
			local a = math.random() * math.pi * 2
			local d = math.sqrt(math.random()) * radius * 0.85
			local s = p + Vector3.new(math.cos(a) * d, 0.12, math.sin(a) * d)
			local e = s + Vector3.new((math.random() - 0.5) * 3, 0, (math.random() - 0.5) * 3)
			CK.spark(s, e, 0.06, 4)
			if math.random() < 0.25 then
				Water.glint(s, el, 1, 2)
			end
		end
		return true
	end)
	Common.sound("SplashCast", p)
end

-- one discharge: the puddle flashes, a thin electric ring races over it, forks run out to its edge
function ChainShockOrb.pulse(data)
	local el = Common.element(data.spell)
	local p: Vector3 = data.point
	local radius: number = data.radius
	local budget = Kit.budget.new(p, Kit.isMine(data.caster))
	for _, e in ipairs(puddles) do
		if (e.point - p).Magnitude < 1 then
			e.flash = 1.4
		end
	end
	Kit.starFlash(p + Vector3.new(0, 0.5, 0), el.Primary, 3.5, 2, { pop = false, streak = false })
	Shock.ring(p + Vector3.new(0, 0.14, 0), Vector3.yAxis, 1, radius, 0.22, { color = CK.WHITE, rim = el.Primary })
	local forks = if budget.lod >= 1 then 5 elseif budget.lod >= 0.5 then 3 else 2
	local a0 = math.random() * math.pi * 2
	for i = 1, forks do
		local a = a0 + i / forks * math.pi * 2
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		Shock.fork(
			p + Vector3.new(0, 0.15, 0),
			p + out * radius * 0.9 + Vector3.new(0, 0.15, 0),
			0.2,
			CK.ARC,
			0.1,
			0.12,
			true
		)
	end
	if (data.n or 0) == 0 then
		CK.zapSound(data.spell, p)
	end
end

-- an arc out of the water into a body standing in it, and (fromBody) from the one before it
function ChainShockOrb.arc(data)
	local el = Common.element(data.spell)
	local b = CK.torso(data.victim) or data.to
	local foot: Vector3 = data.from
	local budget = Kit.budget.new(b, Kit.isMine(data.caster, data.victim))
	CK.link(foot, b, el, { width = 0.55, time = 0.2, budget = budget })
	Water.splash(foot + Vector3.new(0, 0.6, 0), 1, el, { Size = NumberSequence.new(2.2) }, budget)
	local prev = CK.torso(data.fromBody)
	if prev and (prev - b).Magnitude > 0.5 then
		CK.link(prev, b, el, { width = 0.45, time = 0.18, budget = budget })
	end
	CK.zapSound(data.spell, b)
	if data.outcome == "hit" then
		CK.wetBody(data.victim, el, budget, 0.8)
	end
end

-- ===== a struck body =====

function ChainShockOrb.hit(point: Vector3, el, data)
	CK.hit(point, el, data)
end

return ChainShockOrb
