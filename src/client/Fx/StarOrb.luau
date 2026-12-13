-- Star Orb look (Light + Orb, Source "BothHands", pose "Orb"; Phase E 2026-12-10, look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1). No wand: a small star is cupped between both palms and pushed
-- off; it drifts slowly toward the target and goes off like a tiny supernova. Not a ball of fire (Blaze Orb), ice
-- (Frost Orb), current (Ball Lightning) or arcane energy (Arcane Orb): a spiky, turning star of white-gold light.
--
-- In plain words, phase by phase:
--   charge   a small sun forms between the palms: white-hot core, gold skin, a turning corona of needle rays
--            (Blender "StarCorona"), streaks of light pulled in, a growing warm light, a glint (Radiance.charge).
--   release  a sun-flare at the hands (star, ray disc, lens streak), a spoked halo (Blender "HaloRing") snapping
--            out, streak sparks thrown forward.
--   flight   full size on frame one: a white-hot core in a gold skin, two coronas of needle rays turning against
--            each other, a thin spoked halo orbiting it on a tilt like a ring round a planet, a soft glow, glints
--            twinkling round it, a white-to-gold streak and lit motes shed behind it, a modest light.
--   impact   f0 a huge sun-flare and a white-hot sphere of light snapping out to the blast radius and thinning;
--            the coronas flung outward and thinning; a big ray disc facing the camera; +35 ms a white halo and a
--            gold ring with a dark twin racing over the ground, streak sparks in every direction; +60 ms glints;
--            then stardust: a cloud of tiny lit motes glittering and settling slowly for ~2 s, a sun etching burnt
--            into the floor cooling to dark, a warm brown haze, a short floor light; every body in the blast
--            flashes gold.
-- Interface: Fx/Bolt.luau's look (muzzle / make / step / stop / impact / late) and StarOrb.charge for
-- Fx/Charge.luau.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Radiance = require(script.Parent.Radiance)

local StarOrb = {}

local WHITE = Radiance.WHITE
local CORONA = 5.2 -- corona size in flight (studs)

type Rig = { coronas: { any }, halo: MeshPart?, haloTpl: Vector3, skin: BasePart, spin: number }
local rigs: { [BasePart]: Rig } = setmetatable({}, { __mode = "k" }) :: any

local function betweenHands(char: Model, spellId: string): Vector3?
	local rh = char:FindFirstChild("RightHand") :: BasePart?
	local lh = char:FindFirstChild("LeftHand") :: BasePart?
	if rh and lh and rh:IsA("BasePart") and lh:IsA("BasePart") then
		return (rh.Position + lh.Position) / 2
	end
	return Common.castPoint(char, spellId)
end

function StarOrb.charge(data, windUp: number)
	return Radiance.charge(data, windUp, {
		size = 0.6,
		point = function(char: Model)
			return betweenHands(char, data.spell)
		end,
	})
end

function StarOrb.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	Radiance.flare(origin, el, 7, { frames = 2 })
	Radiance.halo(Mesh.up(origin, dir, 0), 0.6, 3.4, 0.2, el, { color = WHITE, thick = 2 })
	Kit.sparks(origin, 14, { el = el, dir = dir, spread = 30, speed = { 30, 60 }, life = { 0.1, 0.22 }, lod = lod })
	Common.sound("OrbCast", origin)
end

function StarOrb.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local cf = CFrame.lookAt(origin, origin + dir)
	local core = Common.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1.3, CFrame = cf, Color = el.Core })
	local skin = Common.part({
		Name = "Skin",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 2,
		CFrame = cf,
		Color = el.Primary,
		Transparency = 0.55,
		Parent = core,
	})
	local coronas = {}
	for i = 1, (if lod >= 0.5 then 2 else 1) do
		local c = Radiance.pair("StarCorona", el, if i == 1 then 0.05 else 0.3, if i == 1 then 0.5 else 0.7, 1.15)
		if c.tpl then
			for _, p in ipairs({ c.core, c.rim }) do
				if p then
					p.Parent = core
				end
			end
			table.insert(coronas, c)
		end
	end
	local halo = Radiance.neon("HaloRing", el.Secondary, 0.2)
	if halo then
		halo.Parent = core
	end
	local att = Instance.new("Attachment")
	att.Parent = core
	Common.emitter(att, { -- the soft glow
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		LockedToPart = true,
		Rate = 24,
		Color = Common.seq(WHITE, el.Primary),
		LightEmission = 1,
		Size = NumberSequence.new(6.5),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
	})
	Common.emitter(att, { -- glints twinkling round it
		Texture = Common.Tex.StarFlash4 or Common.Tex.Spark4,
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0 }, { 0.25, 0.8 }, { 1, 0 } }),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Speed = NumberRange.new(0, 0.5),
		Lifetime = NumberRange.new(0.2, 0.35),
		Rate = 16 * lod,
	})
	local back = Instance.new("Attachment")
	back.Position = Vector3.new(0, 0, 1)
	back.Parent = core
	Common.emitter(back, { -- lit motes shed behind it
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.16 }, { 0.7, 0.1 }, { 1, 0 } }),
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 2.5,
		Acceleration = Vector3.new(0, 0.6, 0),
		Lifetime = NumberRange.new(0.8, 1.4),
		Rate = 55 * lod,
	})
	for _, spec in ipairs({
		{ 0.9, 0.18, Common.seq(WHITE, el.Secondary), 0.1 },
		{ 2.4, 0.3, Common.seq(el.Secondary, el.Primary), 0.6 },
	}) do
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, spec[1] / 2, 0)
		a0.Parent = core
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -spec[1] / 2, 0)
		a1.Parent = core
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = a0, a1
		t.Lifetime = spec[2]
		t.FaceCamera = true
		t.LightEmission = 1
		t.Color = spec[3]
		t.Transparency = Common.nseq({ { 0, spec[4] }, { 1, 1 } })
		t.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
		t.Parent = core
	end
	if lod > 0.3 then
		Common.light(core, el.Light, 10, 1.2)
	end
	rigs[core] = {
		coronas = coronas,
		halo = halo,
		haloTpl = if halo then halo.Size else Vector3.one,
		skin = skin,
		spin = 0,
	}
	StarOrb.step({ core = core }, origin, dir, 0)
	return core
end

function StarOrb.step(entry, pos: Vector3, dir: Vector3, dt: number)
	local core = entry.core
	local rig = rigs[core]
	local cf = CFrame.lookAt(pos, pos + dir)
	core.CFrame = cf
	if not rig then
		return
	end
	rig.spin += dt
	local s = rig.spin
	local pulse = 1 + math.sin(s * 18) * 0.05
	rig.skin.CFrame = cf
	rig.skin.Size = Vector3.one * 2 * pulse
	for i, c in ipairs(rig.coronas) do
		local sign = if i == 1 then 1 else -1
		local size = CORONA * (if i == 1 then 1 else 0.75) * pulse
		c.place(cf * CFrame.Angles(s * 1.7 * sign, s * 2.3 * sign, s * 0.6), c.tpl * (size / math.max(c.tpl.Y, 0.01)))
	end
	if rig.halo then
		local r = 2.4 / (rig.haloTpl.X / 2.44)
		rig.halo.Size = Vector3.new(rig.haloTpl.X * r, rig.haloTpl.Y * 2, rig.haloTpl.Z * r)
		rig.halo.CFrame = CFrame.new(pos) * CFrame.Angles(0.5, s * 0.8, 0.35) * CFrame.Angles(0, s * 4, 0)
	end
end

function StarOrb.stop(entry, _data)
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
	rigs[core] = nil
	Common.cleanup(core, 1.6)
end

local function overlayAll(entry, data, el, radius: number)
	if entry and entry.overlaid then
		return
	end
	if entry then
		entry.overlaid = true
	end
	if data.victim then
		Kit.hitOverlay(data.victim, el.Primary)
	end
	Arcane.overlayNear(data.point, radius, data.caster, el.Primary, 0.05)
end

function StarOrb.late(entry, data)
	local el, spell = Common.element(data.spell)
	overlayAll(entry, data, el, spell.Explode and spell.Explode.Radius or 8)
end

function StarOrb.impact(data, el, entry)
	local spell = Common.Config.Spells.List[data.spell]
	local R = if spell.Explode then spell.Explode.Radius else 8
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	local small = data.fizzle == true
	local size = if small then 0.55 else 1
	local center = point + normal * 1.6 * size

	-- f0: the supernova. A huge flare and a white-hot sphere of light snapping out to the blast edge
	Radiance.flare(center, el, 18 * size, { frames = 3 })
	do
		local ball = Common.part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 3,
			CFrame = CFrame.new(center),
			Color = WHITE,
		})
		local shell = Common.part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 4,
			CFrame = CFrame.new(center),
			Color = el.Primary,
			Transparency = 0.6,
		})
		Kit.every(function(_dt, t)
			local k = t / 0.24
			if k >= 1 then
				ball:Destroy()
				shell:Destroy()
				return false
			end
			local g = 1 - (1 - k) ^ 3
			ball.Size = Vector3.one * (3 + (R * 1.3 * size - 3) * g) * (1 - 0.3 * k)
			ball.Transparency = if t < 0.05 then 0.1 else 0.1 + 0.9 * k ^ 0.6
			ball.Color = WHITE:Lerp(el.Secondary, k)
			shell.Size = Vector3.one * (4 + (R * 2 * size - 4) * g)
			shell.Transparency = 0.6 + 0.4 * k
			return true
		end)
	end
	if Mesh.has("StarCorona") then -- the star's coronas flung outward, thinning
		for i = 1, 2 do
			Mesh.play("StarCorona", {
				cf = CFrame.new(center) * Mesh.randomTurn(),
				scale = (if i == 1 then 3.2 else 2.4) * size,
				grow = if i == 1 then 2.4 else 3,
				spin = Mesh.randomTurn().LookVector * 3,
				time = if i == 1 then 0.22 else 0.32,
				hold = 0,
				color = if i == 1 then WHITE else el.Secondary,
				colorTo = el.Primary,
				alpha = { 0, 1 },
			})
		end
	end
	Kit.floorLight(point, el.Light, 16, 2.2, 0.6, { budget = budget })
	overlayAll(entry, data, el, R)
	Common.sound("OrbImpact", point)
	Common.sound("FlashBurst", point)
	Common.shake(0.35 * size, 0.25, point, 40)

	-- +35 ms: rings racing over the ground, streak sparks in every direction
	task.delay(0.035, function()
		local cf = Mesh.up(point + normal * 0.1, normal, 0)
		Radiance.halo(cf, 1, R * size, 0.3, el, { color = WHITE, thick = 3 })
		Arcane.ring(cf, 1, R * 0.9 * size, 0.42, el.Primary, { name = "RingBand", thick = 0.9 })
		Arcane.ring(cf * CFrame.new(0, -0.02, 0), 1, R * 0.85 * size, 0.48, el.Dark, {
			name = "RingBand",
			thick = 0.7,
			alpha = 0.4,
			material = Enum.Material.SmoothPlastic,
		})
		Kit.sparks(center, 44, { el = el, speed = { 40, 90 }, life = { 0.18, 0.4 }, gravity = 20, budget = budget })
	end)
	task.delay(0.06, function()
		Radiance.glints(center, 12, el, { speed = { R, R * 2 }, budget = budget })
	end)
	-- the tail: stardust settling, a sun etching burnt into the floor, a warm haze
	task.delay(0.1, function()
		local n = budget:take("particles", math.floor(60 * size))
		if n > 0 and budget:take("emitters", 1) > 0 then
			local _, att = Common.anchor(CFrame.new(center), 3)
			Common.burst(att, n, {
				Texture = Common.Tex.Specs,
				Color = Common.seq(el.Core, el.Secondary),
				LightEmission = 1,
				LightInfluence = 0,
				Brightness = 1.6,
				Size = Common.nseq({ { 0, 0 }, { 0.05, 0.14 }, { 0.8, 0.09 }, { 1, 0 } }),
				Shape = Enum.ParticleEmitterShape.Sphere,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
				Speed = NumberRange.new(R * 0.8, R * 1.6),
				Drag = 3.5,
				Acceleration = Vector3.new(0, -1.2, 0), -- settling slowly
				SpreadAngle = Vector2.new(180, 180),
				Lifetime = NumberRange.new(1.4, 2.4),
			})
		end
	end)
	if normal.Y > 0.6 or not data.victim then
		Radiance.sunMark(point, Vector3.yAxis, R * 1.1 * size, el, { life = 2.2 })
	end
	task.delay(0.2, function()
		Radiance.haze(center, 4, el, { budget = budget, size = Common.nseq({ { 0, 2 }, { 1, 6 } }) })
	end)
end

return StarOrb
