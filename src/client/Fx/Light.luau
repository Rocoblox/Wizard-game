-- Flash look (Light alone, a Late-stage spell). A blinding burst of warm white-gold light round the wizard,
-- built like a real flash going off:
--  1. a split second of light pulled in: the air round the caster brightens and motes rush inward
--  2. the flash: a white-hot core, a sun flare of thin rays (Blender "LightRays") turned to face the camera,
--     a wide flat lens streak, and a pulse of light so strong it lights the whole area (big PointLight)
--  3. light washing over the ground: a bright disc spreading under the caster, a sharp ring racing out, and
--     the dust on the ground blown outward by the blast of air
--  4. glints and rays thrown out in every direction, and lit dust motes left hanging in the air, drifting
--  5. the small heal: a soft halo settling round the caster's feet and golden motes rising up them
-- Anyone close (not the caster) gets a short white flash on their screen.
--
-- Phase C (2026-12-10): "a blinding white-gold flash with LightRays", from the chest (Source "Chest").
--   charge  a small sun forms in front of the chest: a white-hot core in a gold glow, a LightRays flare growing
--           and turning behind it, streaks of light pulled in, a star glint just before it goes off
--           (Fx/Charge.luau OWN -> Light.charge).
--   flash   a 3-frame white-gold star with long streaks on top of the sun flare; thin white-gold rings with a
--           dark twin race out over the ground; ONE shadowless floor light (Kit.floorLight) instead of the old
--           big shadow-casting PointLight; everyone within the radius flashes gold (Kit.hitOverlay; look only,
--           the server decides who is hit).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local Light = {}

local WHITE = Color3.new(1, 1, 1)

local function camFacing(center: Vector3): CFrame
	-- Y axis toward the camera, so a flat disc mesh (LightRays) is seen face-on
	local cam = workspace.CurrentCamera
	local to = if cam then (cam.CFrame.Position - center) else Vector3.zAxis
	return Mesh.up(center, if to.Magnitude > 0.1 then to.Unit else Vector3.zAxis, math.random() * 6.28)
end

-- the light leaves from in front of the chest (CastPoint knows the Chest source); the root as a fallback
local function chest(char: Model, spellId: string): Vector3?
	local p = Common.castPoint(char, spellId)
	if p then
		return p
	end
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root and root.Position
end

-- ===== charge: a small sun forming in front of the chest =====

function Light.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = chest(char, data.spell)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char))
	local sun =
		Common.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.1, CFrame = CFrame.new(p0), Color = el.Core })
	local skin = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.2,
		CFrame = CFrame.new(p0),
		Color = el.Primary,
		Transparency = 0.6,
	})
	local att = Instance.new("Attachment")
	att.Parent = sun
	local pull = Common.emitter(att, { -- streaks of light pulled in
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 1.8 } }),
		Color = Common.seq(el.Core, el.Primary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.07 }, { 1, 0.12 } }),
		Speed = NumberRange.new(-16, -12),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.14),
		Rate = 60 * lod,
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local glow = Common.emitter(att, { -- the gold glow round it
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		Color = Common.seq(el.Secondary, el.Primary),
		LightEmission = 1,
		Size = NumberSequence.new(1),
		Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
		Rate = 26,
		LockedToPart = true,
	})
	local rays = Mesh.clone("LightRays", { Material = Enum.Material.Neon, Color = el.Secondary, Transparency = 0.8 })
	local raysTpl = if rays then rays.Size else Vector3.one
	local done = false
	local glinted = false
	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		pull.Enabled = false
		glow.Enabled = false
		sun.Transparency = 1
		skin.Transparency = 1
		Common.cleanup(sun, 0.4)
		Common.cleanup(skin, 0.1)
		if rays then
			rays:Destroy()
		end
		if cancelled then
			Kit.sparks(sun.Position, 10, { el = el, speed = { 6, 14 }, gravity = 30, life = { 0.2, 0.35 }, lod = lod })
			Common.sound("CastFizzle", sun.Position)
		end
	end
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		if not char.Parent or t > windUp + 2 then
			handle.stop(false)
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local p = chest(char, data.spell) or p0
		local flick = 1 + math.sin(t * 31) * 0.06
		local r = (0.12 + 0.38 * e) * flick
		sun.CFrame = CFrame.new(p)
		sun.Size = Vector3.one * r * 2
		skin.CFrame = sun.CFrame
		skin.Size = Vector3.one * r * 2.6
		glow.Size = NumberSequence.new(1 + 3 * e)
		if rays then
			local d = 1 + 4 * e
			local sc = d / math.max(raysTpl.X, 0.01)
			rays.Size = raysTpl * sc
			rays.CFrame = camFacing(p) * CFrame.Angles(0, t * 1.5, 0)
			rays.Transparency = 0.8 - 0.4 * e
		end
		if not glinted and k >= 0.75 then
			glinted = true
			Kit.starFlash(p, el.Core, 3, 3, { pop = false })
		end
		return true
	end)
	return handle
end

function Light.burst(data)
	local el, spell = Common.element(data.spell)
	local root = data.caster:FindFirstChild("HumanoidRootPart") :: BasePart?
	local center: Vector3 = chest(data.caster, data.spell) or data.point
	local budget = Kit.budget.new(center, Kit.isMine(data.caster))
	local r = spell.Radius
	local ground = Ground.find(center, Vector3.yAxis, 6)
	local feet = if ground then ground.position else center - Vector3.new(0, 2.8, 0)
	local up = if ground then ground.normal else Vector3.yAxis

	-- 1. light pulled in for a split second before it goes off
	local _, att = Common.anchor(CFrame.new(center), 3)
	Common.burst(att, 24, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 2 } }),
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.12 }, { 1, 0.05 } }),
		Speed = NumberRange.new(-40, -30),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.09, 0.1),
	})
	local pre = Common.flash(center, el.Secondary, 1, 5, 0.09, 0.6)
	pre.Material = Enum.Material.Neon

	task.delay(0.08, function()
		Common.sound("FlashBurst", center)
		-- 2. the flash itself
		-- (test 2026-12-10: too faint for a blinding flash) the first 3 frames are the punch: a solid white-hot ball
		-- held at full size, a big star, a white ring snapping out round the chest, a third bright ray burst; then it
		-- all falls away fast. The light stays modest (one shadowless floor light); the brightness is in the shapes.
		local sun = Common.part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * r * 0.5,
			CFrame = CFrame.new(center),
			Color = el.Core,
		})
		Kit.every(function(_dt, t)
			if t < 0.05 then
				return true -- held solid for ~3 frames
			end
			local k = (t - 0.05) / 0.14
			if k >= 1 then
				sun:Destroy()
				return false
			end
			sun.Size = Vector3.one * r * 0.5 * (1 - 0.6 * k)
			sun.Transparency = k ^ 0.7
			sun.Color = el.Core:Lerp(el.Primary, k)
			return true
		end)
		Common.flash(center, el.Core, 2, r * 0.7, 0.12, 0)
		Common.flash(center, el.Primary, 4, r * 1.3, 0.25, 0.85) -- a faint glow of air round it
		Kit.starFlash(center, el.Core, 28, 3) -- the white-gold star on top of the flare
		Arcane.ring(camFacing(center), 1, r * 0.9, 0.22, WHITE, { name = "RingBand", thick = 1.4 })
		Arcane.ring(camFacing(center), 1, r * 0.75, 0.28, el.Primary, { thick = 3 })
		Mesh.play("LightRays", { -- the blinding white burst of rays, only a few frames long
			cf = camFacing(center),
			scale = r * 0.75,
			grow = 1.3,
			time = 0.14,
			hold = 0.4,
			color = WHITE,
			alpha = { 0, 1 },
		})
		Mesh.energy("LightRays", { -- the sun flare: thin rays, facing the camera, turning a little
			cf = camFacing(center),
			scale = r * 0.55,
			grow = 1.7,
			spin = Vector3.new(0, 0.8, 0),
			time = 0.32,
			hold = 0.05,
			alpha = { 0, 1 },
			dark = false,
		}, el)
		Mesh.energy("LightRays", {
			cf = camFacing(center),
			scale = r * 0.3,
			grow = 2.2,
			spin = Vector3.new(0, -1.4, 0),
			time = 0.24,
			hold = 0,
			alpha = { 0.2, 1 },
			dark = false,
		}, el)
		Common.burst(att, 1, { -- the wide, flat lens streak
			Texture = Common.Tex.Glow,
			Color = Common.seq(el.Core),
			LightEmission = 1,
			Squash = Common.nseq({ { 0, -0.92 }, { 1, -0.95 } }), -- stretched sideways
			Size = Common.nseq({ { 0, r * 1.2 }, { 1, r * 2.4 } }),
			Transparency = Common.nseq({ { 0, 0.05 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.3),
		})
		Common.burst(att, 2, {
			Texture = Common.Tex.Starburst,
			Color = Common.seq(el.Core, el.Primary),
			LightEmission = 1,
			Size = Common.nseq({ { 0, 4 }, { 1, r * 1.6 } }),
			Transparency = Common.nseq({ { 0, 0 }, { 1, 1 } }),
			Rotation = NumberRange.new(0, 360),
			Lifetime = NumberRange.new(0.25),
		})
		-- one modest shadowless light washing the area, then fading (was a Brightness 14 shadow-casting light)
		Kit.floorLight(feet, el.Light, 16, 3, 0.7, { budget = budget })
		-- everyone within the radius flashes gold (look only: the server decides who is hit)
		for _, v in ipairs(Targets.all()) do
			local vr = v ~= data.caster and Targets.root(v)
			if vr and (vr.Position - center).Magnitude <= r then
				Kit.hitOverlay(v, el.Primary)
			end
		end

		-- 3. light washing over the ground, and the dust blown outward by the blast of air
		local disc = Common.part({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.08, 2, 2),
			CFrame = Mesh.up(feet + up * 0.05, up) * CFrame.Angles(0, 0, math.pi / 2),
			Color = el.Core:Lerp(el.Primary, 0.3),
			Material = Enum.Material.Neon,
			Transparency = 0.3,
		})
		Common.tween(disc, 0.3, { Size = Vector3.new(0.08, r * 1.6, r * 1.6), Transparency = 1 }, Enum.EasingStyle.Quad)
		Common.cleanup(disc, 0.35)
		-- thin white-gold rings racing out over the ground, a dark twin under them so they read on bright floors
		local gcf = Mesh.up(feet + up * 0.08, up)
		Arcane.ring(gcf, 0.8, r * 1.05, 0.3, WHITE, { name = "RingBand", thick = 1.3 })
		Arcane.ring(gcf, 0.8, r * 0.95, 0.38, el.Primary, { name = "RingBand", thick = 1 })
		Arcane.ring(gcf, 0.8, r * 0.9, 0.42, el.Dark, {
			name = "RingBand",
			thick = 0.7,
			alpha = 0.45,
			material = Enum.Material.SmoothPlastic,
		})
		Mesh.energy("ThinRing", {
			cf = Mesh.up(feet + up * 0.1, up),
			scale = Vector3.new(0.4, 2, 0.4),
			grow = Vector3.new(r * 0.36, 1, r * 0.36),
			time = 0.35,
			hold = 0.1,
			alpha = { 0, 1 },
			dark = false,
		}, el)
		local _, gatt = Common.anchor(CFrame.lookAt(feet + up * 0.3, feet + up * 1.3), 2)
		local dust = (if ground then ground.color else Color3.fromRGB(150, 145, 140)):Lerp(
			Color3.fromRGB(205, 198, 185),
			0.4
		)
		Common.burst(gatt, 18, { -- the ground dust, lit gold by the flash, blown out flat
			Texture = Common.Tex.SmokeSim,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			Color = Common.seq(dust:Lerp(el.Secondary, 0.25), dust),
			LightEmission = 0.1,
			LightInfluence = 0.7,
			Size = Common.nseq({ { 0, 1.2 }, { 1, 3.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.55 }, { 1, 1 } }),
			Speed = NumberRange.new(r * 1.4, r * 2),
			SpreadAngle = Vector2.new(180, 8),
			EmissionDirection = Enum.NormalId.Right,
			Drag = 4,
			Rotation = NumberRange.new(0, 360),
			Lifetime = NumberRange.new(0.6, 0.9),
		})

		-- 4. rays and glints thrown out, and lit dust motes left hanging in the air
		Kit.sparks(att, 30, {
			core = el.Core,
			color = el.Primary,
			size = 0.4,
			stretch = 7,
			speed = { r * 3, r * 5 },
			drag = 6,
			life = { 0.25, 0.4 },
			budget = budget,
		})
		Common.burst(att, 14, {
			Texture = Common.Tex.Spark4,
			Color = Common.seq(el.Core),
			LightEmission = 1,
			Size = Common.nseq({ { 0, 0 }, { 0.15, 0.9 }, { 1, 0 } }),
			Speed = NumberRange.new(r * 0.8, r * 1.6),
			SpreadAngle = Vector2.new(180, 180),
			Drag = 5,
			Rotation = NumberRange.new(0, 45),
			Lifetime = NumberRange.new(0.4, 0.7),
		})
		Common.burst(
			att,
			math.floor(30 * budget.lod + 0.5),
			{ -- tiny motes of dust caught in the light, drifting slowly
				Texture = Common.Tex.Specs,
				Color = Common.seq(el.Secondary, el.Core),
				LightEmission = 1,
				Size = Common.nseq({ { 0, 0 }, { 0.1, 0.12 }, { 0.8, 0.08 }, { 1, 0 } }),
				Shape = Enum.ParticleEmitterShape.Sphere,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
				Speed = NumberRange.new(r * 0.6, r * 1.2),
				Drag = 3.5,
				Acceleration = Vector3.new(0, 0.6, 0),
				SpreadAngle = Vector2.new(180, 180),
				Lifetime = NumberRange.new(1.4, 2.2),
			}
		)

		-- 5. the small heal: a halo settling round the feet, golden motes rising up the caster
		if root then
			Mesh.energy("ThinRing", {
				cf = Mesh.up(feet + up * 0.12, up),
				scale = Vector3.new(2.2, 2, 2.2),
				grow = Vector3.new(0.75, 1, 0.75),
				spin = Vector3.new(0, 2, 0),
				time = 1.2,
				hold = 0.5,
				color = el.Secondary,
				alpha = { 0.3, 1 },
				dark = false,
			}, el)
			local heal = Common.emitter(root, {
				Texture = Common.Tex.Sparkle,
				Color = Common.seq(el.Secondary, el.Core),
				LightEmission = 1,
				Size = Common.nseq({ { 0, 0 }, { 0.2, 0.35 }, { 1, 0 } }),
				Speed = NumberRange.new(1, 2.5),
				Acceleration = Vector3.new(0, 5, 0),
				SpreadAngle = Vector2.new(70, 70),
				EmissionDirection = Enum.NormalId.Top,
				Lifetime = NumberRange.new(0.8, 1.1),
				Rate = 28,
			})
			task.delay(0.8, function()
				heal.Enabled = false
			end)
			Common.cleanup(heal, 2)
		end

		-- a short white flash on the screen of anyone close by (not the caster)
		local me = Players.LocalPlayer.Character
		local myRoot = me and me:FindFirstChild("HumanoidRootPart") :: BasePart?
		if myRoot and me ~= data.caster and (myRoot.Position - center).Magnitude < r * 2 then
			local cc = Instance.new("ColorCorrectionEffect")
			cc.Brightness = 0.8
			cc.TintColor = el.Secondary
			cc.Parent = workspace.CurrentCamera
			Common.tween(cc, 0.5, { Brightness = 0, TintColor = Color3.new(1, 1, 1) })
			Common.cleanup(cc, 0.55)
		end
		Common.shake(0.35, 0.2, center, r * 2)
	end)
end

-- A body hit by the flash: a glint and a puff of light on it.
function Light.hit(point: Vector3, el)
	local _, att = Common.anchor(CFrame.new(point), 1)
	Common.burst(att, 1, {
		Texture = Common.Tex.Glow,
		Color = Common.seq(el.Core),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 3 }, { 1, 5 } }),
		Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.2),
	})
	Common.burst(att, 8, {
		Texture = Common.Tex.Spark4,
		Color = Common.seq(el.Core),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.7 }, { 1, 0 } }),
		Speed = NumberRange.new(6, 12),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 4,
		Lifetime = NumberRange.new(0.3, 0.5),
	})
end

return Light
