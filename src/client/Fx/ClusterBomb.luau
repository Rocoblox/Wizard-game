-- Cluster Bomb look (Rare Technique, Bolt + Orb, cast in Arcane, Source "RightHand", pose "ClusterBomb"; Phase E
-- wave 2). "An orb that bursts into bolts flying outward" (Wizard Combo Spells §5 row 3). Server: Forms/Bolt with
-- Explode + Cluster (the orb explodes like Arcane Orb, then Forms/Cluster sends Count small server-flown bolts
-- out all round, Forms/Shot).
--
-- Charge (Charge.luau OWN -> ClusterBomb.charge): the palm turned up at the chest, the left hand cupped over it; an
--   arcane heart swells in the palm while small white-hot motes (the bomblets) spark into being one by one and
--   start circling it on tilted orbits, rings tightening round them.
-- Flight (Fx/Bolt.luau Own): a slow orb: a white-hot core in a deep blue skin (kept small and saturated, no pale
--   shell), the bomblets (Blender Bomblet, white Neon in a cyan glow) whirling round it on three tilted orbits,
--   a thin white trail, a wider blue one, navy smoke and a few crackling arcs between the motes and the core.
-- Burst (impact): a 3-frame star, a spike crown, a hot blue blob bursting, white / cyan / navy shock rings, a gold
--   force ring, an electric splash, navy smoke; the bomblets fly off (SpellStep "shots"): each a white-hot mote
--   with a short white streak and a thin blue trail, crackling, spinning a little.
-- Each bomblet hit (SpellStep "shotEnd"): a 2-frame star, sparks, a thin ring, a tiny gouge cooling to navy; the
--   body the server hit flashes blue (at most every 0.3 s).
-- Interface (Fx/Bolt.luau Own, Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late, plus the
--   SpellStep steps shots / shotEnd.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)

local ClusterBomb = {}

local WHITE = Arcane.WHITE
local MOTES = 8 -- drawn round the orb (the server's Cluster.Count is what flies out)

-- small white-hot bomblets (Bomblet mesh if the kit has it, else a white ball) in a cyan halo
local function makeMote(el, size: number): BasePart
	local m = Arcane.neon("Bomblet", WHITE, 0)
	if m then
		local tpl = m.Size
		m.Size = tpl * (size / math.max(tpl.X, tpl.Y, tpl.Z))
		return m
	end
	return Common.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * size, Color = el.Core })
end

-- orbits: three tilted rings of motes
local function orbit(i: number, n: number, t: number, r: number): Vector3
	local plane = (i - 1) % 3
	local a = t * (5 + plane) + (i - 1) / n * math.pi * 2
	local tilt = CFrame.Angles(plane * 1.05, plane * 0.7, 0)
	return tilt:VectorToWorldSpace(Vector3.new(math.cos(a) * r, 0, math.sin(a) * r))
end

-- ===== charge =====

function ClusterBomb.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local base = Arcane.palmCharge(data, windUp, { size = 0.5, rings = 2, cage = 2 })
	if not base then
		return nil
	end
	local motes: { BasePart } = {}
	local done = false
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		if not char.Parent then
			return true
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local p = base.position()
		local want = math.floor(k * MOTES + 0.5)
		while #motes < want do
			local m = makeMote(el, 0.22)
			table.insert(motes, m)
			Kit.starFlash(p, el.Secondary, 1, 2, { pop = false, streak = false })
		end
		for i, m in ipairs(motes) do
			m.CFrame = CFrame.new(p + orbit(i, MOTES, t, 0.9 - 0.3 * k))
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			done = true
			for _, m in ipairs(motes) do
				m:Destroy()
			end
			base.stop(cancelled)
		end,
		position = base.position,
	}
end

-- ===== release / flight =====

function ClusterBomb.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, el.Secondary, 6, 3)
	Arcane.ring(Mesh.up(origin, dir), 0.5, 2.8, 0.18, WHITE, { thick = 2 })
	Kit.sparks(origin, 14, { el = el, color = el.Secondary, dir = dir, spread = 30, speed = { 25, 50 }, lod = lod })
	Kit.flipBurst(
		origin,
		"SmokeRoll",
		2,
		Arcane.smoke(el.Dark, {
			Speed = NumberRange.new(1, 3),
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
			Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.7),
		})
	)
	Common.sound("OrbCast", origin)
end

function ClusterBomb.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local cf = CFrame.lookAt(origin, origin + dir)
	local core = Common.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.9, CFrame = cf, Color = el.Core })
	Common.part({
		Name = "Skin",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 1.5,
		CFrame = cf,
		Color = el.Primary,
		Transparency = 0.35,
		Parent = core,
	})
	local n = if lod >= 0.5 then MOTES else 4
	for i = 1, n do
		local m = makeMote(el, 0.3)
		m.Name = "Mote"
		m:SetAttribute("I", i)
		m.Parent = core
	end
	local att = Instance.new("Attachment")
	att.Parent = core
	Common.emitter(att, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		LockedToPart = true,
		Rate = 22,
		Color = Common.seq(el.Secondary, el.Primary),
		Size = NumberSequence.new(4.6),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
	})
	if lod > 0.3 then
		Common.emitter(
			att,
			Arcane.smoke(el.Dark, {
				Rate = 24,
				Speed = NumberRange.new(0.3, 1),
				Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.5 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.5, 0.7),
			})
		)
	end
	local function trail(width: number, life: number, color: ColorSequence, alpha: NumberSequence)
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, width / 2, 0)
		a0.Parent = core
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -width / 2, 0)
		a1.Parent = core
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = life
		tr.FaceCamera = true
		tr.LightEmission = 1
		tr.Color = color
		tr.Transparency = alpha
		tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
		tr.Parent = core
	end
	trail(0.5, 0.2, Common.seq(el.Core, el.Secondary), Common.nseq({ { 0, 0 }, { 1, 1 } }))
	trail(1.8, 0.3, Common.seq(el.Secondary, el.Primary), Common.nseq({ { 0, 0.5 }, { 1, 1 } }))
	if lod >= 0.5 then
		Arcane.gyro({
			count = 2,
			colors = { WHITE, el.Secondary },
			radius = 1.9,
			alpha = 0.35,
			spin = 6,
			centre = function()
				return if core.Parent and core.Transparency < 1 then core.Position else nil
			end,
		})
	end
	if lod > 0.3 then
		Common.light(core, el.Light, 10, 1.2)
	end
	return core
end

function ClusterBomb.step(entry, pos: Vector3, dir: Vector3, dt: number)
	local core = entry.core
	entry.t = (entry.t or 0) + dt
	local cf = CFrame.lookAt(pos, pos + dir)
	core.CFrame = cf
	local skin = core:FindFirstChild("Skin") :: BasePart?
	if skin then
		skin.CFrame = cf
		skin.Size = Vector3.one * (1.5 + math.sin(entry.t * 18) * 0.08)
	end
	local count = 0
	for _, c in ipairs(core:GetChildren()) do
		if c.Name == "Mote" then
			count += 1
		end
	end
	for _, c in ipairs(core:GetChildren()) do
		if c.Name == "Mote" and c:IsA("BasePart") then
			local i = c:GetAttribute("I") or 1
			c.CFrame = CFrame.new(pos + orbit(i, count, entry.t, 1.5)) * CFrame.Angles(entry.t * 6, entry.t * 4, 0)
		end
	end
	entry.nextArc = (entry.nextArc or 0) - dt
	if entry.nextArc <= 0 then -- arcs snapping between the core and a mote
		entry.nextArc = 0.08
		local i = math.random(1, math.max(count, 1))
		Common.arc(pos, pos + orbit(i, count, entry.t, 1.5), entry.el.Secondary, 0.05, 0.05, nil, 3)
	end
end

function ClusterBomb.stop(entry, _data)
	local core = entry.core
	core.Transparency = 1
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("PointLight") then
			c.Enabled = false
		elseif c:IsA("BasePart") then
			c.Transparency = 1
		elseif c:IsA("ParticleEmitter") and c.LockedToPart then
			c:Clear()
		end
	end
	Common.cleanup(core, 0.8)
end

function ClusterBomb.late(entry, data)
	if data.victim and not entry.overlaid then
		entry.overlaid = true
		Kit.hitOverlay(data.victim, TechniqueFx.overlay(Common.element(data.spell)))
	end
end

-- ===== the burst =====

function ClusterBomb.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local _, spell = Common.element(data.spell)
	local r = spell.Explode.Radius
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	local center = point + normal * 0.8
	local _, att = Common.anchor(CFrame.lookAt(center, center + normal), 2.5)
	Kit.starFlash(center, el.Secondary, 10, 3)
	Mesh.energy("SpikeBurst", { cf = Mesh.up(center, normal), scale = 2, time = 0.05, cut = true, dark = false }, el)
	Mesh.energy("Blob", {
		cf = Mesh.up(center, normal),
		scale = 0.6,
		grow = r * 0.45,
		time = 0.16,
		hold = 0,
		alpha = { 0.25, 1 },
		dark = false,
	}, el)
	Kit.floorLight(point, el.Light, 14, 2.2, 0.45, { budget = budget })
	Arcane.shockRings(point, normal, r, el, 0.3)
	Arcane.ring(Mesh.up(point + normal * 0.12, normal), 1, r * 0.8, 0.35, Arcane.GOLD, { thick = 1.6, alpha = 0.15 })
	if entry and data.victim and not entry.overlaid then
		entry.overlaid = true
	end
	Arcane.overlayNear(center, r, data.caster, TechniqueFx.overlay(el), 0.15)
	task.delay(0.035, function()
		Kit.flipBurst(att, "ElectricSplash", 2, {
			Color = Common.seq(WHITE, el.Secondary),
			Size = Common.nseq({ { 0, 5 }, { 1, 8 } }),
			Lifetime = NumberRange.new(0.1, 0.13),
			Speed = NumberRange.new(0),
			Brightness = 3,
			ZOffset = 1,
		}, { budget = budget })
		Arcane.crossSlash(center, normal, el, 5)
	end)
	task.delay(0.06, function()
		Kit.sparks(center, 26, {
			el = el,
			color = el.Secondary,
			dir = normal,
			spread = 85,
			speed = { 30, 65 },
			life = { 0.15, 0.35 },
			gravity = 40,
			budget = budget,
		})
	end)
	task.delay(0.1, function()
		Kit.flipBurst(
			att,
			"SmokeRoll",
			4,
			Arcane.smoke(el.Dark, {
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(70, 70),
				Speed = NumberRange.new(3, 7),
				Drag = 2,
				Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
				Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.7, 1),
				ZOffset = -1,
			}),
			{ budget = budget }
		)
	end)
	if normal.Y > 0.6 then
		Kit.groundMark("gouge", point, normal, r * 0.7, { el = el, budget = budget, coolTime = 1.5 })
	end
	Common.sound("OrbImpact", point)
	Common.shake(0.4, 0.25, point, 45)
end

-- ===== the bomblets =====

local function makeBomblet(el)
	return function(from: Vector3, dir: Vector3, _i: number, budget)
		local mote = makeMote(el, 0.35)
		mote.CFrame = CFrame.new(from)
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.12, 0)
		a0.Parent = mote
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.12, 0)
		a1.Parent = mote
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = 0.18
		tr.FaceCamera = true
		tr.LightEmission = 1
		tr.Color = Common.seq(el.Core, el.Secondary, el.Primary)
		tr.Transparency = Common.nseq({ { 0, 0 }, { 1, 1 } })
		tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
		tr.Parent = mote
		local streak = Arcane.neon("Needle", el.Secondary, 0.4)
		local spin = 0
		local nextArc = math.random() * 0.1
		local shot = {}
		function shot.place(_self, pos: Vector3, d: Vector3, dt: number)
			spin += dt * 12
			mote.CFrame = CFrame.new(pos) * CFrame.Angles(spin, spin * 0.7, 0)
			if streak then
				streak.Size = Vector3.new(0.18, 1.4, 0.18)
				streak.CFrame = Mesh.along(pos - d * 0.75, d)
			end
			nextArc -= dt
			if nextArc <= 0 and budget.lod >= 0.5 then
				nextArc = 0.1
				Common.arc(pos, pos + Arcane.randomUnit() * 0.9, el.Core, 0.03, 0.04, nil, 2)
			end
		end
		function shot.stop(_self, point: Vector3, normal: Vector3, victim: Instance?, outcome: string?, b)
			mote.Transparency = 1
			if streak then
				streak:Destroy()
			end
			mote.CFrame = CFrame.new(point)
			Common.cleanup(mote, 0.3)
			if outcome == "fizzle" then
				Kit.starFlash(point, el.Secondary, 1.5, 2, { pop = false, streak = false })
				Kit.sparks(point, 4, { el = el, speed = { 6, 12 }, gravity = 40, budget = b or budget })
				return
			end
			local n = if normal.Magnitude > 1e-3 then normal.Unit else Vector3.yAxis
			Kit.starFlash(point + n * 0.3, el.Secondary, if victim then 4 else 3, 2)
			Kit.sparks(point, if victim then 12 else 8, {
				el = el,
				color = el.Secondary,
				dir = n,
				spread = 60,
				speed = { 18, 40 },
				life = { 0.1, 0.25 },
				gravity = 30,
				budget = b or budget,
			})
			Arcane.ring(Mesh.up(point + n * 0.1, n), 0.2, 2, 0.18, el.Secondary, { thick = 1.3 })
			if not victim and n.Y > 0.6 then
				Kit.groundMark("gouge", point, n, 1.8, { el = el, coolTime = 1 })
			end
		end
		shot:place(from, dir, 0)
		return shot
	end
end

function ClusterBomb.shots(data)
	local el, spell = Common.element(data.spell)
	local c = spell.Cluster
	TechniqueFx.flyShots(data, { speed = c.Speed, range = c.Range, radius = 0.4, make = makeBomblet(el) })
end

function ClusterBomb.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, TechniqueFx.overlay(el))
end

return ClusterBomb
