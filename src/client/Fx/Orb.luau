-- Arcane Orb look (Orb alone): a big, slow ball of arcane energy: a white-hot heart in a swirling blue
-- shell, a shimmering outer skin, lightning crawling over it and dark wisps trailing behind. On impact
-- it detonates: spiky flash, a blast sphere, hard shockwaves along the ground, shards, lightning and
-- smoke, and the ground under it breaks (Fx/Ground). Drawn for the "Bolt" form (Config Look = "Orb").

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Mesh = require(script.Parent.Mesh)

local Orb = {}

function Orb.muzzle(origin: Vector3, dir: Vector3, el, _data)
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.5)
	Common.starFlash(att, el.Core, 5, 0.12)
	Common.sharpRing(att, el.Secondary, el.Dark, 1, 7, 0.25)
	Common.flipSmoke(att, 4, el.Dark, {
		Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
		Speed = NumberRange.new(2, 5),
		LightInfluence = 0,
		Transparency = Common.nseq({ { 0, 0.4 }, { 1, 0.85 } }),
	})
	Common.sound("OrbCast", origin, el)
end

function Orb.make(origin: Vector3, dir: Vector3, el, data)
	local _, spell = Common.element(data.spell)
	-- the lattice cages and force-field skin are the Arcane orb's look; a combo orb (Blaze Orb, Frost Orb...)
	-- is made of its Element instead (ElementFx.dress adds the flames / frost)
	local arcane = spell.Element == "Arcane"
	local cf = CFrame.lookAt(origin, origin + dir)
	local core = Common.part({ -- white-hot heart
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 2,
		CFrame = cf,
		Color = el.Core,
	})
	local shell = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 3.6,
		CFrame = cf,
		Color = el.Primary,
		Transparency = 0.5,
		Parent = core,
	})
	shell.Name = "Shell"
	-- 3D: a glowing lattice cage turning around the orb, and a second one counter-turning, bigger and fainter
	local function alive(): CFrame?
		return if core.Parent and core.Transparency < 1 then core.CFrame else nil
	end
	Mesh.play(if arcane then "OrbShell" else "", { -- "" = no mesh (skipped)
		follow = alive,
		scale = 2.1,
		spin = Vector3.new(2.5, 4, 0),
		time = 10,
		hold = 1,
		color = el.Secondary,
		alpha = { 0.15, 0.15 },
	})
	Mesh.play(if arcane then "OrbShell" else "", {
		follow = alive,
		scale = 2.7,
		spin = Vector3.new(-1.5, -2.5, 1),
		time = 10,
		hold = 1,
		color = el.Primary,
		alpha = { 0.5, 0.5 },
	})
	local skin = Common.part({ -- shimmering outer skin
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 4.6,
		CFrame = cf,
		Color = el.Secondary,
		Material = Enum.Material.ForceField,
		Transparency = if arcane then 0 else 1,
		Parent = core,
	})
	skin.Name = "Skin"
	local center = Instance.new("Attachment")
	center.Parent = core
	Common.emitter(center, { -- energy swirling around the ball
		Texture = Common.Tex.Vortex,
		Rate = 14,
		Color = Common.seq(el.Secondary, el.Primary),
		Size = Common.nseq({ { 0, 4.5 }, { 1, 6 } }),
		Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.25, 0.35),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-400, 400),
		LockedToPart = true,
	})
	Common.emitter(center, { -- glow halo
		Texture = Common.Tex.Glow,
		Rate = 25,
		Color = Common.seq(el.Primary),
		Size = Common.nseq({ { 0, 7 }, { 1, 8 } }),
		Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.12, 0.18),
		LockedToPart = true,
	})
	Common.emitter(center, { -- dark wisps trailing behind
		Texture = Common.Tex.SmokeFlip,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Rate = 30,
		Color = Common.seq(el.Dark),
		LightEmission = 0,
		Size = Common.nseq({ { 0, 2 }, { 1, 4 } }),
		Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.4, 0.6),
		Speed = NumberRange.new(0.5, 2),
		SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 360),
	})
	Common.emitter(center, { -- glowing + dark specks spun off
		Texture = Common.Tex.Specs,
		Rate = 40,
		Color = Common.seq(el.Core, el.Secondary),
		Size = Common.nseq({ { 0, 0.25 }, { 1, 0 } }),
		Speed = NumberRange.new(4, 9),
		Drag = 2,
		Lifetime = NumberRange.new(0.3, 0.5),
		SpreadAngle = Vector2.new(180, 180),
	})
	Common.light(core, el.Light, 18, 3)
	core:SetAttribute("Crackle", arcane) -- lightning crawling over it: Arcane only
	return core
end

function Orb.step(entry, pos: Vector3, dir: Vector3, dt: number)
	entry.t = (entry.t or 0) + dt
	local t = entry.t
	local cf = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, t * 3)
	local core = entry.core
	core.CFrame = cf
	local shell = core:FindFirstChild("Shell") :: BasePart?
	local skin = core:FindFirstChild("Skin") :: BasePart?
	if shell then
		shell.CFrame = cf
		shell.Size = Vector3.one * (3.6 + math.sin(t * 12) * 0.25)
	end
	if skin then
		skin.CFrame = cf * CFrame.Angles(t * 2, t * 1.3, 0)
		skin.Size = Vector3.one * (4.6 + math.sin(t * 7 + 1) * 0.3)
	end
	entry.nextArc = (entry.nextArc or 0) - dt
	if entry.nextArc <= 0 and core:GetAttribute("Crackle") then -- lightning crawling over the surface
		entry.nextArc = 0.07
		local a = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5).Unit
		local b = (a + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)).Unit
		Common.arc(pos + a * 2.2, pos + b * 2.6 - dir * 1.5, entry.el.Secondary, 0.1, 0.08, 0.6, 4)
	end
end

function Orb.stop(entry, data)
	local core = entry.core
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("ParticleEmitter") or c:IsA("PointLight") then
			c.Enabled = false
		elseif c:IsA("BasePart") then
			c.Transparency = 1
		end
	end
	core.Transparency = 1
	core.CFrame = CFrame.new(data.point)
	Common.cleanup(core, 0.7)
end

function Orb.impact(data, el, _entry)
	local spell = Common.Config.Spells.List[data.spell]
	local r = spell.Explode.Radius
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local center = point + normal * 0.6

	-- 1. the detonation: spiky flashes and a blast sphere
	local holder, mid = Common.anchor(CFrame.new(center), 4)
	Common.starFlash(mid, el.Core, r * 1.6, 0.12)
	Common.starFlash(mid, el.Primary, r * 2.4, 0.2)
	Common.flash(center, el.Core, 2, r * 0.9, 0.14, 0.1)
	Common.flash(center, el.Primary, 3, r * 1.9, 0.3, 0.55)
	Common.burst(mid, 6, {
		Texture = Common.Tex.Glow,
		Color = Common.seq(el.Primary),
		Size = Common.nseq({ { 0, r }, { 1, r * 2 } }),
		Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.25, 0.35),
	})

	-- 2. shockwaves: flat on the ground, and one facing out of the surface it hit
	local ground = Ground.find(point, Vector3.yAxis, 6)
	-- 3D: the spike burst exists for 3 frames, then a blast sphere swells and thins out, the lattice shell
	-- flies apart, and a thin shockwave races along the ground with an upright air front
	Mesh.energy(
		"SpikeBurst",
		{ cf = Mesh.up(center, normal), scale = r * 0.3, grow = 1.5, time = 0.06, cut = true },
		el
	)
	Mesh.energy(
		"Blob",
		{ cf = CFrame.new(center), scale = r * 0.15, grow = 4.5, time = 0.3, hold = 0, alpha = { 0.3, 1 } },
		el
	)
	Mesh.play(if spell.Element == "Arcane" then "OrbShell" else "", { -- the lattice bursting: Arcane only
		cf = CFrame.new(center),
		scale = 1.5,
		grow = r * 0.6,
		spin = Vector3.new(3, 5, 0),
		time = 0.35,
		hold = 0,
		color = el.Secondary,
		alpha = { 0.1, 1 },
	})
	local flatNormal = if ground then ground.normal else Vector3.yAxis
	local flatPos = if ground then ground.position + ground.normal * 0.1 else point
	if not ground or (point - ground.position).Magnitude < r * 0.8 then
		Mesh.energy("ThinRing", {
			cf = Mesh.up(flatPos, flatNormal),
			scale = Vector3.new(r * 0.15, 2, r * 0.15),
			grow = Vector3.new(7, 1, 7),
			time = 0.38,
			hold = 0.1,
			alpha = { 0.15, 1 },
		}, el)
		Mesh.play("ShockFront", {
			cf = Mesh.up(flatPos, flatNormal),
			scale = Vector3.new(r * 0.15, 4, r * 0.15),
			grow = Vector3.new(6.5, 0.5, 6.5),
			time = 0.32,
			hold = 0,
			color = el.Secondary,
			alpha = { 0.4, 1 },
		})
	end
	local flatAt = if ground then ground.position + ground.normal * 0.2 else point
	local _, flatAtt =
		Common.anchor(CFrame.lookAt(flatAt, flatAt + (if ground then ground.normal else Vector3.yAxis)), 3)
	Common.sharpRing(flatAtt, el.Core, el.Dark, 2, r * 2.6, 0.35)
	task.delay(0.06, function()
		Common.sharpRing(flatAtt, el.Primary, el.Dark, 2, r * 2, 0.45)
	end)
	local _, faceAtt = Common.anchor(CFrame.lookAt(center, center + normal), 3)
	Common.ring(faceAtt, Common.seq(el.Secondary, el.Primary), 2, r * 2.2, 0.4, 0.3)

	-- 3. debris of energy: streak sparks, shards, specks
	Common.sparks(mid, 45, {
		Color = Common.seq(el.Core, el.Secondary),
		Size = Common.nseq({ { 0, 0.45 }, { 1, 0 } }),
		Speed = NumberRange.new(35, 70),
		Drag = 3,
		Acceleration = Vector3.new(0, -40, 0),
		Lifetime = NumberRange.new(0.35, 0.7),
		SpreadAngle = Vector2.new(180, 180),
	})
	Common.shards(mid, 16, el.Secondary, {
		Size = Common.nseq({ { 0, 1.3 }, { 1, 0.15 } }),
		Speed = NumberRange.new(35, 60),
		SpreadAngle = Vector2.new(180, 180),
	})
	Common.specks(mid, 30, el.Core, el.Dark, { Speed = NumberRange.new(20, 45) })

	-- 4. lightning lashing out, dark smoke rolling
	for i = 1, 7 do
		local a = (i / 7) * math.pi * 2 + math.random() * 0.5
		local out = Vector3.new(math.cos(a), (math.random() - 0.3) * 0.8, math.sin(a)).Unit
		Common.arc(center, center + out * r * (0.6 + math.random() * 0.4), el.Secondary, 0.15, 0.2, 1.4, 6)
	end
	Common.flipSmoke(mid, 8, el.Dark, {
		Size = Common.nseq({ { 0, 3 }, { 1, 8 } }),
		Speed = NumberRange.new(6, 14),
		Lifetime = NumberRange.new(0.8, 1.3),
		LightInfluence = 0,
		Transparency = Common.nseq({ { 0, 0.25 }, { 1, 0.85 } }),
	})

	-- 5. the ground breaks if the blast was close to it
	if ground and (point - ground.position).Magnitude < r * 0.6 then
		local look = Ground.impact(ground.position, ground.normal, r * 0.8, {
			glow = el.Primary,
			glowCore = el.Core,
			glowTime = 1,
			crackScale = 2,
			slabs = 12,
			pebbleCount = 10,
		})
		if look then
			Mesh.throwRocks(ground.position, ground.normal, r * 0.6, look, 8, 1)
			Mesh.rock("Crater", {
				cf = Mesh.up(ground.position + ground.normal * 0.05, ground.normal),
				scale = Vector3.new(r * 0.35, 1.3, r * 0.35),
				time = 3,
				hold = 0.85,
			}, look)
			Common.rocks(flatAtt, 10, look.color, {
				Speed = NumberRange.new(20, 40),
				Size = Common.nseq({ { 0, 0.9 }, { 1, 0.6 } }),
			})
			Common.flipSmoke(flatAtt, 8, look.color:Lerp(Color3.fromRGB(150, 145, 140), 0.5), {
				Size = Common.nseq({ { 0, 3 }, { 1, 7 } }),
				Speed = NumberRange.new(10, 18),
				SpreadAngle = Vector2.new(80, 80),
				Transparency = Common.nseq({ { 0, 0.3 }, { 1, 0.85 } }),
			})
		end
	end
	Common.light(holder, el.Light, r * 2, 5, 0.5)
	Common.sound("OrbImpact", center, el)
	Common.shake(0.7, 0.35, center, 50)
end

return Orb
