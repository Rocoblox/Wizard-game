-- Ice Shards look (Frost alone): three glassy ice spikes with a white-hot core fly out in a fan, leaving a
-- thin frosty trail and cold specks. Where one lands it shatters into glittering splinters and frost mist,
-- and leaves a few ice crystals stuck in the ground or wall for a few seconds (visual only).
-- Drawn for the "Bolt" form (Config Look = "Shard"), see Fx/Bolt.luau.

local Common = require(script.Parent.Common)
local Mesh = require(script.Parent.Mesh)
local Ground = require(script.Parent.Ground)

local Shards = {}

local function trail(parent: BasePart, width: number, life: number, color: ColorSequence, transparency: NumberSequence)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, width / 2, 0)
	a0.Parent = parent
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -width / 2, 0)
	a1.Parent = parent
	local t = Instance.new("Trail")
	t.Attachment0 = a0
	t.Attachment1 = a1
	t.Lifetime = life
	t.FaceCamera = true
	t.LightEmission = 1
	t.Color = color
	t.Transparency = transparency
	t.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
	t.Parent = parent
end

function Shards.muzzle(origin: Vector3, dir: Vector3, el, data)
	-- one muzzle for the whole fan (the middle shard draws it)
	if data.seq % 10 ~= 2 then
		return
	end
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.2)
	Common.starFlash(att, el.Core, 3.5, 0.1)
	Common.sharpRing(att, el.Secondary, el.Dark, 0.6, 4.5, 0.2)
	Common.specks(att, 14, el.Core, el.Dark, {
		Speed = NumberRange.new(8, 20),
		SpreadAngle = Vector2.new(40, 40),
		EmissionDirection = Enum.NormalId.Front,
	})
	Common.flipSmoke(att, 3, el.Secondary, { -- a puff of frost
		Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
		Speed = NumberRange.new(3, 6),
		Transparency = Common.nseq({ { 0, 0.4 }, { 1, 0.9 } }),
		Lifetime = NumberRange.new(0.4, 0.6),
		LightEmission = 0.3,
	})
	Common.sound("ShardCast", origin)
end

function Shards.make(origin: Vector3, dir: Vector3, el, data)
	local _, spell = Common.element(data.spell)
	local k = spell.LookScale or 1 -- Ice Spear: one big shard
	local cf = CFrame.lookAt(origin, origin + dir)
	local core = Common.part({ -- white-hot spine
		Size = Vector3.new(0.2, 0.2, 2.2) * k,
		CFrame = cf,
		Color = el.Core,
	})
	local ice = Common.part({ -- the glassy ice around it, turned on its edge like a diamond
		Size = Vector3.new(0.55, 0.55, 2.8) * k,
		CFrame = cf * CFrame.Angles(0, 0, math.rad(45)),
		Color = el.Primary,
		Material = Enum.Material.Glass,
		Transparency = 0.25,
		Reflectance = 0.2,
		Parent = core,
	})
	ice.Name = "Ice"
	-- the real look: a faceted 3D ice crystal (glass with a cold glow inside) spinning along the spine.
	-- The box above stays only as a fallback when the mesh kit is missing.
	if Mesh.has("IceShard") then
		ice.Transparency = 1
		Mesh.ice("IceShard", {
			follow = function()
				return if core.Parent and core.Transparency < 1
					then core.CFrame * CFrame.Angles(-math.pi / 2, 0, 0)
					else nil
			end,
			scale = Vector3.new(2, 1.45, 2) * k,
			time = 8,
			hold = 1,
			alpha = { 0, 0 },
		}, el)
	end
	trail(core, 0.35, 0.16, Common.seq(el.Core, el.Secondary), Common.nseq({ { 0, 0.1 }, { 1, 1 } }))
	trail(core, 0.9, 0.12, Common.seq(el.Secondary, el.Primary), Common.nseq({ { 0, 0.65 }, { 1, 1 } }))
	local center = Instance.new("Attachment")
	center.Parent = core
	Common.emitter(center, { -- cold specks peeling off
		Texture = Common.Tex.Specs,
		Rate = 40,
		Color = Common.seq(el.Core, el.Secondary),
		Size = Common.nseq({ { 0, 0.18 }, { 1, 0 } }),
		Speed = NumberRange.new(1, 4),
		Lifetime = NumberRange.new(0.2, 0.4),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 3,
	})
	Common.emitter(center, { -- frost mist behind
		Texture = Common.Tex.Smoke,
		Rate = 25,
		Color = Common.seq(el.Secondary),
		LightEmission = 0.2,
		Size = Common.nseq({ { 0, 0.6 }, { 1, 1.6 } }),
		Transparency = Common.nseq({ { 0, 0.75 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.2, 0.35),
		Rotation = NumberRange.new(0, 360),
	})
	Common.light(core, el.Light, 7, 1.2)
	return core
end

function Shards.step(entry, pos: Vector3, dir: Vector3, dt: number)
	entry.spin = (entry.spin or 0) + dt * 9
	local cf = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, entry.spin)
	entry.core.CFrame = cf
	local ice = entry.core:FindFirstChild("Ice") :: BasePart?
	if ice then
		ice.CFrame = cf * CFrame.Angles(0, 0, math.rad(45))
	end
end

function Shards.stop(entry, data)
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
	Common.cleanup(core, 0.4)
end

-- A few ice crystals stuck into the surface the shard hit; they melt away after a few seconds.
local function crystals(point: Vector3, normal: Vector3, dir: Vector3, el)
	local life = Common.Config.Vfx.Ground.MarkTime * 0.6
	-- a cluster of 3D ice crystals grows out of the surface in a blink (full size by the 4th frame), with the
	-- shard itself stuck in at the angle it came in; they melt away later
	Mesh.ice("IceCluster", {
		cf = Mesh.up(point - normal * 0.15, normal),
		scale = 0.6,
		grow = 2.3,
		growEase = "out",
		time = life,
		hold = 0.85,
		alpha = { 0, 1 },
	}, el)
	Mesh.ice("IceShard", {
		cf = Mesh.along(point - dir * 0.4, -dir, math.random() * 6.3),
		scale = Vector3.new(1.8, 0.8, 1.8),
		time = life,
		hold = 0.85,
		alpha = { 0, 1 },
	}, el)
	for _ = 1, 3 do -- a few loose splinters
		local tilt = (normal + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 1.4).Unit
		Mesh.ice("IceShard", {
			cf = Mesh.along(point + tilt * 0.3, tilt, math.random() * 6.3),
			scale = Vector3.new(1.2, 0.25 + math.random() * 0.3, 1.2),
			time = life * 0.8,
			hold = 0.85,
			alpha = { 0, 1 },
		}, el)
	end
	-- a flat ring of frost spreading across the surface
	Mesh.play("ThinRing", {
		cf = Mesh.up(point + normal * 0.05, normal),
		scale = Vector3.new(0.4, 1.5, 0.4),
		grow = Vector3.new(4, 1, 4),
		time = 0.3,
		hold = 0.1,
		color = el.Secondary,
		alpha = { 0.2, 1 },
	})
end

function Shards.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local dir: Vector3 = if entry and entry.dir then entry.dir else -normal
	if data.fizzle then
		local _, att = Common.anchor(CFrame.new(point), 1)
		Common.specks(att, 10, el.Core, el.Dark, { Speed = NumberRange.new(4, 10) })
		return
	end
	local _, att = Common.anchor(CFrame.lookAt(point, point + normal), 2)
	Common.starFlash(att, el.Core, 3.5, 0.1)
	Common.sharpRing(att, el.Secondary, el.Dark, 0.5, 4.5, 0.22)
	Common.shards(att, 12, el.Secondary, { -- glittering splinters
		Size = Common.nseq({ { 0, 0.7 }, { 1, 0.1 } }),
		Speed = NumberRange.new(18, 36),
		SpreadAngle = Vector2.new(75, 75),
		Acceleration = Vector3.new(0, -40, 0),
		Lifetime = NumberRange.new(0.25, 0.5),
	})
	Common.burst(att, 4, { -- glints
		Texture = Common.Tex.Spark4,
		Color = Common.seq(el.Core),
		Size = Common.nseq({ { 0, 1 }, { 1, 0 } }),
		Speed = NumberRange.new(3, 8),
		Lifetime = NumberRange.new(0.2, 0.35),
		SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 90),
	})
	Common.specks(att, 10, el.Core, el.Dark, { Speed = NumberRange.new(8, 18) })
	Common.flipSmoke(att, 3, el.Secondary, { -- frost mist
		Size = Common.nseq({ { 0, 1 }, { 1, 3.5 } }),
		Speed = NumberRange.new(2, 5),
		Transparency = Common.nseq({ { 0, 0.35 }, { 1, 0.9 } }),
		LightEmission = 0.3,
	})
	if not data.victim then
		crystals(point, normal, dir, el)
		if normal.Y > 0.6 then
			local look = Ground.find(point, normal, 3)
			if look then -- a small frosty crack where it struck
				Ground.crack(look.position, look.normal, 3, { glow = el.Secondary, glowCore = el.Core, glowTime = 0.5 })
			end
		end
	end
	Common.light(att.Parent :: BasePart, el.Light, 8, 2, 0.25)
	Common.sound("ShardImpact", point)
end

-- Ice bursting on a body that is hit.
function Shards.hitBody(point: Vector3, el)
	local _, att = Common.anchor(CFrame.new(point), 1)
	Common.specks(att, 12, el.Core, el.Dark, { Speed = NumberRange.new(6, 14) })
	Common.flipSmoke(att, 2, el.Secondary, {
		Size = Common.nseq({ { 0, 1.5 }, { 1, 3 } }),
		Transparency = Common.nseq({ { 0, 0.45 }, { 1, 0.9 } }),
		LightEmission = 0.3,
	})
end

return Shards
