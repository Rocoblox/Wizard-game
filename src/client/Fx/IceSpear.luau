-- Ice Spear look (Frost + Bolt, Source RightHand; VFX overhaul phase C, frost reel look:
-- Docs/VfxReference/frost_breakdown.md). One long spear of solid ice, not the Ice Shards fan. No wand: the spear
-- is conjured in the right hand and thrown like a javelin (CastPose "IceSpear").
--
-- In plain words, phase by phase:
--   charge   cold motes pulled into the palm, a breath of mist; then the spear pops into the hand under a small
--            star flash (white, cooling to cyan), lying along the throw, and lengthens as the throw winds up.
--   release  a big star flash at the hand, two razor rings snapping out one frame apart, a thin white crescent of
--            wind ahead of the hand, lavender speed streaks and a puff of mist; the held spear is gone on the
--            same frame (the thrown one takes over).
--   flight   the solid spear (IceLance: a faceted lance with inner facets, baked bright edges; falls back to a
--            thin CrystalSpireB) flashes white on frame one and cools to cyan, point first, a lavender streak off
--            its tip, two thin white wind ribbons spiralling round the shaft, a long frost-mist tail and glitter.
--   impact   a 3-frame star; on the ground or a wall a flat white flash, the spear stuck in a third deep with a
--            crown of crystals bursting out round it (two waves, a frame apart), lavender streaks off their
--            tips, chips, mist, a frost mark and a short floor light. ~1.2 s later the crown pops one by one and
--            the spear lingers a beat longer as a white spear, then pops too. On a body: the body flashes frost
--            blue, the spear shatters into chips and a ring of splinters pops off the body.
--
-- Interface (Fx/Bolt.luau Own + Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late.

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local IceSpear = {}

local WHITE, EDGE, LAVENDER = Frost.WHITE, Frost.EDGE, Frost.LAVENDER
local LENGTH = 7.5 -- studs (a real thrown spear: reads at the ~25-stud showcase distance)
local HOLD = 1.2 -- seconds the stuck spear and its crown stand
local LANCE_WIDE = 1.5 -- width share of the IceLance mesh (a thick shaft, a broad head)
local SPIRE_WIDE = 0.55 -- width share when the IceLance mesh is missing (CrystalSpireB is a fat spire)

local function wide(): number
	return if Mesh.has("IceLance") then LANCE_WIDE else SPIRE_WIDE
end

-- the spear and its wind ribbons, by projectile core
type Flight = { lance: Frost.Crystal?, ribbons: { BasePart }, sheath: { Beam } }
local flights: { [BasePart]: Flight } = setmetatable({}, { __mode = "k" }) :: any

-- ===== charge: the spear forms in the hand =====

function IceSpear.charge(data, windUp: number)
	return Frost.palmCharge(data, windUp, {
		pieces = {
			-- along the throw, its butt behind the palm, so the hand holds it a third of the way down
			{ name = "IceLance", rel = CFrame.new(0, -LENGTH * 0.35, 0), length = LENGTH, wide = wide() },
		},
		alongAim = true,
		formAt = 0.25,
		motes = 34,
		grow = function(k)
			return 0.55 + 0.45 * k
		end,
	})
end

-- ===== release =====

function IceSpear.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster))
	Kit.starFlash(origin, el.Primary, 5.5, 2)
	for i, s in ipairs({ { 0.4, 3 }, { 0.7, 4.2 } }) do
		Frost.afterFrames(i - 1, function()
			Mesh.play("RingThin", {
				cf = Mesh.up(origin + dir * (i - 1) * 1.2, dir),
				scale = Vector3.new(s[1], 3, s[1]),
				grow = Vector3.new(s[2], 0.2, s[2]),
				time = 0.16,
				hold = 0,
				color = if i == 1 then WHITE else EDGE,
				alpha = { 0, 1 },
			})
		end)
	end
	-- a thin crescent of wind just ahead of the hand, bulging along the throw
	Kit.slash(CFrame.lookAt(origin + dir * 1.5, origin + dir * 3) * CFrame.Angles(0, 0, math.rad(80)), {
		color = LAVENDER,
		core = WHITE,
		size = 4.5,
		time = 0.16,
		sweep = 0.5,
		darkCopy = false,
	})
	Frost.streaks(origin, 20, { dir = dir, spread = 16, speed = { 55, 95 }, life = { 0.1, 0.22 }, budget = budget })
	Frost.puff(origin, 3, 1, budget, { Speed = NumberRange.new(2, 6), Lifetime = NumberRange.new(0.5, 0.8) })
	Common.sound("ShardCast", origin)
	Common.sound("BoltCast", origin)
end

-- ===== flight =====

function IceSpear.make(origin: Vector3, dir: Vector3, el, data)
	local core =
		Common.part({ Size = Vector3.one * 0.4, CFrame = CFrame.lookAt(origin, origin + dir), Transparency = 1 })
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster))
	local fl: Flight = { lance = nil, ribbons = {}, sheath = {} }
	local c = Frost.crystal("IceLance", Mesh.along(origin - dir * LENGTH * 0.6, dir, 0), LENGTH, wide())
	if c then
		Frost.flashIn(c)
		fl.lance = c
	end
	-- the glow sheath: a white-hot line with a cyan rim and a soft halo along the whole spear (reads far away)
	fl.sheath = Frost.sheath(core, LENGTH * 0.95, 0.5, el, 0.1)
	-- a wide frost trail off the shaft
	local wake = Frost.trail(core, 1.4, 0.35, 0.3)
	wake.Brightness = 2
	-- the tip's white-lavender streak (an attachment pair at the point)
	local tip = Common.part({ Size = Vector3.one * 0.2, CFrame = core.CFrame, Transparency = 1, Parent = core })
	tip.Name = "Tip"
	local tr = Frost.trail(tip, 0.9, 0.28, 0)
	tr.Brightness = 3
	-- two white wind ribbons spiralling round the shaft
	for _ = 1, 2 do
		local r = Common.part({ Size = Vector3.one * 0.2, CFrame = core.CFrame, Transparency = 1, Parent = core })
		local rt = Frost.trail(r, 0.3, 0.3, 0.1)
		rt.Color = ColorSequence.new(WHITE, EDGE)
		table.insert(fl.ribbons, r)
	end
	-- a long frost-mist tail and glitter off the butt
	local att = Instance.new("Attachment")
	att.Position = Vector3.new(0, 0, LENGTH * 0.55)
	att.Parent = core
	Common.emitter(
		att,
		Frost.mist({
			Rate = math.floor(40 * lod + 0.5),
			LightEmission = 0.45,
			Size = Common.nseq({ { 0, 1.4 }, { 1, 3.6 } }),
			Transparency = Common.nseq({ { 0, 0.45 }, { 0.5, 0.7 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 1.2),
			Acceleration = Vector3.new(0, -2, 0),
			Lifetime = NumberRange.new(0.45, 0.7),
		})
	)
	Common.emitter(att, Frost.glitterProps({ Rate = math.floor(16 * lod + 0.5) }))
	flights[core] = fl
	return core
end

function IceSpear.step(entry, pos: Vector3, dir: Vector3, dt: number)
	entry.t = (entry.t or 0) + dt
	local core = entry.core
	core.CFrame = CFrame.lookAt(pos, pos + dir)
	local fl = flights[core]
	if not fl then
		return
	end
	if fl.lance then
		fl.lance.setBase(Mesh.along(pos - dir * LENGTH * 0.6, dir, entry.t * 3))
	end
	local tip = core:FindFirstChild("Tip") :: BasePart?
	if tip then
		tip.CFrame = CFrame.lookAt(pos + dir * LENGTH * 0.4, pos + dir * LENGTH)
	end
	local frame = CFrame.lookAt(pos, pos + dir)
	for i, r in ipairs(fl.ribbons) do
		local a = entry.t * 26 + i * math.pi
		r.CFrame = frame * CFrame.new(math.cos(a) * 1.1, math.sin(a) * 1.1, -LENGTH * 0.1)
	end
end

function IceSpear.stop(entry, _data)
	local core = entry.core
	local fl = flights[core]
	entry.lance = fl and fl.lance -- the impact decides what happens to it (stuck, or shattered)
	if fl and #fl.sheath > 0 then
		Kit.fade(fl.sheath, 0.12)
	end
	flights[core] = nil
	for _, d in ipairs(core:GetDescendants()) do
		if d:IsA("ParticleEmitter") or d:IsA("Trail") then
			d.Enabled = false
		end
	end
	Common.cleanup(core, 0.8)
end

-- ===== impact =====

local function overlay(entry, data, el)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		Kit.hitOverlay(data.victim, el.Primary)
	end
end

function IceSpear.late(entry, data)
	overlay(entry, data, Common.element(data.spell))
end

function IceSpear.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local dir: Vector3 = (entry and entry.dir) or -normal
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(point, mine)
	local lance: Frost.Crystal? = entry and entry.lance
	if entry then
		entry.lance = nil
	end

	if data.fizzle or data.victim then
		-- the spear shatters where it is: white for 2 frames, then chips and mist, chunks of it flung on
		if lance and lance.part.Parent then
			Frost.shatter(lance.part.Position, dir, 7, 1.2, 26)
			Kit.removeInOrder({ lance.part }, 0, "ice", { el = el, color = Frost.ICE, core = EDGE, budget = budget })
		end
		if data.fizzle then
			return
		end
	end

	-- f0: the hit star (3 frames) and a razor shock ring
	Kit.starFlash(point + normal * 0.4, el.Primary, 13, 3)
	Mesh.play("RingThin", {
		cf = Mesh.up(point + normal * 0.3, normal),
		scale = Vector3.new(1, 3, 1),
		grow = Vector3.new(7, 0.3, 7),
		time = 0.22,
		hold = 0,
		color = WHITE,
		colorTo = EDGE,
		alpha = { 0, 1 },
	})
	Common.sound("ShardImpact", point)
	Common.shake(0.3, 0.18, point, 35)
	local out = (normal - dir * 0.25).Unit

	if data.victim then
		overlay(entry, data, el)
		local splinters: { Frost.Crystal } = {}
		for i = 1, 7 do
			local d = (out + Frost.outDir(out, i * 0.9) * 1.1).Unit
			local c = Frost.crystal("CrystalShardC", Mesh.along(point - d * 0.2, d, math.random() * 6), 2, 1.6)
			if c then
				Frost.afterFrames(1 + (i % 2), function()
					Frost.grow(c)
				end)
				table.insert(splinters, c)
			end
		end
		Frost.streaks(point, 28, { dir = out, spread = 75, speed = { 45, 90 }, life = { 0.15, 0.3 }, budget = budget })
		Frost.puff(point, 4, 2, budget)
		local _, att = Common.anchor(CFrame.lookAt(point, point + out), 1.5)
		Frost.chips(att, budget:take("particles", 12), { SpreadAngle = Vector2.new(80, 80) })
		task.delay(0.35, function()
			Frost.popInOrder(splinters, 0.03, el, Kit.budget.new(point, mine), 0.08)
		end)
		return
	end

	-- the surface: a flat white flash, the spear stuck a third deep, a crown of crystals bursting out round it
	local ground = normal.Y > 0.6
	Frost.groundFlash(point, normal, 8)
	Frost.shatter(point + normal * 0.5, normal, 4, 0.8, 18)
	Frost.streaks(point, 22, { dir = out, spread = 70, speed = { 40, 80 }, budget = budget })
	if lance and lance.part.Parent then
		lance.setBase(Mesh.along(point + dir * LENGTH * 0.33, -dir, math.random() * 6))
		lance.place(1)
		Frost.flashIn(lance)
	else
		local c = Frost.crystal("IceLance", Mesh.along(point + dir * LENGTH * 0.33, -dir, 0), LENGTH, wide())
		if c then
			Frost.flashIn(c)
		end
		lance = c
	end
	local crown: { Frost.Crystal } = {}
	local tips = {}
	for wave = 1, 2 do
		Frost.afterFrames(wave, function()
			local n = if wave == 1 then 4 else 5
			for i = 1, n do
				local a = (i / n) * math.pi * 2 + wave * 0.6 + (math.random() - 0.5) * 0.4
				local o = Frost.outDir(normal, a)
				local elev = math.rad(if wave == 1 then 55 + math.random() * 15 else 30 + math.random() * 12)
				local d = (o * math.cos(elev) + normal * math.sin(elev)).Unit
				local len = if wave == 1 then 3 + math.random() * 1.1 else 1.9 + math.random() * 0.8
				local name = if wave == 1 and i % 2 == 0 then "CrystalSpireB" else "CrystalShardC"
				local base = point + o * (0.4 + wave * 0.35) - normal * 0.2
				local c = Frost.crystal(
					name,
					Mesh.along(base, d, math.random() * 6),
					len,
					if name == "CrystalSpireB" then 0.6 else 1.5
				)
				if c then
					Frost.grow(c)
					table.insert(crown, c)
					table.insert(tips, { pos = base + d * len, out = d })
				end
			end
			if wave == 2 then
				local jobs = {}
				local per = math.max(math.floor(budget:take("particles", 24) / math.max(#tips, 1)), 1)
				for _, tp in ipairs(tips) do
					table.insert(jobs, { cf = CFrame.lookAt(tp.pos, tp.pos + tp.out), n = per })
				end
				Frost.emitAlong({
					Texture = Common.Tex.Square,
					Orientation = Enum.ParticleOrientation.VelocityParallel,
					Color = Common.seq(WHITE, LAVENDER),
					LightEmission = 1,
					Squash = Common.nseq({ { 0, 3 }, { 1, 2 } }),
					Size = Common.nseq({ { 0, 0.2 }, { 1, 0 } }),
					Speed = NumberRange.new(35, 60),
					Drag = 8,
					SpreadAngle = Vector2.new(12, 12),
					EmissionDirection = Enum.NormalId.Front,
					Lifetime = NumberRange.new(0.12, 0.25),
				}, jobs, 2)
			end
		end)
	end
	Frost.afterFrames(2, function()
		local _, att = Common.anchor(CFrame.lookAt(point, point + normal), 2)
		Frost.chips(
			att,
			budget:take("particles", 14),
			{ SpreadAngle = Vector2.new(70, 70), Speed = NumberRange.new(8, 16) }
		)
		Frost.puff(point + normal * 0.5, 4, 1.4, budget, {
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(80, 80),
			Speed = NumberRange.new(2, 5),
			Lifetime = NumberRange.new(0.9, 1.3),
		})
	end)
	if ground then
		Kit.groundMark("frost", point, normal, 7, { el = el, budget = budget, life = HOLD + 2 })
	end
	Kit.floorLight(point, el.Light, 12, 2, 0.4, { budget = budget })

	-- the end: the crown pops one by one, then the spear lingers as a white spear and pops last
	task.delay(HOLD, function()
		local left = Frost.popInOrder(crown, 0.035, el, Kit.budget.new(point, mine))
		local sp = lance
		if sp and sp.part.Parent then
			task.delay(math.max(left - 0.1, 0), function()
				Frost.heatUp(sp, 0.3)
			end)
			task.delay(left + 0.25, function()
				Kit.removeInOrder({ sp.part }, 0, "ice", {
					el = el,
					color = Frost.ICE,
					core = EDGE,
					budget = Kit.budget.new(point, mine),
				})
				Common.sound("ShardImpact", point)
			end)
		end
	end)
	task.delay(HOLD + 3, function() -- safety
		for _, c in ipairs(crown) do
			if c.part.Parent then
				c.part:Destroy()
			end
		end
		if lance and lance.part.Parent then
			lance.part:Destroy()
		end
	end)
end

return IceSpear
