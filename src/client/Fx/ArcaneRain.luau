-- Arcane Rain look (Arcane + Rain, Source "RightHand", pose "ArcaneRain": the hand raised to the sky; a Late-stage
-- spell, so it gets the most detail; Phase C 2026-12-10). Crystalline lances of arcane light conjured in the sky
-- over a rune circle, then driven down one after another.
--
-- Charge (Fx/Charge.luau OWN -> ArcaneRain.charge): a white-hot star forms on the raised palm with three thin rings
--   tightening round it; on the release a needle of light shoots from the palm straight up into the sky.
-- Warning (Warning s): a rune circle draws itself on the ground over the whole area with a thin white ring at its
--   edge (look rule 10), a cool glow pooled inside it. Overhead, a thin halo of light opens and turns under a navy
--   haze, and one lance per drop pops into being above its landing spot (a small star and a white flash each,
--   then its crystal colour), point down, trembling. A thin line of light runs from the caster's palm up to it.
-- Drops: each lance is driven down (speeding up) with a white streak behind it. Landing: a 2-frame star, an
--   electric splash, a thin ring with a dark twin racing over the ground, streak sparks, glowing cracks, a puff of
--   cool dust; the lance stays spiked in the ground; anyone close flashes cyan.
-- After: the halo collapses with a last star, the rune fades, and the spiked lances shatter one by one in the order
--   they landed (white blink, then a puff), leaving embers.
-- The landing spots come from the server (Forms/Rain.luau), so every screen agrees.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local ArcaneRain = {}

local WHITE = Arcane.WHITE
local HIGH = 30 -- studs above the spot where the lances form
local LANCE_LEN = 4.5

-- ===== charge =====

function ArcaneRain.charge(data, windUp: number)
	local h = Arcane.palmCharge(data, windUp, { size = 0.4, rings = 3, cage = 1.6 })
	if not h then
		return nil
	end
	local el = Common.element(data.spell)
	local inner = h.stop
	function h.stop(cancelled: boolean)
		local p = h.position()
		inner(cancelled)
		if cancelled then
			return
		end
		-- the call: a needle of light shooting from the palm straight up into the sky
		Kit.starFlash(p, el.Secondary, 4, 2)
		local top = p + Vector3.new(0, HIGH + 4, 0)
		local shaft = Arcane.neon("LanceShaft", WHITE, 0)
		local rim = Arcane.neon("LanceShaft", el.Secondary, 0.5)
		if shaft and rim then
			Kit.every(function(_dt, t)
				local k = t / 0.3
				if k >= 1 then
					shaft:Destroy()
					rim:Destroy()
					return false
				end
				local reach = math.min(t / 0.06, 1) -- shoots up in 4 frames
				local len = (top - p).Magnitude * reach
				local thin = if k < 0.3 then 1 else math.max(1 - (k - 0.3) / 0.7, 0.03)
				local cf = Mesh.along(p + Vector3.new(0, len / 2, 0), Vector3.yAxis)
				shaft.Size = Vector3.new(0.25 * thin, len, 0.25 * thin)
				shaft.CFrame = cf
				rim.Size = Vector3.new(0.8 * thin, len, 0.8 * thin)
				rim.CFrame = cf
				return true
			end)
		end
	end
	return h
end

-- ===== helpers =====

-- one lance: a white Neon crystal inside a cyan rim copy (or a thin bright bar without the kit mesh)
local function newLance(el): { core: BasePart, rim: BasePart? }
	local core = Arcane.neon("ArcaneLance", WHITE, 0)
	local rim = Arcane.neon("ArcaneLance", el.Secondary, 0.55)
	if core then
		local s = LANCE_LEN / math.max(core.Size.Y, 0.01)
		core.Size *= s * 0.85
		if rim then
			rim.Size = core.Size * 1.25
		end
		return { core = core, rim = rim }
	end
	local bar = Common.part({ Size = Vector3.new(0.3, LANCE_LEN, 0.3), Color = WHITE })
	return { core = bar, rim = nil }
end

local function placeLance(l, cf: CFrame)
	l.core.CFrame = cf
	if l.rim then
		l.rim.CFrame = cf
	end
end

-- ===== the cast =====

function ArcaneRain.cast(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local r: number = spell.Radius
	local warning: number = data.warning
	local drops: { Vector3 } = data.drops
	local fall: number = data.fall
	local rainTime = #drops * data.gap + fall
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local lod = budget.lod
	Common.sound("RainWarn", point)

	-- 1. the rune circle and its edge ring on the ground
	local ground = Ground.find(point + Vector3.yAxis, Vector3.yAxis, 6)
	local base = if ground then ground.position else point
	local up = if ground then ground.normal else Vector3.yAxis
	local rune = Arcane.sigil(base, up, r * 2, { -- the RuneSigil mesh (Kit rune decal without it)
		el = el,
		color = el.Secondary,
		life = warning + rainTime + 0.3,
		spin = 0.5,
	})
	local edge = Arcane.neon("RingThin", WHITE, 1)
	if edge then
		local s = r / (edge.Size.X / 2)
		edge.Size = Vector3.new(edge.Size.X * s, edge.Size.Y * 2.5, edge.Size.Z * s)
		edge.CFrame = Mesh.up(base + up * 0.08, up)
		Common.tween(edge, 0.1, { Transparency = 0.15 })
	end
	local _, poolAtt = Common.anchor(CFrame.lookAt(base + up * 0.1, base + up * 2), warning + rainTime + 1)
	local pool = Common.emitter(poolAtt, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		Color = ColorSequence.new(el.Primary),
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Front,
		Speed = NumberRange.new(0.01),
		Size = NumberSequence.new(r * 2.2),
		Transparency = Common.nseq({ { 0, 0.75 }, { 1, 0.9 } }),
		Lifetime = NumberRange.new(0.15, 0.2),
		Rate = 20,
		LockedToPart = true,
	})

	-- 2. overhead: the halo under a navy haze, the lances forming one by one
	local sky = base + up * HIGH
	local skyRings = {}
	for i, spec in ipairs({ { r * 1.15, WHITE, 0.1 }, { r * 1.05, el.Secondary, 0.35 } }) do
		local p = Arcane.neon("RingThin", spec[2], spec[3])
		if p then
			local s = spec[1] / (p.Size.X / 2)
			p.Size = Vector3.new(p.Size.X * s, p.Size.Y * 3, p.Size.Z * s)
			table.insert(skyRings, { part = p, rate = if i == 1 then 0.6 else -0.9, a = spec[3] })
		end
	end
	if lod >= 0.5 then
		local deck = Common.part({
			Size = Vector3.new(r * 2.4, 2, r * 2.4),
			CFrame = CFrame.new(sky + Vector3.new(0, 2, 0)),
			Transparency = 1,
		})
		Common.cleanup(deck, warning + rainTime + 3)
		local haze = Common.emitter(
			deck,
			Arcane.smoke(el.Dark, {
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = 8,
				Size = Common.nseq({ { 0, r * 0.6 }, { 1, r * 1.1 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.45 }, { 0.75, 0.55 }, { 1, 1 } }),
				Speed = NumberRange.new(0.3, 1),
				RotSpeed = NumberRange.new(15, 30),
				Lifetime = NumberRange.new(1.4, 1.8),
			})
		)
		task.delay(warning + rainTime, function()
			haze.Enabled = false
		end)
	end
	Kit.starFlash(sky, el.Secondary, 8, 3, { pop = false })

	-- the thin line of light from the caster's palm up to the halo, while the lances form
	local caster: Model? = data.caster
	if caster then
		local hand = caster:FindFirstChild("RightHand") :: BasePart?
		local from = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(sky) })
		local to = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(sky) })
		local a0 = Instance.new("Attachment")
		a0.Parent = from
		local a1 = Instance.new("Attachment")
		a1.Parent = to
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.FaceCamera = true
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Segments = 1
		b.Width0, b.Width1 = 0.15, 0.05
		b.Color = Common.seq(WHITE, el.Secondary)
		b.Transparency = Common.nseq({ { 0, 0.1 }, { 1, 0.6 } })
		b.Parent = from
		Kit.every(function(_dt, t)
			local k = t / (warning * 0.6)
			if k >= 1 or not caster.Parent then
				from:Destroy()
				to:Destroy()
				return false
			end
			local hp = if hand and hand.Parent then hand.Position else Common.castPoint(caster, data.spell)
			if hp then
				from.CFrame = CFrame.new(hp)
			end
			b.Width0 = 0.15 * (1 - k)
			b.Width1 = 0.05 * (1 - k)
			return true
		end)
	end

	-- one lance per drop, formed in the sky above its landing spot, staggered over the first half of the warning
	local lances = {}
	for i, at in ipairs(drops) do
		local top = Vector3.new(at.X, sky.Y, at.Z)
			+ Vector3.new((math.random() - 0.5) * 2, (math.random() - 0.5) * 2, (math.random() - 0.5) * 2)
		local entry = { at = at, top = top, roll = math.random() * math.pi * 2, lance = nil :: any, falling = false }
		lances[i] = entry
		task.delay((i - 1) / #drops * warning * 0.5, function()
			local l = newLance(el)
			entry.lance = l
			-- Mesh.along puts +Y along the direction: the lance's point (its -Y end) leads the fall
			local dir = (at - top).Unit
			placeLance(l, Mesh.along(top, -dir, entry.roll))
			Kit.starFlash(top, el.Secondary, 3.5, 2, { pop = false, streak = false })
			if l.rim then
				l.rim.Transparency = 0.2
				Common.tween(l.rim, 0.2, { Transparency = 0.55 })
			end
		end)
	end

	-- the sky rings turn, the lances tremble while they wait
	local ended = false
	Kit.every(function(_dt, t)
		if ended then
			for _, sr in ipairs(skyRings) do
				sr.part:Destroy()
			end
			if edge then
				edge:Destroy()
			end
			return false
		end
		for _, sr in ipairs(skyRings) do
			sr.part.CFrame = Mesh.up(sky, Vector3.yAxis, t * sr.rate)
		end
		if edge then
			edge.Transparency = 0.15 + math.sin(t * 18) * 0.05
		end
		for _, e in ipairs(lances) do
			if e.lance and not e.falling then
				local dir = (e.at - e.top).Unit
				local shake = Arcane.randomUnit() * 0.06
				placeLance(e.lance, Mesh.along(e.top + shake, -dir, e.roll))
			end
		end
		return true
	end)

	-- 3. the drops
	local landed: { Instance } = {}
	local lit = false
	local function land(e)
		local at: Vector3 = e.at
		local g = Ground.find(at + Vector3.yAxis, Vector3.yAxis, 4)
		local gp = if g then g.position else at
		local gn = if g then g.normal else Vector3.yAxis
		Common.sound("RainDrop", at)
		Kit.starFlash(gp + gn * 0.8, el.Secondary, 5, 2, { pop = false })
		if not lit then
			lit = true
			Kit.floorLight(base, el.Light, 16, 2, rainTime + 0.2, { budget = budget })
		end
		local _, att = Common.anchor(CFrame.lookAt(gp + gn * 0.3, gp + gn * 2), 2)
		task.delay(0.035, function()
			if lod >= 0.5 then
				Kit.flipBurst(att, "ElectricSplash", 1, {
					Color = Common.seq(WHITE, el.Secondary),
					Size = Common.nseq({ { 0, 3.5 }, { 1, 5 } }),
					Lifetime = NumberRange.new(0.1, 0.12),
					Speed = NumberRange.new(0),
					Brightness = 3,
				}, { budget = budget })
			end
			local cf = Mesh.up(gp + gn * 0.08, gn)
			Arcane.ring(cf, 0.4, 4, 0.26, el.Secondary, { thick = 1.5 })
			Arcane.ring(
				cf,
				0.45,
				4.2,
				0.26,
				el.Dark,
				{ thick = 1.5, alpha = 0.4, material = Enum.Material.SmoothPlastic }
			)
		end)
		task.delay(0.06, function()
			Kit.sparks(att, 14, {
				el = el,
				color = el.Secondary,
				spread = 70,
				speed = { 25, 50 },
				life = { 0.15, 0.3 },
				gravity = 50,
				budget = budget,
			})
		end)
		Ground.crack(gp, gn, 3.5, {
			life = 2.5,
			glow = el.Primary,
			glowCore = WHITE,
			glowTime = 0.7,
			variant = if math.random() < 0.5 then "A" else "B",
		})
		local dust = if g then g.color:Lerp(Arcane.DUST, 0.55) else Arcane.DUST
		Kit.flipBurst(att, "DustBurst", 2, {
			Color = ColorSequence.new(dust),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(70, 70),
			Speed = NumberRange.new(3, 7),
			Drag = 2,
			Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.7, 1),
			LightInfluence = 0,
		}, { budget = budget })
		-- anyone close flashes cyan (look only; the server decides the hit)
		for _, victim in ipairs(Targets.all()) do
			local vr = victim ~= data.caster and Targets.root(victim)
			if vr then
				local o = vr.Position - gp
				if Vector3.new(o.X, 0, o.Z).Magnitude <= spell.DropRadius and o.Y > -2 and o.Y < 7 then
					Kit.hitOverlay(victim, el.Secondary)
				end
			end
		end
		if e.lance then
			table.insert(landed, e.lance.core)
			if e.lance.rim then
				local rim = e.lance.rim
				Common.tween(rim, 0.3, { Transparency = 0.85 })
				Common.cleanup(rim, warning + rainTime + 3)
				local core = e.lance.core
				-- the rim goes with its core when the core is removed
				core.Destroying:Connect(function()
					if rim.Parent then
						rim:Destroy()
					end
				end)
			end
			Common.tween(e.lance.core, 0.4, { Color = el.Secondary })
		end
	end
	task.delay(warning, function()
		for i, e in ipairs(lances) do
			task.delay((i - 1) * data.gap, function()
				local l = e.lance
				if not l then
					land(e)
					return
				end
				e.falling = true
				local dir = (e.at - e.top).Unit
				-- the point stops 0.6 studs into the ground: the lance stays spiked in it
				local stuck = e.at + dir * 0.6 - dir * (l.core :: BasePart).Size.Y * 0.5
				local from = e.top
				-- a white streak behind it
				local tw = math.max(LANCE_LEN * 0.12, 0.3)
				local a0 = Instance.new("Attachment")
				a0.Position = Vector3.new(tw, 0, 0)
				a0.Parent = l.core
				local a1 = Instance.new("Attachment")
				a1.Position = Vector3.new(-tw, 0, 0)
				a1.Parent = l.core
				local tr = Instance.new("Trail")
				tr.Attachment0, tr.Attachment1 = a0, a1
				tr.FaceCamera = true
				tr.LightEmission = 1
				tr.Lifetime = 0.12
				tr.Color = Common.seq(WHITE, el.Secondary)
				tr.Transparency = Common.nseq({ { 0, 0 }, { 1, 1 } })
				tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
				tr.Parent = l.core
				Kit.every(function(_dt, t)
					local k = math.clamp(t / fall, 0, 1)
					local pos = from:Lerp(stuck, k * k)
					placeLance(l, Mesh.along(pos, -dir, e.roll))
					if k >= 1 then
						tr.Enabled = false
						land(e)
						return false
					end
					return true
				end)
			end)
		end
	end)

	-- 4. the end: the halo collapses, the rune fades, the spiked lances shatter in the order they landed
	task.delay(warning + rainTime + 0.15, function()
		ended = true
		pool.Enabled = false
		Kit.starFlash(sky, el.Secondary, 6, 2, { pop = false })
		if rune then
			rune:stop()
		end
		-- each spiked lance breaks into faceted pieces as it goes (Blender LanceShard set), in step with removeInOrder
		local shardCount = if lod >= 1 then 3 elseif lod >= 0.5 then 2 else 0
		for i, part in ipairs(landed) do
			local at = (part :: BasePart).Position
			task.delay(0.25 + (i - 1) * 0.06, function()
				if shardCount > 0 then
					Arcane.shatter(at, shardCount, el, { spread = 1, speed = { 8, 16 }, scale = 0.8, time = 0.6 })
				end
			end)
		end
		Kit.removeInOrder(landed, 0.06, "energy", { el = el, color = el.Secondary, budget = budget, delay = 0.25 })
		task.delay(0.3, function()
			Kit.flipBurst(
				poolAtt,
				"EmberSpecks",
				14,
				Arcane.embers(el, {
					Shape = Enum.ParticleEmitterShape.Disc,
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(30, 30),
					Speed = NumberRange.new(2, 5),
					Acceleration = Vector3.new(0, 2, 0),
					Lifetime = NumberRange.new(0.9, 1.5),
				}),
				{ budget = budget }
			)
		end)
	end)
	-- safety: nothing outlives the cast by long
	task.delay(warning + rainTime + 4, function()
		for _, e in ipairs(lances) do
			if e.lance then
				e.lance.core:Destroy()
				if e.lance.rim then
					e.lance.rim:Destroy()
				end
			end
		end
	end)
end

return ArcaneRain
