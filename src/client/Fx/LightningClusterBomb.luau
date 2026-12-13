-- Lightning Cluster Bomb look (Epic pilot, Element + Technique: Lightning + Cluster Bomb = Bolt + Lightning + Orb;
-- Source "RightHand", pose "LightningClusterBomb"). "Orb that bursts into bolts flying outward, in Lightning. Adds
-- Shock." Server: Forms/Bolt with Explode + Cluster (Forms/Cluster, Forms/Shot) and the Epic option Cluster.Chain:
-- every lightning bolt that hits a body jumps on to the nearest other body (Forms/Chain "jump"). Effects: Shock +
-- chaining Shock.
--
-- Its own look (W-038), not Cluster Bomb recoloured: Cluster Bomb is a calm blue orb with crystal bomblets on
-- orbits; this is a small captive thunderstorm.
-- Charge (Charge.luau OWN -> LightningClusterBomb.charge; pose: the palm held up at the shoulder, fingers spread,
--   the left hand clawed beside it): a ball of plasma grows in the palm (Shock.palm ball: veins, a spinning arc
--   cage, current up the arm), and bright seeds of lightning spark into being one by one round it, circling it and
--   snapping arcs back into it.
-- Flight (Fx/Bolt.luau Own): a white-hot core in a storm-yellow glow, the arc cage (ArcCage) turning round it, the
--   seeds whirling round it on tilted orbits, forks of lightning lashing out of it every few frames (some to the
--   ground under it, leaving tiny burns), storm-dark smoke streaming behind, a white and a yellow trail.
-- Burst (impact): a 0.1 s world dim; a 3-frame star and the ArcBurst spark, the electric splash flipbook, a hot
--   white flash, two jagged shock rings racing over the ground, a Lichtenberg burn (ScorchStar) left glowing and
--   cooling, a ring of forks striking down round the blast, dark smoke; bodies in the blast flash storm-yellow.
-- Bolts (SpellStep "shots"): each a white-hot spark dragging a jagged tail of lightning and a yellow trail, zig-
--   zagging slightly; on a hit (SpellStep "shotEnd") a forked strike into the body, a spark, current crawling over
--   it, a tiny burn on the floor when it hits the ground.
-- Chain (SpellStep "jump", the Epic part): a forked lightning channel leaps from the struck body to the next one,
--   re-striking and thinning; a star and a spark on the new body, current over it.
-- (Shock on a body is the shared status look, ElementFx -> Shock.apply.)
-- Interface (Fx/Bolt.luau Own, Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late, plus the
-- SpellStep steps shots / shotEnd / jump.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)
local TechniqueFx = require(script.Parent.TechniqueFx)

local LightningClusterBomb = {}

local WHITE = Color3.new(1, 1, 1)
local SEEDS = 8 -- seeds of lightning shown round the orb (the server's Cluster.Count is how many bolts fly)

local function randomUnit(): Vector3
	local v = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	return if v.Magnitude > 1e-3 then v.Unit else Vector3.yAxis
end

-- three tilted orbits
local function orbit(i: number, n: number, t: number, r: number): Vector3
	local plane = (i - 1) % 3
	local a = t * (6 + plane * 1.3) + (i - 1) / n * math.pi * 2
	local tilt = CFrame.Angles(plane * 1.05, plane * 0.8, 0)
	return tilt:VectorToWorldSpace(Vector3.new(math.cos(a) * r, 0, math.sin(a) * r))
end

local function seed(el, size: number): BasePart
	return Common.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * size, Color = el.Core })
end

local function overlayColor(el): Color3
	return el.Primary -- storm yellow (saturated, never near-white)
end

-- ===== charge =====

function LightningClusterBomb.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local base = Shock.palm(char, data.spell, windUp, { ball = true, scale = 1.05 })
	if not base then
		return nil
	end
	local p0 = Common.castPoint(char, data.spell)
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local seeds: { BasePart } = {}
	local done = false
	local nextArc = 0
	Kit.every(function(dt, t)
		if done or not char.Parent then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local p = Common.castPoint(char, data.spell)
		if not p then
			return true
		end
		-- the seeds spark into being one by one
		local want = math.floor(k * SEEDS * (if lod >= 0.5 then 1 else 0.5) + 0.5)
		while #seeds < want do
			local s = seed(el, 0.2)
			table.insert(seeds, s)
			Kit.starFlash(p + orbit(#seeds, SEEDS, t, 1), el.Secondary, 1.2, 2, { pop = false, streak = false })
		end
		local r = 0.9 + 0.4 * k
		for i, s in ipairs(seeds) do
			s.CFrame = CFrame.new(p + orbit(i, SEEDS, t, r))
		end
		nextArc -= dt
		if nextArc <= 0 and #seeds > 0 and lod >= 0.5 then
			nextArc = 0.07
			local s = seeds[math.random(1, #seeds)]
			Common.arc(s.Position, p, WHITE, 0.04, 0.05, nil, 3)
			Common.arc(s.Position, p, el.Secondary, 0.1, 0.045, nil, 3)
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			for _, s in ipairs(seeds) do
				if cancelled then
					Kit.sparks(s.Position, 3, { el = el, speed = { 6, 14 }, gravity = 40, lod = lod })
				end
				s:Destroy()
			end
			base.stop(cancelled)
		end,
		position = function(): Vector3
			return Common.castPoint(char, data.spell) or p0
		end,
	}
end

-- ===== throw and flight =====

function LightningClusterBomb.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, el.Primary, 7, 3)
	Shock.spark(origin, 1.6, 2, el.Secondary)
	for _ = 1, (if lod >= 0.5 then 3 else 1) do
		local out = (dir + randomUnit() * 0.8).Unit
		Shock.fork(origin, origin + out * (2.5 + math.random() * 2), 0.35, WHITE, 0, 0.1)
	end
	Kit.sparks(origin, 14, { el = el, dir = dir, spread = 35, speed = { 35, 70 }, lod = lod })
	Common.sound("OrbCast", origin)
	Common.sound("ZapStrike", origin)
end

type Orb = { seeds: { BasePart }, cage: MeshPart?, cage2: MeshPart?, t: number, nextFork: number, lod: number }
local orbs: { [Instance]: Orb } = setmetatable({}, { __mode = "k" }) :: any

function LightningClusterBomb.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local core = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.9,
		CFrame = CFrame.lookAt(origin, origin + dir),
		Color = el.Core,
	})
	local att = Instance.new("Attachment")
	att.Parent = core
	Common.emitter(att, { -- the storm-yellow glow round the core
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		LockedToPart = true,
		Rate = 30,
		Color = Common.seq(el.Secondary, el.Primary),
		Size = NumberSequence.new(3.6),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.08, 0.12),
	})
	local crackle = Common.emitter(
		att,
		Kit.flip("ElectricSplash", {
			Color = Common.seq(WHITE, el.Secondary),
			Size = Common.nseq({ { 0, 2.2 }, { 1, 3 } }),
			Lifetime = NumberRange.new(0.08, 0.12),
			Speed = NumberRange.new(0),
			Rate = 14 * lod + 4,
			LockedToPart = true,
			Brightness = 2,
		})
	)
	crackle.Enabled = true
	if lod > 0.3 then
		Common.emitter(
			att,
			Kit.flip("SmokeRoll", { -- storm-dark smoke streaming behind
				Color = ColorSequence.new(el.Dark),
				Rate = 22,
				Speed = NumberRange.new(0.3, 1),
				Size = Common.nseq({ { 0, 0.8 }, { 1, 2.6 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.4 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.4, 0.7),
			})
		)
	end
	for _, spec in ipairs({
		{ 0.35, 0.18, Common.seq(el.Core, el.Secondary), 0 },
		{ 1.4, 0.3, Common.seq(el.Secondary, el.Primary), 0.5 },
	}) do
		local w = spec[1]
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, w / 2, 0)
		a0.Parent = core
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -w / 2, 0)
		a1.Parent = core
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = spec[2]
		tr.FaceCamera = true
		tr.LightEmission = 1
		tr.Color = spec[3]
		tr.Transparency = Common.nseq({ { 0, spec[4] }, { 1, 1 } })
		tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
		tr.Parent = core
	end
	local cage = Mesh.clone("ArcCage", { Material = Enum.Material.Neon, Color = WHITE, Transparency = 0.2 })
	local cage2 = Mesh.clone("ArcCage", { Material = Enum.Material.Neon, Color = el.Primary, Transparency = 0.55 })
	for _, c in ipairs({ cage, cage2 }) do
		if c then
			local tpl = c.Size
			c.Size = tpl * (2.6 / math.max(tpl.X, tpl.Y, tpl.Z))
			c.Parent = core
		end
	end
	local seeds = {}
	for _ = 1, (if lod >= 0.5 then SEEDS else 4) do
		local s = seed(el, 0.24)
		s.Parent = core
		table.insert(seeds, s)
	end
	if lod > 0.3 then
		Common.light(core, el.Light, 12, 1.5)
	end
	orbs[core] = { seeds = seeds, cage = cage, cage2 = cage2, t = 0, nextFork = 0, lod = lod }
	return core
end

function LightningClusterBomb.step(entry, pos: Vector3, dir: Vector3, dt: number)
	local core = entry.core
	local o = orbs[core]
	core.CFrame = CFrame.lookAt(pos, pos + dir)
	if not o then
		return
	end
	o.t += dt
	local flick = 1 + (math.random() - 0.5) * 0.25
	core.Size = Vector3.one * 0.9 * flick
	if o.cage then
		o.cage.CFrame = CFrame.new(pos) * CFrame.Angles(o.t * 5, o.t * 7, 0)
	end
	if o.cage2 then
		o.cage2.CFrame = CFrame.new(pos) * CFrame.Angles(-o.t * 4, o.t * 3, o.t * 2)
	end
	for i, s in ipairs(o.seeds) do
		s.CFrame = CFrame.new(pos + orbit(i, #o.seeds, o.t, 1.7))
	end
	-- forks lash out of the storm every few frames; now and then one strikes the ground under it
	o.nextFork -= dt
	if o.nextFork <= 0 then
		o.nextFork = 0.05 + math.random() * 0.04
		if math.random() < 0.25 and o.lod >= 0.5 then
			local g = Kit.findGround(pos, Vector3.yAxis, 12)
			if g then
				Shock.bolt(pos, g.position, 0.3, 0.1)
				Kit.starFlash(g.position, entry.el.Secondary, 1.5, 2, { pop = false, streak = false })
			end
		else
			local out = randomUnit()
			Shock.fork(pos + out * 0.5, pos + out * (2 + math.random() * 1.6), 0.3, WHITE, 0, 0.08)
		end
	end
end

function LightningClusterBomb.stop(entry, _data)
	local core = entry.core
	core.Transparency = 1
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("BasePart") then
			c.Transparency = 1
		elseif c:IsA("ParticleEmitter") or c:IsA("PointLight") then
			c.Enabled = false
		end
	end
	orbs[core] = nil
	Common.cleanup(core, 0.8)
end

function LightningClusterBomb.late(entry, data)
	if data.victim and not entry.overlaid then
		entry.overlaid = true
		Shock.hit(data.victim, Common.element(data.spell), { color = overlayColor(Common.element(data.spell)) })
	end
end

-- ===== the burst =====

function LightningClusterBomb.impact(data, el, entry)
	local _, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	local r: number = spell.Explode and spell.Explode.Radius or 7
	if entry then
		entry.overlaid = true
	end
	Kit.stage({ from = point, hold = 0.1, worldOnly = true, tint = el.Light })
	Kit.impact(point, {
		el = el,
		normal = normal,
		size = 1.4,
		budget = budget,
		sparks = 45,
		smoke = true,
		sound = "BoltImpact",
		shake = 0.55,
		ring = false,
	})
	Shock.spark(point + normal, 3.2, 3, el.Secondary)
	Common.flash(point + normal, WHITE, 2, r * 0.9, 0.08, 0.2)
	local g = Kit.findGround(point + normal, Vector3.yAxis, 8)
	local gp = if g then g.position else point
	local gn = if g then g.normal else normal
	Shock.ring(gp + gn * 0.1, gn, 1.5, r * 1.1, 0.26, { rim = el.Secondary, dark = el.Dark })
	task.delay(0.05, function()
		Shock.ring(gp + gn * 0.12, gn, 1, r * 0.7, 0.22, { rim = el.Primary })
	end)
	Shock.burn(gp, gn, r * 1.1, el, { cool = 1.2, life = 3.5, cracks = budget.lod >= 0.5 })
	-- a ring of forks striking down round the blast, one after another
	local n = if budget.lod >= 1 then 6 elseif budget.lod >= 0.5 then 4 else 2
	local turn = math.random() * math.pi * 2
	for i = 1, n do
		task.delay(0.03 * i, function()
			local a = turn + i / n * math.pi * 2
			local at = gp + Vector3.new(math.cos(a), 0, math.sin(a)) * r * (0.55 + math.random() * 0.35)
			local top = point + normal * 2 + Vector3.new(math.cos(a), 0, math.sin(a)) * 1.2
			Shock.bolt(top, at, 0.45, 0.14, false, el.Secondary)
			Kit.starFlash(at, el.Secondary, 2, 2, { pop = false, streak = false })
		end)
	end
	-- every body in the blast flashes storm yellow with current over it
	for _, hit in ipairs(Shock.near(point, r + 1, data.caster)) do
		Shock.hit(hit.model, el, { color = overlayColor(el), arcs = 3 })
	end
	Common.sound("OrbImpact", point)
end

-- ===== the bolts it bursts into =====

local function makeBolt(el)
	return function(from: Vector3, dir: Vector3, _i: number, budget)
		local headPart = seed(el, 0.32)
		headPart.CFrame = CFrame.new(from)
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.15, 0)
		a0.Parent = headPart
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.15, 0)
		a1.Parent = headPart
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = 0.16
		tr.FaceCamera = true
		tr.LightEmission = 1
		tr.Color = Common.seq(el.Core, el.Secondary, el.Primary)
		tr.Transparency = Common.nseq({ { 0, 0 }, { 1, 1 } })
		tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
		tr.Parent = headPart
		local att = Instance.new("Attachment")
		att.Parent = headPart
		Common.emitter(att, {
			Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
			LockedToPart = true,
			Rate = 20,
			Color = Common.seq(el.Secondary, el.Primary),
			Size = NumberSequence.new(1.8),
			Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.06, 0.1),
		})
		local nextTail = 0
		local shot = {}
		function shot.place(_self, pos: Vector3, d: Vector3, dt: number)
			headPart.CFrame = CFrame.new(pos)
			nextTail -= dt
			if nextTail <= 0 then
				-- a jagged tail of lightning behind the spark
				nextTail = if budget.lod >= 0.5 then 0.035 else 0.07
				local back = pos - d * (2.2 + math.random())
				Common.arc(back, pos, WHITE, 0.05, 0.05, 0.35, 3)
				Common.arc(back, pos, el.Primary, 0.12, 0.045, 0.35, 3)
			end
		end
		function shot.stop(_self, point: Vector3, normal: Vector3, victim: Instance?, outcome: string?, b)
			headPart.Transparency = 1
			headPart.CFrame = CFrame.new(point)
			Common.cleanup(headPart, 0.3)
			if outcome == "fizzle" then
				Kit.starFlash(point, el.Secondary, 1.4, 2, { pop = false, streak = false })
				Kit.sparks(point, 4, { el = el, speed = { 6, 12 }, gravity = 40, budget = b or budget })
				return
			end
			local n = if normal.Magnitude > 1e-3 then normal.Unit else Vector3.yAxis
			Kit.starFlash(point + n * 0.3, el.Secondary, if victim then 3.8 else 2.6, 2)
			Shock.spark(point + n * 0.2, if victim then 1.4 else 1, 2, el.Secondary)
			Kit.sparks(point, if victim then 12 else 7, {
				el = el,
				dir = n,
				spread = 60,
				speed = { 18, 40 },
				life = { 0.1, 0.22 },
				gravity = 30,
				budget = b or budget,
			})
			if not victim and n.Y > 0.6 then
				Shock.burn(point, n, 1.8, el, { cool = 0.6, life = 2 })
			end
		end
		shot:place(from, dir, 0)
		return shot
	end
end

function LightningClusterBomb.shots(data)
	local el, spell = Common.element(data.spell)
	local c = spell.Cluster
	if type(data.list) == "table" and data.list[1] then
		Common.sound("ZapStrike", data.list[1].from)
	end
	TechniqueFx.flyShots(data, { speed = c.Speed, range = c.Range, radius = 0.4, make = makeBolt(el) })
end

function LightningClusterBomb.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, nil)
	if data.outcome == "hit" and typeof(data.victim) == "Instance" and data.victim:IsA("Model") then
		Shock.hit(data.victim, el, { color = overlayColor(el), arcs = 2, star = false })
	end
end

-- ===== the chain (Epic): a bolt's lightning jumps on to the next body =====

function LightningClusterBomb.jump(data)
	local el = Common.element(data.spell)
	local a: Vector3, b: Vector3 = data.from, data.to
	if typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then
		return
	end
	local budget = Kit.budget.new(b, Kit.isMine(data.caster, data.victim))
	Shock.channel(a, b, { width = 0.55, time = 0.22, every = 0.05, sheath = 1, afterglow = 0.2, rim = el.Primary })
	Kit.starFlash(b, el.Secondary, 4, 2, { pop = false })
	Shock.spark(b, 1.5, 2, el.Secondary)
	Kit.sparks(b, 10, { el = el, dir = (b - a).Unit, spread = 50, speed = { 20, 45 }, budget = budget })
	if data.outcome == "hit" and typeof(data.victim) == "Instance" and data.victim:IsA("Model") then
		Shock.hit(data.victim, el, { color = overlayColor(el), arcs = 3, star = false })
	end
	Common.sound("BoltImpact", b)
end

return LightningClusterBomb
