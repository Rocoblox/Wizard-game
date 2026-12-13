-- Prism look (Rare reaction Frost + Light, Wizard Combo Spells §4 row 13: "an ice crystal that splits into several
-- light beams"; Slow + Heal). Source "RightHand", pose "Prism" (a crystal grows on the open palm and is flicked
-- forward). Server: Forms/Prism.luau, which sends SpellStep cast / fire / tick / stop to this module.
-- Colours: Elements.Prism (ice cyan, warm gold light, cold shadow). The light splits into a cold-to-warm fan
-- (cyan, pale teal, white, gold, amber): never pink or violet (W-027).
--
--   charge  a clear double-pointed crystal (Blender PrismCrystal) grows on the open palm out of frost motes,
--           gold glints catch in it.
--   release frame one: a gold-white star at the palm; the crystal (life size, ~3 studs) flies out and stops where
--           it will hang, spinning slowly. The warning: gold motes and light rush INTO it, it heats from cyan to
--           white, a floor light grows under it, and hair-thin faint lines show where every beam will go (so it
--           can be dodged).
--   fire    frame one: a sun-flare at the crystal (star, rays, lens streak), the world kicks a little; the beams
--           snap out at full length at once: a white-hot core in a coloured rim with a soft halo, each a different
--           colour of the fan, flickering and breathing for BeamTime. Where a beam ends, sparks spray off the wall
--           or ground and a small sun mark burns in. Gold glints spit off the crystal.
--   hit     a struck body flashes the beam's colour (saturated; at most once a second), a small star and sparks.
--   end     the beams thin out to nothing, the crystal glows white and shatters into ice chips; gold motes hang.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Radiance = require(script.Parent.Radiance)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local Prism = {}

local WHITE = Color3.new(1, 1, 1)
-- the fan's colours, cold to warm (rim colour, saturated overlay colour for a body it hits)
local FAN = {
	{ rim = Color3.fromRGB(90, 205, 255), overlay = Color3.fromRGB(40, 160, 255) },
	{ rim = Color3.fromRGB(140, 238, 225), overlay = Color3.fromRGB(40, 200, 185) },
	{ rim = Color3.fromRGB(255, 246, 215), overlay = Color3.fromRGB(255, 200, 80) },
	{ rim = Color3.fromRGB(255, 212, 110), overlay = Color3.fromRGB(255, 180, 40) },
	{ rim = Color3.fromRGB(255, 170, 70), overlay = Color3.fromRGB(255, 140, 30) },
}
local LENGTH = 3.2 -- studs: the hanging crystal

type State = {
	crystal: any?,
	holder: BasePart,
	point: Vector3,
	spin: number,
	light: PointLight?,
	guides: { Beam },
	beams: { Beam },
	emitters: { ParticleEmitter },
	el: any,
	mine: boolean,
	done: boolean,
	count: number,
}
local states: { [Instance]: State } = {} -- caster -> the crystal hanging now (one at a time: the cooldown is longer)
local lastOverlay: { [Instance]: number } = {}

local function fanColor(i: number, n: number)
	local k = if n > 1 then (i - 1) / (n - 1) else 0.5
	return FAN[math.clamp(math.floor(k * (#FAN - 1) + 0.5) + 1, 1, #FAN)]
end

-- the crystal's base frame for a centre point (the mesh has no base pivot: its foot is its lower point)
local function place(c, center: Vector3, roll: number)
	c.setBase(Mesh.along(center - Vector3.yAxis * LENGTH * 0.5, Vector3.yAxis, roll))
end

-- ===== charge =====

function Prism.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local handle = Frost.palmCharge(data, windUp, {
		pieces = { { name = "PrismCrystal", rel = CFrame.new(0, 0.2, 0), length = 1.3, wide = 1 } },
		formAt = 0.3,
		grow = function(k: number)
			return 0.6 + 0.4 * k
		end,
		motes = 22,
	})
	if not handle then
		return nil
	end
	local t0 = os.clock()
	local done = false
	local nextGlint = 0
	Kit.every(function(_dt, t)
		if done or Common.cancelledSince(char, t0) then
			return false
		end
		if t >= nextGlint and t > windUp * 0.35 then
			nextGlint = t + 0.11
			local c = handle.crystals[1]
			if c and c.part.Parent then
				local p = c.part.Position
					+ Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 0.6
				Kit.starFlash(p, el.Secondary, 0.7, 2, { pop = false, streak = false })
			end
		end
		return t < windUp + 0.05
	end)
	return {
		stop = function(cancelled: boolean)
			done = true
			handle.stop(cancelled)
		end,
	}
end

-- ===== the throw and the warning =====

local function clear(s: State)
	s.done = true
	if s.crystal and s.crystal.part.Parent then
		s.crystal.part:Destroy()
	end
	if s.holder.Parent then
		s.holder:Destroy()
	end
end

-- data: caster, spell, origin, point, dir, dirs, travel, warning, beamTime
function Prism.cast(data)
	local el = Common.element(data.spell)
	local caster: Model? = data.caster
	local point: Vector3 = data.point
	local travel: number = data.travel or 0.2
	local warning: number = data.warning or 0.3
	local mine = Kit.isMine(caster)
	local budget = Kit.budget.new(point, mine)
	local from = (caster and Frost.palm(caster, data.spell)) or data.origin or point

	local key: Instance = caster or workspace
	local old = states[key]
	if old then
		clear(old)
	end
	local holder = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(from) })
	Common.cleanup(holder, travel + warning + (data.beamTime or 1.2) + 4)
	local s: State = {
		crystal = nil,
		holder = holder,
		point = point,
		spin = math.random() * 6.28,
		light = nil,
		guides = {},
		beams = {},
		emitters = {},
		el = el,
		mine = mine,
		done = false,
		count = #(data.dirs or {}),
	}
	states[key] = s

	-- the flick: a star at the palm, the crystal flies out at full size
	Kit.starFlash(from, el.Secondary, 3.5, 2, { pop = false })
	Common.sound("ShardCast", from)
	local c = Frost.crystal("PrismCrystal", CFrame.new(from), LENGTH, 1)
	if c then
		s.crystal = c
		place(c, from, s.spin)
		Frost.flashIn(c)
		Common.cleanup(c.part, travel + warning + (data.beamTime or 1.2) + 4) -- safety
	end
	local tr = Frost.trail(holder, 0.35, 0.16, 0)
	Kit.every(function(_dt, t)
		if s.done or not holder.Parent then
			return false
		end
		local k = math.min(t / math.max(travel, 0.05), 1)
		local e = 1 - (1 - k) ^ 3
		local pos = from:Lerp(point, e)
		holder.CFrame = CFrame.new(pos)
		s.spin += 0.02 + 0.25 * (1 - e)
		if s.crystal and s.crystal.part.Parent then
			place(s.crystal, pos + Vector3.new(0, math.sin(t * 3) * 0.08, 0), s.spin)
		end
		if k >= 1 then
			tr.Enabled = false
		end
		return true
	end)

	-- it stops: a small star; light gathers into it (the warning)
	task.delay(travel, function()
		if s.done then
			return
		end
		Kit.starFlash(point, WHITE, 3, 2, { pop = false })
		s.light = Kit.floorLight(point, el.Light, 14, 2.2, 0.6, { budget = budget, grow = warning, reach = 16 })
		if s.crystal then
			Frost.heatUp(s.crystal, warning)
		end
		-- gold motes and specks rushing in
		local _, att = Common.anchor(CFrame.new(point), warning + 0.8)
		local suck = Common.emitter(att, {
			Texture = Common.Tex.Spark4,
			Color = Common.seq(WHITE, el.Secondary),
			LightEmission = 1,
			Size = Common.nseq({ { 0, 0 }, { 0.3, 0.3 }, { 1, 0.08 } }),
			Speed = NumberRange.new(-16, -10),
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Lifetime = NumberRange.new(0.25, 0.3),
			Rate = math.max(budget:take("particles", 30) / math.max(warning, 0.1), 1),
		})
		suck.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
		att.Parent.Size = Vector3.one * 7
		table.insert(s.emitters, suck)
		task.delay(warning, function()
			suck.Enabled = false
		end)
		-- hair-thin guide lines along every beam's path
		local dirs: { Vector3 } = data.dirs or {}
		for i, d in ipairs(dirs) do
			local a0 = Instance.new("Attachment")
			a0.Parent = holder
			local a1 = Instance.new("Attachment")
			a1.Parent = holder
			a1.WorldPosition = point + d * 20
			local col = fanColor(i, #dirs)
			for _, g in
				ipairs(Kit.beam(a0, a1, {
					core = col.rim,
					color = col.rim,
					width = 0.05,
					soft = "none",
					alpha = 0.55,
					transparency = Common.nseq({ { 0, 0.4 }, { 0.6, 0.7 }, { 1, 1 } }),
				}))
			do
				table.insert(s.guides, g)
			end
		end
		Common.sound("BeamCharge", point)
	end)
end

-- ===== the beams =====

-- data: caster, spell, point, ends, beamTime
function Prism.fire(data)
	local key: Instance = data.caster or workspace
	local s = states[key]
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local ends: { Vector3 } = data.ends or {}
	local beamTime: number = data.beamTime or 1.2
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new(point, mine)
	if not s or s.done then
		-- we missed the cast message (joined late): a holder of our own
		local holder = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(point) })
		Common.cleanup(holder, beamTime + 3)
		s = {
			crystal = nil,
			holder = holder,
			point = point,
			spin = 0,
			light = nil,
			guides = {},
			beams = {},
			emitters = {},
			el = el,
			mine = mine,
			done = false,
			count = #ends,
		}
		states[key] = s
	end
	local st = s :: State
	st.count = #ends
	Kit.fade(st.guides, 0.08)
	st.guides = {}
	if st.light then
		Kit.popLight(st.light)
	end

	-- frame one: the sun-flare at the crystal and a small kick
	Radiance.flare(point, el, 9, { budget = budget })
	Kit.stage({ from = point, hold = 0.15, tint = el.Light, dim = 0.15, desaturate = 0.1 })
	Common.sound("BeamFire", point)
	Common.shake(0.2, 0.2, point, 40)

	-- every beam at full length on frame one
	local holder = st.holder
	local center = Instance.new("Attachment")
	center.Parent = holder
	center.WorldPosition = point
	local widths: { [Beam]: number } = {}
	local endJobs = {}
	for i, e in ipairs(ends) do
		local col = fanColor(i, #ends)
		local a1 = Instance.new("Attachment")
		a1.Parent = holder
		a1.WorldPosition = e
		local beams = Kit.beam(center, a1, {
			core = WHITE,
			color = col.rim,
			width = 0.3,
			halo = 3.5,
			alpha = 0.05,
		})
		for _, b in ipairs(beams) do
			widths[b] = b.Width0
			table.insert(st.beams, b)
		end
		table.insert(endJobs, { at = e, col = col })
	end
	-- the ends: a star, sparks spraying off the surface for as long as it burns, a small sun mark
	for i, j in ipairs(endJobs) do
		task.delay(0.02 * i, function()
			Kit.starFlash(j.at, j.col.rim, 2.5, 2, { pop = false })
			local _, att = Common.anchor(CFrame.lookAt(j.at, point), beamTime + 1)
			local sp = Common.emitter(att, {
				Texture = Common.Tex.Square,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Color = Common.seq(WHITE, j.col.rim),
				LightEmission = 1,
				LightInfluence = 0,
				Squash = Common.nseq({ { 0, 2.6 }, { 1, 1.6 } }),
				Size = Common.nseq({ { 0, 0.14 }, { 1, 0 } }),
				Speed = NumberRange.new(14, 30),
				Drag = 5,
				Acceleration = Vector3.new(0, -30, 0),
				SpreadAngle = Vector2.new(55, 55),
				EmissionDirection = Enum.NormalId.Front,
				Lifetime = NumberRange.new(0.15, 0.3),
				Rate = math.max(budget:take("particles", 16) / beamTime, 4),
			})
			table.insert(st.emitters, sp)
			Radiance.sunMark(j.at, (point - j.at).Unit, 2.2, el, { life = beamTime + 1.2 })
		end)
	end
	-- gold glints spitting off the crystal
	local _, gAtt = Common.anchor(CFrame.new(point), beamTime + 1)
	local glint = Common.emitter(gAtt, {
		Texture = Common.Tex.Spark4,
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.5 }, { 1, 0 } }),
		Speed = NumberRange.new(4, 9),
		Drag = 4,
		SpreadAngle = Vector2.new(180, 180),
		Lifetime = NumberRange.new(0.2, 0.35),
		Rate = math.max(budget:take("particles", 24) / beamTime, 4),
	})
	table.insert(st.emitters, glint)

	-- the beams breathe and flicker while they fire; the crystal keeps turning
	Kit.every(function(_dt, t)
		if st.done or #st.beams == 0 then
			return false
		end
		local pulse = 1 + 0.18 * math.sin(t * 38) + 0.1 * math.sin(t * 13)
		for b, w in pairs(widths) do
			if b.Parent then
				b.Width0 = w * pulse
				b.Width1 = b.Width0
			end
		end
		st.spin += 0.03
		if st.crystal and st.crystal.part.Parent then
			place(st.crystal, point, st.spin)
		end
		return t < beamTime + 1
	end)
end

-- ===== hits =====

-- data: caster, spell, point, hits = { { victim, point, beam } }
function Prism.tick(data)
	local s = data.caster and states[data.caster]
	local n = if s then s.count else 5
	for _, h in ipairs(data.hits or {}) do
		local victim: Model? = h.victim
		local vr = victim and Targets.root(victim)
		if victim and vr then
			local col = fanColor(h.beam or 1, math.max(n, 1))
			local t = os.clock()
			if t - (lastOverlay[victim] or -9) >= 1 then
				lastOverlay[victim] = t
				Kit.hitOverlay(victim, col.overlay, 0.35)
			end
			local at = h.point or vr.Position
			Kit.starFlash(at, col.rim, 2.6, 2, { pop = false })
			Kit.sparks(at, 10, { core = WHITE, color = col.rim, budget = Kit.budget.new(at, false), size = 0.15 })
		end
	end
end

-- ===== the end =====

function Prism.stop(data)
	local key: Instance = data.caster or workspace
	local s = states[key]
	if not s or s.done then
		return
	end
	local el = s.el
	local point: Vector3 = data.point or s.point
	Kit.fade(s.beams, 0.2)
	for _, e in ipairs(s.emitters) do
		e.Enabled = false
	end
	local c = s.crystal
	s.done = true
	if states[key] == s then
		states[key] = nil
	end
	if c and c.part.Parent then
		Frost.heatUp(c, 0.12)
		task.delay(0.12, function()
			Frost.popInOrder({ c }, 0, el, Kit.budget.new(point, s.mine), 0.01)
			Frost.shatter(point, Vector3.yAxis, 6, 0.5, 16)
			Radiance.motes(point, 18, el, { budget = Kit.budget.new(point, s.mine) })
			Common.sound("ShardImpact", point)
		end)
	end
	Common.cleanup(s.holder, 1.5)
end

return Prism
