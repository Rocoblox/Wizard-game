-- Shared molten pieces for the Lava family Epics (Epic wave 1, 2026-12-10: Lava Bolt, Lava Slam, Lava Beam, Lava
-- Orb, Lava Hook, Lava Dash). Not a spell: each spell draws its own charge, travel and impact (W-038) in
-- Fx/<spell id>.luau; this holds what they share so the family looks the same (Lava's palette and recipe from
-- Fx/Lava.luau and Fx/LavaWall.luau: molten red-orange under black basalt crust, white-hot only in thin seams):
--   glob / placeGlob   a glob of magma: a small white-hot core, a molten skin and a cracked basalt crust (MagmaShell)
--   drops              molten drops falling with gravity (particle props)
--   bubble             a molten bubble swelling and popping with a little splash
--   splash             a molten splash: hard star, a crown of lava thrown up, fire, chunks and streak sparks
--   pool               a round pool of lava under drifting crust (the molten ground the family leaves behind)
--   strip              a strip of lava along the ground from a to b, spreading out (beam drips, hook drag, dash)
--   hit                a struck body: molten drops splashed on it, dark smoke, a molten flash (once a second)
-- Strong Burn on a body is Lava's own (Fx/Lava.luau status, through ElementFx). Meshes: existing kit meshes only
-- (MagmaShell, LavaPool, CrustPlate, EmberChunk, SplashCrown, Blob, RingThin); every piece falls back without them.

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)

local MoltenKit = {}

MoltenKit.RED_HOT = Color3.fromRGB(150, 34, 10) -- the crust while it is still red-hot
local WHITE_FIRE = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 160, 100))

function MoltenKit.randomUnit(): Vector3
	local v = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	return if v.Magnitude > 1e-3 then v.Unit else Vector3.yAxis
end

-- molten drops: bright specks falling with gravity
function MoltenKit.drops(el, props)
	local p = {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary, el.Primary),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.3 }, { 1, 0.14 } }),
		Speed = NumberRange.new(0, 1.5),
		Acceleration = Vector3.new(0, -55, 0),
		Lifetime = NumberRange.new(0.4, 0.6),
	}
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	return p
end

-- ===== a glob of magma =====

-- r: radius (studs). The skin sits just inside the crust, so the glow shows only through the crust's cracks.
function MoltenKit.glob(pos: Vector3, r: number, el, crustColor: Color3?): BasePart
	local core = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * r * 1.3,
		CFrame = CFrame.new(pos),
		Color = el.Secondary,
	})
	Common.part({
		Name = "Skin",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * r * 1.95,
		CFrame = CFrame.new(pos),
		Color = el.Primary,
		Transparency = 0.25,
		Parent = core,
	})
	Mesh.clone("MagmaShell", {
		Name = "Crust",
		Size = Vector3.one * r * 2.15,
		CFrame = CFrame.new(pos),
		Material = Enum.Material.Basalt,
		Color = crustColor or el.Dark,
		Parent = core,
	})
	return core
end

function MoltenKit.placeGlob(core: BasePart, cf: CFrame, r: number)
	core.CFrame = cf
	core.Size = Vector3.one * r * 1.3
	local skin = core:FindFirstChild("Skin") :: BasePart?
	if skin then
		skin.CFrame = cf
		skin.Size = Vector3.one * r * 1.95
	end
	local crust = core:FindFirstChild("Crust") :: BasePart?
	if crust then
		crust.CFrame = cf
		crust.Size = Vector3.one * r * 2.15
	end
end

-- hide a glob (its emitters stop; the parts go at once) and clean it up
function MoltenKit.dropGlob(core: BasePart, after: number?)
	for _, d in ipairs(core:GetDescendants()) do
		if d:IsA("ParticleEmitter") then
			d.Enabled = false
			if d.LockedToPart then
				d:Clear()
			end
		elseif d:IsA("BasePart") then
			d.Transparency = 1
		elseif d:IsA("PointLight") then
			d.Enabled = false
		end
	end
	core.Transparency = 1
	Common.cleanup(core, after or 1.2)
end

-- ===== small pieces =====

function MoltenKit.bubble(p: Vector3, s: number, el, lod: number)
	Mesh.play("Blob", {
		cf = CFrame.new(p),
		scale = s * 0.3,
		grow = 1 / 0.3,
		growEase = "in",
		time = 0.28,
		hold = 0.9,
		color = el.Secondary,
		colorTo = el.Primary,
		alpha = { 0, 0.2 },
		cut = true,
	})
	task.delay(0.28, function()
		Kit.starFlash(p, el.Secondary, 1.3 * s, 2, { pop = false, streak = false })
		Kit.sparks(p, 6, { el = el, dir = Vector3.yAxis, spread = 50, speed = { 8, 16 }, gravity = 60, lod = lod })
	end)
end

-- molten chunks and black crust plates flung out of a point (n at full detail)
function MoltenKit.chunks(at: Vector3, dir: Vector3, n: number, power: number, el, budget)
	local count = if budget.lod >= 1 then n elseif budget.lod >= 0.5 then math.ceil(n * 0.6) else math.ceil(n * 0.25)
	for _ = 1, count do
		local out = (dir * 1.3 + MoltenKit.randomUnit() * 0.9).Unit
		local plate = math.random() < 0.45 and Mesh.has("CrustPlate")
		Mesh.play(if plate then "CrustPlate" else "EmberChunk", {
			cf = CFrame.new(at) * Mesh.randomTurn(),
			scale = if plate then 0.6 + math.random() * 0.5 else 0.4 + math.random() * 0.5,
			vel = out * power * (0.7 + math.random() * 0.6),
			gravity = 90,
			drag = 0.5,
			spin = MoltenKit.randomUnit() * 14,
			time = 0.9 + math.random() * 0.4,
			hold = 0.75,
			color = if plate then el.Dark else el.Secondary,
			colorTo = el.Primary:Lerp(el.Dark, 0.7),
			material = if plate then Enum.Material.Basalt else nil,
			alpha = { 0, 1 },
		})
	end
end

-- A molten splash where something lands: a hard star, a crown of lava thrown up (SplashCrown), fire rolling out,
-- +35 ms chunks and streak sparks, +60 ms a thin ring over the ground. size 1 = a bolt's splash.
function MoltenKit.splash(point: Vector3, normal: Vector3, size: number, el, budget)
	local center = point + normal * 0.6 * size
	local _, att = Common.anchor(CFrame.lookAt(center, center + normal), 3)
	Kit.starFlash(center, el.Secondary, 6 * size, 2)
	Mesh.energy("SplashCrown", {
		cf = Mesh.up(point, normal, math.random() * 6),
		scale = Vector3.new(1.4, 1.2, 1.4) * size,
		grow = Vector3.new(1.5, 1.25, 1.5),
		time = 0.4,
		hold = 0.25,
		alpha = { 0, 1 },
		dark = el.Dark,
	}, el)
	Kit.flipBurst(att, "FireBurstHD", math.ceil(5 * math.min(size, 1.6)), {
		Color = WHITE_FIRE,
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(70, 70),
		Speed = NumberRange.new(5 * size, 12 * size),
		Drag = 5,
		Acceleration = Vector3.new(0, 5, 0),
		Size = Common.nseq({ { 0, 2 * size }, { 0.4, 3.6 * size }, { 1, 4.6 * size } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.25 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.4, 0.6),
		LightEmission = 0.5,
	}, { budget = budget })
	task.delay(0.035, function()
		Kit.sparks(center, math.floor(20 * size), {
			el = el,
			dir = normal,
			spread = 70,
			speed = { 25 * size, 50 * size },
			life = { 0.25, 0.5 },
			gravity = 80,
			size = 0.24,
			budget = budget,
		})
		if att.Parent then
			Common.burst(
				att,
				Kit.budget.count(math.floor(14 * size), budget.lod),
				MoltenKit.drops(el, { SpreadAngle = Vector2.new(70, 70), Speed = NumberRange.new(12, 24) })
			)
		end
		MoltenKit.chunks(center, normal, math.floor(4 * size + 1), 18 + 6 * size, el, budget)
	end)
	task.delay(0.06, function()
		Mesh.play("RingThin", {
			cf = Mesh.up(point + normal * 0.15, normal),
			scale = Vector3.new(1, 4, 1) * size,
			grow = Vector3.new(4, 0.15, 4),
			time = 0.3,
			hold = 0.1,
			color = el.Secondary,
			alpha = { 0, 1 },
		})
	end)
end

-- ===== molten ground: a pool and a strip =====

-- the heat that hangs over molten ground: dark smoke, embers, licks of fire (Box emitters on an invisible pad)
local function heat(pad: BasePart, el, lod: number, area: number)
	local list = {}
	table.insert(
		list,
		Common.emitter(
			pad,
			FR.smoke(el.Dark, {
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = math.clamp(area * 0.12, 3, 9) * math.max(lod, 0.5),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(10, 10),
				Speed = NumberRange.new(2, 4),
				Acceleration = Vector3.new(0, 2, 0),
				Size = Common.nseq({ { 0, 1.6 }, { 1, 4.5 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.6 }, { 1, 1 } }), -- see-through: never hides anyone
				Lifetime = NumberRange.new(1.2, 1.8),
			})
		)
	)
	table.insert(
		list,
		Common.emitter(
			pad,
			FR.embers(el, {
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = math.clamp(area * 0.3, 6, 18) * lod,
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(25, 25),
				Speed = NumberRange.new(2, 6),
				Acceleration = Vector3.new(0, 2, 0),
				Lifetime = NumberRange.new(0.8, 1.5),
			})
		)
	)
	table.insert(
		list,
		Common.emitter(
			pad,
			FR.flame({
				Shape = Enum.ParticleEmitterShape.Box,
				Color = Common.seq(el.Secondary, el.Primary),
				Rate = math.clamp(area * 0.15, 4, 10) * math.max(lod, 0.5),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(5, 5),
				Speed = NumberRange.new(1, 2),
				Acceleration = Vector3.new(0, 3, 0),
				Size = Common.nseq({ { 0, 0.7 }, { 0.5, 1.3 }, { 1, 0.2 } }),
				Lifetime = NumberRange.new(0.5, 0.8),
				LightEmission = 0.4,
			})
		)
	)
	return list
end

-- A round pool of lava at `point` (on the ground) for `time` seconds: molten lava (a see-through Neon disc) under a
-- crust of black plates (LavaPool), glowing white-hot a moment then pulsing red-orange, bubbles popping, heat smoke,
-- embers and licks of fire, magma cracks round its rim; then it cools through dim red to black and sinks away.
-- opts: light (false = no floor light: the cast already has one), grow (s it takes to well up to full size),
-- plates (true: a natural crust of scattered, irregular CrustPlate rocks of every size and a few hotter patches in
-- the melt, instead of the LavaPool mesh, whose cells read as a regular honeycomb up close; review 2026-12-10).
function MoltenKit.pool(point: Vector3, normal: Vector3, radius: number, time: number, el, budget, opts: any?)
	local o = opts or {}
	local grow: number = o.grow or 0
	local cf = Mesh.up(point + normal * 0.05, normal, math.random() * 6)
	local natural = o.plates == true and Mesh.has("CrustPlate")
	local disc = Common.part({
		Shape = Enum.PartType.Cylinder,
		-- a natural pool is not a perfect circle: a little oval (the plates break its rim)
		Size = Vector3.new(0.12, radius * 1.9, radius * (if natural then 1.7 + math.random() * 0.15 else 1.9)),
		CFrame = cf * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color = el.Secondary,
		Transparency = if natural then 0.3 else 0.35,
	})
	local crust = if natural
		then nil
		else Mesh.clone("LavaPool", {
			Size = Vector3.new(radius * 2, 0.6, radius * 2),
			CFrame = cf * CFrame.new(0, 0.25, 0),
			Material = Enum.Material.Basalt,
			Color = el.Dark,
		})
	local parts: { BasePart } = { disc }
	if crust then
		table.insert(parts, crust)
	end
	local plates: { BasePart } = {}
	local hot: { BasePart } = {}
	if natural then
		-- a few hotter patches in the melt (uneven glow through the gaps)
		for i = 1, 3 do
			local a = math.random() * math.pi * 2
			local d = math.random() * radius * 0.5
			local s = radius * (0.3 + math.random() * 0.3)
			local patch = Common.part({
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.12, s, s * (0.6 + math.random() * 0.5)),
				CFrame = cf
					* CFrame.new(math.cos(a) * d, 0.11 + i * 0.004, math.sin(a) * d)
					* CFrame.Angles(0, math.random() * 6, 0)
					* CFrame.Angles(0, 0, math.pi / 2),
				Color = el.Secondary,
				Transparency = 0.6,
			})
			table.insert(hot, patch)
			Common.cleanup(patch, time + grow + 2.5)
		end
		-- the crust: irregular plates of every size, bigger in the middle, smaller and breaking the rim, packed
		-- unevenly so the molten gaps between them wander (never a regular grid)
		local want = math.floor(math.clamp(radius * radius * 0.5, 8, 36) * math.max(budget.lod, 0.5))
		local placed: { { any } } = {}
		local tries = 0
		while tries < want * 12 and #placed < want do
			tries += 1
			local a = math.random() * math.pi * 2
			local d = math.sqrt(math.random()) * radius
			local at = Vector3.new(math.cos(a) * d * 0.95, 0, math.sin(a) * d * 0.88)
			local s = (2 + math.random() * 2) * (1 - 0.4 * d / radius) * math.clamp(radius / 8, 0.5, 1.3)
			local free = true
			for _, q in ipairs(placed) do
				if (q[1] - at).Magnitude < (q[2] + s) * 0.42 then
					free = false
					break
				end
			end
			if free then
				table.insert(placed, { at, s })
				local final = cf
					* CFrame.new(at.X, 0.04 + math.random() * 0.05, at.Z)
					* CFrame.Angles((math.random() - 0.5) * 0.1, math.random() * 6.28, (math.random() - 0.5) * 0.1)
				local plate = Mesh.clone("CrustPlate", {
					Size = Vector3.new(1.43 * s, 0.25 * s, 1.27 * s * (0.55 + math.random() * 0.75)),
					CFrame = if grow > 0 then final * CFrame.new(0, -0.3 * s, 0) else final,
					Material = Enum.Material.Basalt,
					Color = el.Dark:Lerp(Color3.new(0, 0, 0), math.random() * 0.5),
				})
				if plate then
					table.insert(plates, plate)
					Common.cleanup(plate, time + grow + 2.5)
					if grow > 0 then -- it wells up from the middle out: plates rise out of the melt
						Common.tween(plate, grow * (0.4 + 0.6 * d / radius), { CFrame = final })
					end
				end
			end
		end
	end
	if grow > 0 then -- it wells up out of the cracks: grows from a third of its size
		for _, p in ipairs(parts) do
			local full = p.Size
			p.Size = if p == disc
				then Vector3.new(full.X, full.Y * 0.3, full.Z * 0.3)
				else Vector3.new(full.X * 0.3, full.Y, full.Z * 0.3)
			Common.tween(p, grow, { Size = full }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		end
	end
	for _, p in ipairs(parts) do
		Common.cleanup(p, time + grow + 2.5)
	end
	local glow = Kit.crystalGlow(disc, { el = el, hot = 5, flash = 0.06, toColor = 0.3 })
	local light = if o.light ~= false
		then Kit.floorLight(point, el.Light, math.min(radius * 1.8, 16), 2, time + grow + 0.8, { budget = budget })
		else nil
	local pad = Common.part({
		Size = Vector3.new(radius * 1.4, 0.2, radius * 1.4),
		CFrame = cf * CFrame.new(0, 0.5, 0),
		Transparency = 1,
	})
	Common.cleanup(pad, time + grow + 3)
	local emitters = heat(pad, el, budget.lod, radius * radius)
	for _, x in ipairs({ -1, 1 }) do -- magma cracks at the rim, cooling with it
		Kit.groundMark("magma", (cf * CFrame.new(x * radius * 0.9, 1, 0)).Position, nil, radius * 0.8, {
			el = el,
			budget = budget,
			coolTime = time + 1,
		})
	end
	local tEnd = os.clock() + grow + time
	local t0 = os.clock()
	task.delay(0.4, function()
		glow:stop()
		Kit.every(function()
			if os.clock() > tEnd or not disc.Parent then
				return false
			end
			local s = 0.5 + 0.5 * math.sin((os.clock() - t0) * 3)
			disc.Color = el.Primary:Lerp(el.Secondary, s * 0.6)
			return true
		end)
	end)
	task.spawn(function()
		task.wait(grow)
		while os.clock() < tEnd - 0.4 do
			local a = math.random() * math.pi * 2
			local d = math.sqrt(math.random()) * radius * 0.8
			MoltenKit.bubble(
				(cf * CFrame.new(math.cos(a) * d, 0.35, math.sin(a) * d)).Position,
				0.5 + math.random() * 0.6,
				el,
				budget.lod
			)
			task.wait(math.max(0.12, 0.5 - radius * 0.04) + math.random() * 0.2)
		end
	end)
	task.delay(grow + time, function()
		for _, e in ipairs(emitters) do
			e.Enabled = false
		end
		Common.tween(disc, 1.2, { Color = el.Dark })
		for _, patch in ipairs(hot) do
			Common.tween(patch, 1.2, { Color = el.Dark, Transparency = 1 })
		end
		task.delay(1.3, function()
			Kit.fade(disc, 0.6, { thin = "X" })
			if crust then
				Common.tween(crust, 0.8, { CFrame = crust.CFrame * CFrame.new(0, -0.6, 0), Transparency = 1 })
			end
			for _, plate in ipairs(plates) do
				if plate.Parent then
					Common.tween(plate, 0.8, { CFrame = plate.CFrame * CFrame.new(0, -0.6, 0), Transparency = 1 })
				end
			end
		end)
		if light then
			Kit.fade(light, 1)
		end
	end)
end

-- A strip of lava along the ground from a to b (both on the ground), `width` wide, for `time` seconds after it has
-- spread from a to b over `grow` seconds: tiles of molten lava (see-through Neon) under scattered black crust plates,
-- scorched edges, bubbles, heat smoke and embers along it; then each tile cools through dim red to black and sinks.
function MoltenKit.strip(a: Vector3, b: Vector3, width: number, time: number, grow: number, el, budget)
	local along = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local len = along.Magnitude
	if len < 1 then
		MoltenKit.pool(a, Vector3.yAxis, width * 0.6, time, el, budget)
		return
	end
	local fwd = along / len
	local n = math.clamp(math.ceil(len / 3.5), 1, 18)
	local tileLen = len / n
	for i = 1, n do
		local k = (i - 0.5) / n
		task.delay(grow * k, function()
			local g, gn = FR.ground(a:Lerp(b, k), 6)
			local right = fwd:Cross(gn)
			right = if right.Magnitude > 1e-3 then right.Unit else Vector3.xAxis
			local cf = CFrame.fromMatrix(g + gn * 0.07, right, gn) * CFrame.Angles(0, (math.random() - 0.5) * 0.15, 0)
			local w = width * (0.8 + math.random() * 0.25)
			local tile = Common.part({
				Size = Vector3.new(w, 0.12, tileLen * 1.25),
				CFrame = cf,
				Color = el.Core,
				Transparency = 0.35,
			})
			Common.tween(tile, 0.35, { Color = el.Secondary })
			Common.cleanup(tile, time + 2.5)
			-- a crust of black basalt over each tile (the lava glows only through its cracks, like Lava's pool)
			local crust = Mesh.clone("LavaPool", {
				Size = Vector3.new(w * 1.05, 0.45, tileLen * 1.35),
				CFrame = cf * CFrame.new(0, 0.18, 0) * CFrame.Angles(0, math.random(0, 1) * math.pi, 0),
				Material = Enum.Material.Basalt,
				Color = MoltenKit.RED_HOT,
			})
			if crust then
				Common.tween(crust, 0.9, { Color = el.Dark })
				Common.cleanup(crust, time + 2.5)
				task.delay(time + 0.8, function()
					Common.tween(crust, 0.8, { CFrame = crust.CFrame * CFrame.new(0, -0.5, 0), Transparency = 1 })
				end)
			end
			Ground.scorch(g, gn, w * 1.15, time + 2, 0.2)
			if math.random() < 0.6 then
				MoltenKit.bubble(g + gn * 0.3, 0.45 + math.random() * 0.3, el, budget.lod)
			end
			-- the end: this tile cools through dim red to near-black and thins away
			task.delay(time, function()
				Common.tween(tile, 1.1, { Color = el.Dark, Transparency = 0.2 })
				task.delay(1.2, function()
					Kit.fade(tile, 0.5, { thin = "Y" })
				end)
			end)
		end)
	end
	-- heat over the whole strip, switched on as it spreads
	local mid = a:Lerp(b, 0.5)
	local pad = Common.part({
		Size = Vector3.new(width * 0.8, 0.2, len),
		CFrame = CFrame.lookAt(mid + Vector3.new(0, 0.6, 0), mid + Vector3.new(0, 0.6, 0) + fwd),
		Transparency = 1,
	})
	Common.cleanup(pad, grow + time + 3)
	local emitters = heat(pad, el, budget.lod, width * len * 0.6)
	local light =
		Kit.floorLight(mid, el.Light, math.min(len * 0.7 + 4, 16), 1.8, grow + time + 0.6, { budget = budget })
	local tEnd = os.clock() + grow + time
	task.spawn(function()
		task.wait(grow + 0.3)
		while os.clock() < tEnd - 0.4 do
			local p = a:Lerp(b, math.random()) + fwd:Cross(Vector3.yAxis) * (math.random() - 0.5) * width * 0.6
			MoltenKit.bubble(p + Vector3.new(0, 0.3, 0), 0.4 + math.random() * 0.4, el, budget.lod)
			task.wait(math.max(0.15, 0.6 - len * 0.015) + math.random() * 0.2)
		end
	end)
	task.delay(grow + time, function()
		for _, e in ipairs(emitters) do
			e.Enabled = false
		end
		if light then
			Kit.fade(light, 1)
		end
	end)
end

-- ===== a struck body =====

-- molten drops splashed on the body, a puff of dark smoke, a molten flash (once a second at most per body)
function MoltenKit.hit(point: Vector3, el, data, size: number?)
	local s = size or 1
	local lod = Kit.budget.lod(point, Kit.isMine(nil, data and data.victim))
	local _, att = Common.anchor(CFrame.new(point), 1.5)
	Kit.starFlash(point, el.Secondary, 3 * s, 2, { pop = false })
	Common.burst(
		att,
		Kit.budget.count(math.floor(12 * s), lod),
		MoltenKit.drops(el, { SpreadAngle = Vector2.new(180, 180), Speed = NumberRange.new(8, 16) })
	)
	Common.burst(
		att,
		Kit.budget.count(3, lod),
		FR.smoke(el.Dark, {
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 4, 0),
			Size = Common.nseq({ { 0, 1 }, { 1, 2.6 } }),
			Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 0.8),
		})
	)
	if data and data.victim then
		FR.overlay(data.victim, el.Primary, 0.45)
	end
end

return MoltenKit
