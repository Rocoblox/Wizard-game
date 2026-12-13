-- Force Slam look: blue energy crackles around the caster while they hop, then the ground
-- breaks: a hot flash, shockwave rings racing outwards, glowing cracks splitting the ground,
-- lightning crawling along it, chunks of the real ground flying, heavy dust, and a strong
-- (short) camera shake nearby. Cool, not cartoonish (W-027).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Mesh = require(script.Parent.Mesh)

local Slam = {}

-- Every combo slam has its own look (W-038), in its own module; this file draws the Arcane Force Slam.
local Own = {
	FlameRing = require(script.Parent.FlameRing),
	ForceSlam = require(script.Parent.ForceSlam), -- Arcane (Phase C)
	FrostNova = require(script.Parent.FrostNova),
	CycloneSlam = require(script.Parent.CycloneSlam),
	Earthquake = require(script.Parent.Earthquake),
	WaveSlam = require(script.Parent.WaveSlam),
	ThunderSlam = require(script.Parent.ThunderSlam),
	ShadowBurst = require(script.Parent.ShadowBurst), -- Shadow (Phase E)
	RadiantSlam = require(script.Parent.RadiantSlam), -- Light (Phase E)
	Firestorm = require(script.Parent.Firestorm), -- Rare Reaction Fire + Wind (Phase E wave 2)
	GlacierSlam = require(script.Parent.GlacierSlam), -- Epic pilot: Glacier + Slam
	CrystalSlam = require(script.Parent.CrystalSlam), -- Epic pilot: Crystal + Slam (a wave of quartz)
	SteamSlam = require(script.Parent.SteamSlam), -- Epic wave 1, Steam: a rolling wall of steam racing out
	LavaSlam = require(script.Parent.LavaSlam), -- Epic wave 1, Lava: the ground splits and lava bursts up in a ring
	PlasmaSlam = require(script.Parent.PlasmaSlam), -- Epic wave 1 (Plasma + Slam): its second pop by SpellStep
	FirestormSlam = require(script.Parent.FirestormSlam), -- Epic wave 1, Firestorm: a column of fire wind erupting
	DarkFlameSlam = require(script.Parent.DarkFlameSlam), -- Epic wave 2, Dark Flame: a ring of black fire crawling out
	SolarFlareSlam = require(script.Parent.SolarFlareSlam), -- Epic wave 2, Solar Flare: a flare front racing out
	CrystalShockSlam = require(script.Parent.CrystalShockSlam), -- Epic wave 2, Crystal Shock: the floor discharges; its ring of crystals by SpellStep
	GeyserSlam = require(script.Parent.GeyserSlam), -- Epic wave 2, Geyser: rings of geysers racing out
	BlizzardSlam = require(script.Parent.BlizzardSlam), -- Epic wave 3, Blizzard: a whirl of snow bursting out; a snow devil on each body
	FreezeSlam = require(script.Parent.FreezeSlam), -- Epic wave 3, Freeze: a sheet of water racing out, freezing behind its edge
	FrostbiteSlam = require(script.Parent.FrostbiteSlam), -- Epic wave 3, Frostbite: a low wave of cold dark mist rolling out; the cold stays round the caster by SpellStep
	BlackThunderSlam = require(script.Parent.BlackThunderSlam), -- Epic batch 12, Black Thunder: Thunder Slam + black strikes round the ring
	LaserSlam = require(script.Parent.LaserSlam), -- Epic batch 13
	SandstormSlam = require(script.Parent.SandstormSlam), -- Epic batch 13
	HurricaneSlam = require(script.Parent.HurricaneSlam), -- Epic batch 13
	SmokeSlam = require(script.Parent.SmokeSlam), -- Epic batch 13
	AuroraSlam = require(script.Parent.AuroraSlam), -- Epic batch 13
	MudSlam = require(script.Parent.MudSlam), -- Epic batch 14
	SinkholeSlam = require(script.Parent.SinkholeSlam), -- Epic batch 14
	InkSlam = require(script.Parent.InkSlam), -- Epic batch 14
	HealingSpringSlam = require(script.Parent.HealingSpringSlam), -- Epic batch 14
	EclipseSlam = require(script.Parent.EclipseSlam), -- Epic batch 14
}

function Slam.charge(data)
	local own = Own[data.spell]
	if own then
		own.charge(data)
		return
	end
	local char = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local el = Common.element(data.spell)
	local att = Instance.new("Attachment")
	att.Parent = root
	Common.cleanup(att, data.windUp + 0.6)
	-- energy pulled in around the body
	local e = Common.emitter(att, {
		Texture = Common.Tex.Implode,
		Rate = 22,
		Color = Common.seq(el.Primary, el.Secondary),
		Size = Common.nseq({ { 0, 6 }, { 1, 0.5 } }),
		Transparency = Common.nseq({ { 0, 0.8 }, { 1, 0.4 } }),
		Lifetime = NumberRange.new(0.25, 0.3),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-260, 260),
		LockedToPart = true,
	})
	local sparks = Common.emitter(att, { -- streaks rushing inwards
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.6 }, { 1, 2 } }),
		Rate = 70,
		Color = Common.seq(el.Core, el.Secondary),
		Size = Common.nseq({ { 0, 0.3 }, { 1, 0 } }),
		Speed = NumberRange.new(-16, -10), -- negative: they fly inwards
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.25),
		LockedToPart = true,
	})
	sparks.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local light = Common.light(root, el.Light, 10, 0)
	Common.tween(light, data.windUp, { Brightness = 2, Range = 12 })
	Common.cleanup(light, data.windUp + 0.1)
	Common.sound("SlamCharge", root, el)
	-- electricity crackling over the body while charging
	task.spawn(function()
		local t = 0
		while t < data.windUp and root.Parent do
			local p = root.Position
			local a = p + Vector3.new(math.random() * 4 - 2, math.random() * 4 - 2, math.random() * 4 - 2)
			local b = p + Vector3.new(math.random() * 4 - 2, math.random() * 4 - 2, math.random() * 4 - 2)
			Common.arc(a, b, el.Secondary, 0.09, 0.08, nil, 4)
			t += task.wait(0.05)
		end
	end)
	task.delay(data.windUp, function()
		e.Enabled = false
		sparks.Enabled = false
	end)
end

-- A chunk of the ground thrown up into the air. It can't hit anyone (owner: the broken ground is visual
-- only), so it fades out before it would fall back through the floor.
local function chunk(center: Vector3, radius: number, color: Color3, material: Enum.Material)
	local angle = math.random() * math.pi * 2
	local dist = math.random() * radius * 0.35
	local pos = center + Vector3.new(math.cos(angle) * dist, 0.6, math.sin(angle) * dist)
	local size = 0.5 + math.random() * 0.9
	local p = Common.part({
		Size = Vector3.new(size, size * 0.6, size * 1.2),
		CFrame = CFrame.new(pos) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6),
		Material = material,
		Color = color:Lerp(Color3.new(0, 0, 0), 0.15),
		Anchored = false,
		CastShadow = true,
	})
	local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
	p.AssemblyLinearVelocity = out * (12 + math.random() * 16) + Vector3.new(0, 38 + math.random() * 22, 0)
	p.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 20
	task.delay(0.75, function()
		Common.tween(p, 0.3, { Transparency = 1, Size = p.Size * 0.3 })
	end)
	Common.cleanup(p, 1.1)
end

function Slam.impact(data)
	local own = Own[data.spell]
	if own then
		own.impact(data)
		return
	end
	local el = Common.element(data.spell)
	local center: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r = data.radius
	local lift = center + normal * 0.25

	-- 1. the hit: a spiky white flash and a hot ball popping out
	local holder, att = Common.anchor(CFrame.lookAt(lift, lift + normal), 4)
	local _, mid = Common.anchor(CFrame.new(lift + normal * 1.2), 3)
	Common.starFlash(mid, el.Core, r * 1.6, 0.12)
	Common.starFlash(mid, el.Primary, r * 2.4, 0.2)
	Common.flash(lift, el.Core, 1, 4.5, 0.12, 0.2)

	-- 1b. 3D: a spike burst that exists for 3 frames then cuts, and a hot shell that bursts outwards.
	-- Sizes: the kit meshes are ~2 studs across, so scale = diameter / 2. The rings end at the real hit radius.
	Mesh.energy("SpikeBurst", { cf = Mesh.up(lift, normal), scale = r * 0.16, grow = 1.6, time = 0.06, cut = true }, el)
	Mesh.energy("Blob", {
		cf = Mesh.up(lift + normal * 0.5, normal),
		scale = r * 0.08,
		grow = 2.6,
		time = 0.2,
		hold = 0,
		alpha = { 0.25, 1 },
	}, el)
	-- 3D shockwave rings racing out along the ground: full speed at frame one, flat (they grow wide, not tall)
	Mesh.energy("ThinRing", {
		cf = Mesh.up(lift + normal * 0.05, normal),
		scale = Vector3.new(r * 0.15, 2.2, r * 0.15),
		grow = Vector3.new(6.6, 1.3, 6.6),
		time = 0.34,
		hold = 0.1,
		alpha = { 0.15, 1 },
	}, el)
	Mesh.play("ShockFront", { -- the upright wall of air at the shockwave's edge
		cf = Mesh.up(lift, normal),
		scale = Vector3.new(r * 0.12, 5, r * 0.12),
		grow = Vector3.new(8, 0.5, 8),
		time = 0.36,
		hold = 0,
		color = el.Secondary,
		alpha = { 0.4, 1 },
	})
	task.delay(0.07, function()
		Mesh.energy("ThinRing", {
			cf = Mesh.up(lift + normal * 0.05, normal),
			scale = Vector3.new(r * 0.12, 1.4, r * 0.12),
			grow = Vector3.new(7.5, 1, 7.5),
			time = 0.5,
			hold = 0.05,
			alpha = { 0.45, 1 },
			spin = Vector3.new(0, 2, 0),
		}, el)
	end)

	-- 2. shockwaves along the ground: a hard-edged ring with a dark twin, then a softer slower one
	Common.sharpRing(att, el.Core, el.Dark, 2, r * 2.4, 0.32)
	task.delay(0.06, function()
		Common.sharpRing(att, el.Primary, el.Dark, 2, r * 1.7, 0.45)
		Common.ring(att, Common.seq(el.Secondary), 2, r * 2.8, 0.55, 0.4)
	end)
	Common.burst(att, 6, { -- low glow hugging the ground
		Texture = Common.Tex.Glow,
		Color = Common.seq(el.Primary),
		Size = Common.nseq({ { 0, 4 }, { 1, 9 } }),
		Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.25, 0.35),
		SpreadAngle = Vector2.new(180, 180),
	})

	-- 3. energy flying up and out: streak sparks, sharp shards and glowing + dark specks
	Common.sparks(att, 40, {
		Color = Common.seq(el.Core, el.Secondary),
		Size = Common.nseq({ { 0, 0.45 }, { 1, 0 } }),
		Speed = NumberRange.new(30, 65),
		Drag = 3,
		Acceleration = Vector3.new(0, -50, 0),
		Lifetime = NumberRange.new(0.35, 0.7),
		SpreadAngle = Vector2.new(65, 65),
		EmissionDirection = Enum.NormalId.Front,
	})
	Common.shards(att, 14, el.Secondary, {
		Size = Common.nseq({ { 0, 1.4 }, { 1, 0.2 } }),
		Speed = NumberRange.new(35, 60),
		SpreadAngle = Vector2.new(80, 80),
	})
	Common.specks(mid, 30, el.Core, el.Dark, {
		Speed = NumberRange.new(20, 45),
		Acceleration = Vector3.new(0, -30, 0),
		Lifetime = NumberRange.new(0.5, 1),
	})

	-- 4. lightning crawling along the ground
	for i = 1, 7 do
		local a = (i / 7) * math.pi * 2 + math.random() * 0.6
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		Common.arc(lift, lift + out * r * (0.45 + math.random() * 0.35), el.Secondary, 0.14, 0.2, 1.2, 6)
	end

	if data.grounded then
		-- 5. the ground breaks: glowing cracks that cool and stay, slabs pushed up, grit (Fx/Ground)
		local look = Ground.impact(center, normal, r, {
			glow = el.Primary,
			glowCore = el.Core,
			glowTime = 1.1,
			crackScale = 1.5,
			slabs = 14,
			pebbleCount = 12,
		})
		local color = look and look.color or Color3.fromRGB(110, 104, 98)
		local material = look and look.material or Enum.Material.Slate

		-- 6. ground debris: rock flipbook particles and a few real chunks thrown up
		Common.rocks(att, 22, color, {
			Speed = NumberRange.new(22, 42),
			Size = Common.nseq({ { 0, 1 }, { 1, 0.7 } }),
			SpreadAngle = Vector2.new(55, 55),
		})
		for _ = 1, 2 do
			chunk(center, r, color, material)
		end
		-- real rocks (3D) thrown out, the crater rim punched into the ground, a wall of dust rolling out
		Mesh.throwRocks(center, normal, r, look, 10, 1.1)
		Mesh.rock("Crater", {
			cf = Mesh.up(center + normal * 0.05, normal),
			scale = Vector3.new(r * 0.26, 1.4, r * 0.26),
			grow = Vector3.new(1.25, 1.1, 1.25),
			time = 3.2,
			hold = 0.85,
		}, look)
		Mesh.play("ShockWall", {
			cf = Mesh.up(center + normal * 0.3, normal),
			scale = Vector3.new(r * 0.2, 1.6, r * 0.2),
			grow = Vector3.new(3, 1.3, 3),
			time = 0.75,
			hold = 0.1,
			material = Enum.Material.SmoothPlastic,
			color = color:Lerp(Color3.fromRGB(150, 145, 140), 0.5),
			alpha = { 0.35, 1 },
		})

		-- 7. heavy dust rolling outwards along the ground (one jet per direction), animated puffs
		local dustColor = color:Lerp(Color3.fromRGB(150, 145, 140), 0.5)
		for i = 1, 12 do
			local a = (i / 12) * math.pi * 2
			local out = Vector3.new(math.cos(a), 0.08, math.sin(a))
			local _, jet = Common.anchor(CFrame.lookAt(lift + normal * 0.8, lift + normal * 0.8 + out), 3)
			Common.flipSmoke(jet, 3, dustColor, {
				Size = Common.nseq({ { 0, 2.5 }, { 1, 8 } }),
				Transparency = Common.nseq({ { 0, 0.2 }, { 1, 0.75 } }),
				Lifetime = NumberRange.new(0.8, 1.2),
				Speed = NumberRange.new(r * 2, r * 2.8),
				Drag = 3.5,
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(12, 4),
			})
		end
		local _, dustAtt = Common.anchor(CFrame.new(lift + normal * 0.6), 4)
		Common.flipSmoke(dustAtt, 6, el.Dark, { -- dark energy smoke left in the middle
			Speed = NumberRange.new(2, 5),
			Size = Common.nseq({ { 0, 3 }, { 1, 7 } }),
			Lifetime = NumberRange.new(0.9, 1.4),
			Transparency = Common.nseq({ { 0, 0.3 }, { 1, 0.8 } }),
			LightInfluence = 0,
		})
	end
	Common.light(holder, el.Light, r * 1.2, 4, 0.5)
	Common.sound("SlamImpact", center, el)
	Common.shake(0.8, 0.4, center, 45)
end

return Slam
