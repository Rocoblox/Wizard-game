-- Frostbite Wall look (Epic wave 3, Frost + Shadow + Wall = a Wall made of Frostbite, Wizard Combo Spells §6; Slow +
-- Blind). Server: Forms/Wall.luau (WallUp, WallCrash; it slides forward, W-039, and crashes the instant it stops,
-- W-046) + Forms/FrostbiteMist.luau option Mist, Shape "bank" (SpellStep "mist" = where it fell, a bank of mist keeps
-- rolling forward; "bite" = it bites whoever it rolls over). Colours: Config Elements.Frostbite; family pieces in
-- Fx/FrostbiteKit.luau. Its own shape (W-038): a row of dark ice spires standing in a curtain of cold dark mist, a
-- frozen barrier you can just see through; when it falls it breaks into the mist itself.
--
-- In plain words, phase by phase:
--   charge   (pose "FrostbiteWall": a crouch, both palms pressed down at the ground, then swept up) a thin pale frost
--            line snaps onto the ground where the wall will rise, frost creeping along it, dark mist seeping out of it,
--            a cold floor light growing.
--   rise     a cold star at the base; the wall surges up (WallMove's rearing wave): a row of ice spires, tall in the
--            middle and shorter at the ends, flashing white and cooling to ice; a curtain of see-through navy mist
--            rising up its face with frost glints in it, a pale frost rim rolling off its top edge, frost needles and
--            a low pale mist at its foot, a dim cold light inside.
--   advance  it slides forward, frosting the ground it passes; anyone touching it flashes cold indigo.
--   crash    the instant it stops it rears and topples forward: the spires heat white and shatter one by one, the
--            mist slams down flat over the strip in front (a cold star, a short dim, frost streaks, a thin ring).
--   bank     (Mist "bank") the mist it broke into lies on that strip as a low bank and keeps rolling forward slowly for
--            Mist.Duration s: dark mist, a pale frost rim, glints and wisps; whoever it rolls over is bitten (frost
--            needles crust on them, more the longer they stay in it). Then it thins away.
--   hit      dark mist and ice streaks off the body; it flashes cold indigo (once a second at most).
--
-- Interface: charge(data, windUp) (Fx/Charge.luau OWN), up(data) / crash(data, state) (Fx/Wall.luau Own), mist /
-- bite (SpellStep), hit(point, el, data) (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local WallMove = require(script.Parent.WallMove)
local FK = require(script.Parent.FrostbiteKit)

local FrostbiteWall = {}

-- ===== charge: the frost line where the wall will rise =====

function FrostbiteWall.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el, spell = Common.element(data.spell)
	local aim: Vector3? = data.aim
	local look = if aim then Vector3.new(aim.X - root.Position.X, 0, aim.Z - root.Position.Z) else Vector3.zero
	if look.Magnitude < 0.5 then
		look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	end
	look = look.Unit
	local center = root.Position + look * spell.Distance
	local g = Ground.find(center + Vector3.new(0, 3, 0), Vector3.yAxis, 12)
	local pos = if g then g.position else center - Vector3.new(0, 3, 0)
	local cf = CFrame.lookAt(pos, pos + look)
	local w = spell.Width
	local lod = Kit.budget.lod(pos, Kit.isMine(char))
	-- the pale frost line, growing out from the middle
	local seam = Common.part({
		Size = Vector3.new(0.3, 0.08, 0.15),
		CFrame = cf * CFrame.new(0, 0.05, 0),
		Color = el.Secondary,
		Material = Enum.Material.Neon,
		Transparency = 0.35,
	})
	Common.tween(seam, windUp, { Size = Vector3.new(w, 0.08, 0.2) }, Enum.EasingStyle.Linear)
	Common.cleanup(seam, windUp + 2)
	-- dark mist seeping out along it, frost glints
	local box = Common.part({ Size = Vector3.new(w, 0.4, 1), CFrame = cf * CFrame.new(0, 0.3, 0), Transparency = 1 })
	Common.cleanup(box, windUp + 2)
	local seep = Common.emitter(
		box,
		FK.mist(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			EmissionDirection = Enum.NormalId.Top,
			Rate = 4,
			Speed = NumberRange.new(0.5, 1.5),
			Size = Common.nseq({ { 0, 1 }, { 1, 2.6 } }),
			Acceleration = Vector3.new(0, -0.5, 0),
			Lifetime = NumberRange.new(0.7, 1),
		})
	)
	local glint = Common.emitter(box, FK.glints(el, { Shape = Enum.ParticleEmitterShape.Box, Rate = 10 * lod }))
	Frost.frostSheet(pos, Vector3.yAxis, math.min(w * 0.6, 8), windUp + 1.5, el)
	local light = Kit.floorLight(pos, el.Light, 12, 1.6, 0.4, { grow = windUp })
	Common.sound("CastCharge", pos)
	Common.sound("CloudCast", root)
	local done = false
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		seep.Rate = (4 + 18 * k) * math.max(lod, 0.4)
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			seep.Enabled = false
			glint.Enabled = false
			Kit.fade(seam, if cancelled then 0.25 else 0.1)
			Kit.popLight(light, cancelled)
			if cancelled then
				Common.sound("CastFizzle", pos)
			end
		end,
	}
end

-- ===== the wall =====

function FrostbiteWall.up(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local duration: number = data.duration or 1.3
	local w, h = size.X, size.Y
	local m = WallMove.new(data)
	local life = duration + 6
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new(cf.Position, mine)
	local lod = math.max(budget.lod, 0.4)
	local basePos = (cf * CFrame.new(0, -h / 2, 0)).Position

	-- frame one: a cold star at the base, mist thrown up
	FK.star(basePos + Vector3.new(0, 1.2, 0), el, 8)
	Kit.flipBurst(
		basePos + Vector3.new(0, 0.5, 0),
		"SmokeRoll",
		4,
		FK.mist(el, {
			SpreadAngle = Vector2.new(60, 10),
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(10, 16),
			Drag = 5,
			Size = Common.nseq({ { 0, 2 }, { 1, 4 } }),
			Lifetime = NumberRange.new(0.4, 0.6),
		}),
		{ budget = Kit.budget.new(basePos, mine) }
	)

	-- the spires: a row of ice spires along the wall (tall in the middle, shorter at the ends), riding the wall
	local spires = {}
	local count = if budget.lod >= 0.75 then 7 elseif budget.lod >= 0.4 then 5 else 3
	for i = 1, count do
		local k = (i - 0.5) / count
		local x = (k - 0.5) * w * 0.9
		local tall = h * (0.5 + 0.35 * math.sin(k * math.pi)) * (0.85 + math.random() * 0.25)
		local lean = (math.random() - 0.5) * 0.25
		local rel = CFrame.new(x, -h / 2 - 0.2, (math.random() - 0.5) * 0.6)
			* CFrame.Angles(lean, 0, (math.random() - 0.5) * 0.2)
		local c = Frost.crystal(if i % 2 == 0 then "CrystalShardC" else "CrystalSpireB", m.vis() * rel, tall, 1.6)
		if c then
			table.insert(spires, { c = c, rel = rel })
		end
	end
	-- they burst up from the middle outward over ~4 frames
	for i, s in ipairs(spires) do
		local order = math.abs(i - (#spires + 1) / 2)
		task.delay(order * 0.02, function()
			if s.c.part.Parent then
				Frost.grow(s.c, { lavender = false })
				s.c.glow(0.6, el.Primary) -- a dim cold indigo inside the ice
			end
		end)
	end

	-- the curtain: see-through navy mist rising up the face, frost glints in it (box volumes that move with the wall)
	local face = Common.part({
		Size = Vector3.new(w * 0.95, h * 0.7, 1.6),
		CFrame = cf * CFrame.new(0, -h * 0.1, 0),
		Transparency = 1,
	})
	m.add(face)
	Common.cleanup(face, life)
	local top = Common.part({
		Size = Vector3.new(w * 0.95, 0.6, 1.2),
		CFrame = cf * CFrame.new(0, h * 0.32, 0),
		Transparency = 1,
	})
	m.add(top)
	Common.cleanup(top, life)
	local foot =
		Common.part({ Size = Vector3.new(w, 0.8, 2), CFrame = cf * CFrame.new(0, -h / 2 + 0.4, 0), Transparency = 1 })
	m.add(foot)
	Common.cleanup(foot, life)
	local list: { ParticleEmitter } = {}
	local function add(parent, props)
		local e = Common.emitter(parent, props)
		table.insert(list, e)
		return e
	end
	local fs = math.clamp(h * 0.3, 2.2, 3.6)
	add(
		face,
		FK.mist(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			EmissionDirection = Enum.NormalId.Top,
			Rate = w * h * 0.16 * lod,
			Speed = NumberRange.new(1, 2.5),
			Acceleration = Vector3.new(0, 1, 0),
			Size = Common.nseq({ { 0, fs * 0.7 }, { 0.5, fs }, { 1, fs * 1.2 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.2 }, { 0.75, 0.35 }, { 1, 1 } }),
			RotSpeed = NumberRange.new(-30, 30),
			Lifetime = NumberRange.new(0.8, 1.1),
		})
	)
	add(face, FK.glints(el, { Shape = Enum.ParticleEmitterShape.Box, Rate = w * 1.6 * lod }))
	add(
		top,
		FK.rim(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			EmissionDirection = Enum.NormalId.Top,
			Rate = w * 0.9 * lod,
			Speed = NumberRange.new(0.5, 1.5),
			Acceleration = Vector3.new(0, -1.5, 0), -- cold mist rolls off the top and sinks
			Size = Common.nseq({ { 0, 1.2 }, { 1, 2.4 } }),
			Lifetime = NumberRange.new(0.8, 1.1),
		})
	)
	add(
		foot,
		FK.rim(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = w * 0.7 * lod,
			Speed = NumberRange.new(0.5, 1.5),
			Size = Common.nseq({ { 0, 1.4 }, { 1, 2.8 } }),
			Lifetime = NumberRange.new(0.7, 1),
		})
	)
	budget:take("emitters", #list)
	local light = if budget:take("lights", 1) >= 1 then Common.light(face, el.Light, 16, 1.1) else nil
	Common.sound("WallUp", basePos)
	Common.sound("ShardImpact", basePos)

	local gone = false
	local nextFrost = 0
	Kit.every(function(dt)
		if gone then
			return false
		end
		local v = m.vis()
		for _, s in ipairs(spires) do
			if s.c.part.Parent then
				s.c.setBase(v * s.rel)
			end
		end
		nextFrost -= dt
		if m.moving() and nextFrost <= 0 then
			nextFrost = 0.12
			local p = (m.cf() * CFrame.new((math.random() - 0.5) * w * 0.8, -h / 2, 0.8)).Position
			Frost.frostSheet(p, Vector3.yAxis, 3 + math.random() * 1.5, 2.5, el)
		end
		return true
	end)

	local state = { mover = m }
	function state.crash(d)
		if state.crashed then
			return
		end
		state.crashed = true
		local fall: number = d.fall or 0.3
		-- the spires heat white as it rears, then shatter one by one as it falls
		for _, s in ipairs(spires) do
			if s.c.part.Parent then
				Frost.heatUp(s.c, fall * 0.5)
			end
		end
		m.crash(d, function()
			gone = true
			for _, e in ipairs(list) do
				e.Enabled = false
			end
			if light then
				Kit.fade(light, 0.3)
			end
			local cl = {}
			for _, s in ipairs(spires) do
				table.insert(cl, s.c)
			end
			Frost.popInOrder(cl, 0.02, el, Kit.budget.new(basePos, mine), 0)
			task.delay(2, function()
				for _, c in ipairs(cl) do
					if c.part.Parent then
						c.part:Destroy()
					end
				end
			end)
			Common.cleanup(face, 1.5)
			Common.cleanup(top, 1.5)
			Common.cleanup(foot, 1.5)
			FrostbiteWall.slam(d, el, mine)
		end)
	end
	return state
end

-- the landing: the mist slams down flat over the strip in front, a cold star, frost streaks, a thin ring
function FrostbiteWall.slam(d, el, mine: boolean)
	local zone, zw, zl = WallMove.zone(d)
	local p = zone.Position
	local b1 = Kit.budget.new(p, mine)
	Kit.stage({ from = p, hold = 0.1, worldOnly = true, tint = el.Light, world = 0.18 })
	FK.star(p + Vector3.new(0, 1.2, 0), el, 9)
	local jobs = {}
	local count = if b1.lod >= 0.75 then 10 elseif b1.lod >= 0.4 then 7 else 4
	for i = 1, count do
		local k = (i - 0.5) / count - 0.5
		local at = (zone * CFrame.new(k * zw, 0.8, 0)).Position
		local side = if i % 2 == 0 then zone.RightVector else -zone.RightVector
		local out = (zone.LookVector + side * 0.4).Unit
		table.insert(jobs, { at = CFrame.lookAt(at, at + out), n = 1 })
	end
	Kit.emitMany(
		FK.mist(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(30, 6),
			Speed = NumberRange.new(10, 16),
			Drag = 3.5,
			Size = Common.nseq({ { 0, 2 }, { 0.5, 3.6 }, { 1, 4.4 } }),
			Lifetime = NumberRange.new(0.6, 0.8),
		}),
		jobs,
		{ budget = b1, lanes = 2 }
	)
	Kit.emitMany(
		FK.rim(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(30, 6),
			Speed = NumberRange.new(12, 18),
			Drag = 3.5,
			Size = Common.nseq({ { 0, 1.2 }, { 1, 2.8 } }),
			Lifetime = NumberRange.new(0.5, 0.7),
		}),
		jobs,
		{ budget = b1, lanes = 2 }
	)
	local b2 = Kit.budget.new(p, mine)
	Mesh.play("RingThin", {
		cf = Mesh.up(p + Vector3.new(0, 0.12, 0), Vector3.yAxis),
		scale = Vector3.new(zw * 0.07, 3, zw * 0.07),
		grow = Vector3.new(zl / (zw * 0.07) * 1.1, 0.2, zl / (zw * 0.07) * 1.1),
		time = 0.35,
		hold = 0.05,
		color = el.Secondary,
		alpha = { 0.2, 1 },
		dark = el.Dark,
	})
	task.delay(0.04, function()
		FK.streaks(p + Vector3.new(0, 1.2, 0), 22, {
			el = el,
			dir = Vector3.yAxis,
			spread = 85,
			speed = { 25, 50 },
			gravity = 30,
			budget = b2,
		})
	end)
	Kit.groundMark("frost", p, Vector3.yAxis, math.min(zw, 12), { el = el, coolDark = true, budget = b2 })
	Kit.floorLight(p, el.Light, zw, 1.8, 0.5, { budget = b2 })
	Common.sound("SlamImpact", p)
	Common.sound("WallBreak", p)
	Common.sound("CloudCast", p)
	Common.shake(if mine then 0.45 else 0.25, 0.3, p, 45)
end

function FrostbiteWall.crash(data, state)
	if state and state.crash then
		state.crash(data)
	end
end

-- ===== the bank of mist rolling on (Forms/FrostbiteMist "bank", SpellStep) =====

function FrostbiteWall.mist(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	if typeof(cf) ~= "CFrame" then
		return
	end
	FK.cloud(el, {
		cf = cf,
		width = data.width or 15,
		length = data.depth or 6,
		drift = data.drift or 0,
		height = data.height,
		duration = data.duration or 3,
		wisps = 6,
		mine = Kit.isMine(data.caster),
	})
end

FrostbiteWall.bite = FK.bite

-- ===== a struck body =====

function FrostbiteWall.hit(point: Vector3, el, data)
	FK.hit(point, el, data)
end

return FrostbiteWall
