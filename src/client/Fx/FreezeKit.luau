-- Shared look pieces for the Freeze family of Epics (Epic wave 3, 2026-12-10: Freeze Bolt, Slam, Beam, Orb, Rain,
-- Hook, Dash). Freeze's palette and recipe come from the Rare Freeze (Fx/FreezeBlock.luau): clean freezing-water
-- blue, water that flash-freezes into clear ice, frost mist, white frost on the ground, crystal shards.
-- Every spell still draws its own shapes in its own module (W-038); only the recipe and the shared beats live here.
--
-- The frozen body itself is NOT drawn here: W-041 (vault decision) says a frozen player never looks like a block.
-- Every Freeze the server applies (hit, puddle, streak alike) sends SpellFx "Status", and ElementFx draws the
-- game's one Freeze body look, Fx/Freeze.luau: natural jagged crystals growing up the body in one of its variants
-- (Crust / Spiked / Rime), the icon, then the crystals shattering off. These Epics only add their own hit beat on
-- top, and Freeze Bolt breaks the crystals off early with its burst (Freeze.shatter).
--
--   FK.hit(point, el, data)                  a struck body: freezing spray, frost, its overlay
--   FK.freezeSplash(at, normal, el, size, budget)  freezing water splashing on a surface and freezing there
--   FK.frozenPool(center, normal, radius, time, el, budget)  a frozen puddle of irregular ice plates (Orb)
--   FK.frozenStreak(a, b, width, time, el, budget)            a frozen streak along a path (Dash)
--   FK.palmCharge(data, windUp, o)           a ball of water at the hands that frost needles crystallise round
--   FK.groundCharge(data, windUp, o)         water welling up round the feet and frost creeping over it
--   FK.iceStreak(el, props) / FK.coldMist(el, props)  emitter presets

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Water = require(script.Parent.Water)
local FR = require(script.Parent.FireReactions)

local FK = {}

FK.WHITE = Color3.new(1, 1, 1)
FK.ICE = Color3.fromRGB(158, 212, 238) -- clear ice (seen through: the body behind tints it)
FK.FROST = Color3.fromRGB(232, 246, 255) -- white frost
FK.DEEP = Color3.fromRGB(40, 110, 170) -- deep ice in the thick parts
FK.OVERLAY = Color3.fromRGB(55, 140, 255) -- the struck body's flash: a saturated ice blue (never near-white)
FK.G = 60 -- gravity for drops and chips

local function merge(base, props)
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	return base
end

-- ===== emitter presets =====

-- Thin bright ice streaks (fast frozen spray): white heads, ice-blue tails.
function FK.iceStreak(el, props)
	return merge({
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 2 } }),
		Color = Common.seq(FK.WHITE, el.Secondary, el.Primary),
		LightEmission = 0.9,
		Size = Common.nseq({ { 0, 0.16 }, { 1, 0.04 } }),
		Speed = NumberRange.new(20, 34),
		Drag = 2,
		SpreadAngle = Vector2.new(30, 30),
		Lifetime = NumberRange.new(0.2, 0.35),
	}, props)
end

-- See-through cold mist (FrostMist flipbook, half opacity at most: wave 1-2 lesson).
function FK.coldMist(el, props)
	return Frost.mist(merge({
		Color = Common.seq(FK.FROST, el.Secondary),
		Transparency = Common.nseq({ { 0, 0.6 }, { 0.5, 0.75 }, { 1, 1 } }),
	}, props))
end

-- ===== a struck body =====

-- freezing spray off the body, frost streaks, the overlay (once a second); the crystals come with the status
function FK.hit(point: Vector3, el, data)
	local victim: Model? = data and data.victim
	local mine = Kit.isMine(data and data.caster, victim)
	local budget = Kit.budget.new(point, mine)
	FR.overlay(victim, FK.OVERLAY, 0.45)
	Water.splash(point, 1, el, { Size = Common.nseq({ { 0, 1.6 }, { 1, 2.6 } }) }, budget)
	local _, att = Common.anchor(CFrame.new(point), 1.5)
	Frost.chips(att, budget:take("particles", 10), { SpreadAngle = Vector2.new(180, 180) })
	Frost.streaks(point, 6, { spread = 180, budget = budget })
end

-- ===== freezing water on a surface =====

-- A splash of freezing water on a wall or the floor that flash-freezes there: a crown, then a frost flash, white
-- frost marks and a small cluster of crystal shards that pop after a moment.
function FK.freezeSplash(at: Vector3, normal: Vector3, el, size: number, budget)
	Kit.starFlash(at + normal * 0.4, el.Core, 4 * size, 2, { pop = false })
	Water.crown(at, normal, 3.5 * size, el, { time = 0.35 })
	Water.splash(at + normal * 0.8, 2, el, nil, budget)
	Kit.afterFrames(2, function()
		Frost.groundFlash(at, normal, 4 * size)
		Kit.groundMark("frost", at, normal, 4.5 * size, { el = el, life = 2.4, budget = budget })
		local shards = {}
		local n = if budget.lod >= 0.5 then 5 else 3
		for i = 1, n do
			local out = Frost.outDir(normal, i / n * math.pi * 2 + math.random() * 0.4)
			local c = Frost.crystal(
				if i == 1 then "CrystalSpireB" else "CrystalShardC",
				Mesh.along(at + out * (if i == 1 then 0 else 0.8 * size) - normal * 0.2, (normal * 1.4 + out).Unit, i),
				(if i == 1 then 1.9 else 1.2 + math.random() * 0.4) * size,
				1.1
			)
			if c then
				Frost.grow(c)
				table.insert(shards, c)
			end
		end
		task.delay(1.3, function()
			Frost.popInOrder(shards, 0.03, el, budget)
		end)
	end)
	Common.sound("ShardImpact", at)
end

-- ===== frozen ground =====

-- Irregular plates of clear ice laid over the ground (Puddle meshes in Ice, overlapping at random turns and sizes:
-- never a regular pattern), with a frosted rim. Returns the plates (the caller fades them).
local function icePlates(center: Vector3, normal: Vector3, radius: number, count: number, el): { BasePart }
	local plates = {}
	for i = 1, count do
		local a = math.random() * math.pi * 2
		local r = if i == 1 then 0 else radius * (0.3 + math.random() * 0.4)
		local s = if i == 1 then radius * 1.8 else radius * (0.75 + math.random() * 0.4)
		local pos = center + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local plate = Mesh.clone("Puddle", {
			Material = Enum.Material.Ice,
			Color = if i % 3 == 0 then FK.FROST else FK.ICE:Lerp(el.Secondary, 0.3),
			Transparency = if i % 3 == 0 then 0.35 else 0.25,
			Reflectance = 0.25,
		})
		if not plate then
			plate = Common.part({
				Shape = Enum.PartType.Cylinder,
				Material = Enum.Material.Ice,
				Color = FK.ICE,
				Transparency = 0.3,
				Reflectance = 0.25,
				Size = Vector3.new(0.08, 1, 1),
			})
		end
		local target
		if plate:IsA("MeshPart") then
			target = Vector3.new(s, 0.12, s * (0.7 + math.random() * 0.5))
			plate.CFrame = Mesh.up(pos + normal * (0.05 + i * 0.006), normal, math.random() * 6.3)
			plate.Size = target * Vector3.new(0.1, 1, 0.1)
		else
			target = Vector3.new(0.08, s, s)
			plate.CFrame = Mesh.up(pos + normal * 0.05, normal) * CFrame.Angles(0, 0, math.pi / 2)
			plate.Size = Vector3.new(0.08, s * 0.1, s * 0.1)
		end
		local delay = r / math.max(radius, 1) * 0.25
		task.delay(delay, function()
			if plate.Parent then
				Common.tween(plate, 0.22, { Size = target })
			end
		end)
		table.insert(plates, plate)
	end
	return plates
end

-- A frozen puddle (Freeze Orb's Linger): plates of clear ice, frost round the edge, short crystals leaning out of
-- the rim, frost glints, a thin cold mist lying on it (see-through), for `time` s; it cracks and thaws at the end.
function FK.frozenPool(center: Vector3, normal: Vector3, radius: number, time: number, el, budget)
	local plates = icePlates(center, normal, radius, if budget.lod >= 0.5 then 7 else 4, el)
	Kit.groundMark("frost", center, normal, radius * 2.1, { el = el, life = time + 0.5, budget = budget })
	-- short crystals leaning out of the rim (irregular gaps)
	local rim = {}
	local n = if budget.lod >= 1 then 9 elseif budget.lod >= 0.5 then 6 else 4
	local a0 = math.random() * math.pi * 2
	for i = 1, n do
		local a = a0 + i / n * math.pi * 2 + (math.random() - 0.5) * 0.5
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local c = Frost.crystal(
			if i % 3 == 0 then "CrystalSpireB" else "CrystalShardC",
			Mesh.along(
				center + out * radius * (0.85 + math.random() * 0.2) - normal * 0.2,
				(normal * 1.5 + out).Unit,
				a
			),
			0.9 + math.random() * 0.9,
			if i % 3 == 0 then 0.7 else 1.2
		)
		if c then
			task.delay(0.1 + i * 0.02, function()
				Frost.grow(c)
			end)
			table.insert(rim, c)
		end
	end
	local holder = Common.part({
		Size = Vector3.new(radius * 1.6, 0.2, radius * 1.6),
		CFrame = Mesh.up(center + normal * 0.3, normal, 0),
		Transparency = 1,
	})
	Common.cleanup(holder, time + 2)
	local glints = Common.emitter(holder, {
		Shape = Enum.ParticleEmitterShape.Box,
		EmissionDirection = Enum.NormalId.Top,
		Texture = Common.Tex.Spark4 or Common.Tex.Sparkle,
		Color = Common.seq(FK.WHITE, FK.FROST),
		LightEmission = 1,
		Rate = 8 * budget.lod,
		Size = Common.nseq({ { 0, 0 }, { 0.4, 0.4 }, { 1, 0 } }),
		Lifetime = NumberRange.new(0.4, 0.8),
	})
	local mist = Common.emitter(
		holder,
		FK.coldMist(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = 4 * math.max(budget.lod, 0.5),
			Orientation = Enum.ParticleOrientation.FacingCamera,
			Speed = NumberRange.new(0.2, 0.6),
			SpreadAngle = Vector2.new(180, 180),
			Size = Common.nseq({ { 0, 2 }, { 1, 4 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.75 }, { 1, 1 } }),
			Lifetime = NumberRange.new(1.2, 1.8),
		})
	)
	budget:take("emitters", 2)
	Kit.floorLight(center, el.Light, radius * 1.8, 0.9, time, { budget = budget })
	-- the end: it cracks white and thaws
	task.delay(time, function()
		glints.Enabled = false
		mist.Enabled = false
		Frost.popInOrder(rim, 0.03, el, budget)
		Kit.fade(plates, 0.6, { thin = "XZ" })
		Water.sheen(center, normal, radius * 1.6, 1.5, el)
	end)
end

-- A frozen streak along a path (Freeze Dash's trail): ice plates laid along it, frost, a few crystals at its
-- edges, glints, for `time` s; bodies frozen on it get the Freeze status crystals (Fx/Freeze.luau).
function FK.frozenStreak(a: Vector3, b: Vector3, width: number, time: number, el, budget)
	local d = b - a
	local len = d.Magnitude
	if len < 1 then
		return
	end
	local dir = d / len
	local side = dir:Cross(Vector3.yAxis)
	side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
	local n = math.clamp(math.floor(len / 2), 3, 16)
	local plates, crystals = {}, {}
	for i = 1, n do
		task.delay((i - 1) / n * 0.2, function()
			local p = a + dir * (len * (i - 0.5) / n) + side * (math.random() - 0.5) * width * 0.25
			local g = Kit.findGround(p + Vector3.yAxis * 2, Vector3.yAxis, 6)
			local gp = if g then g.position else p
			local gn = if g then g.normal else Vector3.yAxis
			for _, pl in ipairs(icePlates(gp, gn, width * 0.5, 1, el)) do
				table.insert(plates, pl)
			end
			if i % 2 == 0 and budget.lod >= 0.5 then
				local s = if i % 4 == 0 then 1 else -1
				local out = side * s
				local c = Frost.crystal(
					"CrystalShardC",
					Mesh.along(gp + out * width * 0.5 - gn * 0.2, (gn * 1.6 + out - dir * 0.5).Unit, i),
					0.8 + math.random() * 0.6,
					1.2
				)
				if c then
					Frost.grow(c)
					table.insert(crystals, c)
				end
			end
		end)
	end
	for i = 1, math.clamp(math.floor(len / 6), 1, 5) do
		Kit.groundMark("frost", a:Lerp(b, (i - 0.5) / math.clamp(math.floor(len / 6), 1, 5)), Vector3.yAxis, width, {
			el = el,
			life = time + 0.5,
			budget = budget,
		})
	end
	local holder = Common.part({
		Size = Vector3.new(width, 0.2, len),
		CFrame = CFrame.lookAt(a:Lerp(b, 0.5) + Vector3.yAxis * 0.4, b + Vector3.yAxis * 0.4),
		Transparency = 1,
	})
	Common.cleanup(holder, time + 2)
	local glints = Common.emitter(holder, {
		Shape = Enum.ParticleEmitterShape.Box,
		Texture = Common.Tex.Spark4 or Common.Tex.Sparkle,
		Color = Common.seq(FK.WHITE, FK.FROST),
		LightEmission = 1,
		Rate = len * 0.6 * budget.lod,
		Size = Common.nseq({ { 0, 0 }, { 0.4, 0.4 }, { 1, 0 } }),
		Lifetime = NumberRange.new(0.4, 0.8),
	})
	budget:take("emitters", 1)
	task.delay(time, function()
		glints.Enabled = false
		Frost.popInOrder(crystals, 0.03, el, budget)
		Kit.fade(plates, 0.6, { thin = "XZ" })
	end)
end

-- ===== charges =====

-- A ball of freezing water gathering at the hands (Water.orb: glass skin, white churning heart, spray sucked in);
-- in the second half of the charge frost needles crystallise round it and it stiffens (the Rare Freeze's charge).
-- o: point(char) -> Vector3? (default the spell's cast point), r1 (ball size), needles (count), wet.
function FK.palmCharge(data, windUp: number, o: any?)
	local opts = o or {}
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local at = opts.point or function(ch: Model): Vector3?
		return Common.castPoint(ch, data.spell)
	end
	local orb = Water.orb(data, windUp, {
		point = at,
		r0 = 0.25,
		r1 = opts.r1 or 1.1,
		wet = opts.wet or 0,
		leap = false,
	})
	if not orb then
		return nil
	end
	local needles = {}
	local t0 = os.clock()
	local done = false
	local formed = false
	local count = opts.needles or 6
	Kit.every(function(_dt, t)
		if done or Common.cancelledSince(char, t0) then
			return false
		end
		local p = at(char)
		if not p then
			return true
		end
		if not formed and t >= windUp * 0.45 then
			formed = true
			Kit.starFlash(p, el.Secondary, 1.6, 2, { pop = false, streak = false })
			for i = 1, count do
				local out = Frost.outDir(Vector3.new(0.2, 1, 0.1).Unit, i / count * math.pi * 2)
				out = (out + Vector3.new(0, (i % 2) * 0.5 - 0.25, 0)).Unit
				local c = Frost.crystal("CrystalShardC", Mesh.along(p + out * 0.45, out, i), 0.7, 0.9)
				if c then
					Frost.grow(c, { settle = 0.8 })
					table.insert(needles, { c = c, out = out })
				end
			end
			Common.sound("ShardCast", p)
		end
		for _, n in ipairs(needles) do
			if n.c.part.Parent then
				n.c.setBase(Mesh.along(p + n.out * 0.45, n.out, 0))
			end
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			orb.stop(cancelled)
			local parts = {}
			for _, n in ipairs(needles) do
				table.insert(parts, n.c.part)
			end
			if cancelled then
				Kit.removeInOrder(parts, 0.03, "ice", { el = el, color = Frost.ICE, core = Frost.EDGE })
			else
				for _, p in ipairs(parts) do
					p:Destroy()
				end
			end
		end,
	}
end

-- Water welling up out of the floor round the feet and frost creeping over it: wet sheen, drops leaping up at a
-- few points (faster as the charge fills), white frost spreading from them, a cold glow growing.
-- o: points() -> { Vector3 }, light (Vector3), lightRange, frost (studs across the frost at the end).
function FK.groundCharge(data, windUp: number, o: any)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local budget = Kit.budget.new(root.Position, Kit.isMine(char, nil))
	local points = o.points()
	local feet = o.light or root.Position - Vector3.new(0, 3, 0)
	local light = Kit.floorLight(feet, el.Light, o.lightRange or 10, 1.6, 0.4, { grow = windUp, budget = budget })
	Water.sheen(feet, Vector3.yAxis, (o.frost or 5) * 1.4, windUp + 0.6, el)
	local t0 = os.clock()
	local done = false
	local nextSpit = 0
	local frosted = false
	Kit.every(function(_dt, t)
		if done or Common.cancelledSince(char, t0) then
			return false
		end
		local k = math.clamp(t / windUp, 0, 1)
		if os.clock() >= nextSpit then
			nextSpit = os.clock() + 0.16 - k * 0.08
			local p = points[math.random(1, #points)]
			local _, att = Common.anchor(Mesh.up(p + Vector3.yAxis * 0.2, Vector3.yAxis, 0), 1.2)
			Water.drops(att, Kit.budget.count(4, budget.lod), el, {
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(25, 25),
				Speed = NumberRange.new(6 + k * 8, 10 + k * 10),
			})
		end
		if not frosted and k >= 0.5 then
			frosted = true
			for _, p in ipairs(points) do
				Kit.groundMark("frost", p, Vector3.yAxis, 2.2, { el = el, life = windUp + 1.2, budget = budget })
			end
			Common.sound("ShardCast", feet)
		end
		return k < 1
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			Kit.popLight(light, cancelled)
		end,
	}
end

return FK
