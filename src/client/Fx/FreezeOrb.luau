-- Freeze Orb look (Epic wave 3, Frost + Water + Orb: "slow big ball, explodes on impact, made of Freeze"; Freeze).
-- Server: Forms/Bolt.luau (Look Orb, Explode) + Forms/Linger.luau (Effect Freeze: the frozen puddle freezes whoever
-- steps in). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Freeze's palette and recipe
-- (Fx/FreezeKit.luau), its own shape: a heavy globe of churning freezing water with plates of ice crusting over it as
-- it flies, that bursts in a freezing splash and leaves a frozen puddle.
--
-- In plain words, phase by phase:
--   charge   (pose "FreezeOrb": both hands low under the heavy ball) a big ball of water between the palms, frost
--            needles crystallising round it.
--   release  (heaved forward) a star, a cone of spray and freezing streaks.
--   flight   a churning globe of water (spray flipbooks, a white heart, a freezing-blue glow), with plates of clear
--            ice crusting over it and turning with it, frost glitter and drops falling in its wake. No glass shell.
--   impact   a white star, a freezing splash crown, spray thrown over the blast's reach and a ring of frost racing
--            out; the crust's plates fly off as chunks of ice.
--   puddle   (Linger) the splash freezes into a puddle of clear ice plates with a frosted rim, short crystals leaning
--            out of its edge, frost glints and a thin cold mist lying on it, for Linger.Duration s; whoever is frozen
--            in it gets the Freeze crystals (the status, W-041). Then it cracks and thaws.
--   hit      freezing spray off the body; it flashes ice blue and jagged ice crystals grow over it (the Freeze status, W-041).
--
-- Interface: charge (Fx/Charge.luau OWN), muzzle / make / step / stop / late / impact (Fx/Bolt.luau Own), hit.

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Water = require(script.Parent.Water)
local FR = require(script.Parent.FireReactions)
local FK = require(script.Parent.FreezeKit)

local FreezeOrb = {}

local BALL = 3 -- studs across, the globe
local PLATES = 6 -- ice plates crusting over it

local function between(char: Model, spellId: string): Vector3?
	local r = FR.palm(char, spellId, 0.4)
	local l = FR.leftPalm(char, 0.4)
	if r and l then
		return (r + l) * 0.5
	end
	return Common.castPoint(char, spellId)
end

-- ===== charge =====

function FreezeOrb.charge(data, windUp: number)
	return FK.palmCharge(data, windUp, {
		point = function(ch: Model): Vector3?
			return between(ch, data.spell)
		end,
		r1 = 1.9,
		needles = 8,
		wet = 4,
	})
end

-- ===== release =====

function FreezeOrb.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.5)
	Kit.starFlash(origin, el.Core, 4, 2)
	Common.burst(
		att,
		Kit.budget.count(14, lod),
		FK.iceStreak(el, { EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(25, 25) })
	)
	Water.drops(att, Kit.budget.count(14, lod), el, {
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(30, 30),
		Speed = NumberRange.new(10, 22),
	})
	Common.sound("OrbCast", origin)
	Common.sound("SplashCast", origin)
end

-- ===== flight =====

type Ball = { plates: { { part: BasePart, rel: CFrame } }, t0: number }
local balls: { [BasePart]: Ball } = setmetatable({}, { __mode = "k" }) :: any

function FreezeOrb.make(origin: Vector3, _dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local core = Common.part({ -- the white heart (small Neon: the water carries the size)
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 1,
		CFrame = CFrame.new(origin),
		Color = el.Core,
		Transparency = 0.15,
	})
	local att = Instance.new("Attachment")
	att.Parent = core
	Common.emitter( -- the churning water body
		att,
		Kit.flip("WaterSplash", {
			LockedToPart = true,
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 0.3,
			LightInfluence = 0.4,
			Rate = 34,
			Speed = NumberRange.new(0.3, 1),
			Size = Common.nseq({ { 0, BALL * 0.9 }, { 1, BALL * 1.2 } }),
			Transparency = Common.nseq({ { 0, 0.3 }, { 0.7, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.18, 0.26),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-160, 160),
		})
	)
	Common.emitter(att, { -- the freezing-blue glow carrying its size on the dark floor
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 18,
		Color = Common.seq(el.Light, el.Primary),
		LightEmission = 0.8,
		Size = NumberSequence.new(BALL * 2),
		Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.12, 0.18),
		ZOffset = -0.5,
	})
	Common.emitter(att, Frost.glitterProps({ Rate = 26 * lod, Speed = NumberRange.new(1, 3) }))
	Common.emitter(att, { -- drops falling out of it
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.5,
		Rate = 22 * lod,
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -FK.G, 0),
		Size = Common.nseq({ { 0, 0.22 }, { 1, 0.12 } }),
		Lifetime = NumberRange.new(0.4, 0.6),
	})
	if lod > 0.3 then
		Common.light(core, el.Light, 12, 1.2)
	end
	-- plates of clear ice crusting over it (IceChunk / shards), turning with it
	local plates = {}
	local n = if lod >= 0.5 then PLATES else 3
	for i = 1, n do
		local name = if Mesh.has("IceChunk") then "IceChunk" else "CrystalShardC"
		local p = Mesh.clone(name, {
			Material = Enum.Material.Ice,
			Color = if i % 2 == 0 then FK.FROST else FK.ICE,
			Transparency = 0.2,
			Reflectance = 0.2,
		})
		if p then
			p.Size = p.Size * (0.9 + math.random() * 0.4)
			local out = Frost.outDir(Vector3.yAxis, i / n * math.pi * 2)
			out = (out + Vector3.new(0, (i % 3 - 1) * 0.8, 0)).Unit
			local rel = CFrame.lookAt(out * BALL * 0.42, out * BALL) * Mesh.randomTurn()
			table.insert(plates, { part = p, rel = rel })
		end
	end
	balls[core] = { plates = plates, t0 = os.clock() }
	core:SetAttribute("Lod", lod)
	return core
end

function FreezeOrb.step(entry, pos: Vector3, _dir: Vector3, _dt: number)
	local core = entry.core
	local t = os.clock()
	core.CFrame = CFrame.new(pos)
	core.Size = Vector3.one * (1 + math.sin(t * 22) * 0.1)
	local b = balls[core]
	if b then
		local a = t - b.t0
		local turn = CFrame.new(pos) * CFrame.Angles(a * 2.2, a * 3.1, 0)
		local k = math.clamp(a / 0.5, 0.2, 1) -- the crust closes in as it flies
		for _, pl in ipairs(b.plates) do
			local rel = pl.rel
			pl.part.CFrame = turn * CFrame.new(rel.Position * (1.4 - 0.4 * k)) * (rel - rel.Position)
		end
	end
end

function FreezeOrb.stop(entry, _data)
	local core = entry.core
	core.Transparency = 1
	local b = balls[core]
	balls[core] = nil
	if b then -- the crust flies off as chunks of ice
		for _, pl in ipairs(b.plates) do
			local p = pl.part
			local out = p.Position - core.Position
			out = if out.Magnitude > 0.1 then out.Unit else Vector3.yAxis
			Mesh.play(if Mesh.has("IceChunk") then "IceChunk" else "CrystalShardC", {
				cf = p.CFrame,
				scale = 1,
				vel = (out + Vector3.new(0, 0.6, 0)).Unit * (14 + math.random() * 10),
				gravity = FK.G,
				spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 14,
				time = 0.6 + math.random() * 0.3,
				hold = 0.7,
				material = Enum.Material.Ice,
				color = FK.FROST,
				colorTo = FK.ICE,
				alpha = { 0.15, 1 },
			})
			p:Destroy()
		end
	end
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("PointLight") then
			c.Enabled = false
		elseif c:IsA("ParticleEmitter") then
			c.Enabled = false
			if c.LockedToPart then
				c:Clear()
			end
		end
	end
	Common.cleanup(core, 1.2)
end

-- ===== the burst and the frozen puddle =====

function FreezeOrb.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		FR.overlay(data.victim, FK.OVERLAY)
	end
end

function FreezeOrb.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(point, mine)
	local spell = Common.Config.Spells.List[data.spell]
	local radius = (spell and spell.Explode and spell.Explode.Radius) or 10
	local ground, up = FR.ground(point, 8)
	FreezeOrb.late(entry or {}, data)

	-- frame 1: the globe bursts in a freezing splash
	Kit.starFlash(point + normal * 1.2, el.Core, 8, 3)
	Water.crown(ground, up, 7, el, { time = 0.45, tall = 1 })
	Kit.floorLight(ground, el.Light, radius * 1.6, 2, 0.5, { budget = budget })
	Common.sound("OrbImpact", point)
	Common.sound("ShardImpact", point)
	Common.shake(if mine then 0.35 else 0.18, 0.25, point, 40)
	-- +40 ms: spray thrown out over the blast's reach, a ring of frost racing out with it
	task.delay(0.04, function()
		local _, att = Common.anchor(Mesh.up(ground + up * 0.6, up, 0), 3)
		Water.drops(att, Kit.budget.count(26, budget.lod), el, {
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(75, 75),
			Speed = NumberRange.new(radius * 1.4, radius * 2.2),
			Lifetime = NumberRange.new(0.6, 0.9),
		})
		Common.burst(
			att,
			Kit.budget.count(18, budget.lod),
			FK.iceStreak(el, {
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(80, 80),
				Speed = NumberRange.new(radius * 2, radius * 3),
			})
		)
		Mesh.play("RingThin", {
			cf = Mesh.up(ground + up * 0.15, up),
			scale = Vector3.new(1.5, 0.6, 1.5),
			grow = Vector3.new(radius * 0.9, 0.3, radius * 0.9),
			time = 0.3,
			hold = 0,
			color = FK.FROST,
			alpha = { 0.2, 1 },
		})
		Frost.puff(ground + up * 1.2, 3, 2.6, budget, {
			Transparency = Common.nseq({ { 0, 0.55 }, { 0.6, 0.7 }, { 1, 1 } }),
		})
	end)
	-- the frozen puddle that stays (the server's Linger)
	local l = spell and spell.Linger
	if l then
		task.delay(0.15, function()
			FK.frozenPool(ground, up, l.Radius, l.Duration - 0.15, el, Kit.budget.new(ground, mine))
		end)
	end
end

-- ===== a struck body =====

function FreezeOrb.hit(point: Vector3, el, data)
	FK.hit(point, el, data)
end

return FreezeOrb
