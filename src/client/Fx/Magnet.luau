-- Magnet look (Rare, Lightning + Earth: "pulls nearby players together", Wizard Combo Spells §4 row 15; effect
-- Pull). Server: Forms/Magnet.luau (SpellFx "SpellStep" fx "Magnet": throw, field, snap; the Pull itself is
-- StatusService.pull, drawn on each body by Fx/Pull.luau). Phase C/E look rules; Magnet's colours: Config
-- Elements.Magnet (cobalt field, pale current, white core, lodestone-iron dark).
--
-- In plain words, phase by phase:
--   charge   (pose "Magnet": both hands held apart in front of the chest, fingers clawed, pulling inward) a dark
--            lodestone pulls itself together between the palms out of grit: iron filings and dark specks stream in
--            from all round, the stone grows and turns, cobalt current crackles over it and jumps palm to palm.
--   throw    a star between the hands; the stone is hurled on an arc, current crawling over it, grit trailing.
--            Where it will land a thin cobalt ring shows the pull's reach.
--   field    it slams down: a star, stones and dust kicked up, a dark gouge. Then it rises a little and hangs,
--            turning, humming: cobalt rings contract over the ground toward it again and again (you SEE the pull),
--            iron filings stream inward over the floor, crackling field lines reach from the stone to every body
--            being dragged (Fx/Pull draws the drag on the bodies themselves), arcs flick across the ground.
--   snap     the stone heats white, the rings collapse onto it, then it bursts: a 3-frame star, a jagged shock
--            ring racing out, the lodestone shattering into dark chunks, cobalt streak sparks, dust; a short world
--            dim. Bodies hit flash cobalt with current over them.
--
-- Interface: Magnet.charge(data, windUp) (Fx/Charge.luau OWN), Magnet.throw / field / snap (SpellStep).

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)

local Magnet = {}

local WHITE = Color3.new(1, 1, 1)
local IRON = Color3.fromRGB(52, 52, 58)

local function randomUnit(): Vector3
	return Shock.randomUnit()
end

local function randomFlat(): Vector3
	local a = math.random() * math.pi * 2
	return Vector3.new(math.cos(a), 0, math.sin(a))
end

-- the lodestone: a dark iron rock (Rock mesh, or a ball) and a see-through cobalt glow just outside it
local function stone(pos: Vector3, size: number, el): (BasePart, BasePart?)
	local name = "Rock" .. math.random(1, 4)
	local rock: BasePart? = Mesh.clone(name, {
		Material = Enum.Material.Slate,
		Color = IRON,
		CFrame = CFrame.new(pos),
	})
	local glow: BasePart? = nil
	if rock then
		glow = Mesh.clone(name, { Material = Enum.Material.Neon, Color = el.Primary, Transparency = 0.72 })
	else
		rock = Common.part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * size,
			CFrame = CFrame.new(pos),
			Color = IRON,
			Material = Enum.Material.Slate,
		})
	end
	local r = rock :: BasePart
	r:SetAttribute("Tpl", r.Size / math.max(r.Size.X, 0.01))
	return r, glow
end

local function placeStone(rock: BasePart, glow: BasePart?, cf: CFrame, size: number)
	local tpl = rock:GetAttribute("Tpl") :: Vector3?
	local s = if tpl then tpl * size else Vector3.one * size
	rock.Size = s
	rock.CFrame = cf
	if glow then
		glow.Size = s * 1.12
		glow.CFrame = cf
	end
end

-- ===== charge: a lodestone pulled together between the palms =====

function Magnet.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local h = Shock.palm(char, data.spell, windUp, { scale = 0.8, other = "Left", glint = false })
	if not h then
		return nil
	end
	local p0 = Common.castPoint(char, data.spell) :: Vector3
	local lod = Kit.budget.lod(p0, Kit.isMine(char))
	local rock, glow = stone(p0, 0.2, el)
	local holder, _ = Common.anchor(CFrame.new(p0), windUp + 1.5)
	holder.Size = Vector3.one * 6
	-- grit and iron filings streaming in from all round
	local grit = Common.emitter(holder, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(IRON:Lerp(el.Secondary, 0.25), IRON),
		LightEmission = 0,
		LightInfluence = 0.6,
		Size = Common.nseq({ { 0, 0.16 }, { 1, 0.08 } }),
		Speed = NumberRange.new(-10, -7),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.3, 0.4),
		Rate = 50 * lod,
		LockedToPart = true,
	})
	local t0 = os.clock()
	local done = false
	Kit.every(function()
		if done or not char.Parent then
			return false
		end
		local p = Common.castPoint(char, data.spell)
		if not p then
			return true
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		holder.CFrame = CFrame.new(p)
		placeStone(rock, glow, CFrame.new(p) * CFrame.Angles(os.clock() * 1.3, os.clock() * 2.1, 0), 0.25 + 0.75 * e)
		if math.random() < 0.35 then
			local d = randomUnit()
			Shock.fork(p + d * 0.5, p + d * (0.9 + e * 0.7), 0.1, el.Secondary, 0.1, 0.06)
		end
		return true
	end)
	local inner = h.stop
	function h.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		grit.Enabled = false
		Common.cleanup(holder, 0.6)
		local p = rock.Position
		rock:Destroy()
		if glow then
			glow:Destroy()
		end
		inner(cancelled)
		if cancelled then
			-- the stone falls apart: grit and chips dropping
			Earth.debris(p, Vector3.yAxis, 3, { size = { 0.15, 0.3 }, up = { 4, 8 }, lod = lod })
		end
	end
	return h
end

-- ===== throw =====

local flying: { [Instance]: { rock: BasePart, glow: BasePart?, ring: BasePart? } } = {}
-- the field running now per caster: calling it clears the field and hands back the stone (for the snap)
local fields: { [Instance]: () -> (BasePart?, BasePart?) } = {}

function Magnet.throw(data)
	local caster: Model = data.caster
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local from: Vector3 = Common.castPoint(caster, data.spell) or data.from
	local travel: number = data.travel or 0.45
	local radius: number = data.radius or 14
	local budget = Kit.budget.new(point, Kit.isMine(caster))
	Kit.starFlash(from, el.Primary, 4, 2)
	Shock.spark(from, 1.6, 2, el.Primary)
	Common.sound("OrbCast", from)

	local rock, glow = stone(from, 1, el)
	local att = Instance.new("Attachment")
	att.Parent = rock
	Common.emitter(att, {
		Texture = Common.Tex.Specs,
		Color = ColorSequence.new(IRON),
		LightInfluence = 0.6,
		Size = Common.nseq({ { 0, 0.18 }, { 1, 0.05 } }),
		Speed = NumberRange.new(0.5, 2),
		SpreadAngle = Vector2.new(180, 180),
		Lifetime = NumberRange.new(0.3, 0.5),
		Rate = 40 * budget.lod,
	})
	-- the pull's reach: a thin cobalt ring at the landing spot
	local ring = nil
	if Mesh.has("RingThin") then
		ring = Mesh.clone("RingThin", {
			Material = Enum.Material.Neon,
			Color = el.Primary,
			Transparency = 0.55,
			CFrame = Mesh.up(point + normal * 0.08, normal),
		})
		if ring then
			local s = ring.Size
			ring.Size = Vector3.new(s.X * radius, s.Y * 2, s.Z * radius)
			Common.cleanup(ring, travel + (data.pullTime or 1.4) + 1)
		end
	end
	flying[caster] = { rock = rock, glow = glow, ring = ring }
	Common.cleanup(rock, travel + (data.pullTime or 1.4) + 1.5)
	if glow then
		Common.cleanup(glow, travel + (data.pullTime or 1.4) + 1.5)
	end
	local peak = math.max(4, (point - from).Magnitude * 0.25)
	local t0 = os.clock()
	Kit.every(function()
		local k = math.clamp((os.clock() - t0) / math.max(travel, 0.05), 0, 1)
		local pos = from:Lerp(point + normal * 1.2, k) + Vector3.new(0, math.sin(k * math.pi) * peak, 0)
		if rock.Parent then
			placeStone(rock, glow, CFrame.new(pos) * CFrame.Angles(os.clock() * 6, os.clock() * 4, 0), 1.6)
			if math.random() < 0.5 then
				local d = randomUnit()
				Shock.fork(pos + d * 0.6, pos + d * 1.8, 0.12, WHITE, 0, 0.05)
			end
		end
		return k < 1 and rock.Parent ~= nil
	end)
end

-- ===== field: it lands and pulls =====

function Magnet.field(data)
	local caster: Model = data.caster
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local radius: number = data.radius or 14
	local pullTime: number = data.pullTime or 1.4
	local caught: { Model } = data.caught or {}
	local mine = Kit.isMine(caster)
	for _, v in ipairs(caught) do
		mine = mine or Kit.isMine(nil, v)
	end
	local budget = Kit.budget.new(point, mine)
	local f = flying[caster]
	flying[caster] = nil
	local rock, glow
	if f then
		rock, glow = f.rock, f.glow
		if f.ring then
			Kit.fade(f.ring, 0.2, { thin = "XZ" })
		end
	else
		rock, glow = stone(point, 1, el)
	end
	local hover = point + normal * 2.6

	-- the landing: star, stones and dust, a dark gouge
	Kit.starFlash(point + normal, el.Primary, 7, 3)
	Shock.spark(point + normal, 2.4, 2, el.Primary)
	Common.sound("PillarRise", point)
	Common.shake(if mine then 0.25 else 0.1, 0.18, point, 35)
	local look = Kit.findGround(point + normal, normal, 6)
	Earth.debris(point, normal, 4, { look = look, size = { 0.3, 0.7 }, up = { 14, 24 }, budget = budget })
	Kit.groundMark("gouge", point, normal, 4, { el = el, budget = budget })
	task.delay(0.05, function()
		Kit.flipBurst(point + normal * 0.5, "DustBurst", 3, {
			Color = ColorSequence.new(Color3.fromRGB(170, 162, 150)),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(70, 70),
			Speed = NumberRange.new(4, 8),
			Drag = 3,
			Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
			Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 0.9),
		}, { budget = budget })
	end)
	local light = Kit.floorLight(point, el.Light, math.min(radius, 16), 1.6, pullTime + 0.6, { budget = budget })

	-- iron filings streaming inward over the floor (a flat disc emitting toward its centre)
	local disc = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, radius * 2, radius * 2),
		CFrame = Mesh.up(point + normal * 0.3, normal) * CFrame.Angles(0, 0, math.pi / 2),
		Transparency = 1,
	})
	Common.cleanup(disc, pullTime + 1.5)
	local filings = Common.emitter(disc, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 2 } }),
		Color = Common.seq(el.Secondary, IRON),
		LightEmission = 0.3,
		LightInfluence = 0.4,
		Size = Common.nseq({ { 0, 0.08 }, { 1, 0.04 } }),
		Shape = Enum.ParticleEmitterShape.Disc,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		Speed = NumberRange.new(10, 18),
		Lifetime = NumberRange.new(0.5, 0.8),
		Rate = 60 * budget.lod,
	})
	budget:take("emitters", 1)

	-- field lines from the stone to every body being dragged
	local stoneAtt = Instance.new("Attachment")
	stoneAtt.Parent = disc
	local lines = {}
	for _, v in ipairs(caught) do
		local torso = Shock.torsoOf(v)
		if torso then
			local a1 = Instance.new("Attachment")
			a1.Parent = torso
			local beams = Kit.beam(stoneAtt, a1, {
				el = el,
				width = 0.06,
				halo = 5,
				alpha = 0.35,
				segments = 12,
				curve0 = 2,
				curve1 = -2,
				parent = disc,
			})
			table.insert(lines, { a1 = a1, beams = beams, torso = torso })
		end
	end

	local t0 = os.clock()
	local nextRing, nextArc = 0, 0
	local alive = true
	Kit.every(function(_dt, t)
		if not alive then
			return false
		end
		if t > pullTime + 0.6 or not disc.Parent then
			return false
		end
		-- the stone rises off the ground and hangs, turning, humming
		local k = math.clamp(t / 0.25, 0, 1)
		local pos = point:Lerp(hover, 1 - (1 - k) ^ 2) + normal * math.sin(t * 9) * 0.08
		stoneAtt.WorldPosition = pos
		if rock.Parent then
			placeStone(rock, glow, CFrame.new(pos) * CFrame.Angles(t * 1.4, t * 2.6, 0), 1.6 + math.sin(t * 30) * 0.03)
		end
		if t < pullTime then
			-- cobalt rings contracting toward the stone: the pull made visible
			if t >= nextRing then
				nextRing = t + 0.28
				Mesh.play("RingThin", {
					cf = Mesh.up(point + normal * 0.12, normal, math.random() * 6),
					scale = Vector3.new(radius, 2, radius),
					grow = Vector3.new(0.12, 1, 0.12),
					growEase = "in",
					time = 0.5,
					hold = 0.5,
					color = el.Primary,
					alpha = { 0.3, 1 },
					dark = el.Dark,
				})
			end
			-- arcs flicking across the ground and up the field lines
			if t >= nextArc then
				nextArc = t + 0.07
				local s = point + randomFlat() * radius * (0.3 + math.random() * 0.6) + normal * 0.15
				Common.arc(s, s + (point - s).Unit * (1.5 + math.random() * 2), el.Secondary, 0.06, 0.07, nil, 3)
				local l = lines[math.random(1, math.max(#lines, 1))]
				if l and l.torso.Parent then
					local a = pos:Lerp(l.torso.Position, math.random() * 0.6)
					Shock.fork(a, a:Lerp(l.torso.Position, 0.4) + randomUnit() * 0.4, 0.12, WHITE, 0, 0.05)
				end
			end
		end
		return true
	end)

	-- when the snap comes (or the field simply ends), clear the field
	fields[caster] = function()
		alive = false
		filings.Enabled = false
		for _, l in ipairs(lines) do
			Kit.fade(l.beams, 0.1)
			task.delay(0.2, function()
				l.a1:Destroy()
			end)
		end
		if light then
			Kit.fade(light, 0.4)
		end
		return rock, glow
	end
	task.delay(pullTime + 1, function()
		local clear = fields[caster]
		if clear and os.clock() - t0 > pullTime + 0.9 then
			fields[caster] = nil
			local r, g = clear()
			if r then
				r:Destroy()
			end
			if g then
				g:Destroy()
			end
		end
	end)
end

-- ===== snap: it bursts =====

function Magnet.snap(data)
	local caster: Model = data.caster
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local radius: number = data.radius or 6
	local mine = Kit.isMine(caster)
	for _, h in ipairs(data.hits or {}) do
		mine = mine or Kit.isMine(nil, h.victim)
	end
	local budget = Kit.budget.new(point, mine)
	local center = point + normal * 2.6
	local rock, glow = nil, nil
	local clear = fields[caster]
	if clear then
		fields[caster] = nil
		rock, glow = clear()
	end
	-- the stone heats white for a beat (the rings collapse onto it), then bursts
	if rock and rock.Parent then
		rock.Material = Enum.Material.Neon
		rock.Color = el.Core
	end
	Mesh.play("RingThin", {
		cf = Mesh.up(point + normal * 0.12, normal),
		scale = Vector3.new(radius * 1.6, 3, radius * 1.6),
		grow = Vector3.new(0.05, 1, 0.05),
		growEase = "in",
		time = 0.08,
		color = WHITE,
		cut = true,
	})
	task.delay(0.08, function()
		if rock then
			rock:Destroy()
		end
		if glow then
			glow:Destroy()
		end
		Kit.stage({ from = center, hold = 0.1, worldOnly = true, tint = el.Light, world = 0.35 })
		Kit.starFlash(center, el.Primary, 10, 3)
		Shock.spark(center, 3, 3, el.Primary)
		Common.sound("OrbImpact", center)
		Common.sound("ZapStrike", center)
		Common.shake(if mine then 0.4 else 0.15, 0.25, center, 45)
		for _, h in ipairs(data.hits or {}) do
			if h.outcome == "hit" then
				Shock.hit(h.victim, el, { color = el.Primary })
				local torso = Shock.torsoOf(h.victim)
				if torso then
					Shock.bolt(center, torso.Position, 0.3, 0.12, false, el.Primary)
				end
			end
		end
		-- the lodestone shatters into dark chunks
		for _ = 1, if budget.lod >= 0.5 then 7 else 3 do
			local d = (randomUnit() + normal * 0.6).Unit
			Mesh.play("Rock" .. math.random(1, 4), {
				cf = CFrame.new(center) * Mesh.randomTurn(),
				scale = 0.18 + math.random() * 0.2,
				vel = d * (22 + math.random() * 18),
				gravity = 80,
				spin = randomUnit() * 12,
				time = 0.9,
				hold = 0.7,
				color = IRON,
				material = Enum.Material.Slate,
				alpha = { 0, 1 },
			})
		end
		task.delay(0.035, function()
			Shock.splash(center, 6, budget)
			Kit.sparks(center, 34, { el = el, speed = { 40, 80 }, life = { 0.18, 0.4 }, gravity = 40, budget = budget })
		end)
		task.delay(0.06, function()
			Shock.ring(point, normal, 0.6, radius * 2, 0.32, { dark = el.Dark, rim = el.Primary })
			Kit.flipBurst(point + normal * 0.5, "DustBurst", 3, {
				Color = ColorSequence.new(Color3.fromRGB(170, 162, 150)),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(80, 80),
				Speed = NumberRange.new(6, 12),
				Drag = 3,
				Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
				Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.7, 1),
			}, { budget = budget })
		end)
		Shock.burn(point, normal, 5, el, { cracks = true })
	end)
end

return Magnet
