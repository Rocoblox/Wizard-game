-- Builds ReplicatedStorage.Assets.SpawnAlley.<Module> templates for ONE kit from its uploaded FBX model.
-- Not run directly: make_studio.py puts the kit data (DATA) and the model id (MODEL_ID) in front of this
-- code and writes out/studio_<Kit>.luau, which is run in Studio (Edit mode, command bar or Claude).
--
-- DATA comes from Assets/Export/SpawnAlley/<Kit>.json (Roblox axes, module-local, front = -Z).
-- Every MeshPart: size/centre from the JSON, Roblox material + colour from the palette, no collision
-- (simple invisible collision boxes are added from the 'collision' markers instead).

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

-- The importer stores meshes turned about Y compared with our export axes; FIX is applied about each
-- part's own centre. Checked on the first upload (see README).
local FIX = CFrame.Angles(0, FIX_YAW, 0)

local assets = ReplicatedStorage:FindFirstChild("Assets") or Instance.new("Folder")
assets.Name = "Assets"
assets.Parent = ReplicatedStorage
local root = assets:FindFirstChild("SpawnAlley") or Instance.new("Folder")
root.Name = "SpawnAlley"
root.Parent = assets

local raw = InsertService:LoadAsset(MODEL_ID)
local meshes = {}
for _, d in raw:GetDescendants() do
	if d:IsA("MeshPart") then
		meshes[d.Name] = d
	end
end

local function cf(pos, rot)
	return CFrame.new(pos[1], pos[2], pos[3], rot[1], rot[2], rot[3], rot[4], rot[5], rot[6], rot[7], rot[8], rot[9])
end

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

local function invisible(name: string, size: Vector3, at: CFrame, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = at
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

-- Roblox Neon brightens and saturates colours far more than the Blender preview: warm glows tuned in a
-- dusk playtest (9 Dec 2026) so paper windows and stone lanterns read as soft lamplight, not yellow.
local NEON_COLOR = {
	WindowGlow = "#D9BF9F",
	LanternGlow = "#E6CBA4",
}
-- lit paper that should not glow in Roblox (plain plastic, light colour)
local NOT_NEON = { PaperShoji = "#E9D9B8" }

-- The game camera only stops at visible, collidable, raycastable parts, so it would fly through our visual-only
-- buildings. Wall meshes of buildings and shops are made solid (CanCollide + CanQuery) so the camera stops at
-- them. Walking is unchanged: the invisible boundary walls (studio_place) already stand on the facade lines.
local CAMERA_BLOCK = { Plaster = true, PlasterAged = true, PlasterShadow = true, NamakoTile = true }

-- The portal's spinning layers (Tools/Portal): texture (uploaded from Assets/VfxTextures/Portal), tint and glow.
-- SurfaceAppearance can only be set up in Studio (not by game scripts), so it is done here.
-- Transparency = the texture's alpha shows through (the glowing swirls); Overlay = opaque (the tunnel).
local PORTAL_TEX = {
	swirl = "rbxassetid://107990559520347",
	wisps = "rbxassetid://121804229874678",
	tunnel = "rbxassetid://100040138392233",
}
local PORTAL_LAYERS = {
	PortalFX_Tunnel = { tex = "tunnel", tint = "#FFFFFF", glow = 0.6, opaque = true },
	PortalFX_Counter = { tex = "swirl", tint = "#6A2EE0", glow = 1.2 },
	PortalFX_Swirl = { tex = "swirl", tint = "#9A55FF", glow = 2.0 },
	PortalFX_Wisps = { tex = "wisps", tint = "#B48AFF", glow = 2.4 },
	PortalFX_Core = { tex = "swirl", tint = "#EEE2FF", glow = 4.0 },
}

local function dressPortalLayer(p: MeshPart)
	local c = PORTAL_LAYERS[p.Name]
	if not c then
		return
	end
	local id = Content.fromUri(PORTAL_TEX[c.tex])
	local sa = Instance.new("SurfaceAppearance")
	sa.ColorMapContent = id
	sa.EmissiveMaskContent = id
	sa.EmissiveStrength = c.glow
	sa.EmissiveTint = Color3.fromHex(c.tint)
	sa.Color = Color3.fromHex(c.tint)
	sa.AlphaMode = if c.opaque then Enum.AlphaMode.Overlay else Enum.AlphaMode.Transparency
	sa.Parent = p
	p.Material = Enum.Material.SmoothPlastic
	p.Color = Color3.new(1, 1, 1)
end

local SHOP_IDS = { SHOP_Spell = "Spell", SHOP_Forge = "Forge" } -- the Wand Shop is a plain house now (W-058)
local missing = {}
local built = 0

for modName, mod in DATA.modules do
	local old = root:FindFirstChild(modName)
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = modName
	local visual = Instance.new("Folder")
	visual.Name = "Visual"
	visual.Parent = model

	for _, spec in mod.parts do
		local src = meshes[spec.name]
		if not src then
			table.insert(missing, spec.name)
			continue
		end
		local p = src:Clone()
		p.Anchored = true
		-- flat layers (the portal's discs) have zero thickness: Roblox needs a little
		p.Size = Vector3.new(math.max(spec.size[1], 0.05), math.max(spec.size[2], 0.05), math.max(spec.size[3], 0.05))
		p.CFrame = CFrame.new(spec.center[1], spec.center[2], spec.center[3]) * FIX
		local glow = spec.glow and not NOT_NEON[spec.material]
		p.Material = if glow then Enum.Material.Neon else (Enum.Material :: any)[spec.roblox_material]
		p.Color = hex((glow and NEON_COLOR[spec.material]) or NOT_NEON[spec.material] or spec.color)
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = not glow
		if CAMERA_BLOCK[spec.material] and (modName:sub(1, 4) == "BLD_" or modName:sub(1, 5) == "SHOP_") then
			p.CanCollide = true
			p.CanQuery = true
		end
		for _, c in p:GetChildren() do
			if c:IsA("SurfaceAppearance") or c:IsA("Texture") or c:IsA("Decal") then
				c:Destroy()
			end
		end
		-- parts with a 'kind' (the portal's spinning layers) keep their settings as attributes and a tag;
		-- the game code (PortalClient) dresses and spins them
		if spec.props and spec.props.kind then
			p.CastShadow = false
			p:SetAttribute("Kind", spec.props.kind)
			for k, v in spec.props do
				if type(v) ~= "table" then
					p:SetAttribute(k, v)
				end
			end
			CollectionService:AddTag(p, "PortalFX")
			dressPortalLayer(p)
		end
		p.Parent = visual
	end

	local markersFolder: Folder? = nil
	local function markers(): Folder
		if not markersFolder then
			markersFolder = Instance.new("Folder")
			markersFolder.Name = "Markers"
			markersFolder.Parent = model
		end
		return markersFolder :: Folder
	end

	for _, m in mod.markers do
		local at = cf(m.pos, m.rot)
		local props = m.props or {}
		if m.kind == "collision" then
			-- a 'size' property (Blender x, y, z) wins over the empty's scale (Portal kit markers)
			local ps = props.size
			local size = if type(ps) == "table" then Vector3.new(ps[1], ps[3], ps[2]) else Vector3.new(m.size[1], m.size[2], m.size[3])
			local p = Instance.new("Part")
			p.Name = m.name
			p.Anchored = true
			p.Transparency = 1
			p.CastShadow = false
			p.CanTouch = false
			if props.shape == "cylinder" then
				-- Roblox cylinders run along X; ours stand up
				p.Shape = Enum.PartType.Cylinder
				p.Size = Vector3.new(size.Y, size.X, size.Z)
				p.CFrame = at * CFrame.Angles(0, 0, math.rad(90))
			else
				p.Size = size
				p.CFrame = at
			end
			p.Parent = model
		elseif m.kind == "light" then
			if props.real ~= false then
				local p = invisible(m.name, Vector3.new(0.2, 0.2, 0.2), at, model)
				local l = Instance.new("PointLight")
				l.Color = hex(props.color or "#FFB24A")
				l.Range = props.range or 12
				l.Brightness = props.brightness or 1
				l.Shadows = props.shadows == true
				l.Parent = p
				p:SetAttribute("Kind", "light")
			end
		elseif m.kind == "spawn" then
			local s = Instance.new("SpawnLocation")
			s.Name = m.name
			s.Anchored = true
			s.Size = Vector3.new(3, 0.2, 3)
			s.CFrame = at * CFrame.new(0, 0.1, 0)
			s.Transparency = 1
			s.CanCollide = false
			s.CanQuery = false
			s.CastShadow = false
			s.Neutral = true
			s.Duration = 0
			s.Enabled = false -- HubService switches hub spawns on (Config.Hub.SpawnInHub)
			s.Parent = model
			CollectionService:AddTag(s, "HubSpawn")
		elseif m.kind == "prompt" then
			local p = invisible(m.name, Vector3.new(1, 1, 1), at, model)
			p:SetAttribute("ShopId", SHOP_IDS[modName] or props.shop or "Spell")
			CollectionService:AddTag(p, "HubVendor")
		else
			-- everything else (vendor, prop, smoke, portal spots, hooks...) is kept as an invisible marker
			local p = invisible(m.name, Vector3.new(0.4, 0.4, 0.4), at, markers())
			p:SetAttribute("Kind", m.kind)
			for k, v in props do
				if type(v) ~= "table" then
					p:SetAttribute(k, v)
				elseif #v == 3 and type(v[1]) == "number" then
					-- sizes like the portal trigger's: Blender (x, y, z) -> Roblox (x, z, y)
					p:SetAttribute(k, Vector3.new(v[1], v[3], v[2]))
				end
			end
		end
	end

	model.WorldPivot = CFrame.new()
	model.Parent = root
	built += 1
end

raw:Destroy()
return ("%s: built %d templates; missing meshes: %s"):format(DATA.kit, built, table.concat(missing, ", "))
