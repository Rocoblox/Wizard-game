-- Arcane Rain look (Rain alone, Arcane; a Late-stage spell, so it gets the most detail). Owner 2026-12-09:
-- realistic, cool and detailed.
-- Warning: an arcane sigil draws itself on the ground (an outer ring traced clockwise, runes popping in round
-- it, two inner rings turning opposite ways), faint first and brightening, motes of light rising off it.
-- High above, a dark storm swirl opens: rolling near-black cloud with a cold blue-violet edge, arcane light
-- flickering inside it and lightning crawling through it.
-- Drops: crystal lances of arcane energy (Blender "ArcaneLance", or a bright streak without the kit) fall from
-- the swirl, each tied to it by a fading light trail. Landing: a white-blue flash, the lance stands spiked in
-- the ground for a beat then shatters into glowing shards, glowing cracks, a shock ring, sparks, and a puff of
-- dust in the ground's own colour. Afterwards the swirl collapses inward with a last flicker and the sigil
-- fades, runes first. The landing spots come from the server (Forms/Rain.luau), so every screen agrees.

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Mesh = require(script.Parent.Mesh)

local Rain = {}

local HIGH = 34 -- studs above the spot where the swirl hangs
local SEGMENTS = 32 -- pieces of the outer sigil ring
local RUNES = 10
local LANCE_LEN = 4.5 -- studs

-- ===== helpers =====

local lanceScale: number? = nil
local function getLanceScale(): number?
	if lanceScale ~= nil then
		return lanceScale
	end
	local probe = Mesh.clone("ArcaneLance", {})
	if not probe then
		return nil
	end
	local s = probe.Size
	lanceScale = LANCE_LEN / math.max(s.X, s.Y, s.Z, 0.01)
	probe:Destroy()
	return lanceScale
end

-- A flat glowing plate lying on the ground, centred on `pos`, turned by `angle`.
local function flat(pos: Vector3, angle: number): CFrame
	return CFrame.new(pos) * CFrame.Angles(0, angle, 0)
end

local function ringDecal(size: number, cf: CFrame, tex: string, color: Color3): (BasePart, Decal)
	local p = Common.part({ Size = Vector3.new(size, 0.05, size), CFrame = cf, Transparency = 1 })
	local d = Instance.new("Decal")
	d.Face = Enum.NormalId.Top
	d.Texture = tex
	d.Color3 = color
	d.Transparency = 1
	d.Parent = p
	return p, d
end

-- One rune: two or three short bars in a random glyph, lying flat, with its long side along the ring.
local function rune(center: CFrame, el): { BasePart }
	local bars = {}
	local n = math.random(2, 3)
	for i = 1, n do
		local len = 0.5 + math.random() * 0.6
		local bar = Common.part({
			Size = Vector3.new(0.09, 0.04, len),
			CFrame = center
				* CFrame.new((i - (n + 1) / 2) * 0.28, 0, (math.random() - 0.5) * 0.3)
				* CFrame.Angles(0, (math.random() - 0.5) * 1.4, 0),
			Color = el.Core,
			Material = Enum.Material.Neon,
			Transparency = 1,
		})
		table.insert(bars, bar)
	end
	return bars
end

-- ===== one drop =====

local function landing(at: Vector3, el, lance: BasePart?, lanceCf: CFrame?)
	Common.sound("RainDrop", at, el)
	local up = Vector3.yAxis
	local spin = math.random() * math.pi * 2
	local size = 0.85 + math.random() * 0.3
	-- 1. a sharp white-blue flash
	local holder, att = Common.anchor(CFrame.lookAt(at + up * 0.25, at + up * 2), 1.4)
	Common.flash(at + up * 0.6, el.Core, 1, 4 * size, 0.08, 0.15)
	Common.starFlash(att, el.Core, 6 * size, 0.1)
	Common.light(holder, el.Light, 14, 4, 0.35)
	-- 2. the lance stands in the ground for a beat, then shatters
	if lance and lanceCf then
		lance.CFrame = lanceCf
		task.delay(0.25, function()
			if lance.Parent then
				lance:Destroy()
			end
			local _, satt = Common.anchor(lanceCf, 1)
			Common.shards(satt, 10, el.Secondary, {
				Size = Common.nseq({ { 0, 0.6 }, { 1, 0.1 } }),
				Speed = NumberRange.new(6, 14),
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, -30, 0),
				Lifetime = NumberRange.new(0.35, 0.6),
			})
			Common.specks(satt, 8, el.Core, el.Dark, { Speed = NumberRange.new(4, 10) })
		end)
	end
	-- 3. glowing cracks and a shock ring along the ground
	local ground = Ground.find(at + up, up, 4)
	local gPos = if ground then ground.position else at
	local gNormal = if ground then ground.normal else up
	Ground.crack(gPos, gNormal, 4.5 * size, {
		life = 1.6,
		glow = el.Primary,
		glowCore = el.Core,
		glowTime = 0.8,
		variant = if math.random() < 0.5 then "A" else "B",
	})
	local _, gatt = Common.anchor(CFrame.lookAt(gPos + gNormal * 0.15, gPos + gNormal) * CFrame.Angles(0, 0, spin), 1)
	Common.sharpRing(gatt, el.Secondary, el.Dark, 0.8, 9 * size, 0.3)
	-- 4. sparks and specks thrown up
	Common.sparks(att, 14, {
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		EmissionDirection = Enum.NormalId.Front,
		Speed = NumberRange.new(18, 36),
		SpreadAngle = Vector2.new(75, 75),
		Acceleration = Vector3.new(0, -50, 0),
		Lifetime = NumberRange.new(0.25, 0.5),
	})
	Common.specks(att, 6, el.Core, el.Dark, { Speed = NumberRange.new(6, 14) })
	-- 5. a puff of dust in the ground's own colour
	local dust = if ground and ground.color
		then ground.color:Lerp(Color3.fromRGB(150, 146, 140), 0.45)
		else Color3.fromRGB(120, 116, 112)
	Common.flipSmoke(gatt, 3, dust, {
		Size = Common.nseq({ { 0, 1.5 }, { 1, 4.5 } }),
		Speed = NumberRange.new(3, 7),
		SpreadAngle = Vector2.new(70, 70),
		LightInfluence = 0.8,
		Lifetime = NumberRange.new(0.7, 1),
		Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
	})
end

local function drop(sky: Vector3, at: Vector3, fall: number, el, r: number)
	local start = sky + Vector3.new((math.random() - 0.5) * r, -1.5, (math.random() - 0.5) * r)
	local dir = (at - start).Unit
	local roll = math.random() * math.pi * 2
	local function frameAt(pos: Vector3): CFrame
		-- Mesh.along puts +Y along the given direction: the lance's point (its -Y end) leads the fall
		return Mesh.along(pos, -dir, roll)
	end
	-- the lance: a mover part the mesh follows (or a bright streak if the kit has no lance)
	local mover = Common.part({
		Size = Vector3.new(0.35, LANCE_LEN, 0.35),
		CFrame = frameAt(start),
		Color = el.Core,
		Material = Enum.Material.Neon,
	})
	local scale = getLanceScale()
	if scale then
		mover.Transparency = 1
		Mesh.energy("ArcaneLance", {
			follow = function(): CFrame?
				return if mover.Parent then mover.CFrame else nil
			end,
			scale = scale,
			time = fall + 1,
			hold = 1,
			alpha = { 0, 0 },
			dark = false,
		}, el)
	end
	-- the trail of light back up to the swirl, and thin speed streaks shed along the way
	local topAtt = Instance.new("Attachment")
	local anchorPart = Common.part({ Size = Vector3.one * 0.2, CFrame = CFrame.new(start), Transparency = 1 })
	topAtt.Parent = anchorPart
	local tailAtt = Instance.new("Attachment")
	tailAtt.Position = Vector3.new(0, LANCE_LEN * 0.5, 0)
	tailAtt.Parent = mover
	local beams = {}
	for _, w in ipairs({ { 0.25, el.Core, 0.1 }, { 1.1, el.Primary, 0.6 } }) do
		local b = Instance.new("Beam")
		b.Attachment0 = topAtt
		b.Attachment1 = tailAtt
		b.Width0 = w[1] * 0.2
		b.Width1 = w[1]
		b.FaceCamera = true
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Segments = 1
		b.Color = Common.seq(w[2])
		b.Transparency = Common.nseq({ { 0, 1 }, { 0.6, w[3] + 0.2 }, { 1, w[3] } })
		b.Parent = anchorPart
		table.insert(beams, b)
	end
	local streaks = Common.emitter(tailAtt, {
		Texture = Common.Tex.Spark4,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Size = Common.nseq({ { 0, 0.25 }, { 1, 0 } }),
		Speed = NumberRange.new(2, 6),
		SpreadAngle = Vector2.new(20, 20),
		EmissionDirection = Enum.NormalId.Top,
		Lifetime = NumberRange.new(0.12, 0.2),
		Rate = 60,
	})
	Common.light(mover, el.Light, 10, 2)
	-- fall exactly in `fall` seconds, speeding up; the point stops just inside the ground
	local endPos = at + dir * 0.6 - dir * LANCE_LEN * 0.5 -- the point (the -Y end, leading) 0.6 studs into the ground
	Common.tween(mover, fall, { CFrame = frameAt(endPos) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(fall, function()
		streaks.Enabled = false
		for _, b in ipairs(beams) do
			Common.tween(b, 0.15, { Width0 = 0, Width1 = 0 })
		end
		Common.cleanup(anchorPart, 0.2)
		if not scale then
			mover.Transparency = 0.2
		end
		landing(at, el, mover, frameAt(endPos))
	end)
	Common.cleanup(mover, fall + 0.6)
end

-- ===== the cast =====

-- Spells with their own rain look (Phase C): module.cast(data) draws the whole RainCast instead of the one below.
local Own: { [string]: string } = {
	ArcaneRain = "ArcaneRain",
	Nightfall = "Nightfall", -- Shadow (Phase E)
	-- Phase E: the Element + Rain column (shared plumbing in Fx/SkyRain.luau)
	MeteorShower = "MeteorShower",
	Hailstorm = "Hailstorm",
	LightningStrikes = "LightningStrikes",
	Downdraft = "Downdraft",
	Rockfall = "Rockfall",
	Downpour = "Downpour",
	Starfall = "Starfall", -- Light (Phase E)
	StormRain = "StormRain", -- Epic pilot (Storm + Rain): the storm deck; its strikes come by SpellStep
	SteamRain = "SteamRain", -- Epic wave 1, Steam: a boiling cloud raining scalding gobs, then a steam bank
	PlasmaRain = "PlasmaRain", -- Epic wave 1 (Plasma + Rain): the knot of plasma, the drops and the burning field
	FirestormRain = "FirestormRain", -- Epic wave 1, Firestorm: fire whirls dropping from a burning sky, then it lingers
	DarkFlameRain = "DarkFlameRain", -- Epic wave 2, Dark Flame: a crown of black fire dropping hunting comets (SpellStep)
	SolarFlareRain = "SolarFlareRain", -- Epic wave 2, Solar Flare: a small sun spitting hunting lances (SpellStep)
	CrystalShockRain = "CrystalShockRain", -- Epic wave 2, Crystal Shock: a crown of crystals striking shards down (they stay: SpellStep)
	GeyserRain = "GeyserRain", -- Epic wave 2, Geyser: the circle boils, geysers burst up (by SpellStep)
	GlacierRain = "GlacierRain", -- Epic wave 3, Glacier: giant icicles out of a freezing haze (by SpellStep)
	FreezeRain = "FreezeRain", -- Epic wave 3, Freeze: a thin freezing cloud spearing icicles down (by SpellStep)
	FrostbiteRain = "FrostbiteRain", -- Epic wave 3, Frostbite: a ring of cold dark mist dropping black ice (its bites by SpellStep)
	BlackThunderRain = "BlackThunderRain", -- Epic batch 12, Black Thunder: Lightning Strikes + the Rare's black strike
	LaserRain = "LaserRain", -- Epic batch 13
	SandstormRain = "SandstormRain", -- Epic batch 13
	HurricaneRain = "HurricaneRain", -- Epic batch 13
	SmokeRain = "SmokeRain", -- Epic batch 13
	AuroraRain = "AuroraRain", -- Epic batch 13
	MudRain = "MudRain", -- Epic batch 14
	SinkholeRain = "SinkholeRain", -- Epic batch 14
	CrystalRain = "CrystalRain", -- Epic batch 14
	InkRain = "InkRain", -- Epic batch 14
	HealingSpringRain = "HealingSpringRain", -- Epic batch 14
	EclipseRain = "EclipseRain", -- Epic batch 14
	LavaRain = "LavaRain", -- Epic batch 15
	BlizzardRain = "BlizzardRain", -- Epic batch 15
	ChainShockRain = "ChainShockRain", -- Epic batch 15
}

function Rain.cast(data)
	local ownName = Own[data.spell]
	local ownMod = ownName and script.Parent:FindFirstChild(ownName)
	if ownMod then
		(require(ownMod) :: any).cast(data)
		return
	end
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local r = spell.Radius
	local warning: number = data.warning
	local rainTime = #data.drops * data.gap + data.fall
	local total = warning + rainTime + 0.8
	Common.sound("RainWarn", point)

	-- 1. the sigil on the ground
	local ground = Ground.find(point + Vector3.yAxis, Vector3.yAxis, 6)
	local base = (if ground then ground.position else point) + Vector3.new(0, 0.07, 0)
	local sigilParts: { BasePart } = {}
	local runeParts: { BasePart } = {}
	-- outer ring traced clockwise
	local segLen = (2 * math.pi * r) / SEGMENTS
	local start0 = math.random() * math.pi * 2
	for i = 1, SEGMENTS do
		local a = start0 - (i - 0.5) / SEGMENTS * math.pi * 2
		local pos = base + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local seg = Common.part({
			Size = Vector3.new(0.14, 0.04, segLen * 1.05),
			CFrame = CFrame.lookAt(pos, pos + Vector3.new(-math.sin(a), 0, math.cos(a))),
			Color = el.Secondary,
			Material = Enum.Material.Neon,
			Transparency = 1,
		})
		table.insert(sigilParts, seg)
		task.delay(i / SEGMENTS * warning * 0.45, function()
			Common.tween(seg, 0.08, { Transparency = 0.15 })
		end)
	end
	-- runes popping in round the inside of the ring, one after another
	for i = 1, RUNES do
		local a = start0 - (i - 0.5) / RUNES * math.pi * 2
		local pos = base + Vector3.new(math.cos(a) * r * 0.82, 0.01, math.sin(a) * r * 0.82)
		local cf = CFrame.lookAt(pos, pos + Vector3.new(-math.sin(a), 0, math.cos(a)))
		local bars = rune(cf, el)
		for _, b in ipairs(bars) do
			table.insert(runeParts, b)
			task.delay(warning * 0.25 + i / RUNES * warning * 0.4, function()
				b.Transparency = 0
				Common.tween(b, 0.2, { Transparency = 0.3 })
			end)
		end
	end
	-- two inner rings turning opposite ways, a faint glow over the whole area
	local inner1, d1 = ringDecal(r * 1.55, flat(base + Vector3.new(0, 0.02, 0), 0), Common.Tex.RingSharp, el.Core)
	local inner2, d2 = ringDecal(r * 1.1, flat(base + Vector3.new(0, 0.03, 0), 0), Common.Tex.Ring, el.Secondary)
	local glowPlate, dg = ringDecal(r * 2.2, flat(base + Vector3.new(0, 0.01, 0), 0), Common.Tex.Glow, el.Primary)
	Common.tween(d1, warning, { Transparency = 0.2 })
	Common.tween(d2, warning, { Transparency = 0.35 })
	Common.tween(dg, warning, { Transparency = 0.55 })
	-- motes of light rising off the sigil
	local glowHolder = Common.anchor(CFrame.new(base), total)
	glowHolder.Size = Vector3.new(r * 2, 0.1, r * 2)
	local motes = Common.emitter(glowHolder, { -- on the part, so they rise from the whole area
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.18 }, { 1, 0 } }),
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(10, 10),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, 3, 0),
		Lifetime = NumberRange.new(0.8, 1.4),
		Rate = 30,
	})
	motes.Shape = Enum.ParticleEmitterShape.Box
	Common.light(glowHolder, el.Light, r * 2, 1.2)

	-- 2. the storm swirl overhead
	local sky = point + Vector3.new(0, HIGH, 0)
	local skyHolder, satt = Common.anchor(CFrame.lookAt(sky, sky - Vector3.yAxis), total + 1.5)
	-- the storm is a wide, flat sheet of cloud (spread over a flat box that opens out during the warning),
	-- not a puff from one point
	local deck = Common.part({
		Size = Vector3.new(r * 1.2, 1.5, r * 1.2),
		CFrame = CFrame.new(sky),
		Transparency = 1,
	})
	Common.tween(deck, warning, { Size = Vector3.new(r * 3.4, 3, r * 3.4) }, Enum.EasingStyle.Quad)
	Common.cleanup(deck, total + 1.5)
	local cloud = Common.emitter(deck, {
		Shape = Enum.ParticleEmitterShape.Box,
		Texture = Common.Tex.SmokeSim,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = Common.seq(Color3.fromRGB(46, 48, 66), Color3.fromRGB(28, 30, 44)), -- storm-cloud grey-blue, lit a little
		LightEmission = 0,
		LightInfluence = 0.55,
		Size = Common.nseq({ { 0, r * 1 }, { 1, r * 1.8 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.15 }, { 0.8, 0.3 }, { 1, 1 } }),
		Speed = NumberRange.new(0.5, 1.5),
		SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(25, 50), -- the whole sheet turns one way
		Lifetime = NumberRange.new(1.6, 2),
		Rate = 22,
	})
	local vortex = Common.emitter(satt, {
		Texture = Common.Tex.Vortex,
		Color = Common.seq(el.Secondary, el.Primary),
		LightEmission = 0.8,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(0, 0),
		Speed = NumberRange.new(0.01),
		Size = Common.nseq({ { 0, r * 0.8 }, { 1, r * 2.6 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.5 }, { 1, 1 } }),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(140, 200),
		Lifetime = NumberRange.new(0.9),
		Rate = 4,
	})
	local skyLight = Instance.new("PointLight")
	skyLight.Color = el.Light
	skyLight.Range = r * 3.5
	skyLight.Brightness = 0
	skyLight.Shadows = false
	skyLight.Parent = skyHolder

	-- the sigil rings turn, the swirl's inner light flickers and lightning crawls in it
	local t0 = os.clock()
	local nextArc = 0
	local collapsing = false
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - t0
		if not inner1.Parent then
			conn:Disconnect()
			return
		end
		inner1.CFrame = flat(base + Vector3.new(0, 0.02, 0), t * 0.6)
		inner2.CFrame = flat(base + Vector3.new(0, 0.03, 0), -t * 1.1)
		local grow = math.clamp(t / warning, 0, 1)
		if not collapsing then
			skyLight.Brightness = (0.5 + math.random() * 2.5) * grow
		end
		nextArc -= dt
		if nextArc <= 0 and not collapsing then
			nextArc = 0.06 + math.random() * 0.08
			local a = math.random() * math.pi * 2
			local b = a + (math.random() - 0.5) * 2
			local ra, rb = r * (0.2 + math.random() * 0.6) * (0.4 + grow * 0.6), r * (0.2 + math.random() * 0.7)
			Common.arc(
				sky + Vector3.new(math.cos(a) * ra, (math.random() - 0.5) * 1.5, math.sin(a) * ra),
				sky + Vector3.new(math.cos(b) * rb, (math.random() - 0.5) * 1.5, math.sin(b) * rb),
				el.Secondary,
				0.12,
				0.08,
				nil,
				5
			)
		end
	end)

	-- 3. the drops
	task.delay(warning, function()
		Common.tween(d1, 0.1, { Transparency = 0 })
		for i, at in ipairs(data.drops) do
			task.delay((i - 1) * data.gap, drop, sky, at, data.fall, el, r)
		end
	end)

	-- 4. the end: the swirl collapses inward with a last flicker, the sigil fades runes first
	task.delay(warning + rainTime + 0.1, function()
		collapsing = true
		cloud.Enabled = false
		vortex.Enabled = false
		motes.Enabled = false
		skyLight.Brightness = 5
		Common.tween(skyLight, 0.4, { Brightness = 0 })
		Common.burst(satt, 1, {
			Texture = Common.Tex.Implode,
			Color = Common.seq(el.Secondary),
			LightEmission = 1,
			Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(0, 0),
			Speed = NumberRange.new(0.01),
			Size = Common.nseq({ { 0, r * 2 }, { 1, 0 } }),
			Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.35),
		})
		for _, b in ipairs(runeParts) do
			Common.tween(b, 0.2, { Transparency = 1 })
		end
		task.delay(0.2, function()
			for _, s in ipairs(sigilParts) do
				Common.tween(s, 0.4, { Transparency = 1 })
			end
			Common.tween(d1, 0.4, { Transparency = 1 })
			Common.tween(d2, 0.4, { Transparency = 1 })
			Common.tween(dg, 0.4, { Transparency = 1 })
		end)
	end)
	for _, p in ipairs(sigilParts) do
		Common.cleanup(p, total)
	end
	for _, p in ipairs(runeParts) do
		Common.cleanup(p, total)
	end
	Common.cleanup(inner1, total)
	Common.cleanup(inner2, total)
	Common.cleanup(glowPlate, total)
end

return Rain
