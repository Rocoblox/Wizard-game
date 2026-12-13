-- Ground marks left by slams and heavy impacts: the floor looks cracked (and the cracks glow hot for a
-- moment, then cool), chunks of the ground are pushed up around the edge, and burnt spots stay behind fire.
-- Owner, 2026-12-09: the ground should look broken for 3-5 seconds after the spell, visual only.
-- Nothing here can be walked on, touched or hit: every part has CanCollide, CanQuery and CanTouch off
-- (Common.part), and it is all drawn only on this computer.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)
local Common = require(script.Parent.Common)

local Ground = {}

local G = Config.Vfx.Ground

local function rayParams(): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local list: { Instance } = { Common.Folder }
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character then
			table.insert(list, plr.Character)
		end
	end
	-- training dummies too: a blast at a dummy found its body as "ground" and stood the burn mark up in the air
	-- (Ball Lightning's black leftover, owner 2026-12-10)
	for _, dummy in ipairs(CollectionService:GetTagged("SpellDummy")) do
		table.insert(list, dummy)
	end
	params.FilterDescendantsInstances = list
	return params
end

-- Finds the ground under a point: where it is, which way it faces, and its colour and material
-- (so pushed-up chunks look like the same ground). Returns nil if there is no ground close by.
function Ground.find(point: Vector3, normal: Vector3?, reach: number?)
	local n = normal or Vector3.yAxis
	local hit = workspace:Raycast(point + n * 2, -n * (reach or 6), rayParams())
	if not hit then
		return nil
	end
	local color, material
	if hit.Instance == workspace.Terrain then
		material = hit.Material
		local ok, c = pcall(function()
			return workspace.Terrain:GetMaterialColor(hit.Material)
		end)
		color = ok and c or Color3.fromRGB(110, 104, 98)
	elseif hit.Instance:IsA("BasePart") then
		local part = hit.Instance :: BasePart
		color, material = part.Color, part.Material
	end
	if material == Enum.Material.Neon or material == Enum.Material.ForceField or material == Enum.Material.Glass then
		material = Enum.Material.Slate
	end
	return {
		position = hit.Position,
		normal = hit.Normal,
		color = color or Color3.fromRGB(110, 104, 98),
		material = material or Enum.Material.Slate,
	}
end

-- A frame lying on the ground: Y points out of the ground, turned to a random angle so marks differ.
local function flatFrame(pos: Vector3, normal: Vector3): CFrame
	local right = normal:Cross(Vector3.zAxis)
	if right.Magnitude < 1e-3 then
		right = normal:Cross(Vector3.xAxis)
	end
	return CFrame.fromMatrix(pos, right.Unit, normal) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
end

-- A flat invisible plate holding a picture on its top face.
local function plate(cf: CFrame, size: number, life: number): BasePart
	local p = Common.part({ Size = Vector3.new(size, 0.05, size), CFrame = cf, Transparency = 1 })
	Common.cleanup(p, life)
	return p
end

-- Dark cracks spreading over the ground (they grow out in a blink, stay, then fade).
-- opts: glow = Color3 (cracks start glowing in this colour and cool down), glowTime, life, variant "A"/"B".
function Ground.crack(pos: Vector3, normal: Vector3, size: number, opts)
	opts = opts or {}
	local life = opts.life or G.MarkTime
	local variant = opts.variant or (math.random() < 0.5 and "A" or "B")
	local cf = flatFrame(pos + normal * 0.04, normal)
	local p = plate(cf, size * 0.6, life + G.FadeTime + 0.2)
	Common.tween(p, 0.12, { Size = Vector3.new(size, 0.05, size) }, Enum.EasingStyle.Quart)
	local d = Instance.new("Decal")
	d.Face = Enum.NormalId.Top
	d.Texture = Common.Tex["Crack" .. variant]
	d.Color3 = opts.tint or Color3.new(1, 1, 1)
	d.Transparency = 0.05
	d.Parent = p
	-- a second copy on top makes the cracks deep and dark enough to read on any floor
	local d2 = d:Clone()
	d2.Parent = p
	task.delay(life, function()
		Common.tween(d, G.FadeTime, { Transparency = 1 }, Enum.EasingStyle.Sine)
		Common.tween(d2, G.FadeTime, { Transparency = 1 }, Enum.EasingStyle.Sine)
	end)
	if opts.glow then
		-- the hot glow: the same cracks drawn bright on a SurfaceGui that ignores lighting, cooling off
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Top
		gui.LightInfluence = 0
		gui.Brightness = 4
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 20
		gui.Adornee = p
		gui.Parent = p
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(1, 1)
		img.Image = Common.Tex["Crack" .. variant .. "Glow"]
		img.ImageColor3 = opts.glowCore or Color3.new(1, 1, 1)
		img.Parent = gui
		local glowTime = opts.glowTime or 0.9
		Common.tween(img, glowTime * 0.35, { ImageColor3 = opts.glow })
		task.delay(glowTime * 0.3, function()
			Common.tween(img, glowTime * 0.7, { ImageTransparency = 1 }, Enum.EasingStyle.Sine)
			Common.tween(gui, glowTime * 0.7, { Brightness = 1 })
		end)
		Common.cleanup(gui, glowTime + 0.1)
	end
	return p
end

-- A burnt spot (fire), or a wet patch (water: pass a higher transparency so the ground only looks
-- darker). Fades like the cracks.
function Ground.scorch(pos: Vector3, normal: Vector3, size: number, life: number?, transparency: number?)
	local cf = flatFrame(pos + normal * 0.03, normal)
	local t = life or G.MarkTime
	local p = plate(cf, size, t + G.FadeTime + 0.2)
	local d = Instance.new("Decal")
	d.Face = Enum.NormalId.Top
	d.Texture = Common.Tex.Scorch
	d.Transparency = 1
	d.Parent = p
	Common.tween(d, 0.25, { Transparency = transparency or 0.15 })
	task.delay(t, function()
		Common.tween(d, G.FadeTime, { Transparency = 1 }, Enum.EasingStyle.Sine)
	end)
	return p
end

-- Slabs of the ground pushed up and tilted around the edge of the impact, sinking back after a while.
-- They use the ground's own material and colour, so it looks like the floor itself broke.
function Ground.rubble(pos: Vector3, normal: Vector3, radius: number, look, count: number?)
	local n = count or 12
	local base = flatFrame(pos, normal)
	local color: Color3 = look and look.color or Color3.fromRGB(110, 104, 98)
	local material: Enum.Material = look and look.material or Enum.Material.Slate
	for i = 1, n do
		local angle = (i / n) * math.pi * 2 + (math.random() - 0.5) * 0.5
		local dist = radius * (0.14 + math.random() * 0.26)
		local scale = math.clamp(radius * 0.08, 0.6, 1.6)
		local w = scale * (0.8 + math.random() * 0.7)
		local l = scale * (1 + math.random() * 0.8)
		local thick = scale * 0.35
		-- outward from the centre, the inner edge lifted (the ground was punched down in the middle)
		local tilt = math.rad(14 + math.random() * 22)
		local final = base
			* CFrame.Angles(0, angle, 0)
			* CFrame.new(0, thick * 0.1, -dist)
			* CFrame.Angles(-tilt, (math.random() - 0.5) * 0.6, (math.random() - 0.5) * 0.4)
		local buried = final * CFrame.new(0, -thick * 1.6, 0)
		local slab = Common.part({
			ClassName = math.random() < 0.3 and "WedgePart" or "Part",
			Size = Vector3.new(w, thick, l),
			CFrame = buried,
			Material = material,
			Color = color:Lerp(Color3.new(0, 0, 0), 0.12 + math.random() * 0.12),
			CastShadow = true,
		})
		Common.tween(slab, 0.09, { CFrame = final }, Enum.EasingStyle.Back)
		task.delay(G.RubbleTime + math.random() * 0.4, function()
			Common.tween(slab, G.SinkTime, { CFrame = buried }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		Common.cleanup(slab, G.RubbleTime + 0.4 + G.SinkTime + 0.1)
	end
end

-- Small stones and grit lying around the crater (the bits that flew out and landed), fading with the cracks.
function Ground.pebbles(pos: Vector3, normal: Vector3, radius: number, look, count: number?)
	local base = flatFrame(pos, normal)
	local color: Color3 = look and look.color or Color3.fromRGB(110, 104, 98)
	local material: Enum.Material = look and look.material or Enum.Material.Slate
	for _ = 1, count or 10 do
		local angle = math.random() * math.pi * 2
		local dist = radius * (0.3 + math.random() * 0.45)
		local s = 0.2 + math.random() * 0.35
		local cf = base
			* CFrame.Angles(0, angle, 0)
			* CFrame.new(0, s * 0.25, -dist)
			* CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		local p = Common.part({
			Size = Vector3.new(s, s * 0.7, s * 1.1),
			CFrame = cf,
			Material = material,
			Color = color:Lerp(Color3.new(0, 0, 0), 0.2),
			Transparency = 1,
		})
		task.delay(0.25 + math.random() * 0.3, function()
			p.Transparency = 0
		end)
		task.delay(G.MarkTime, function()
			Common.tween(p, G.FadeTime, { Transparency = 1, Size = p.Size * 0.4 })
		end)
		Common.cleanup(p, G.MarkTime + G.FadeTime + 0.1)
	end
end

-- Everything a heavy hit does to the floor, in one call: cracks (glowing first), pushed-up slabs and
-- grit. Returns the ground look (colour/material) so the caller can match its flying debris, or nil if
-- there was no ground under the point.
function Ground.impact(point: Vector3, normal: Vector3?, radius: number, opts)
	opts = opts or {}
	local look = Ground.find(point, normal, opts.reach)
	if not look then
		return nil
	end
	Ground.crack(look.position, look.normal, radius * (opts.crackScale or 2.2), opts)
	if opts.rubble ~= false then
		Ground.rubble(look.position, look.normal, radius, look, opts.slabs)
	end
	if opts.pebbles ~= false then
		Ground.pebbles(look.position, look.normal, radius, look, opts.pebbleCount)
	end
	return look
end

return Ground
