-- Light Dome look (Epic, Element + Technique: Light + Orb + Wall, Source "Chest", pose "LightDome"; Epic pilot
-- 2026-12-10). "Bubble around you that stops spells for a moment, in Light. Adds Heal." Server: Forms/Dome +
-- DeflectService (the Dome fully protects its owner, W-046), option StopHeal: every spell it stops heals its owner
-- a little (W-034, capped per dome). Light's look language (Fx/Radiance.luau): hard white-gold stars, thin rays,
-- gold rims round white cores, lit dust motes hanging in the air; never a big bright blob near the caster.
--
-- Charge (Charge.luau OWN -> charge): both hands drawn to the chest; a small sun forms there (Radiance.charge: a
--   white core, a turning star corona, a growing floor light, a glint just before).
-- Up (SpellStep "up"): a short white star at the chest (about 0.1 s), a halo racing out over the floor; a CROWN of
--   light blades (Blender "EpicSunCrown", white cores in gold rims) bursts up round the feet at the dome's edge,
--   and from its blades eight thin arcs of light sweep up and meet overhead (the bubble is drawn as a cage of
--   light, not a shell); a sun mark is burnt into the floor where it went up, motes hang inside.
-- Standing: it follows its owner; the arcs and the crown breathe slowly from gold toward the Dark amber; dust motes
--   drift in the light.
-- Stop (SpellStep "stop", a spell stopped on it): a hard sun-flare where it struck, a ring on the surface, sparks
--   thrown back the way it came, the arcs flash white; if it healed its owner: gold motes stream up off the floor
--   into them and a soft gold glint at the chest.
-- Down (SpellStep "down"): the arcs fold down into the crown, which sinks into the floor; a last ring and a few
--   motes left hanging.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Radiance = require(script.Parent.Radiance)

local LightDome = {}

local WHITE = Color3.new(1, 1, 1)
local ARCS = 8
local CROWN_H = 2.2 -- studs tall, the crown of blades

type Arc = { a0: Attachment, a1: Attachment, beams: { Beam } }
type State = {
	root: BasePart,
	radius: number,
	holder: BasePart,
	arcs: { Arc },
	crown: any,
	motes: ParticleEmitter?,
	rise: number,
	heat: number,
	alive: boolean,
	closing: boolean,
}
local domes: { [Instance]: State } = setmetatable({}, { __mode = "k" }) :: any

local function chest(char: Model): Vector3?
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root and root:IsA("BasePart") then
		return root.Position + root.CFrame.LookVector * 1.1 + Vector3.new(0, 0.6, 0)
	end
	return nil
end

local function feet(root: BasePart): Vector3
	return root.Position - Vector3.new(0, 3, 0)
end

local function kill(s: State)
	if not s.alive then
		return
	end
	s.alive = false
	s.crown.destroy()
	if s.motes then
		s.motes.Enabled = false
	end
	for _, a in ipairs(s.arcs) do
		for _, b in ipairs(a.beams) do
			b.Enabled = false
		end
	end
	Common.cleanup(s.holder, 2)
end

-- place the arcs: from the crown at the edge (rising `rise` of the way) up over the top (Bezier quarter circles)
local function placeArcs(s: State, t: number)
	local r = s.radius
	local k = s.rise
	local spin = t * 0.25
	local apexY = r * 0.82 * k
	for i, a in ipairs(s.arcs) do
		local ang = (i - 1) / ARCS * math.pi * 2 + spin
		local out = Vector3.new(math.cos(ang), 0, math.sin(ang))
		local p0 = out * r + Vector3.new(0, CROWN_H * 0.6, 0)
		local p1 = Vector3.new(0, CROWN_H * 0.6 + apexY, 0)
		-- a0 Axis (its X) points up, a1 Axis points the way the arc is still going at the top (inward)
		a.a0.CFrame = CFrame.fromMatrix(p0, Vector3.yAxis, out)
		a.a1.CFrame = CFrame.fromMatrix(p1, -out, Vector3.yAxis)
		local c0 = math.max(apexY, 0.05) * 0.5523
		local c1 = r * 0.5523
		for _, b in ipairs(a.beams) do
			b.CurveSize0 = c0
			b.CurveSize1 = -c1
		end
	end
end

local function makeArc(holder: BasePart, el): Arc
	local a0 = Instance.new("Attachment")
	local a1 = Instance.new("Attachment")
	a0.Parent = holder
	a1.Parent = holder
	local beams = {}
	for j, spec in ipairs({ { el.Primary, 0.32, 0.45 }, { WHITE, 0.08, 0.1 } }) do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.Color = ColorSequence.new(spec[1])
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Brightness = if j == 2 then 2 else 1.2
		b.FaceCamera = true
		b.Segments = 18
		b.Width0 = spec[2]
		b.Width1 = spec[2] * 0.5
		b.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, spec[3]),
			NumberSequenceKeypoint.new(0.85, spec[3] + 0.15),
			NumberSequenceKeypoint.new(1, 0.9),
		})
		b.ZOffset = j
		b.Parent = holder
		table.insert(beams, b)
	end
	return { a0 = a0, a1 = a1, beams = beams }
end

-- ===== charge =====

function LightDome.charge(data, windUp: number)
	return Radiance.charge(data, windUp, {
		point = function(char: Model)
			return chest(char)
		end,
		size = 0.4,
		corona = true,
		floor = true,
		glint = true,
	})
end

-- ===== up =====

function LightDome.up(data)
	local el = Common.element(data.spell)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local radius: number = data.radius or 7.5
	local time: number = data.time or 3
	local budget = Kit.budget.new(root.Position, Kit.isMine(char))
	local lod = budget.lod
	local old = domes[char]
	if old then
		kill(old)
	end
	local base = feet(root)

	-- frame one: a short white star at the chest (small, ~0.1 s), a halo racing out over the floor
	Kit.starFlash(chest(char) or root.Position, el.Secondary, 6, 3, { pop = false })
	Radiance.halo(Mesh.up(base + Vector3.new(0, 0.12, 0), Vector3.yAxis), 1, radius * 1.15, 0.3, el, { alpha = 0.1 })
	Kit.floorLight(base, el.Light, math.min(radius * 1.8, 14), 1.5, time + 0.4, { budget = budget })
	Common.sound("BlockUp", root)
	Common.sound("FlashBurst", root)

	local holder = Common.anchor(CFrame.new(base), time + 4)
	holder.Size = Vector3.one * radius * 2
	local arcs = {}
	for _ = 1, if lod >= 0.5 then ARCS else ARCS / 2 do
		table.insert(arcs, makeArc(holder, el))
	end
	local crown = Radiance.pair("EpicSunCrown", el, 0.15, 0.4, 1.06)
	-- the sun burnt into the floor where it went up (stays there: a leftover)
	Radiance.sunMark(base + Vector3.new(0, 0.06, 0), Vector3.yAxis, radius * 1.4, el, {
		life = time,
		alpha = 0.55,
		spin = 0.3,
		budget = budget,
	})
	-- lit dust motes hanging in the light inside it
	local motes = Common.emitter(holder, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 1.5,
		Size = Common.nseq({ { 0, 0 }, { 0.1, 0.12 }, { 0.75, 0.08 }, { 1, 0 } }),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Speed = NumberRange.new(0.3, 1.2),
		Drag = 2,
		Acceleration = Vector3.new(0, 0.6, 0),
		Lifetime = NumberRange.new(1.4, 2.4),
		Rate = if lod >= 1 then 10 else 4,
	})
	local s: State = {
		root = root,
		radius = radius,
		holder = holder,
		arcs = arcs,
		crown = crown,
		motes = motes,
		rise = 0,
		heat = 1,
		alive = true,
		closing = false,
	}
	domes[char] = s

	-- sparks thrown up off the crown as it bursts up
	task.delay(0.03, function()
		Kit.sparks(base + Vector3.new(0, 0.5, 0), 20, {
			el = el,
			dir = Vector3.yAxis,
			spread = 50,
			speed = { 20, 45 },
			life = { 0.2, 0.4 },
			gravity = 30,
			budget = budget,
		})
	end)

	Kit.every(function(dt, t)
		if not s.alive then
			return false
		end
		if not root.Parent or t > time + 2 then
			kill(s)
			return false
		end
		if not s.closing then
			s.rise = math.min(s.rise + dt / 0.18, 1)
		end
		s.heat = math.max(s.heat - dt / 0.25, 0)
		local p = feet(root)
		holder.CFrame = CFrame.new(p)
		-- the crown: bursts up (overshoot), then stands; it sinks when closing
		local e = s.rise
		local h = CROWN_H * (if e < 1 then e * 1.15 else 1)
		if crown.tpl then
			local w = radius * 2 * 1.02
			crown.place(
				CFrame.new(p + Vector3.new(0, h / 2 - 0.05, 0)) * CFrame.Angles(0, -t * 0.2, 0),
				Vector3.new(w, math.max(h, 0.05), w)
			)
		end
		-- breathes from gold toward the Dark amber (never a steady glow), white when it flashes
		local br = 0.5 + 0.5 * math.sin(t * 2.4)
		local col = el.Primary:Lerp(el.Dark, 0.45 * br):Lerp(WHITE, s.heat)
		for _, a in ipairs(s.arcs) do
			a.beams[1].Color = ColorSequence.new(col)
			a.beams[1].Brightness = 1 + 0.6 * (1 - br) + 2 * s.heat
		end
		if crown.rim then
			crown.rim.Color = col
		end
		placeArcs(s, t)
		return true
	end)
end

-- ===== a spell stopped on it =====

function LightDome.stop(data)
	local el = Common.element(data.spell)
	local s = domes[data.caster]
	local point: Vector3 = data.point
	local center = if s and s.root.Parent then s.root.Position else point
	local n = point - center
	n = if n.Magnitude > 1e-3 then n.Unit else Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	Radiance.flare(point, el, 3.5, { frames = 2, streak = false, budget = budget })
	Radiance.halo(Mesh.up(point, n), 0.4, 3, 0.28, el, { alpha = 0.15 })
	local back = if typeof(data.from) == "Vector3" then (data.from - point) else n
	Kit.sparks(point, 16, {
		el = el,
		dir = if back.Magnitude > 1e-3 then back.Unit else n,
		spread = 50,
		speed = { 20, 44 },
		budget = budget,
	})
	if s and s.alive then
		s.heat = 1
	end
	Common.sound("Deflect", point)
	-- it healed its owner: gold motes stream up into them, a soft glint at the chest
	local healed = tonumber(data.healed) or 0
	if healed > 0 and s and s.root.Parent then
		local base = feet(s.root)
		Radiance.motes(base + Vector3.new(0, 0.3, 0), if budget.lod >= 1 then 14 else 6, el, {
			speed = { 3, 6 },
			life = { 0.6, 0.9 },
			rise = 6,
			spread = 30,
		})
		local c = chest(data.caster)
		if c then
			Kit.starFlash(c, el.Secondary, 2.2, 2, { pop = false })
		end
		Common.sound("CastCharge", s.root.Position)
	end
end

-- ===== down =====

function LightDome.down(data)
	local el = Common.element(data.spell)
	local s = domes[data.caster]
	if not s or not s.alive then
		return
	end
	s.closing = true
	local p = feet(s.root)
	local r = s.radius
	Radiance.halo(Mesh.up(p + Vector3.new(0, 0.1, 0), Vector3.yAxis), r, r * 1.35, 0.3, el, { alpha = 0.3 })
	Radiance.motes(p + Vector3.new(0, r * 0.4, 0), 8, el, { speed = { 1, 3 }, life = { 1.2, 2 } })
	Common.sound("CastFizzle", p)
	Kit.every(function(dt, _t)
		if not s.alive then
			return false
		end
		s.rise = math.max(s.rise - dt / 0.3, 0)
		if s.rise <= 0 then
			kill(s)
			return false
		end
		return true
	end)
end

return LightDome
