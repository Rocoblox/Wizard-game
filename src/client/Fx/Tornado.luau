-- Wind Orb look (Config Look = "Tornado"): a small tornado drifting across the ground. A funnel of white
-- swirling air from the ground up past the orb's height, dust kicked up around its foot, and pale air
-- streaks spinning round it. It carries anyone it touches (server: Forms/Bolt.luau "Carry").

local Common = require(script.Parent.Common)
local Mesh = require(script.Parent.Mesh)

local Tornado = {}

local TOP = 4 -- studs the funnel reaches above the orb's flight height

local function groundBelow(entry, pos: Vector3): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { Common.Folder, entry.caster }
	local hit = workspace:Raycast(pos, Vector3.new(0, -20, 0), params)
	return if hit then hit.Position.Y else pos.Y - 4
end

function Tornado.muzzle(origin: Vector3, dir: Vector3, el, _data)
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1)
	Common.burst(att, 3, {
		Texture = Common.Tex.Swoosh,
		Color = Common.seq(el.Secondary),
		LightEmission = 0.5,
		Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
		Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-600, 600),
		Lifetime = NumberRange.new(0.25, 0.35),
	})
	Common.sound("GustCast", origin)
end

function Tornado.make(origin: Vector3, _dir: Vector3, el, _data)
	local core = Common.part({ Size = Vector3.one, CFrame = CFrame.new(origin), Transparency = 1 })
	local column = Common.part({ Size = Vector3.new(3, 8, 3), CFrame = CFrame.new(origin), Transparency = 1 })
	column.Name = "Column"
	column.Parent = core
	local foot = Common.part({ Size = Vector3.new(5, 0.5, 5), CFrame = CFrame.new(origin), Transparency = 1 })
	foot.Name = "Foot"
	foot.Parent = core
	Common.emitter(column, { -- air streaks spinning round the funnel
		Texture = Common.Tex.Swoosh,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.5,
		LightInfluence = 0.3,
		Size = Common.nseq({ { 0, 2.5 }, { 1, 4.5 } }),
		Transparency = Common.nseq({ { 0, 0.35 }, { 0.6, 0.5 }, { 1, 1 } }),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(500, 800),
		Speed = NumberRange.new(2, 4),
		EmissionDirection = Enum.NormalId.Top,
		Lifetime = NumberRange.new(0.3, 0.45),
		Rate = 45,
	})
	Common.emitter(column, { -- pale air rising up the funnel
		Texture = Common.Tex.SmokeSim,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = Common.seq(el.Secondary),
		LightEmission = 0.15,
		LightInfluence = 0.7,
		Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.6 }, { 1, 1 } }),
		Speed = NumberRange.new(4, 8),
		EmissionDirection = Enum.NormalId.Top,
		RotSpeed = NumberRange.new(200, 400),
		Lifetime = NumberRange.new(0.6, 0.8),
		Rate = 22,
	})
	Common.emitter(foot, { -- dust kicked up round its foot
		Texture = Common.Tex.SmokeSim,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = Common.seq(el.Dark:Lerp(el.Secondary, 0.4)),
		LightEmission = 0,
		LightInfluence = 0.8,
		Size = Common.nseq({ { 0, 1.5 }, { 1, 4.5 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.55 }, { 1, 1 } }),
		Speed = NumberRange.new(3, 7),
		SpreadAngle = Vector2.new(80, 80),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, 3, 0),
		Lifetime = NumberRange.new(0.7, 1),
		Rate = 20,
	})
	-- 3D: three swirl funnels stacked and spinning, wider toward the top
	for i = 0, 2 do
		Mesh.play("Swirl", {
			follow = function(): CFrame?
				if core:GetAttribute("Gone") or not core.Parent then
					return nil
				end
				local g = core:GetAttribute("GroundY") or core.Position.Y - 4
				local h = core.Position.Y + TOP - g
				return CFrame.new(core.Position.X, g + h * (0.2 + i * 0.3), core.Position.Z)
			end,
			scale = Vector3.new(1.4 + i * 0.9, 2.2, 1.4 + i * 0.9),
			spin = Vector3.new(0, -14 + i * 2, 0),
			time = 10,
			hold = 1,
			color = el.Secondary,
			alpha = { 0.55 + i * 0.1, 0.55 + i * 0.1 },
		})
	end
	Common.light(core, el.Light, 10, 0.6)
	return core
end

function Tornado.step(entry, pos: Vector3, _dir: Vector3, _dt: number)
	local core = entry.core
	local g = groundBelow(entry, pos)
	core:SetAttribute("GroundY", g)
	core.CFrame = CFrame.new(pos)
	local top = pos.Y + TOP
	local column = core:FindFirstChild("Column") :: BasePart?
	local foot = core:FindFirstChild("Foot") :: BasePart?
	if column then
		column.Size = Vector3.new(3, top - g, 3)
		column.CFrame = CFrame.new(pos.X, (top + g) / 2, pos.Z)
	end
	if foot then
		foot.CFrame = CFrame.new(pos.X, g + 0.3, pos.Z)
	end
end

function Tornado.stop(entry, _data)
	entry.core:SetAttribute("Gone", true)
	Common.cleanup(entry.core, 1.2)
end

function Tornado.impact(data, el, _entry)
	-- it blows itself out: a last gust of dust
	local _, att = Common.anchor(CFrame.new(data.point), 1.5)
	Common.flipSmoke(att, 6, el.Secondary, {
		Speed = NumberRange.new(6, 12),
		Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
		Lifetime = NumberRange.new(0.6, 0.8),
	})
end

return Tornado
