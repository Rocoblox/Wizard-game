-- Prism Orb look (Epic wave 4, Frost + Light + Orb: "slow big ball, explodes on impact, made of Prism"; Slow, Heal).
-- Server: Forms/Bolt.luau (Look Orb, Explode) + option Zap (while it flies, every Zap.Every s a ray leaps from it to
-- the nearest body within Zap.Reach: "OrbZap", drawn by this module's zap). Epic waves brief
-- (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Prism's palette and recipe (Fx/PrismKit.luau), its own shape: a geode of
-- clear ice crystals pointing out all round, a small white sun caught in its heart, turning slowly as it flies.
--
-- In plain words, phase by phase:
--   charge   (pose "PrismOrb": both hands low under the heavy ball, heaved forward) a clear crystal grows between the
--            palms out of light motes drawn into it.
--   release  a white-gold star, a thin ring, glints.
--   flight   the geode: 7 clear crystals (PrismCrystal) pointing out round a white-hot heart with a gold glow; it
--            turns, glints flash on its points, glitter and lit motes fall in its wake.
--   rays     (the new behaviour) a thin beam of light snaps from one of its points to a body it passes, in a colour of
--            the cold-to-warm fan, with a star on the body; ~0.2 s.
--   impact   a sun-flare (star, rays, lens streak), a short world dim (0.15 s, world only), a ring of light racing
--            out to the blast's reach, the crystals flying off as ice chunks, lit motes and frost.
--   hit      the body flashes ice blue (once a second), a white star, glints and ice chips.
--
-- Interface: charge (Fx/Charge.luau OWN), muzzle / make / step / stop / late / impact (Fx/Bolt.luau Own), zap
-- (OrbZap via Fx/init.luau), hit.

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Radiance = require(script.Parent.Radiance)
local FR = require(script.Parent.FireReactions)
local PK = require(script.Parent.PrismKit)
local Targets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Modules.Targets)

local PrismOrb = {}

local R = 1.4 -- studs from the heart to the crystals' feet
local LEN = 2.2 -- studs long, each crystal

local function between(char: Model, spellId: string): Vector3?
	local r = FR.palm(char, spellId, 0.4)
	local l = FR.leftPalm(char, 0.4)
	if r and l then
		return (r + l) * 0.5
	end
	return Common.castPoint(char, spellId)
end

-- the directions the geode's crystals point (in the ball's own frame)
local DIRS = {
	Vector3.new(0, 1, 0),
	Vector3.new(0.9, 0.3, 0.2),
	Vector3.new(-0.8, 0.35, 0.45),
	Vector3.new(0.1, 0.25, -0.95),
	Vector3.new(0.55, -0.6, 0.55),
	Vector3.new(-0.6, -0.55, -0.5),
	Vector3.new(0.05, -0.95, 0.2),
}

-- ===== charge =====

function PrismOrb.charge(data, windUp: number)
	return PK.charge(data, windUp, {
		point = function(ch: Model): Vector3?
			return between(ch, data.spell)
		end,
		length = 1.8,
		motes = 28,
	})
end

-- ===== release =====

function PrismOrb.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, el.Secondary, 4, 2)
	Mesh.play("RingThin", {
		cf = Mesh.up(origin + dir * 0.8, dir),
		scale = Vector3.new(0.8, 2.5, 0.8),
		grow = Vector3.new(3, 0.2, 3),
		time = 0.18,
		hold = 0,
		color = PK.ICE,
		alpha = { 0.2, 1 },
	})
	Radiance.glints(origin, 6, el, { lod = lod })
	Common.sound("OrbCast", origin)
	Common.sound("ShardCast", origin)
end

-- ===== flight =====

type Ball = { crystals: { { c: any, d: Vector3 } }, t0: number, nextGlint: number }
local balls: { [BasePart]: Ball } = setmetatable({}, { __mode = "k" }) :: any

function PrismOrb.make(origin: Vector3, _dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local core = Common.part({ -- the white sun in its heart (small Neon: the crystals carry the size)
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 1,
		CFrame = CFrame.new(origin),
		Color = PK.WHITE,
	})
	local att = Instance.new("Attachment")
	att.Parent = core
	Common.emitter(att, { -- the gold glow round the heart
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 18,
		Color = Common.seq(el.Secondary, el.Light),
		LightEmission = 0.9,
		Size = NumberSequence.new(4.5),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.12, 0.18),
	})
	Common.emitter(att, { -- the cold glow carrying its size on the dark floor
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 14,
		Color = Common.seq(el.Primary),
		LightEmission = 0.7,
		Size = NumberSequence.new(8),
		Transparency = Common.nseq({ { 0, 0.72 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.12, 0.18),
		ZOffset = -0.5,
	})
	Common.emitter(att, Frost.glitterProps({ Rate = 24 * lod, Speed = NumberRange.new(1, 3) }))
	Common.emitter(att, { -- lit motes falling out of it
		Texture = Common.Tex.Specs,
		Color = Common.seq(PK.WHITE, el.Secondary),
		LightEmission = 1,
		Rate = 14 * lod,
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -6, 0),
		Size = Common.nseq({ { 0, 0.16 }, { 1, 0 } }),
		Lifetime = NumberRange.new(0.5, 0.8),
	})
	if lod > 0.3 then
		Common.light(core, el.Light, 14, 1.3)
	end
	local list = {}
	local n = if lod >= 0.5 then #DIRS else 4
	for i = 1, n do
		local d = DIRS[i].Unit
		local c = PK.crystal(Mesh.along(origin + d * R * 0.4, d, i), LEN * (0.8 + (i % 3) * 0.15), 1)
		if c then
			c.shell.Transparency = 1 -- a geode of 7: the white beat is the glow inside the ice (no shell cloud)
			c.shell.Parent = nil
			PK.flashIn(c)
			table.insert(list, { c = c, d = d })
		end
	end
	balls[core] = { crystals = list, t0 = os.clock(), nextGlint = 0 }
	core:SetAttribute("Lod", lod)
	return core
end

local function turnOf(b: Ball, pos: Vector3): CFrame
	local a = os.clock() - b.t0
	return CFrame.new(pos) * CFrame.Angles(a * 1.1, a * 1.7, a * 0.4)
end

function PrismOrb.step(entry, pos: Vector3, _dir: Vector3, _dt: number)
	local core = entry.core
	local t = os.clock()
	core.CFrame = CFrame.new(pos)
	core.Size = Vector3.one * (1 + math.sin(t * 20) * 0.08)
	local b = balls[core]
	if not b then
		return
	end
	local turn = turnOf(b, pos)
	for i, it in ipairs(b.crystals) do
		if it.c.part.Parent then
			local d = turn:VectorToWorldSpace(it.d)
			it.c.setBase(Mesh.along(pos + d * R * 0.4, d, i))
		end
	end
	if t >= b.nextGlint and #b.crystals > 0 then -- a glint flashing on one of its points
		b.nextGlint = t + 0.15
		local it = b.crystals[math.random(1, #b.crystals)]
		if it.c.part.Parent then
			Kit.starFlash(it.c.tip(), entry.el.Secondary, 1.3, 2, { pop = false, streak = false })
		end
	end
end

function PrismOrb.stop(entry, _data)
	local core = entry.core
	core.Transparency = 1
	local b = balls[core]
	balls[core] = nil
	if b then -- the crystals fly off as chunks of ice
		for _, it in ipairs(b.crystals) do
			local p = it.c.part
			if p.Parent then
				local out = p.Position - core.Position
				out = if out.Magnitude > 0.1 then out.Unit else Vector3.yAxis
				Mesh.play("PrismCrystal", {
					cf = p.CFrame,
					scale = p.Size / Vector3.new(1.583, 3.4, 0.689) * 1,
					vel = (out + Vector3.new(0, 0.5, 0)).Unit * (16 + math.random() * 10),
					gravity = 60,
					spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 14,
					time = 0.55 + math.random() * 0.25,
					hold = 0.6,
					material = Enum.Material.Ice,
					color = PK.ICE,
					alpha = { 0.15, 1 },
				})
				p:Destroy()
			end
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

-- ===== the rays leaping off it (Zap, "OrbZap") =====

-- data: caster, seq, spell, from, victim
function PrismOrb.zap(data)
	local victim: Model? = data.victim
	local from: Vector3 = data.from
	local vr = victim and Targets.root(victim)
	if not vr or not from then
		return
	end
	local el = Common.element(data.spell)
	local to = vr.Position + Vector3.new(0, 0.5, 0)
	local d = to - from
	local start = from + (if d.Magnitude > 0.1 then d.Unit else Vector3.yAxis) * (R + LEN * 0.5)
	local col = PK.anyColor()
	local ray = PK.ray(start, start, col, { width = 0.16, halo = 3.4, time = 0.2, fadeTime = 0.1 })
	Kit.afterFrames(1, function()
		ray.set(start, to)
	end)
	Kit.starFlash(start, PK.WHITE, 1.8, 2, { pop = false, streak = false })
	Kit.afterFrames(2, function()
		Kit.starFlash(to, col.rim, 2.6, 2, { pop = false })
	end)
	Common.sound("ZapStrike", to)
end

-- ===== impact: the burst =====

function PrismOrb.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		FR.overlay(data.victim, PK.OVERLAY)
	end
end

function PrismOrb.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(point, mine)
	local _, spell = Common.element(data.spell)
	local radius = (spell and spell.Explode and spell.Explode.Radius) or 10
	local ground, up = FR.ground(point, 8)
	PrismOrb.late(entry or {}, data)
	-- frame 1: the sun-flare, a short world dim
	Radiance.flare(point + normal * 1, el, if data.fizzle then 8 else 11, { budget = budget })
	Kit.stage({ from = point, hold = 0.12, worldOnly = true, world = 0.2, tint = el.Light })
	Kit.floorLight(ground, el.Light, radius * 1.6, 2, 0.5, { budget = budget })
	Common.sound("OrbImpact", point)
	Common.sound("ShardImpact", point)
	Common.shake(if mine then 0.35 else 0.18, 0.25, point, 40)
	-- +40 ms: a ring of light racing out to the reach, ice shards, lit motes, a breath of frost
	task.delay(0.04, function()
		Radiance.halo(Mesh.up(ground + up * 0.2, up), 1.5, radius, 0.3, el, { color = PK.ICE })
		Frost.shatter(point, up, Kit.budget.count(8, budget.lod), 0.9, 26)
		Radiance.motes(point, 16, el, { budget = budget, speed = { 3, 8 } })
		Radiance.glints(point, 8, el, { budget = budget, speed = { 8, 18 } })
		Kit.groundMark("frost", ground, up, radius * 1.2, { el = el, life = 2.4, budget = budget })
		Frost.puff(ground + up * 1.2, 2, 2.2, budget, {
			Transparency = Common.nseq({ { 0, 0.6 }, { 0.6, 0.75 }, { 1, 1 } }),
		})
	end)
end

-- ===== a struck body =====

function PrismOrb.hit(point: Vector3, el, data)
	PK.hit(point, el, data)
end

return PrismOrb
