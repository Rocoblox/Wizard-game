-- Giant Drop look (Rare Technique, Orb + Rain, cast in Arcane, Source "BothHands", pose "GiantDrop"; Phase E
-- wave 2). "One huge orb falls from the sky" (Wizard Combo Spells §5 row 20). Server: Forms/GiantDrop (a rune marks
-- the spot for Warning seconds while the orb gathers above it, then it falls for FallTime and bursts on Radius).
--
-- Charge (Charge.luau OWN -> GiantDrop.charge): both hands raised over the head, the Arcane charge forming between
--   them (white heart, cyan skin, rings with a gold one); on the release a thin streak of light shoots up from the
--   hands into the sky (the call).
-- Warn (SpellStep "warn"): on the ground the big rune circle turns and a thin gold ring tightens over the area;
--   high above it the orb gathers: a white-hot heart inside three carved rune bands (Blender TechOrbBands: cyan
--   bands with a navy shadow copy), a ring cage, streak sparks and navy smoke drawn into it, arcs crackling over it,
--   a faint guide line down to the rune; it swells to full size over the warning.
-- Fall: it drops, faster and faster, a long blue trail and streak sparks ripping up off it; a pressure ring spreads
--   on the ground under it as it nears.
-- Impact (SpellStep "impact"): the world dims for a beat (Kit.stage, 0.15 s hold), a white column of light, the
--   heavy arcane slam at 1.7 size (TechniqueFx.slam: star, shock rings, gold force ring, hex-dome burst, crater,
--   dark rocks, crystal splinters, dust, embers, crackling arcs), the bands shatter into faceted shards.
-- Bodies hit flash blue (server "BodyHit" -> GiantDrop.hit).

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)

local GiantDrop = {}

local WHITE = Arcane.WHITE
local GOLD = Arcane.GOLD
local ORB_R = 4.5 -- studs: radius of the orb's bands at full size
local HEIGHT = 55 -- studs over the spot where it gathers

type Orb = {
	heart: BasePart,
	shell: BasePart,
	pull: ParticleEmitter,
	att: Attachment,
	bands: MeshPart?,
	shadow: MeshPart?,
	tpl: Vector3?,
	cage: any,
	emitters: { ParticleEmitter },
	pos: Vector3,
	scale: number,
	alive: boolean,
}
local orbs: { [string]: Orb } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

local function betweenHands(char: Model, spellId: string): Vector3?
	local rh = char:FindFirstChild("RightHand") :: BasePart?
	local lh = char:FindFirstChild("LeftHand") :: BasePart?
	if rh and lh and rh:IsA("BasePart") and lh:IsA("BasePart") then
		return (rh.Position + lh.Position) / 2 + Vector3.new(0, 0.6, 0)
	end
	return Common.castPoint(char, spellId)
end

-- ===== charge =====

function GiantDrop.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local base = Arcane.palmCharge(data, windUp, {
		size = 0.6,
		rings = 3,
		cage = 2.2,
		point = function(c: Model, _r: number)
			return betweenHands(c, data.spell)
		end,
	})
	if not base then
		return nil
	end
	return {
		stop = function(cancelled: boolean)
			base.stop(cancelled)
			if cancelled then
				return
			end
			-- the call: a thin streak of light from the hands into the sky
			local p = betweenHands(char, data.spell)
			if p then
				local _, a0 = Common.anchor(CFrame.new(p), 0.6)
				local _, a1 = Common.anchor(CFrame.new(p + Vector3.new(0, 70, 0)), 0.6)
				local beams = Kit.beam(a0, a1, { el = el, width = 0.14, halo = 4, brightness = 2 })
				Kit.starFlash(p, el.Secondary, 5, 2)
				task.delay(0.06, function()
					Kit.fade(beams, 0.25)
				end)
				Common.sound("BeamFire", p)
			end
		end,
	}
end

-- ===== the orb =====

local function makeOrb(at: Vector3, el, lod: number): Orb
	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * ORB_R * 0.55,
		CFrame = CFrame.new(at),
		Color = el.Core,
	})
	local att = Instance.new("Attachment")
	att.Parent = heart
	local bands = Arcane.neon("TechOrbBands", el.Secondary, 0.2)
	local shadow = Mesh.clone("TechOrbBands", {
		Material = Enum.Material.SmoothPlastic,
		Color = el.Dark,
		Transparency = 0.25,
	})
	local emitters = {}
	-- a soft blue glow round the heart (thin, see-through: no glass bubble)
	table.insert(
		emitters,
		Common.emitter(att, {
			Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
			LockedToPart = true,
			Rate = 14,
			Color = Common.seq(el.Secondary, el.Primary),
			Size = NumberSequence.new(ORB_R * 2.6),
			Transparency = Common.nseq({ { 0, 0.72 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.12, 0.16),
		})
	)
	-- streak sparks drawn in from a sphere round it
	local shell = Common.part({ Size = Vector3.one * ORB_R * 3, CFrame = CFrame.new(at), Transparency = 1 })
	local pull = Common.emitter(shell, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 2 } }),
		Color = Common.seq(el.Secondary, WHITE),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.14 }, { 1, 0.22 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.1 }, { 1, 0 } }),
		Speed = NumberRange.new(20, 24),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.3, 0.35),
		Rate = math.floor(70 * lod),
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	table.insert(emitters, pull)
	-- navy smoke curling round it (the dark neighbour against the sky)
	table.insert(
		emitters,
		Common.emitter(
			att,
			Arcane.smoke(el.Dark, {
				Rate = if lod >= 0.5 then 12 else 5,
				Speed = NumberRange.new(1, 3),
				SpreadAngle = Vector2.new(180, 180),
				Size = Common.nseq({ { 0, 3 }, { 1, 6 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.5 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.7, 1),
			})
		)
	)
	local orb: Orb = {
		heart = heart,
		shell = shell,
		pull = pull,
		att = att,
		bands = bands,
		shadow = shadow,
		tpl = bands and bands.Size,
		cage = nil,
		emitters = emitters,
		pos = at,
		scale = 0.4,
		alive = true,
	}
	orb.cage = Arcane.gyro({
		count = 3,
		colors = { WHITE, el.Secondary, GOLD },
		radius = ORB_R * 1.35,
		alpha = 0.3,
		spin = 3,
		centre = function()
			return if orb.alive then orb.pos else nil
		end,
	})
	return orb
end

local function placeOrb(orb: Orb, pos: Vector3, t: number)
	orb.pos = pos
	local s = orb.scale
	orb.heart.CFrame = CFrame.new(pos)
	orb.heart.Size = Vector3.one * ORB_R * 0.55 * s
	local turn = CFrame.Angles(t * 0.7, t * 1.3, t * 0.4)
	if orb.bands and orb.tpl then
		orb.bands.Size = orb.tpl * (ORB_R * s)
		orb.bands.CFrame = CFrame.new(pos) * turn
	end
	if orb.shadow and orb.tpl then
		orb.shadow.Size = orb.tpl * (ORB_R * s * 1.04)
		orb.shadow.CFrame = CFrame.new(pos) * turn
	end
	orb.cage.radius = ORB_R * 1.35 * s
	local shellR = ORB_R * 1.6 * s
	orb.shell.CFrame = CFrame.new(pos)
	orb.shell.Size = Vector3.one * shellR * 2
	orb.pull.Speed = NumberRange.new(shellR / 0.36, shellR / 0.32)
end

local function killOrb(orb: Orb)
	if not orb.alive then
		return
	end
	orb.alive = false
	orb.cage.stop()
	for _, e in ipairs(orb.emitters) do
		e.Enabled = false
	end
	orb.heart.Transparency = 1
	Common.cleanup(orb.heart, 1.2)
	Common.cleanup(orb.shell, 1.2)
	if orb.bands then
		orb.bands:Destroy()
	end
	if orb.shadow then
		orb.shadow:Destroy()
	end
end

-- ===== warn: the rune, the orb gathering, the fall =====

function GiantDrop.warn(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local up: Vector3 = data.normal or Vector3.yAxis
	local warning: number = data.warning or 1
	local fall: number = data.fall or 0.45
	local radius: number = data.radius or 13
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local lod = budget.lod

	-- the ground: the rune, a gold ring tightening over the area, a growing floor light
	Arcane.sigil(point, up, radius * 2, { el = el, color = el.Secondary, life = warning + fall + 0.1, spin = 0.8 })
	Arcane.ring(Mesh.up(point + up * 0.12, up), radius, radius * 0.35, warning + fall, GOLD, { alpha = 0.3 })
	Kit.floorLight(point, el.Light, math.min(radius * 1.4, 18), 2, 0.5, { budget = budget, grow = warning + fall })
	Common.sound("RainWarn", point)

	-- the sky: the orb gathering
	local sky = point + Vector3.new(0, HEIGHT, 0)
	local old = orbs[key(data)]
	if old then
		killOrb(old)
	end
	local orb = makeOrb(sky, el, lod)
	orbs[key(data)] = orb
	Kit.starFlash(sky, el.Secondary, 14, 3)
	Arcane.ring(CFrame.new(sky), 2, ORB_R * 3, 0.4, WHITE, { alpha = 0.2 })
	-- a faint guide line straight down to the rune
	local _, topAtt = Common.anchor(CFrame.new(sky), warning + fall + 0.5)
	local _, groundAtt = Common.anchor(CFrame.new(point + up * 0.2), warning + fall + 0.5)
	local guide = Kit.beam(topAtt, groundAtt, { el = el, width = 0.06, halo = 5, alpha = 0.55 })
	local top = topAtt.Parent :: BasePart

	-- the trail for the fall
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(ORB_R * 0.6, 0, 0)
	a0.Parent = orb.heart
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(-ORB_R * 0.6, 0, 0)
	a1.Parent = orb.heart
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.3
	trail.LightEmission = 1
	trail.FaceCamera = true
	trail.Color = Common.seq(el.Core, el.Secondary, el.Primary)
	trail.Transparency = Common.nseq({ { 0, 0.25 }, { 1, 1 } })
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.2 } })
	trail.Enabled = false
	trail.Parent = orb.heart

	local nextArc = 0
	local falling = false
	local pressure = false
	Kit.every(function(dt, t)
		if not orb.alive then
			return false
		end
		if t > warning + fall + 1.5 then -- safety: no impact came
			if orbs[key(data)] == orb then
				orbs[key(data)] = nil
			end
			killOrb(orb)
			return false
		end
		local pos
		if t < warning then
			local k = t / warning
			orb.scale = 0.4 + 0.6 * (1 - (1 - k) ^ 2)
			pos = sky + Vector3.new(0, math.sin(t * 2) * 0.4, 0)
		else
			if not falling then
				falling = true
				trail.Enabled = true
				Kit.fade(guide, 0.2)
				Kit.starFlash(orb.pos, WHITE, 10, 2)
				Common.sound("OrbCast", orb.pos)
			end
			local k = math.clamp((t - warning) / fall, 0, 1)
			orb.scale = 1
			pos = sky:Lerp(point + up * ORB_R * 0.6, k * k)
			if not pressure and k > 0.55 then
				pressure = true
				Arcane.ring(Mesh.up(point + up * 0.15, up), radius * 0.3, radius, fall * 0.45, el.Secondary, {
					alpha = 0.35,
				})
				Kit.sparks(pos, 16, {
					el = el,
					dir = Vector3.yAxis,
					spread = 25,
					speed = { 50, 90 },
					life = { 0.15, 0.3 },
					budget = budget,
				})
			end
		end
		placeOrb(orb, pos, t)
		top.CFrame = CFrame.new(pos)
		-- arcs crackling over the orb
		nextArc -= dt
		if nextArc <= 0 and lod >= 0.5 then
			nextArc = 0.07
			local a = orb.pos + Arcane.randomUnit() * ORB_R * orb.scale
			local b = orb.pos + Arcane.randomUnit() * ORB_R * orb.scale
			Common.arc(a, b, WHITE, 0.08, 0.07, 0.6, 4)
			Common.arc(a, b, el.Secondary, 0.2, 0.06, 0.6, 4)
		end
		return true
	end)
end

-- ===== impact =====

function GiantDrop.impact(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local up: Vector3 = data.normal or Vector3.yAxis
	local radius: number = data.radius or 13
	local orb = orbs[key(data)]
	orbs[key(data)] = nil
	if orb then
		killOrb(orb)
	end
	local mine = Kit.isMine(data.caster)
	Kit.stage({ from = point, hold = 0.15 })
	-- a white column of light, there for a few frames
	local _, a0 = Common.anchor(CFrame.new(point + up * 0.5), 0.5)
	local _, a1 = Common.anchor(CFrame.new(point + up * 26), 0.5)
	local column = Kit.beam(a0, a1, { el = el, width = 1.6, halo = 3, brightness = 3, taper = 0.3 })
	task.delay(0.08, function()
		Kit.fade(column, 0.15)
	end)
	-- the heavy slam, bigger
	local budget = TechniqueFx.slam(point, up, radius, el, {
		mine = mine,
		scale = 1.7,
		dome = true,
		slashes = 5,
		crackle = 1.6,
		shake = 0.9,
		sound = "OrbImpact",
	})
	Common.sound("SlamImpact", point)
	-- the bands burst into faceted shards
	Arcane.shatter(point + up * 2, if budget.lod >= 1 then 10 else 5, el, {
		dir = up,
		spread = 1.2,
		speed = { 25, 50 },
		scale = 1.3,
	})
	-- a second, wider shock ring a beat later (the size of the blast)
	task.delay(0.08, function()
		Arcane.ring(Mesh.up(point + up * 0.2, up), radius * 0.5, radius * 1.15, 0.4, el.Secondary, {
			alpha = 0.25,
		})
	end)
end

-- ===== bodies hit =====

function GiantDrop.hit(point: Vector3, el, data)
	TechniqueFx.bodyHit(point, el, data)
end

return GiantDrop
