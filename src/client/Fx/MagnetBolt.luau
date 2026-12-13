-- Magnet Bolt look (Epic wave 4, Lightning + Earth + Bolt: "fast, dodgeable projectile, made of Magnet"; Pull).
-- Server: Forms/Bolt.luau (BoltFire / BoltEnd) + option Magnetise (Forms/MagnetField.luau: SpellStep "magnetise",
-- "clash", "release"). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Magnet's pieces
-- (Fx/MagnetKit.luau); its own shape: not a thrown stone that hangs and snaps (the Rare), a slug of lodestone that
-- turns the body it strikes INTO the magnet.
--
-- In plain words, phase by phase:
--   charge   (pose "MagnetBolt": the right palm drawn back, fingers clawed) a lodestone pulls itself together in the
--            palm out of grit and iron filings, thin current crackling over it.
--   release  (the palm thrust out) a 2-frame star, a spray of grit, a thin crackle off the fingers.
--   flight   a tumbling slug of dark lodestone iron, thin current crawling over it, a soft pale streak behind it
--            (readable on the dark floor), grit shed in its wake.
--   impact   it smashes: a star, an electric spark, iron chips and grit flung off, a small gouge on the ground.
--   magnet   (the new behaviour, "magnetise") the struck body is a magnet for a moment: iron grit clings and swirls
--            round it, filings race over the floor toward its feet, current crackles over it, thin soft field arcs
--            reach out to the bodies around it (they are dragged in: Fx/Pull draws the drag on them).
--   clash    each body that reaches it crashes into it: a star, a spark, sparks and grit thrown out, a small jagged
--            ring on the floor, both bodies flash cobalt.
--   hit      grit bursts off the body, it flashes cobalt (once a second), a few thin crackles.
--
-- Interface: charge (Fx/Charge.luau OWN), muzzle / make / step / stop / late / impact (Fx/Bolt.luau Own),
-- magnetise / clash / release (SpellStep), hit (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)
local FR = require(script.Parent.FireReactions)
local MK = require(script.Parent.MagnetKit)

local MagnetBolt = {}

local SLUG = 1.3 -- studs, the flying stone

-- ===== charge =====

function MagnetBolt.charge(data, windUp: number)
	return MK.heldCharge(data, windUp, { size = 0.9 })
end

-- ===== release =====

function MagnetBolt.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, el.Core, 3, 2)
	MK.grit(origin, Kit.budget.count(14, lod), dir, 22)
	Shock.fork(origin, origin + dir * 2.2 + MK.randomUnit() * 0.4, 0.08, MK.WHITE, 0, 0.06)
	Common.sound("BoltCast", origin)
	Common.sound("ZapCharge", origin)
end

-- ===== flight =====

local stones: { [BasePart]: { rock: BasePart, el: any } } = setmetatable({}, { __mode = "k" }) :: any

function MagnetBolt.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local core =
		Common.part({ Size = Vector3.one * 0.3, Transparency = 1, CFrame = CFrame.lookAt(origin, origin + dir) })
	stones[core] = { rock = MK.lodestone(CFrame.new(origin), SLUG), el = el }
	-- the soft pale streak behind it (white core, pale current, fading)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.35, 0.5)
	a0.Parent = core
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.35, 0.5)
	a1.Parent = core
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.FaceCamera = true
	trail.LightEmission = 0.7
	trail.LightInfluence = 0
	trail.Lifetime = 0.18
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.1 } })
	trail.Color = Common.seq(MK.WHITE, el.Secondary, el.Primary)
	trail.Transparency = Common.nseq({ { 0, 0.25 }, { 1, 1 } })
	trail.Parent = core
	local att = Instance.new("Attachment")
	att.Parent = core
	Common.emitter(att, { -- a faint soft glow round it so it reads on the dark floor
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 16,
		Color = Common.seq(el.Secondary, el.Primary),
		LightEmission = 0.6,
		Size = NumberSequence.new(3),
		Transparency = Common.nseq({ { 0, 0.72 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
		ZOffset = -0.5,
	})
	Common.emitter(att, { -- grit shed in its wake
		Texture = Common.Tex.Specs,
		Color = Common.seq(MK.GRIT, MK.IRON),
		LightInfluence = 0.6,
		Rate = 40 * lod,
		Speed = NumberRange.new(0.5, 2.5),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -18, 0),
		Size = Common.nseq({ { 0, 0.18 }, { 1, 0.06 } }),
		Lifetime = NumberRange.new(0.35, 0.55),
	})
	if lod > 0.3 then
		Common.light(core, el.Light, 8, 0.8)
	end
	return core
end

function MagnetBolt.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	local core = entry.core
	core.CFrame = CFrame.lookAt(pos, pos + dir)
	local s = stones[core]
	if s and s.rock.Parent then
		local t = os.clock()
		MK.place(s.rock, CFrame.new(pos) * CFrame.Angles(t * 9, t * 6, t * 4), SLUG)
		if math.random() < 0.45 then
			MK.crackle(pos, SLUG * 0.55, s.el)
		end
	end
end

function MagnetBolt.stop(entry, _data)
	local core = entry.core
	local s = stones[core]
	stones[core] = nil
	if s then
		s.rock:Destroy()
	end
	for _, d in ipairs(core:GetDescendants()) do
		if d:IsA("PointLight") or d:IsA("Trail") or d:IsA("ParticleEmitter") then
			d.Enabled = false
		end
	end
	Common.cleanup(core, 1)
end

-- ===== impact =====

function MagnetBolt.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		FR.overlay(data.victim, Common.element(data.spell).Primary)
	end
end

function MagnetBolt.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	MK.grit(point + normal * 0.4, budget:take("particles", 16), normal, 16)
	if data.fizzle then
		return
	end
	Kit.starFlash(point + normal * 0.5, el.Core, 4, 2)
	Shock.spark(point + normal * 0.5, 1.5, 2, el.Primary)
	Kit.sparks(point + normal * 0.5, 16, { el = el, speed = { 25, 50 }, life = { 0.12, 0.25 }, budget = budget })
	-- iron chips knocked off the slug
	for _ = 1, if budget.lod >= 0.5 then 4 else 2 do
		local d = (MK.randomUnit() + normal).Unit
		Mesh.play("Rock" .. math.random(1, 4), {
			cf = CFrame.new(point + normal * 0.5),
			scale = 0.12 + math.random() * 0.1,
			vel = d * (14 + math.random() * 10),
			gravity = 70,
			spin = MK.randomUnit() * 10,
			time = 0.7,
			hold = 0.7,
			color = MK.IRON,
			material = Enum.Material.Slate,
		})
	end
	if not data.victim then
		Kit.groundMark("gouge", point, normal, 2.5, { el = el, budget = budget })
	end
	MagnetBolt.late(entry or {}, data)
	Common.sound("BoltImpact", point)
	Common.shake(0.15, 0.15, point, 30)
end

-- ===== the magnetised body (Forms/MagnetField.magnetise) =====

local magnets: { [Instance]: () -> () } = setmetatable({}, { __mode = "k" }) :: any

function MagnetBolt.magnetise(data)
	local victim: Model? = data.victim
	local torso = victim and Shock.torsoOf(victim)
	if not victim or not torso then
		return
	end
	local el = Common.element(data.spell)
	local time: number = data.time or 1.6
	local radius: number = data.radius or 13
	local mine = Kit.isMine(data.caster, victim)
	local budget = Kit.budget.new(torso.Position, mine)
	local old = magnets[victim]
	if old then
		old()
	end
	Kit.starFlash(torso.Position, el.Primary, 3.5, 2, { pop = false, streak = false })
	Common.sound("ZapCharge", torso)
	-- iron grit clinging and swirling in round the body
	local att = Instance.new("Attachment")
	att.Parent = torso
	local cling = Common.emitter(att, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(MK.GRIT, MK.IRON),
		LightInfluence = 0.6,
		Size = Common.nseq({ { 0, 0.16 }, { 1, 0.07 } }),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Speed = NumberRange.new(-5, -3),
		Lifetime = NumberRange.new(0.35, 0.5),
		Rate = 60 * budget.lod,
	})
	cling.ShapePartial = 1
	-- filings racing over the floor toward its feet (the disc follows the body)
	local g, n = FR.ground(torso.Position, 8)
	local filings, disc = MK.filings(g, n, math.min(radius, 10), time, budget.lod)
	local light = Kit.floorLight(g, el.Light, 10, 1, time + 0.3, { budget = budget })
	-- field arcs to the bodies around it
	local near = {}
	for _, v in ipairs(Shock.near(torso.Position, radius, data.caster)) do
		if v.model ~= victim then
			table.insert(near, v.model)
		end
	end
	local stopLines = MK.bodyLines(function()
		return if torso.Parent then torso.Position else nil
	end, near, el, time, budget)
	local alive = true
	local nextC = 0
	Kit.every(function(_dt, t)
		if not alive or t > time or not torso.Parent then
			return false
		end
		local gp = FR.ground(torso.Position, 8)
		disc.CFrame = CFrame.new(gp + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		if t >= nextC then
			nextC = t + 0.07
			MK.crackle(torso.Position, 1.2, el)
		end
		return true
	end)
	local function stop()
		if not alive then
			return
		end
		alive = false
		magnets[victim] = nil
		cling.Enabled = false
		filings.Enabled = false
		stopLines()
		if light then
			Kit.fade(light, 0.3)
		end
		Common.cleanup(att, 0.8)
	end
	magnets[victim] = stop
	task.delay(time + 0.5, stop) -- safety: the release never came
end

function MagnetBolt.clash(data)
	local el = Common.element(data.spell)
	local mine = Kit.isMine(data.caster, data.a) or Kit.isMine(nil, data.b)
	local budget = Kit.budget.new(data.point, mine)
	MK.clash(data.point, el, budget, mine)
end

function MagnetBolt.release(data)
	local stop = data.victim and magnets[data.victim]
	if stop then
		stop()
	end
end

-- ===== a struck body =====

function MagnetBolt.hit(point: Vector3, el, data)
	MK.hit(point, el, data)
end

return MagnetBolt
